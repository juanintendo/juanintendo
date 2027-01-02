extends RefCounted

const Pilot = preload("res://scripts/pilot.gd")
const View = preload("res://scripts/view.gd")
const Course = preload("res://scripts/course.gd")
const PORT := 28761
const LIMIT := 6
enum Phase { OFF, PICK, ADDRESS, CONNECT, LOBBY, RUN, BOARD }
enum Packet { ROSTER, START, SAMPLE, RESULTS, INPUT, SKIN, LEAVE, CLOSED }
var g
var phase := Phase.OFF
var pilots: Array[Pilot] = []
var screens: Array[View] = []
var net: ENetMultiplayerPeer
var host := false
var me := 0
var choice := 0
var address := ""
var local_ip := ""
var note := ""
var wait := 0.
var paused := false
var count := 0.
var elapsed := 0.
var cutoff := -1.
var timer := 0
var round_id := 0
var device := -1
var testing := false
var order: Array[Pilot] = []

func _init(game):
	g = game

func enter():
	phase = Phase.PICK
	note = ""
	choice = 0

func local():
	phase = Phase.LOBBY
	me = 0
	note = ""

func add_pilot(source: int, id:=0):
	if pilots.size()>=LIMIT: return
	var n := pilots.size()
	var seat := Pilot.new(source,id,(g.team+n)%2,(g.paint+n)%6)
	pilots.append(seat)
	g.sound.play("click")

func open_host() -> bool:
	net = ENetMultiplayerPeer.new()
	if net.create_server(PORT,LIMIT-1,2)!=OK:
		net = null
		note = "PUERTO OCUPADO   /   UDP 28761"
		return false
	host = true
	me = 0
	net.peer_connected.connect(connected)
	net.peer_disconnected.connect(departed)
	add_pilot(device,1)
	local_ip = "127.0.0.1"
	for ip in IP.get_local_addresses():
		if ip.contains(":") or ip.begins_with("127.") or ip.begins_with("169.254."): continue
		local_ip = ip
		if ip.begins_with("192.168.") or ip.begins_with("10.") or (ip.begins_with("172.") and int(ip.get_slice(".",1)) in range(16,32)): break
	phase = Phase.LOBBY
	note = ""
	return true

func join(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ip.contains(":"):
		note = "ESCRIBE LA IPV4 DEL ANFITRIÓN"
		return false
	address = ip
	net = ENetMultiplayerPeer.new()
	if net.create_client(ip,PORT,2)!=OK:
		net = null
		note = "NO SE PUDO ABRIR LA CONEXIÓN"
		return false
	host = false
	me = -1
	net.peer_disconnected.connect(departed)
	phase = Phase.CONNECT
	note = ""
	wait = 0
	return true

func close(msg:=""):
	clear_views()
	if net:
		if net.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
			if not host or pilots.size()>1:
				send(0 if host else 1,PackedByteArray([Packet.CLOSED if host else Packet.LEAVE]))
				net.host.flush()
		net.close()
		net = null
	pilots.clear()
	order.clear()
	host = false
	me = 0
	paused = false
	g.sound.mix_drive(0,0,false,false)
	phase = Phase.PICK if msg else Phase.OFF
	note = msg
	g.state = View.State.MENU
	g.sound.leave_grid()

func send(id: int, data: PackedByteArray, snapshot:=false):
	net.set_target_peer(id)
	net.transfer_channel = 1 if snapshot else 0
	net.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED if snapshot else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	net.put_packet(data)

func connected(id: int):
	if phase!=Phase.LOBBY or pilots.size()>=LIMIT:
		net.disconnect_peer(id)
		return
	add_pilot(-1,id)
	broadcast_lobby()

func departed(id: int):
	if not host: return # Clients handle link loss after polling.
	for p in pilots:
		if p.peer!=id: continue
		if phase==Phase.LOBBY:
			pilots.erase(p)
			broadcast_lobby()
		else:
			p.out = true
			p.held = 0
		return

func broadcast_lobby():
	if not host: return
	for i in range(1,pilots.size()):
		var data := PackedByteArray([Packet.ROSTER,i,g.course.stage,round_id])
		for p in pilots:
			data.append(p.team)
			data.append(p.paint)
		send(pilots[i].peer,data)

func read_roster(data: PackedByteArray):
	var n := (data.size()-4)>>1
	if n<2 or n>LIMIT or data.size()!=4+2*n or data[1]>=n or data[2]>=Course.TITLES.size(): return
	clear_views()
	pilots.clear()
	me = data[1]
	if data[2]!=g.course.stage:
		g.course = Course.new(data[2])
		g.sound.song(g.course.stage)
	round_id = data[3]
	for i in n:
		pilots.append(Pilot.new(device,0,data[4+2*i]%2,data[5+2*i]%6))
	phase = Phase.LOBBY
	paused = false

func transmit_state(final:=false):
	if not host or pilots.size()<2: return
	if final: rank_all()
	var samples := PackedFloat32Array([elapsed,count,cutoff])
	for p in pilots: p.append_state(samples)
	var packet := PackedByteArray([Packet.RESULTS if final else Packet.SAMPLE,round_id])
	packet.append_array(samples.to_byte_array())
	for i in range(1,pilots.size()):
		if pilots[i].out: continue
		var data := packet.duplicate()
		var runner := pilots[i].r
		data.append_array((runner.message+"|"+runner.style).to_utf8_buffer())
		send(pilots[i].peer,data,not final)

func receive_state(data: PackedByteArray):
	var length := 2+4*(3+pilots.size()*Pilot.STRIDE)
	if phase!=Phase.RUN or data.size()<length or data.size()>length+96 or data[1]!=round_id: return
	var values := data.slice(2,length).to_float32_array()
	for value in values:
		if not is_finite(value) or absf(value)>1e8: return
	elapsed = values[0]
	count = values[1]
	cutoff = values[2]
	var text := data.slice(length).get_string_from_utf8().split("|",true,1)
	pilots[me].r.message = text[0]
	pilots[me].r.style = text[1] if text.size()>1 else ""
	for i in pilots.size():
		var p := pilots[i]
		var prior := p.r.finish
		p.receive(values,3+i*Pilot.STRIDE,g.course)
		if prior<0 and p.r.finish>=0: g.sound.play("finish")
	if data[0]==Packet.RESULTS: board()

func request(id: int, data: PackedByteArray):
	for p in pilots:
		if p.peer!=id or p.out or id==1: continue
		match data[0]:
			Packet.INPUT:
				if phase==Phase.RUN and data.size()==6 and data[1]==round_id:
					p.held = data.decode_u16(2)&Pilot.INPUT_MASK
					if count<=0: p.edges |= data.decode_u16(4)&Pilot.INPUT_MASK
			Packet.SKIN:
				if phase==Phase.LOBBY and data.size()==3:
					p.team = data[1]%2
					p.paint = data[2]%6
					broadcast_lobby()
			Packet.LEAVE:
				departed(id)
				net.disconnect_peer(id)
		return

func poll(dt: float):
	if net.get_connection_status()!=MultiplayerPeer.CONNECTION_DISCONNECTED: net.poll()
	if phase==Phase.CONNECT:
		wait += dt
		if wait>7:
			close("SIN RESPUESTA   /   REVISA IP Y RED")
			return
	if net.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED:
		close("CONEXIÓN CERRADA")
		return
	for k in mini(net.get_available_packet_count(),192):
		var id := net.get_packet_peer()
		var data := net.get_packet()
		if data.is_empty(): continue
		if host:
			request(id,data)
		elif id==1:
			match data[0]:
				Packet.ROSTER: read_roster(data)
				Packet.START:
					if phase==Phase.LOBBY and data.size()==2:
						round_id = data[1]
						start()
				Packet.SAMPLE,Packet.RESULTS: receive_state(data)
				Packet.CLOSED:
					close("EL ANFITRIÓN CERRÓ LA SALA")
					return

func clear_views():
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for screen in screens:
		var vp := screen.get_parent()
		g.remove_child(vp)
		vp.queue_free()
	screens.clear()

func start():
	if phase!=Phase.LOBBY or pilots.size()<2: return
	if host:
		net.refuse_new_connections = true
		round_id = (round_id+1)%256
		send(0,PackedByteArray([Packet.START,round_id]))
	count = 3.
	elapsed = 0.
	cutoff = -1.
	timer = 0
	paused = false
	phase = Phase.RUN
	for i in pilots.size():
		pilots[i].reset()
		pilots[i].r.top_lane = i%2==0
	rank_all()
	if not testing:
		if not net and pilots.size()>4: g.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		for i in (1 if net else pilots.size()): make_screen(me if net else i)
	g.sound.play("tick")
	g.sound.cue_grid(g.course.stage)

func make_screen(index: int):
	var vp := SubViewport.new()
	var resolution := 2. if net else (4./3. if pilots.size()>4 else 1.)
	vp.size = Vector2i(480*resolution,270*resolution)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	g.add_child(vp)
	var screen := View.new()
	screen.scale = Vector2.ONE*resolution
	screen.course = g.course
	screen.sound = g.sound
	screen.focus = index
	screen.compact = not net and pilots.size()>4
	screen.field = pilots
	screen.player = pilots[index].r
	screen.team = pilots[index].team
	screen.paint = pilots[index].paint
	screen.pad = pilots[index].device>=0
	screen.state = View.State.COUNT
	screen.countdown = count
	screen.cam = Vector2(-150,-151)
	vp.add_child(screen)
	screen.load_art()
	if not screens.is_empty():
		screen.lane_mesh = screens[0].lane_mesh
		screen.lane_stage = g.course.stage
	else: screen.build_lane()
	screens.append(screen)

func rank_all():
	order.assign(pilots)
	order.sort_custom(func(a,b):
		if (a.r.finish>=0)!=(b.r.finish>=0): return a.r.finish>=0
		if a.r.finish>=0:
			return pilots.find(a)<pilots.find(b) if a.r.finish==b.r.finish else a.r.finish<b.r.finish
		if a.out!=b.out: return b.out
		return pilots.find(a)<pilots.find(b) if a.r.x==b.r.x else a.r.x>b.r.x)
	for i in order.size(): order[i].rank = i+1

func board():
	if net and not host:
		# Use host placement to preserve photo finishes across float32 snapshots.
		order.assign(pilots)
		order.sort_custom(func(a,b): return a.rank<b.rank)
	else: rank_all()
	clear_views()
	paused = false
	phase = Phase.BOARD
	g.sound.mix_drive(0,0,false,false)

func rematch():
	if net and not host: return
	for i in range(pilots.size()-1,-1,-1):
		if pilots[i].out: pilots.remove_at(i)
	phase = Phase.LOBBY
	if net:
		net.refuse_new_connections = false
		broadcast_lobby()

func tick(dt: float):
	if net: poll(dt)
	if g.course.score and phase==Phase.RUN and count<=0:
		if paused and not net: g.sound.sync_grid(elapsed,true)
		elif timer%120==0 or not g.sound.music.playing or g.sound.music.stream_paused: g.sound.sync_grid(elapsed,false)
	if phase!=Phase.RUN or (paused and not net):
		g.sound.mix_drive(dt,0,false,false)
		return
	var before := count
	if not testing:
		for i in pilots.size():
			if net and i!=me: continue
			var p := pilots[i]
			if paused:
				p.edges = 0
				p.held = 0
			else: p.read_device()
	if count>0:
		count = maxf(0,count-dt)
		for p in pilots: p.edges = 0
		if ceili(count)!=ceili(before): g.sound.play("tick" if count>0 else "go")
	if net and not host:
		var own := pilots[me]
		if own.held!=own.sent or own.edges or timer%120==0:
			var data := PackedByteArray([Packet.INPUT,round_id,0,0,0,0])
			data.encode_u16(2,own.held)
			data.encode_u16(4,own.edges)
			send(1,data)
			own.sent = own.held
			own.edges = 0
		for p in pilots: p.interpolate(g.course,dt)
	elif count<=0:
		var waiting := false
		for p in pilots:
			if p.out or p.r.finish>=0: continue
			p.simulate(g.course,dt,elapsed)
			if p.r.finish>=0:
				if cutoff<0: cutoff = elapsed+25.
				g.sound.play("finish")
			else: waiting = true
		elapsed += dt
		if not waiting or (cutoff>=0 and elapsed>=cutoff):
			transmit_state(true)
			board()
			return
	if not net or host: rank_all()
	if host and timer%4==0: transmit_state()
	timer += 1
	var fastest := pilots[me].r
	for screen in screens:
		var p := pilots[screen.focus]
		screen.countdown = count
		screen.state = View.State.COUNT if count>0 else View.State.RACE
		screen.clock += dt
		screen.track_time = elapsed
		screen.limit_time = cutoff
		if p.events and (not host or screen.focus==0):
			for i in Pilot.EVENTS.size():
				if p.events&(1<<i): screen.fx(Pilot.EVENTS[i])
		if p.r.finish<0 and (fastest.finish>=0 or p.r.vx>fastest.vx): fastest = p.r
		screen.update_fx(dt)
		screen.queue_redraw()
	if host: pilots[0].events = 0
	if not host or timer%4==1:
		for p in pilots: p.events = 0
	g.sound.mix_drive(dt,absf(fastest.vx)/View.Racer.BLAST if fastest.finish<0 else 0.,fastest.grounded,g.course.line(fastest.upper).roll(fastest.x)!=0)

func handle(e: InputEvent):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_M:
			g.key(KEY_M)
			return
		if phase==Phase.ADDRESS:
			if e.keycode==KEY_BACKSPACE: address = address.left(-1)
			elif e.keycode==KEY_V and e.ctrl_pressed:
				var pasted := DisplayServer.clipboard_get().strip_edges()
				if pasted.is_valid_ip_address(): address = pasted
			elif e.unicode in range(48,58) or e.unicode==46:
				if address.length()<15: address += char(e.unicode)
		act(e.keycode,-1)
	elif e is InputEventJoypadButton and e.pressed:
		var action: int = {JOY_BUTTON_A:KEY_SPACE, JOY_BUTTON_B:KEY_ESCAPE,
			JOY_BUTTON_START:KEY_ENTER,JOY_BUTTON_Y:KEY_TAB,JOY_BUTTON_X:KEY_B,
			JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
			JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN}.get(e.button_index,0)
		act(action,e.device)
	elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var pos: Vector2 = g.to_local(e.position)
		if pos.y>232 and pos.x<120: act(KEY_ESCAPE,-1)
		elif phase==Phase.PICK and pos.y>=66 and pos.y<200:
			choice = clampi(int((pos.y-66)/44),0,2)
			act(KEY_ENTER,-1)
		elif pos.y>220: act(KEY_ENTER,-1)
	if phase==Phase.RUN and not paused:
		for i in pilots.size():
			if not net or i==me: pilots[i].capture(e)

func act(key: int, source: int):
	var accept := key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if phase==Phase.RUN:
		if paused and source>=0 and key==KEY_ENTER and not testing:
			# Start on a replacement controller reclaims a disconnected pad.
			var pads := Input.get_connected_joypads()
			var assigned := pilots.any(func(p): return p.device==source)
			for i in pilots.size():
				if net and i!=me: continue
				if pilots[i].device>=0 and pilots[i].device not in pads and not assigned:
					pilots[i].device = source
					if net: device = source
					break
		if key==KEY_ESCAPE and source>=0: return # B holds the grind in a race.
		if paused and (key==KEY_Q or (source>=0 and key==KEY_B)):
			close()
		elif key==KEY_ESCAPE or key==KEY_ENTER:
			paused = not paused
		return
	if key==KEY_ESCAPE:
		if phase==Phase.PICK: close()
		else: close(" ")
		return
	if phase==Phase.PICK:
		if key in [KEY_UP,KEY_DOWN]:
			choice = posmod(choice+(1 if key==KEY_DOWN else -1),3)
			note = ""
			g.sound.play("click")
		elif accept:
			device = source
			if choice==0: local()
			elif OS.has_feature("web"): note = "PARA RED USA LA VERSIÓN WINDOWS O LINUX"
			elif choice==1: open_host()
			else:
				phase = Phase.ADDRESS
				note = ""
		return
	if phase==Phase.ADDRESS:
		if accept: join(address.strip_edges())
		return
	if phase==Phase.BOARD:
		if accept: rematch()
		return
	if phase!=Phase.LOBBY: return
	if key in [KEY_ENTER,KEY_KP_ENTER] and (host or not net):
		start()
		return
	if key in [KEY_LEFT,KEY_RIGHT] and (host or not net):
		g.course = Course.new(posmod(g.course.stage+(1 if key==KEY_RIGHT else -1),Course.TITLES.size()))
		g.sound.song(g.course.stage)
		broadcast_lobby()
		return
	if not net and source<0 and key in [KEY_W,KEY_I,KEY_L]: source = -2
	if not net and key==KEY_BACKSPACE and not pilots.is_empty():
		pilots.pop_back()
		return
	for i in pilots.size():
		var p := pilots[i]
		if (net and i!=me) or (not net and p.device!=source): continue
		if net and key in [KEY_SPACE,KEY_TAB,KEY_B]:
			device = source
			p.device = device
		if key in [KEY_TAB,KEY_I]: p.paint = (p.paint+1)%6
		elif key in [KEY_B,KEY_L]: p.team = 1-p.team
		else: return
		if host: broadcast_lobby()
		elif net: send(1,PackedByteArray([Packet.SKIN,p.team,p.paint]))
		return
	if not net and key in [KEY_SPACE,KEY_W]: add_pilot(source)

func draw():
	g.rect(0,0,480,270,View.INK)
	if phase==Phase.RUN:
		draw_race()
		return
	g.stars(g.clock*30)
	for i in 12:
		g.slab(302+i*21,-1,96,272,View.NAVY,87)
	g.slab(-10,9,230,33,View.RED,10)
	g.slab(-14,6,230,33,View.YELLOW,10)
	g.label(16,16,"PELOTÓN",View.INK,2,0,2)
	g.label(125,20,"MULTI / 2-6",View.INK)
	g.label(461,18,"LOS CREMOSOS",View.WHITE,1,2,3)
	g.slab(-5,235,490,35,View.NAVY)
	g.label(15,249,"ESC / B   VOLVER",View.DIM)
	if phase==Phase.PICK:
		g.picture("hero1",Vector2(374,112+sin(g.clock*3)*4),152,.3)
		g.picture("hero0",Vector2(316,161+cos(g.clock*3)*4),139,-.18)
		g.glint(Vector2(433,73),10,View.WHITE)
		g.glint(Vector2(413,173),6,View.YELLOW)
		for i in 3:
			var y := 66+44*i
			var x := 24 if choice==i else 14
			var ink := View.INK if choice==i else View.WHITE
			g.slab(x+2,y+3,235,38,View.RED if choice==i else View.PURPLE,11)
			g.slab(x,y,235,38,View.BLUE if choice==i else View.NAVY,11)
			g.label(x+17,y+14,"0%d"%(i+1),ink)
			g.label(x+43,y+6,["LOCAL","CREAR SALA","UNIRME POR IP"][i],ink,2)
			g.label(x+43,y+25,["PANTALLA DIVIDIDA","RED LOCAL  /  ANFITRIÓN","RED LOCAL  /  INVITADO"][i],ink)
		g.label(461,249,"ARRIBA / ABAJO    ENTER / A   ELEGIR",View.YELLOW,1,2)
	elif phase in [Phase.ADDRESS,Phase.CONNECT]:
		g.panel(60,139)
		g.title(240,83,"IP DEL ANFITRIÓN" if phase==Phase.ADDRESS else "CONECTANDO",View.BLUE)
		g.slab(117,111,246,33,View.NAVY)
		g.label(240,120,address+("_" if int(g.clock*2)%2==0 else ""),View.YELLOW,2,1)
		g.label(240,162,"MISMA RED    /    UDP 28761",View.WHITE,1,1,1)
		if phase==Phase.ADDRESS: g.label(461,249,"ENTER   CONECTAR",View.YELLOW,1,2)
	else: draw_roster()
	if note: g.label(240,215,note,View.YELLOW,1,1)

func draw_roster():
	var results := phase==Phase.BOARD
	var title := "CLASIFICACIÓN" if results else ("SALA LAN" if net else "LOCAL")
	g.label(22,52,title,View.BLUE,1,0,1)
	if net and not results:
		g.label(120,52,"IP "+(local_ip if host else address),View.YELLOW)
	var stage: String = Course.TITLES[g.course.stage]
	if not results and (host or not net): stage = "<  "+stage+"  >"
	g.label(457,49,stage,View.WHITE,2,2)
	for i in (pilots.size() if results else LIMIT):
		var y := 70+i*21
		var empty := i>=pilots.size()
		g.slab(18,y,444,19,View.NAVY if not empty else View.INK)
		if empty:
			g.label(45,y+6,"+    "+("ESPERANDO PILOTO" if net else "PULSA ESPACIO, W O A EN UN MANDO"),View.DIM)
			continue
		var p := order[i] if results else pilots[i]
		var j := pilots.find(p)
		var tint: Color = View.PAINT[p.paint]
		g.slab(18,y,47,19,tint)
		g.label(41,y+3,"%02d"%(i+1) if results else "J%d"%(j+1),View.INK,2,1)
		if results: g.label(77,y+6,"J%d"%(j+1),tint)
		g.label(110,y+6,View.TEAMS[p.team],View.WHITE)
		g.label(185,y+6,View.FLAVOURS[p.paint],tint)
		if results:
			g.label(335,y+6,"%d PTS"%p.r.points,View.DIM,1,2)
			g.label(444,y+6,g.time_text(p.r.finish) if p.r.finish>=0 else ("RETIRO" if p.out else "SIN META"),View.YELLOW,1,2)
		else:
			var src := "MANDO %d"%(p.device+1) if p.device>=0 else ("FLECHAS" if p.device==-1 else "WASD")
			if net and j!=me: src = "ANFITRIÓN" if j==0 else "EN RED"
			g.label(270,y+6,src,View.WHITE)
			if not net or j==me:
				g.label(443,y+6,"Y / X" if p.device>=0 else ("TAB / B" if p.device==-1 else "I / L"),tint,1,2)
				if net: g.label(74,y+6,"TÚ",View.YELLOW)
	if results:
		g.label(240,211,"GANÓ J%d   /   "%(pilots.find(order[0])+1)+View.TEAMS[order[0].team],View.YELLOW,2,1)
	else:
		g.label(240,202,"< >  CIRCUITO     COLOR / BANDO A LA DERECHA" if not net or host else "TÚ   /   ESPACIO O A PARA ELEGIR CONTROL",View.YELLOW,1,1)
		g.label(240,219,("COMPARTE TU IP EN LA MISMA RED" if host else "EL ANFITRIÓN ELIGE EL CIRCUITO") if net else "RETROCESO  QUITAR ÚLTIMO     /     MÁXIMO 6",View.DIM,1,1)
	var next := "REVANCHA" if results else "CORRER"
	g.label(462,249,"ESPERA AL ANFITRIÓN" if net and not host else "ENTER / START   "+next,View.YELLOW,1,2)

func draw_race():
	var n := screens.size()
	var cols := 1 if n==1 else (2 if n<=4 else 3)
	var width := 480./cols
	var height := width*9./16.
	var margin := (270.-height*ceilf(float(n)/cols))*.5
	if margin>0:
		g.stars(elapsed*35)
		g.slab(-8,8,198,28,View.YELLOW)
		g.label(12,15,Course.TITLES[g.course.stage],View.INK,2)
		g.label(242,19,"EN PISTA  /  %d"%n,View.DIM,1,1)
		g.label(462,15,g.time_text(maxf(.01,elapsed)),View.WHITE,2,2)
		for i in n:
			var p := order[i]
			var x := i*width*.5 if n>2 else i*width
			var y := 234 if n>2 else 215
			g.slab(x+4,y,72 if n>2 else 232,26,View.PAINT[p.paint])
			g.label(x+13,y+10,"%d."%(i+1),View.INK)
			g.label(x+35,y+6,"J%d"%(pilots.find(p)+1),View.INK,2)
			if n==2: g.label(x+218,y+9,"%s   %06d PTS"%[View.TEAMS[p.team],p.r.points],View.INK,1,2)
	for i in (n+1 if n in [3,5] else n):
		var x := (i%cols)*width
		var y := floorf(float(i)/cols)*height+margin
		if i==n:
			g.label(x+width/2,y+11,"POSICIONES",View.YELLOW,1,1,2)
			for j in n:
				var p := order[j]
				g.label(x+width/2,y+26+11*j,"%d   J%d   %06d PTS"%[j+1,pilots.find(p)+1,p.r.points],View.PAINT[p.paint],1,1)
			continue
		g.draw_texture_rect(screens[i].get_parent().get_texture(),Rect2(x,y,width,height),false)
		if n>1:
			g.rect(x,y,1,height,View.INK)
			g.rect(x,y,width,1,View.PAINT[pilots[i].paint])
	if paused:
		g.panel(79,106)
		g.title(240,96,"LA CARRERA SIGUE" if net else "PAUSA",View.YELLOW)
		g.label(240,129,"ESC / START    CONTINUAR",View.WHITE,1,1)
		g.label(240,155,"Q / X    "+("CERRAR SALA" if host else "SALIR"),View.RED,1,1)
