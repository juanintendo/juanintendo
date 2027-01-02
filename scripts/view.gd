extends Node2D

const Racer = preload("res://scripts/racer.gd")
const Course = preload("res://scripts/course.gd")
const Sound = preload("res://scripts/sound.gd")
const FONT = preload("res://art/type.png")
const LOGO = preload("res://art/logo.png")
const INK := Color("0b061e")
const NAVY := Color("21163b")
const PURPLE := Color("534570")
const WHITE := Color("fffae8")
const YELLOW := Color("e4ff10")
const RED := Color("ff176a")
const BLUE := Color("00f4ff")
const DIM := Color("bfb4d9")
const PAINT := [Color("fff5d8"),Color("34ebe4"),Color("ff5499"),Color("ffb127"),Color("a278ff"),Color("ccfc0c")]
enum Mode { DUEL, TRIAL, SHOW }
const MODES := ["DUELO CPU", "CRONO", "EXHIBICIÓN"]
enum State { MENU, HELP, COUNT, RACE, COAST, PAUSE, RESULTS }

var state := State.MENU
var course := Course.new(0)
var player := Racer.new()
var cpu := Racer.new()
var sound: Sound
var mode := Mode.DUEL
var paint := 0
var track_time := 0.0
var clock := 0.0
var countdown := 0.0
var cam := Vector2.ZERO
var record := 0.0
var is_record := false
var images := {}
var particles: Array[Dictionary] = []
var trail: Array[Vector2] = []
var pad := false
var touch := false
var ghost_actor := Racer.new()
var ghost_pos := Vector2.ZERO
var ghost_active := false
var ghost_upper := false
var camera_floor := 0.0
var shake := 0.0
var camera_offset := Vector2(150,151)
var party
var field: Array = []
var focus := -1
var compact := false
var limit_time := -1.
var slipstream := 0.
var top_speed := false

func fx(id: String):
	sound.play(id)
	if id=="crash": shake = .17
	if id=="return": trail.clear()
	if id not in ["spring","boost","crash","land","jump","fruit","return","jet","slow"]:
		return
	var tint := RED if id=="crash" else (BLUE if id=="fruit" else YELLOW)
	for i in (17 if id in ["crash","boost"] else 5):
		particles.append({
			"pos":cart_at(player.x,player.y,player.grounded,player.upper,player.magnetic_air),
			"vel":Vector2(randf_range(-139,92),randf_range(-129,-23)),
			"color":tint if i%2 else WHITE,"life":randf_range(.13,.35)
		})

func update_fx(dt: float):
	var base := course
	course = base.line(player.upper)
	follow(dt)
	course = base

func follow(dt: float):
	var speed := player.vx/Racer.BLAST if player.finish<0 else 0.
	slipstream = lerpf(slipstream,smoothstep(.55,1.,speed),1.-exp(-dt*13.))
	top_speed = speed>=.999
	for i in range(particles.size()-1,-1,-1):
		var p := particles[i]
		p.life -= dt
		p.pos += p.vel*dt
		p.vel.y += 330*dt
		if p.life <= 0:
			particles.remove_at(i)
	trail.append(cart_at(player.x,player.y,player.grounded,false,player.magnetic_air))
	if trail.size()>(34 if player.ink>0 else 26):
		trail.pop_front()
	if player.ink<=0 and trail.size()>26: trail.pop_front()
	# Follow arc distance, anticipating the tangent without rotating the horizon.
	var foot := course.point(player.x)
	var ahead := course.point(player.x+(-104 if player.vx<0 else 104))-foot
	var airborne := clampf(foot.y-player.y-70,0,240)
	var offset := Vector2(92-.87*ahead.x,clampf(-ahead.y*.38,-42,33)+airborne)
	if not player.grounded: offset.y = maxf(airborne,offset.y)
	if course.ceiling(player.x):
		offset.y = -31-airborne-clampf(ahead.y*.35,-28,28)
	for marker in course.portals:
		var frame := 1.0-smoothstep(220,710,absf(marker-player.x))
		offset.y += frame*(44 if course.stage in [0,3] else 21)
	var target := Vector2(150,151)+offset
	for span in course.forks:
		if span.z==2. and player.x>=span.x and player.x<=span.y:
			# Keep both wheels visible as the second rider climbs behind.
			var wall := smoothstep(.65,.97,-sin(course.angle_at(player.x)))
			target.y = lerpf(target.y,139.,wall)
			break
	if course.secret.x>0:
		# Reveal the landing platform just before the jump window.
		var ahead_lip := course.secret.x-player.x
		target.x -= 99.*smoothstep(-230,45,ahead_lip)*(1.-smoothstep(230,600,ahead_lip))
	camera_offset = camera_offset.lerp(target,1-exp(-dt*12))
	if course.ceiling(player.x):
		camera_offset.y = minf(camera_offset.y,207-(foot.y-player.y))
	else:
		# Leave headroom for the detached cooler through the entire launch.
		var top := 111. if player.big_air or player.cabin>0 else 62.
		camera_offset.y = maxf(camera_offset.y,foot.y-player.y+top)
	camera_floor = clampf((foot.y-camera_offset.y+151)*.26,-90,90)
	cam = foot-camera_offset
	if course.in_flight(player.x) or (course.final_air(player.x) and not player.grounded):
		cam.y = player.y-151.
		camera_offset.y = foot.y-cam.y
	var pair := course.pair_at(player.x)
	if pair.y>0.:
		cam.y = lerpf(cam.y,course.point(pair.x).y-128.,course.pair_mix(player.x))
	if course.stage==4 and course.helix.y>0:
		# Both routes share the same centre during the double screw. Do not
		# whip the camera sideways as the riders exchange sides.
		var u := smoothstep(course.helix.x-180.,course.helix.x,player.x)*(1.-smoothstep(course.helix.y,course.helix.y+120.,player.x))
		if u>0.:
			var centre := 137.
			if focus<0 and mode!=Mode.TRIAL:
				var lead := player.x-cpu.x
				centre -= clampf(lead*.4,-32.,32.)*(1.-smoothstep(100.,180.,absf(lead)))
			cam = cam.lerp(Vector2(course.point(course.helix.x).x-240.,foot.y-centre),u)
	if player.dropping:
		cam.y = player.y-144
	elif player.magnetic_air and pair.y==0.:
		var rider_pos := trail[-1] as Vector2
		cam.x = clampf(cam.x,rider_pos.x-398,rider_pos.x-82)
		cam.y = clampf(cam.y,rider_pos.y-183,rider_pos.y-88)
	if shake>0:
		shake -= dt
		cam += Vector2(randf_range(-2,2),randf_range(-2,2))
	cam = cam.round()



func rect(x: float, y: float, w: float, h: float, color: Color):
	if w > 0 and h > 0:
		draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),color)

func quad(points: Array, color: Color):
	draw_colored_polygon(PackedVector2Array(points),color)

func slab(x: float,y: float,w: float,h: float, tint: Color, lean: float=6):
	quad([Vector2(x+lean,y),Vector2(x+w,y),Vector2(x+w-lean,y+h),Vector2(x,y+h)],tint)

func label(x: float,y: float,s: String,color:=WHITE,size:=1,align:=0,spacing:=0):
	var stride := size*6+spacing
	x = roundf(x - align*(stride*s.length()-spacing-size)*.5)
	for ch in s:
		var v := ch.unicode_at(0)
		if ch=="¡": v=134
		if v > 127 and v!=134:
			v = 128+"ÁÉÍÓÚÑ".find(ch)
		if v != 32:
			draw_texture_rect_region(FONT,Rect2(x,y-2*size,6*size,10*size),
				Rect2(v%16*6,floori(v/16.0)*10,6,10),color)
		x += stride

func title(x: float,y: float,s: String,col:=WHITE,sz:=2):
	label(x,y+2,s,INK,sz,1)
	label(x,y,s,col,sz,1)

func time_text(t: float) -> String:
	if t<=0:
		return "--:--.--"
	var cs := floori(t*100)
	return "%02d:%02d.%02d" % [floori(cs/6000.0), floori(cs/100.0)%60, cs%100]

var team := 0
var carts: Array[Sprite2D] = []
var coolers: Array[Sprite2D] = []
var sky := ColorRect.new()
var diente: Sprite2D
const Concert = preload("res://scripts/concert.gd")
var concert := Concert.new()
var original_sky: ShaderMaterial
var projections: Array[Sprite2D] = []
var lane_mesh := ArrayMesh.new()
var eclipse := 0.0
const TEAMS := ["EFE","TÍO RICO"]
const FLAVOURS := ["ORIGINAL","MENTA","FRESA","MANGO","UVA","LIMA"]

func load_art():
	for name in ["hero0","hero1","cart0","cart1","seat0","seat1","bear","pin","fruit","lane0","lane1","city0","city1","gate","saucer","counter0","counter1","cabin0","cabin1"]:
		images[name] = load("res://art/%s.png" % name)
	sky.size = Vector2(480,270)
	sky.show_behind_parent = true
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	original_sky = ShaderMaterial.new()
	sky.material = original_sky
	sky.material.shader = preload("res://scripts/prism.gdshader")
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sky)
	if focus<0:
		diente = Sprite2D.new()
		diente.texture = LOGO
		diente.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		diente.material = ShaderMaterial.new()
		diente.material.shader = preload("res://scripts/diente.gdshader")
		diente.position = Vector2(118,87)
		diente.scale = Vector2.ONE*166./LOGO.get_width()
		diente.hide()
		add_child(diente)
	for i in 2:
		var art := Sprite2D.new()
		art.show_behind_parent = true
		art.material = ShaderMaterial.new()
		art.material.shader = preload("res://scripts/print.gdshader")
		art.material.set_shader_parameter("glyphs",FONT)
		add_child(art)
		projections.append(art)
	for i in maxi(2,field.size()):
		var s := Sprite2D.new()
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.material = ShaderMaterial.new()
		s.material.shader = preload("res://scripts/gel.gdshader")
		add_child(s)
		carts.append(s)
		var cooler := Sprite2D.new()
		cooler.use_parent_material = true
		cooler.hframes = 16
		cooler.vframes = 21
		s.add_child(cooler)
		coolers.append(cooler)

func show_cart(slot: int, pos: Vector2, width: float, angle: float, frame: int, opacity:=1.0):
	var s := carts[slot]
	coolers[slot].hide()
	s.z_index = 1 if slot==focus else 0
	var side := team if slot==1 else 1-team
	var big := frame<0
	var tint := paint if slot==1 else 0
	if focus>=0:
		tint = field[slot].paint
		side = field[slot].team
	s.visible = state in [State.MENU,State.COUNT,State.RACE,State.COAST]
	var counter := frame>=104
	var sheet := "hero" if big else ("counter" if counter else ("seat" if frame>=80 else "cart"))
	var grid: Vector2i = {"hero":Vector2i.ONE, "counter":Vector2i(16,32),
		"seat":Vector2i(6,4), "cart":Vector2i(10,8)}[sheet]
	s.texture = images[sheet+str(side)]
	s.hframes = grid.x
	s.vframes = grid.y
	s.frame = frame-104 if counter else (frame-80 if frame>=80 else maxi(0,frame))
	s.position = pos
	s.rotation = angle
	s.flip_h = false
	s.material.set_shader_parameter("tire",0.)
	s.scale = Vector2.ONE*width*grid.x/s.texture.get_width()
	var mat: ShaderMaterial = s.material
	var cast := BLUE.lerp(RED,.5+.5*sin(clock*1.8+slot))
	if not big: cast = cast.lerp(PAINT[tint] if tint else (RED if side==0 else BLUE),.40)
	mat.set_shader_parameter("flavour",PAINT[tint])
	mat.set_shader_parameter("paint_mix",0.0 if tint==0 else .96)
	mat.set_shader_parameter("eclipse",0.0 if big else eclipse)
	mat.set_shader_parameter("neon",cast)
	mat.set_shader_parameter("grid",Vector2(s.hframes,s.vframes))
	mat.set_shader_parameter("silhouette",0.0 if big else sunset)
	mat.set_shader_parameter("width_px",8.0 if big else (1.45 if counter else 2.4))
	mat.set_shader_parameter("ghost",opacity)
	mat.set_shader_parameter("back",false)
	mat.set_shader_parameter("racing",not big)
	mat.set_shader_parameter("print_ink",0.)

func picture(id: String,pos: Vector2,w: float,rot:=0.0,tint:=Color.WHITE):
	draw_set_transform_matrix(Transform2D(rot,pos))
	draw_texture_rect(images[id],Rect2(-w*.5,-w*.5,w,w),false,tint)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func glint(p: Vector2,r: float,c: Color):
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(p + Vector2.from_angle(PI*.25*i)*r*(.253 if i%2 else 1.0))
	draw_colored_polygon(pts,c)

func stars(advance: float):
	for i in 42:
		var u := fposmod(593.0*i-advance*.23,492)-6
		var v := fposmod(i*113.0,243)
		var pulse := .72+.27*sin(i+clock*2)
		if i%4==0:
			glint(Vector2(u,v),pulse*(3+i%8),WHITE)
		else: draw_circle(Vector2(u,v),pulse*1.3,Color(1,1,1,.75))

var mixer := false
var fader := 0

func audio_hint() -> String:
	return ("" if touch else ("RB " if pad else "F2 "))+("SILENCIO" if sound.muted else "AUDIO")

func mix_panel():
	for cart in carts: cart.hide()
	for art in projections: art.hide()
	panel(28,212)
	title(240,45,"MEZCLA",YELLOW,3)
	for i in 3:
		var y := 96+i*34
		var col: Color = [BLUE,RED,YELLOW][i]
		slab(88,y-12,304,24,NAVY if i!=fader else PURPLE,5)
		label(100,y-3,["MÚSICA","AMBIENTE","EFECTOS"][i],WHITE)
		for j in 20:
			rect(181+j*8,y-5,6,11,col if j*5<sound.mix[i] else INK)
		label(381,y-3,str(sound.mix[i])+"%",col,1,2)
		if i==fader: label(78,y-3,">",YELLOW)
	label(240,180,"EL AMBIENTE SIGUE A LA MÚSICA",DIM,1,1)
	label(142,202,("" if touch else ("X " if pad else "M "))+("ACTIVAR" if sound.muted else "SILENCIO"),RED,1,1)
	label(240,202,("" if touch else ("Y " if pad else "R "))+"INICIAL",BLUE,1,1)
	label(336,202,("" if touch else ("B " if pad else "ESC "))+"VOLVER",YELLOW,1,1)
	label(240,222,"TOCA LAS BARRAS" if touch else "< > VOLUMEN     ARRIBA / ABAJO   CANAL",WHITE,1,1)

const SELECTOR_X := 239

func menu():
	stars(clock*8)
	# Die-cut sticker on a two-ink, halftone racing panel.
	slab(-72,0,338,193,RED,43)
	slab(-75,0,336,193,INK,43)
	slab(-78,0,332,193,Color("d4fa19"),43)
	for j in 22:
		for i in 28:
			var at := Vector2(4+9*i+(j%2)*4,4+j*9)
			if at.x+at.y*.224>249: continue
			var radius := smoothstep(56.,142.,at.distance_to(Vector2(116,91)))*3.
			if radius>.6: draw_circle(at,radius,Color("afdf12"))
	for j in 24:
		for i in 2:
			if (i+j)%2==0: slab(240+i*7-j*1.79,j*8,9,8,INK,2)
	if state==State.MENU and not mixer:
		diente.show()
		diente.material.set_shader_parameter("time",clock)
	slab(27,172,174,16,INK,4)
	label(114,177,"DIENTE  /  EL CAFETAL",WHITE,1,1,1)
	var bob := sin(floorf(clock*12)*.27)
	show_cart(1,Vector2(350,78+1.5*bob),106,-.08+.02*bob,-1)
	glint(Vector2(412,43),8,WHITE)
	glint(Vector2(284,55),6,BLUE)
	if course.score:
		for i in 4:
			slab(429+i*9,108,11,8,(Concert.RED if course.stage==5 else Concert.PLATES)[i])
	else:
		picture(["gate","pin","fruit","saucer"][course.stage],Vector2(448,88+bob*2),53,.34)
	picture("fruit",Vector2(270,106-bob*2),28,-.31)
	slab(263,8,113,18,INK,4)
	label(319,14,"JODAGRÁFICA",WHITE,1,1,2)
	slab(379,8,98,24,RED,6)
	slab(377,6,98,23,BLUE,6)
	label(426,14,"MULTI  2-6" if touch else ("VIEW  MULTI" if pad else "N   MULTI 2-6"),INK,1,1)
	draw_set_transform(Vector2(SELECTOR_X,0),0)
	# Two independent selectors. The swatches and both team buttons are clickable.
	slab(14,129,211,27,INK)
	label(26,139,"BANDO",BLUE)
	for i in 2:
		var x := 68+i*61
		var w := 58 if i==0 else 86
		slab(x,132,w,21,YELLOW if team==i else NAVY,5)
		label(x+w/2.0,139,TEAMS[i],INK if team==i else WHITE,1,1,1)
	slab(10,159,211,26,INK)
	for i in PAINT.size():
		var p := Vector2(29+i*18,172)
		if i==paint: draw_circle(p,8.5,WHITE)
		draw_circle(p,7.3,INK)
		draw_circle(p,6,PAINT[i])
		draw_circle(p-Vector2(2,2),1.6,Color(1,1,1,.69))
	label(166,169,FLAVOURS[paint],PAINT[paint],1,1,1)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	rect(0,192,480,78,INK)
	for i in 24:
		rect(i*20,192,20,3,[RED,YELLOW,BLUE,WHITE][i%4])
	label(15,204,"CIRCUITO 0%d / 06" % (course.stage+1),BLUE)
	label(192,204,"%.1f KM" % (course.length/10000.0),DIM,1,2)
	label(15,220,course.title,WHITE,2)
	label(177,220,"< >",YELLOW,2,1)
	rect(209,203,1,32,PURPLE)
	label(224,204,"MODO",BLUE)
	label(224,223,MODES[mode],WHITE,1,0,1)
	label(305,223,"^ _",YELLOW)
	slab(336,207,133,33,RED,10)
	slab(336,203,133,33,YELLOW,10)
	label(355,213,"VER" if mode==Mode.SHOW else "JUGAR",INK,2)
	for j in 2:
		var x := 429+10*j+roundi(sin(clock*6)*2)
		draw_polyline(PackedVector2Array([Vector2(x,213),Vector2(x+6,220),Vector2(x,227)]),INK,3)
	rect(0,246,480,24,NAVY)
	label(13,254,"BANDO" if touch else ("B BANDO" if pad else "B BANDO"),WHITE)
	label(92,254,"COLOR" if touch else ("Y COLOR" if pad else "TAB COLOR"),WHITE)
	label(171,254,"AYUDA" if touch else ("X AYUDA" if pad else "H AYUDA"),WHITE)
	label(249,254,audio_hint(),BLUE)
	label(462,254,("" if touch else ("A " if pad else "ENTER "))+("VER" if mode==Mode.SHOW else "JUGAR"),YELLOW,1,2)
	if sound.notice_time>0:
		rect(0,246,480,24,INK)
		label(240,254,sound.notice,BLUE,1,1)

func panel(y: int,h: int):
	rect(0,0,480,270,Color("08041ab0"))
	slab(65,y+4,350,h,RED,14)
	slab(65,y,350,h,INK,14)
	slab(76,y,336,3,YELLOW,1)

func controls():
	panel(21,224)
	title(240,35,"CONTROLES",YELLOW)
	var rows := [
		["ACELERAR","<  O  >","CRUCETA"],
		["SALTAR / GRIND","ESPACIO / C","A / B"],
		["FRONT / BACK","Z / X","RB / LB"],
		["POP SHOVE-IT","H","X"],
		["CABINA FLIP","V","Y"],
		["REVERSE","ABAJO + H","ABAJO + X"],
		["IMPOSSIBLE","ABAJO + V","ABAJO + Y"],
		["CONTRA / TIRABUZÓN","C + H / V","B + X / Y"],
		["EJE EN AIRE","Z Y LUEGO X","RB LUEGO LB"],
		["GRIND / TORNADO","C + X + Z","B + LB + RB"],
		["SHAKE","MANTÉN SALTO","ABAJO ARRIBA"],
		["PAUSA / REINTENTAR","ESC / R","START / SELECT"]
	]
	for i in rows.size():
		var y := 52+i*10
		label(95,y,rows[i][0])
		label(227,y,rows[i][1],YELLOW)
		label(320,y,rows[i][2],BLUE)
	rect(93,173,289,1,PURPLE)
	label(237,179,"360 FLIP / REPITE PARA 720   "+("X + Y" if pad else "H + V"),WHITE,1,1)
	label(237,191,"NITRO   UNA VEZ POR CARRERA",YELLOW,1,1)
	var buttons := "X O Y" if pad else "H O V"
	label(237,203,"+32%   ABAJO, DIAGONAL, LADO + "+buttons,BLUE,1,1)
	label(237,215,"+22%   SHAKE + "+buttons,WHITE,1,1)
	label(237,231,"A  VOLVER" if pad else "ENTER  VOLVER",YELLOW,1,1,1)

func checkers(x: int,y: int,n: int):
	for i in n:
		for j in 3:
			rect(x+i*4,y+j*4,4,4,WHITE if (i+j)%2==0 else INK)

# Every landmark has one position. The horizon, projections and rail travel at
# different rates so the racing line remains legible during the colour changes.
var sunset := 0.0
const COAL := Color("180b17")
const AMBER := Color("ffcd69")

func seascape():
	var horizon := 164.0-camera_floor*.14
	# A migrating flock in three depth planes.
	for i in 12:
		var x := fposmod(126.0+i*26-player.x*.046-clock*8,772)-32
		var y := 62+absf(i-6)*4+6*sin(1.7*i+clock*.45)
		var dy := -3+3*sin(clock*3+i*1.83)
		draw_polyline(PackedVector2Array([Vector2(x-6,y+dy),Vector2(x-2,y-2),Vector2(x,y),Vector2(x+2,y-2),Vector2(x+6,y+dy)]),COAL,1.35)
	for i in 4:
		var px := fposmod(i*719+365-player.x*.097,2876)-40
		var py := horizon+4+sin(i+clock*1.5)
		if px< -40 or px>535: continue
		draw_set_transform(Vector2(px,py),.035*sin(clock*2),Vector2.ONE*(.45+.12*i))
		quad([Vector2(-19,-4),Vector2(18,-4),Vector2(12,1),Vector2(-12,1)],COAL)
		quad([Vector2(-16,-6),Vector2(-1,-33),Vector2(-1,-6)],COAL)
		quad([Vector2(1,-29),Vector2(13,-6),Vector2(1,-6)],COAL)
		for j in 3: rect(-9+j,4+j*3,15-j*3,1,Color(COAL,.56))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	# A lighthouse on a moving headland, with an oscillating beam.
	var point := 462-player.x*.168
	if point> -129 and point<638:
		draw_set_transform(Vector2(point,horizon+6))
		quad([Vector2(-95,8),Vector2(-48,-14),Vector2(-12,-19),Vector2(26,-15),Vector2(91,9)],COAL)
		quad([Vector2(-13,-12),Vector2(-6,-76),Vector2(6,-76),Vector2(13,-12)],COAL)
		rect(-10,-78,20,4,COAL)
		rect(-6,-87,12,10,COAL)
		rect(-4,-86,8,7,AMBER)
		quad([Vector2(-11,-87),Vector2(0,-95),Vector2(11,-87)],COAL)
		var reach := 218*sin(clock*1.24)
		if absf(reach)>1:
			quad([Vector2(0,-82),Vector2(reach,-104),Vector2(reach,-58)],Color(AMBER,.21))
		for j in 3: rect(-2,-64+j*12,3,6,AMBER)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	# Near cliffs frame the water without occluding the track.
	for i in 3:
		var x := fposmod(i*336.0-player.x*.53,1008)-156
		var y := 221+sin(i*18)*15
		quad([Vector2(x-30,270),Vector2(x+32,y+4),Vector2(x+73,y),Vector2(x+104,y+12),Vector2(x+137,y+14),Vector2(x+257,270)],COAL)
		for k in 6:
			var root_pos := Vector2(x+57+4*k,y+6)
			var tip := root_pos+Vector2(k*3-7,-11-10*absf(sin(k*17.)))
			quad([root_pos,root_pos+Vector2(4,0),tip],COAL)

func passage(id: int):
	var marker := course.portals[id]
	var distance := player.x-marker
	if absf(distance)>655: return
	var centre := course.point(marker)-cam
	# Shallow parallax for the arch, with exact alignment at contact.
	centre.x += distance*.29
	var pop := sin(PI*clampf(distance/265.,0.,1.))
	if player.last_gate!=id: pop = 0.
	draw_set_transform(centre,0,Vector2.ONE*(.82 if course.stage==0 else .92))
	match course.stage:
		0:
			# The top of the rail cuts between the bear's feet.
			for i in 3: draw_arc(Vector2(0,-12),116+i*8+pop*10,PI,TAU,64,Color(RED,.5-i*.1),3)
			draw_texture_rect(images["gate"],Rect2(-144,-194-pop*12,288,288+pop*12),false)
			for side in [-1,1]:
				glint(Vector2(35*side,-125-pop*9),2.6+pop*6,WHITE)
				for k in 4:
					glint(Vector2(side*(119+k*8),-76+29*sin(k*2.+clock)),3+pop*6,YELLOW)
		1:
			# Twin speakers around a rotating reel.
			for side in [-1,1]:
				var c := Vector2(93*side,-30)
				draw_circle(c,68,INK)
				for i in 6:
					draw_arc(c,26+i*7,0,TAU,64,BLUE if i%2 else PURPLE,2)
				for k in 5:
					var v := c+Vector2.from_angle(k*TAU/5+clock*side*2)*38
					draw_circle(v,17,INK)
					draw_arc(v,16,0,TAU,24,WHITE,1)
				draw_circle(c,18+pop*6,RED)
				draw_circle(c,6,INK)
			for j in 21:
				var h := 8+absf(sin(j*.73+clock*4))*(20+pop*12)
				rect(-81+j*8,-106-h,6,h,BLUE if j%3 else RED)
		2:
			# An arch of fossil ribs rises from the salt flat.
			for j in 6:
				var radius := 112.-j*10
				var offset := Vector2((j-2.5)*39,18)
				draw_arc(offset,radius,PI*.93,TAU+.22,38,COAL,8-j*.7,true)
				draw_arc(offset,radius+4,PI*1.04,PI*1.7,30,AMBER,1)
				draw_circle(offset+Vector2(0,-radius),7,COAL)
			draw_polyline(PackedVector2Array([Vector2(-144,-102),Vector2(-110,-95),Vector2(113,-40),Vector2(179,-49)]),COAL,8,true)
		3:
			if id==0:
				var h := -96+5*sin(clock*3)-pop*9
				quad([Vector2(-32,h+16),Vector2(32,h+16),Vector2(104,14),Vector2(-104,14)],Color(BLUE,.26))
				for j in 6:
					var t := fposmod(clock*1.7+j/6.,1.)
					rect(-30-55*t,h*(1.-t)+16,60+110*t,2,Color(BLUE,.65-t*.5))
				draw_texture_rect(images["saucer"],Rect2(-103,h-103,206,206),false)
			else:
				for side in [-1,1]:
					var pin := Vector2(side*124,-33)
					var tip := pin+Vector2(-side*88,-31-pop*55)
					draw_line(pin,tip,INK,30,true)
					draw_line(pin,tip,RED,22,true)
					draw_line(pin,tip,YELLOW,5,true)
					draw_circle(pin,26,INK)
					draw_circle(pin,21,WHITE)
					draw_circle(pin,16,RED)
					glint(pin,12,YELLOW)
					draw_arc(pin,39+pop*14,0,TAU,54,BLUE,2)
				title(0,-114,"JACKPOT",YELLOW,2)
	if pop>0:
		for i in 14:
			var q := Vector2.from_angle(PI*(1.0+i/13.))*(54+pop*83)
			glint(q,2+pop*3,AMBER if course.stage==2 else YELLOW)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func bumpers():
	for i in course.springs.size():
		var marker: float = course.springs[i]
		if absf(marker-player.x)>588: continue
		var position_on_rail := course.point(marker)-cam
		var hit := player.impact+maxf(0,1-absf(marker-player.x)/94)
		var c := position_on_rail+Vector2(0,44)
		draw_circle(c,45,INK)
		for j in 3:
			draw_arc(c,32+6*j+hit*6,0,TAU,64,BLUE if j%2 else RED,3)
		for k in 10:
			draw_circle(c+Vector2.from_angle(k*PI*.2+clock*2)*28,2,YELLOW)
		title(c.x,c.y-8,"%02d" % (i+1),WHITE,2)

func scenery():
	var progress := player.x/course.length
	var skyline := images["city"+str(course.stage%2)] as Texture2D
	var horizon := 202-roundf(camera_floor*.16)
	var offset := roundf(fposmod(player.x*.19,960))
	var fade := (1-smoothstep(.12,.22,progress))*(1.0-eclipse)
	if fade>0 and course.stage<2:
		draw_texture_rect_region(skyline,Rect2(0,horizon-112,480,112),Rect2(offset,0,480,112),Color(1,1,1,fade))
		rect(0,horizon,480,1,Color(BLUE if course.stage else RED,fade))
	var x := player.x
	if course.stage==0:
		if absf(x-course.extended(2032))<572:
			picture("pin",course.point(course.extended(2032))-cam+Vector2(-16,77),449,1.66,Color("a379da"))
		if absf(x-course.extended(7320))<1200:
			# A single large, striped rocket pop on the way out of the vortex.
			var p := Vector2(264+(course.extended(7320)-x)*.31,136)
			draw_set_transform(p,.34)
			draw_line(Vector2(0,39),Vector2(0,106),Color("f7ac69"),13,true)
			for i in 3:
				var col: Color = [RED,WHITE,BLUE][i]
				var yy := -52+i*33
				draw_line(Vector2(0,yy),Vector2(0,yy+22),col,66,true)
			draw_line(Vector2(-17,-52),Vector2(-17,-22),Color(1,1,1,.62),6,true)
			draw_set_transform_matrix(Transform2D.IDENTITY)
	elif course.stage==1:
		var disc := Vector2(506-x*.345,104)
		if x<1800:
			draw_circle(disc,83,Color("0e0629"))
			for i in 20:
				draw_arc(disc,27+i*2.7,0,TAU,92,Color("433467"),.7,true)
			for i in 4:
				var a := clock*1.6+i*PI*.5
				for j in 17:
					draw_arc(disc,32+j*2.8,a,a+.18,7,Color(BLUE if i%2 else RED,.54),1.6,true)
			draw_circle(disc,25,Color("fa376f"))
			draw_circle(disc,8,INK)
			draw_circle(disc,3,WHITE)
		if absf(x-course.extended(6784))<1150:
			var p := Vector2(310+(course.extended(6784)-x)*.36,103)
			draw_set_transform(p,-.22)
			draw_rect(Rect2(-97,-62,194,124),INK)
			draw_rect(Rect2(-94,-59,188,118),Color("6551aa"))
			draw_rect(Rect2(-87,-50,174,86),WHITE)
			for j in 3: rect(-87,-22+j*11,174,11,[RED,YELLOW,BLUE][j])
			label(0,-42,"LADO B   /   JODA",INK,1,1,2)
			for i in [-1,1]:
				var c := Vector2(i*43,-4)
				draw_circle(c,23,INK)
				for k in 6:
					draw_circle(c+Vector2.from_angle(k*TAU/6+clock*4)*12,3,WHITE)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		# ASCII ice projection in the final act.
		if absf(x-course.extended(15850))<1020:
			var art := projections[1]
			art.visible = true
			art.texture = images["fruit"]
			art.position = Vector2(330+(course.extended(15850)-x)*.45,112)
			art.rotation = -.27
			art.scale = Vector2.ONE*.88
			art.material.set_shader_parameter("stage",1.0)
			art.material.set_shader_parameter("letters",true)
			art.material.set_shader_parameter("pulse",clock)
	elif course.stage==2: seascape()
	else: bumpers()
	for id in course.portals.size(): passage(id)
	if slipstream>.02: speed_lines()

func speed_lines():
	# Tangent-aligned streaks keep the middle of the rail clear even on a wall.
	var lane: Course = course.line(player.upper)
	var tangent := Vector2.from_angle(lane.angle_at(player.x))
	var side := tangent.orthogonal()
	var center := cart_at(player.x,player.y,player.grounded,player.upper,player.magnetic_air)-cam
	for i in 38:
		var depth := float((i*37)%43)/43.
		var ahead := fposmod(119.*i-player.x*(.7+depth),780.)-390.
		var start := center+tangent*ahead+side*(64.+depth*178.)*(1 if i%2 else -1)
		var tint: Color = [BLUE,WHITE,RED][i%3].lerp(AMBER,sunset)
		if course.score: tint = (Concert.RED if course.stage==5 else Concert.PLATES)[i%4]
		var end := start+tangent*(13.+47.*depth)*slipstream
		draw_line(start,end,Color(tint,(.25+.49*depth)*slipstream),1.+depth)
		if top_speed and i%3==0: draw_line(end,end+tangent*12.,WHITE,1.)
	if not top_speed: return
	for y in [0,267]:
		for i in 10:
			var x := fposmod(i*54.-clock*292,540.)-54.
			slab(x,y,51,3,(Concert.RED if course.stage==5 else Concert.PLATES)[i%4] if course.score else [BLUE.lerp(AMBER,sunset),YELLOW,RED][i%3],4)
const CART_SIZE := 45.0
const REST := CART_SIZE*1.55/4.42
const HALF := 6.0
func roll_pose(angle: float) -> int:
	return posmod(roundi(angle*32.0/TAU),32)

# The wheel follows the surface of a solid cylinder. Project the radius onto
# the local normal, not onto world Y. The depth coordinate selects the far side.
func cart_at(x: float,y: float,grounded:=true,upper:=false,magnetic:=false) -> Vector2:
	var lane: Course = course.line(upper)
	var p := lane.point(x)
	if not grounded and magnetic:
		var radius := HALF+REST+maxf(0.,p.y-y)
		return p+lane.normal(x)*(radius*cos(lane.roll(x))-HALF)
	if not grounded:
		if lane.ceiling(x): return Vector2(p.x,2*p.y-y+REST)
		return Vector2(p.x,y-REST)
	var theta := lane.roll(x)
	return p+lane.normal(x)*((HALF+REST)*cos(theta)-HALF)

func axis(x: float) -> Vector2:
	return course.point(x)-course.normal(x)*HALF

var lane_stage := -1
func build_lane():
	if course.score: return
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	for x in range(-512,int(course.length)+512,Course.STEP):
		if course.gap_at(x): continue
		var b := x+Course.STEP
		var top := course.point(x)
		var end := course.point(b)
		var low := top-course.normal(x)*12
		var bottom := end-course.normal(b)*12
		var t := 0.0
		var u := x/128.0
		for span: Vector4 in course.twists:
			if x<span.x: break
			if x<span.x+absf(span.y):
				t = .5
				u = (x-span.x)/128.0
				break
		var v := u+Course.STEP/128.0
		vertices.append_array([top,low,end,end,low,bottom])
		uvs.append_array([Vector2(u,t),Vector2(u,t+.5),Vector2(v,t),
			Vector2(v,t),Vector2(u,t+.5),Vector2(v,t+.5)])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = uvs
	lane_mesh.clear_surfaces()
	lane_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	lane_stage = course.stage

func place(x: float):
	draw_set_transform(course.point(x)-cam,course.angle_at(x))

func flag(x: float):
	var p := course.point(x)-cam
	if x==0: p.x -= 62
	if p.x< -80 or p.x>560: return
	var t := clock*6
	draw_set_transform(p)
	rect(-2,-95,4,95,INK)
	rect(-1,-93,2,93,DIM)
	draw_circle(Vector2(0,-94),3,YELLOW)
	for i in 27:
		var u := i*2.0
		var dy := sin(u*.136-t)*u*.081
		var off := sin((u+2)*.136-t)*(u+2)*.081
		for j in 4:
			var y := -91+j*7.0
			var col := WHITE if (floori(i/3.0)+j)%2==0 else INK
			quad([Vector2(u,y+dy),Vector2(u+2,y+off),Vector2(u+2,y+7+off),Vector2(u,y+7+dy)],col)
	slab(-4,-59,47,13,INK,2)
	label(19,-56,"SALIDA" if x==0 else "META",YELLOW,1,1)
	checkers(56 if x==0 else -6,0,3)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func road():
	if course.score:
		concert.road(self,course)
	else:
		if lane_stage!=course.stage: build_lane()
		var run := PackedVector2Array()
		for x in range(floori(player.x/8.0)*8-648,ceili(player.x)+780,8):
			var hole := course.gap_at(x)
			if hole or x>player.x+771:
				if run.size()>1:
					draw_polyline(run,Color("9f48fd52").lerp(Color("ffbe5b99"),sunset),19,true)
					draw_polyline(run,INK,15,true)
				run.clear()
			elif not hole: run.append(axis(x)-cam)
		draw_mesh(lane_mesh,images["lane"+str(course.stage%2)],Transform2D(0,-cam),Color.WHITE.lerp(Color("170d19"),sunset))
	for span: Vector4 in course.twists:
		if player.x<span.x-700 or player.x>span.x+absf(span.y)+480: continue
		if absf(span.z)==180:
			var exit := span.x+absf(span.y)
			var dir := -1 if span.y>0 else 1
			var sign_pos := course.point(exit)-cam+Vector2(34*dir,52*dir)
			slab(sign_pos.x-23,sign_pos.y-10,46,20,INK)
			for i in 3:
				var tip := sign_pos+Vector2((i-1)*11*dir,0)
				var base := tip-Vector2(5*dir,0)
				draw_polyline(PackedVector2Array([base+Vector2(0,-6),tip,base+Vector2(0,6)]),YELLOW if int(clock*8)%3==i else BLUE,3)
		for d in [0,.5,1.0]:
			var s: float = span.x+absf(span.y)*d
			place(s)
			rect(-3,-2,6,16,BLUE if d!=.5 else YELLOW)
			rect(-1,-1,2,14,WHITE)
			if d==.5:
				draw_arc(Vector2(0,6),25+sin(clock*8)*2,0,TAU,40,YELLOW,1.5,true)
				draw_arc(Vector2(0,6),30,0,TAU,48,Color(YELLOW,.34),1,true)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	for start in course.jets:
		if absf(start-player.x)>650: continue
		if course.is_lip(start+152) or (course.booster.x>0 and start==course.booster.x):
			concert.ignition(self,course,start)
			continue
		for j in 10:
			place(start+j*15)
			rect(-1,-1,16,14,(Concert.RED[j%4] if course.stage==5 else Concert.PLATES[j%4]) if course.score else Color("17fca5").lerp(AMBER,sunset))
			var k := int(clock*25)%10
			draw_polyline(PackedVector2Array([Vector2(3,0),Vector2(10,6),Vector2(3,12)]),WHITE if j==k or (course.score and j%4==3) else INK,3)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	for gx in course.springs:
		if absf(gx-player.x)>560: continue
		place(gx)
		# A visible moving coil, a bright top plate and a double up arrow.
		var h := 21.+6.*sin(clock*15)
		var coil := PackedVector2Array([Vector2(0,7)])
		for i in 7: coil.append(Vector2(15 if i%2 else -15,6-h*i/6.))
		draw_polyline(coil,INK,7)
		draw_polyline(coil,BLUE,3)
		rect(-29,-h-3,58,11,INK)
		rect(-26,-h,52,5,YELLOW)
		rect(-28,6,56,10,INK)
		for j in 6: slab(-26+j*9,8,7,6,YELLOW,2)
		for j in 2:
			var a := Vector2(0,-h-13-j*11)
			var arrow := PackedVector2Array([a+Vector2(-12,8),a,a+Vector2(12,8)])
			draw_polyline(arrow,INK,9)
			draw_polyline(arrow,YELLOW,4)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	for mark in course.traps:
		var gx := absi(mark)
		if absf(gx-player.x)>580: continue
		place(gx)
		rect(-30,-4,60,21,INK)
		for i in 6:
			var k := -24+i*8
			slab(k,6,8,9,YELLOW,4)
			if mark>0:
				draw_circle(Vector2(k+4,-5),10,INK)
				draw_circle(Vector2(k+4,-5),7+sin(clock*7+i),YELLOW)
				draw_circle(Vector2(k+4,-7),2,INK)
			else:
				var tip := -19.-2.*sin(clock*9+i)
				quad([Vector2(k-4,5),Vector2(k+4,tip-6),Vector2(k+12,5)],INK)
		if mark<0:
			for i in 6:
				var k := -24+i*8
				quad([Vector2(k,3),Vector2(k+4,-16),Vector2(k+8,3)],YELLOW)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	for hole: Vector2 in course.gaps:
		if absf(hole.x-player.x)>620: continue
		for gx in [hole.x-4,hole.x+hole.y+4]:
			place(gx)
			rect(-7,-5,14,22,INK)
			rect(-4,-3,8,18,YELLOW)
			for j in 3: rect(-3,1+4*j,6,2,INK)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		for j in (0 if course.score else 8):
			var t := j/7.0
			draw_circle(course.point(hole.x+t*hole.y)-cam-Vector2(0,13+45*sin(PI*t)),1.6,Color(YELLOW,.74))
	for i in range(player.cherry,course.fruit.size()):
		var gx: float = course.fruit[i]
		if gx>player.x+560: break
		var p := course.point(gx)+Vector2(0,67+sin(clock*5)*3)*(1 if course.ceiling(gx) else -1)-cam
		draw_circle(p,15,Color("270b39c0"))
		draw_arc(p,15,0,TAU,32,YELLOW,1,true)
		picture("fruit",p,26,sin(clock*4)*.1)
		glint(p+Vector2(-10,-10),4,WHITE)
	flag(0)
	flag(course.length)

# Columns follow the two opposed swivels. Rows follow the roll of the rail.
func counter_frame(roll: float, remaining: float) -> int:
	var u := clampf(1.-remaining/Racer.SPIN_TIME,0.,1.)
	var phase := lerpf(u,smoothstep(0,1,u),.48)
	return 104+16*roll_pose(roll)+posmod(roundi(phase*16),16)

func idle_pose(seconds: float) -> Vector3:
	# Facing, rise, squash. The wheel never leaves the simulation surface.
	if seconds<2.2: return Vector3.ZERO
	var beat := fposmod(seconds-2.2,3.8)
	var look := smoothstep(1.05,1.43,beat)-smoothstep(2.84,3.19,beat)
	var pose := Vector3(look,0,0)
	for start in [1.65,2.14]:
		var t: float = beat-start
		if t<-.13 or t>.36: continue
		var u := clampf(t/.28,0.,1.)
		pose.y = (10. if start<2 else 15.)*4.*u*(1.-u)
		pose.z = .09*sin(PI*u)-.22*(1-smoothstep(0,.1,absf(t+.037)))-.15*(1-smoothstep(0,.074,absf(t-.29)))
	return pose

func spin_trails(spot: Vector2, r: Racer, roll: float):
	var body := Transform2D(r.tilt+r.lean,spot)
	var phase := 1.-r.spin/Racer.SPIN_TIME
	if r.cork>0: phase = 1.-r.cork/Racer.CORK_TIME
	var glow := sin(phase*PI)
	for side in [-1,1]:
		var line := PackedVector2Array()
		for j in 17:
			var a : float = side*(TAU*phase*1.52-j*.114)
			var z : float = side*8.
			if r.cork>0:
				a = r.cork_dir*side*(TAU*phase*2.-j*.26)
				z *= 1.8-j*.15
			var tip := Vector2(24*cos(a),z*cos(roll)+13*sin(a)*sin(roll)+4*sin(a))
			line.append(body*tip)
		var hue := BLUE if side==1 else YELLOW
		draw_polyline(line,Color(hue,.22*glow),5,true)
		draw_polyline(line,Color(hue,glow),1.6,true)
		glint(line[0],4*glow+.2,hue)

func shake_depth(time: float) -> float:
	var u := clampf(1.-time/Racer.SHAKE_TIME,0.,1.)
	# Small lift, fast tuck, two shudders, then overshoot as the fork opens.
	var hold := smoothstep(.065,.24,u)*(1.-smoothstep(.68,.92,u))
	return hold*(.95+.05*sin(u*TAU*4.))-.13*sin(PI*minf(u/.13,1.))-.12*sin(PI*clampf((u-.9)*10.,0.,1.))

func split_pose(slot: int,r: Racer,roll: float):

	# Chassis and cooler use independent Blender poses on the same axis.
	# Follow the surface normal even when the axle is behind the tube.
	var s := carts[slot]
	var cooler := coolers[slot]
	var side: int = field[slot].team if focus>=0 else (team if slot==1 else 1-team)
	s.texture = images["cabin"+str(side)]
	s.hframes = 16
	s.vframes = 21
	s.frame = roll_pose(roll) if roll!=0 else 32+posmod(roundi(r.wheel*8./TAU),8)
	s.scale = Vector2.ONE*CART_SIZE/128.
	s.material.set_shader_parameter("grid",Vector2(16,21))
	s.material.set_shader_parameter("width_px",1.9)
	var cycle := r.cabin-Racer.CABIN_TIME if r.cabin>Racer.CABIN_TIME else r.cabin
	var u := clampf(1.-cycle/Racer.CABIN_TIME,0.,1.)
	var t := clampf((u-.11)/.73,0.,1.)
	var arc := 4.*t*(1.-t)
	var spring := sin(PI*minf(u/.13,1.))+.72*sin(PI*maxf(0.,(u-.84)/.16))
	var turn := TAU*r.cabin_dir*smoothstep(.03,.97,t)
	var height := 1.104+1.86*arc-.18*spring
	s.material.set_shader_parameter("tire",.23*spring if roll==0 else 0.)
	cooler.texture = s.texture
	cooler.rotation = 0.
	var shift := 0.
	if r.cabin>0 and r.throw_kind>=Racer.Throw.AXIS:
		# Independent bank and yaw use all 16 x 16 mesh poses.
		var bank_turn := turn if r.throw_kind!=Racer.Throw.AXIS else 0.
		var yaw := turn if r.throw_kind!=Racer.Throw.BARREL else -turn
		if r.throw_kind==Racer.Throw.FUSION: yaw *= 2.
		var bank := posmod(roundi((roll+bank_turn)*16./TAU),16)
		cooler.frame = 72+bank*16+posmod(roundi(yaw*16./TAU),16)
		height += .67*arc if r.throw_kind==Racer.Throw.FUSION else -.31*arc
		shift = .50*sin(yaw)
		cooler.rotation = -.55*sin(turn) if r.throw_kind!=Racer.Throw.AXIS else 0.
	elif r.cabin>0 and r.throw_kind>=Racer.Throw.TRE360:
		var bank := posmod(roundi((roll+turn)*16./TAU),16)
		cooler.frame = 72+bank*16+posmod(roundi(turn*16./TAU),16)
		height += .67*arc
		shift = .55*sin(turn)
		cooler.rotation = -.31*sin(turn)
	elif r.fold>0 and (r.spin>0 or r.cork>0):
		var progress := 1.-(r.spin/Racer.SPIN_TIME if r.spin>0 else r.cork/Racer.CORK_TIME)
		var orbit := smoothstep(.04,.96,progress)
		var bank := posmod(roundi((roll/TAU+orbit*float(r.cork>0))*16.),16)
		cooler.frame = 72+bank*16+posmod(roundi(orbit*16.),16)
		height += 1.15*sin(PI*progress)
	elif r.cabin>0 and r.throw_kind in [Racer.Throw.POP,Racer.Throw.REVERSE]:
		var bank := posmod(roundi(roll*16./TAU),16)
		cooler.frame = 72+bank*16+posmod(roundi(turn*16./TAU),16)
		height = 1.104+1.04*arc-.18*spring
		shift = .38*sin(turn)
	elif r.cabin>0 and r.throw_kind==Racer.Throw.IMPOSSIBLE:
		# The nose wraps around the post while the axle stays on the rail.
		height += .60*arc-.32*sin(turn)
		cooler.rotation = -turn*signf(cos(roll))
		cooler.frame = 40+roll_pose(roll)
		shift = -.90*sin(turn)
	else:
		cooler.frame = 40+roll_pose(roll+turn)
	cooler.flip_h = s.flip_h
	# Shrink the chassis about its tyre contact and fold the post under
	# the lid. Counter-scale the cooler so it keeps its rigid proportions.
	var fold := shake_depth(r.shake)
	var compression := smoothstep(.04,.92,r.fold)
	var size := (1.-.57*fold)*(1.-.87*compression)
	# The final row of the split atlas has eight transparent cells.
	if r.fold>.79: s.frame = 335
	var anchor := REST if r.grounded else -3.
	if r.fold>0.:
		anchor = lerpf(anchor,20. if r.grounded else 8.,compression)
	s.position -= Vector2.UP.rotated(s.rotation)*anchor*(1.-size)*cos(roll)
	s.scale *= size
	var rebound := .16*sin(r.fold*PI*2.)*sin(r.fold*PI)
	cooler.scale = Vector2(1.-rebound,1.+rebound)/size
	height -= .29*fold
	cooler.position = Vector2(shift+.27*arc*sin(roll),-height*cos(roll))*128./(4.42*size)
	cooler.show_behind_parent = sin(roll)<0
	cooler.show()
	var pos := s.position+(cooler.position*s.scale).rotated(s.rotation)
	if arc>.06:
		for i in [-1,1]:
			var color := YELLOW if i==1 else BLUE
			var start: float = turn+roll+PI*.5*i
			glint(pos+Vector2.from_angle(start)*20.,arc*4.,color)
	elif r.cabin>0 and u>.83:
		for i in [-1,1]:
			glint(s.position+Vector2(11*i,-4*cos(roll)).rotated(s.rotation),spring*8.,YELLOW)

func shake_marks(s: Sprite2D,r: Racer):
	var u := 1.-r.shake/Racer.SHAKE_TIME
	var pulse := sin(u*PI)
	var tone := BLUE if course.stage!=5 else YELLOW
	var basis := Transform2D(r.tilt,s.position)
	for i in 3:
		var phase := fposmod(u*2.6-i*.24,1.)
		var x := -(16.+phase*31.) if i%2==0 else 15.+phase*16.
		var dx := 6. if i%2==0 else -5.
		var line := PackedVector2Array([basis*Vector2(x,-7),basis*Vector2(x+dx,0),basis*Vector2(x,7)])
		var glow := pulse*(1.-phase)
		draw_polyline(line,Color(INK,glow),5.,true)
		draw_polyline(line,Color(tone,glow),2.6,true)
	for side in [-1,1]:
		var y: float = side*(17.+sin(u*TAU*3.)*3.)
		var a := basis*Vector2(-13,y)
		var b := basis*Vector2(12,y)
		draw_line(a,b,Color(INK,pulse),3.)
		draw_line(a,b,Color(tone,pulse),1.6)

# Draw at the contact patch in rail coordinates. On a bank the hot edge
# follows the roll, and stops at the lip instead of painting over a void.
func fire_trail(r: Racer,spot: Vector2,roll: float):
	if r.vx<250 or r.fall>0 or r.stun>0: return
	var hot := r.nitro>0 or (r.grinding and r.grounded and r.vx>r.limit*.92)
	var force := 1.22 if hot else (.64 if r.grinding or r.heat>0 else .44*smoothstep(480.,620.,r.vx))
	if force<.05: return
	var palette := [RED,BLUE,AMBER,Color("9470ff"),BLUE,Color("ff201d")]
	var outer: Color = palette[course.stage]
	var inner := RED if course.stage==4 else (WHITE if course.stage==5 else YELLOW)
	if r.grinding and hot:
		outer = Color("ff5506")
		inner = Color("fff875")
	var normal := course.normal(r.x)
	var tangent := Vector2(-normal.y,normal.x)
	var origin := spot-normal*REST*cos(roll)
	if r.grounded:
		for i in (15 if hot or not r.grinding else 3):
			var d := float(i)*force*6.
			var at := maxf(0.,r.x-d)
			if course.gap_at(at): break
			var n := course.normal(at)
			var a := course.roll(at)
			var pos := axis(at)-cam+n*HALF*cos(a)
			var size := force*(1.-i/15.)*(13.+7.*sin(i*4.+clock*31.))
			if hot and r.grinding: size *= 1.48
			var tip := pos+(n*cos(a)-Vector2(-n.y,n.x)*.84)*size
			var side := Vector2(-n.y,n.x)
			if size>3. and absf(size*cos(a))>.25:
				quad([pos+side*5.,tip-side*3.,pos-side*4.],Color(INK,.78))
				quad([pos+side*4.,tip,pos-side*3.],outer)
			draw_line(pos,tip,Color(outer,.4),7.)
			draw_line(pos,tip,outer,4.)
			draw_line(pos,pos.lerp(tip,.64),inner,2.)
	if r.grinding and not r.grounded: return
	for i in (18 if r.grinding or hot else 5):
		var u := fposmod(clock*3.4+.618*i,1.)
		var p := origin-tangent*u*force*110.+normal*cos(roll)*sin(u*PI)*(4.+i*2.)
		draw_line(p,p+tangent*(3.+7.*force),WHITE if i%3==0 else (AMBER if r.grinding else inner),2.)

func rider(r: Racer, other: bool, number: int = -1):
	var main := course
	course = main.line(r.upper)
	draw_rider(r,other,number)
	course = main

func draw_rider(r: Racer, other: bool, number: int):
	var spot := cart_at(r.x,r.y,r.grounded,false,r.magnetic_air)-cam
	if spot.x< -48 or spot.x>528 or spot.y< -56 or spot.y>330: return
	var t := smoothstep(0,1,r.phase)
	var angle := r.tilt+r.lean
	var frame := posmod(roundi(r.wheel*8.0/TAU),8)
	var roll := course.roll(r.x) if r.grounded or r.magnetic_air else 0.0
	if roll!=0:
		frame = 8+roll_pose(roll)
		angle = course.angle_at(r.x)
	elif r.grounded:
		# Lean about the wheel axle, preserving its tangent contact.
		var axle := Vector2.DOWN*(CART_SIZE*.64/4.42)
		spot += axle.rotated(r.tilt)-axle.rotated(angle)
	if r.fall>0:
		var u := clampf(1.-r.fall/r.fall_duration,0.,1.)
		spot += Vector2(u*42,u*u*244)
		angle += TAU*u*1.32
	elif r.stun>0:
		angle += TAU*r.stun/Racer.CRASH_TIME
	elif r.shock>0:
		angle -= TAU*r.shock/.45
	elif r.impact>0 and roll==0:
		frame = 64+clampi(roundi(15*(1-r.impact/.22)),0,15)
	if r.rollout>0 and roll==0:
		frame = 80+posmod(roundi(24*smoothstep(0,.36,.36-r.rollout)),24)
	for channel in 2:
		var action := r.trick if channel==0 else r.extra
		if channel==1: t = smoothstep(0,1,r.extra_phase)
		match action:
			Racer.FREE:
				angle += TAU*r.phase
				frame = 40+posmod(roundi(48.*r.phase),24)
			Racer.BUNNY:
				angle += PI*(1.+smoothstep(.72,.985,r.phase))
				var hit := sin(PI*clampf(r.impact/.13,0.,1.))
				spot -= course.normal(r.x)*(2.+hit*2.)
			0: angle += TAU*t
			1: angle -= TAU*t
			2: frame = 80+posmod(roundi(t*24),24)
			3:
				frame = 40+posmod(roundi(t*24),24)
				angle += TAU*t
			4: frame = 8+posmod(roundi(t*32),32)
			7: frame = 40+posmod(roundi(t*24),24)
			5:
				angle -= PI*.48*sin(PI*t)
				frame = 8+posmod(roundi(6*sin(PI*t)),32)
	if r.spin>0:
		frame = counter_frame(roll,r.spin)
		spin_trails(spot,r,roll)
	if r.cork>0:
		var u := 1.-r.cork/Racer.CORK_TIME
		var turns := 2.*smoothstep(.055,.965,u)
		frame = 104+16*roll_pose(roll)+posmod(roundi(r.cork_dir*16*turns),16)
		var dip := (.98*sin(PI*u)-.21*sin(TAU*2.*u))*cos(roll)
		angle = r.tilt+dip
		spot += course.normal(r.x)*(3.*sin(PI*u)*cos(roll))
		spin_trails(spot,r,roll)
	var impatient := idle_pose(r.idle)
	if impatient.x>0:
		frame = 80+posmod(-roundi(6*impatient.x),24)
		spot += course.normal(r.x)*impatient.y
		angle += .14*sin(16*r.idle)*impatient.x
		if impatient.y>4.0:
			for side in [-1,1]:
				var side_tip := spot+Vector2(12*side,-16).rotated(r.tilt)
				draw_line(side_tip,side_tip+Vector2(side*4,-5).rotated(r.tilt),YELLOW,2)
	if r.idle>2.2:
		var nose := Vector2(23,-5).rotated(angle)
		var d := Vector2.from_angle(r.tilt)
		for j in 3:
			var at := spot+nose+d*(10+j*8)
			var n := d.orthogonal()*4
			draw_polyline(PackedVector2Array([at-d*4-n,at,at-d*4+n]),YELLOW if int(r.idle*7)%3==j else BLUE,2)
	if course.score and r.ink>0 and r.vx>160:
		var colors := Concert.RED if course.stage==5 else Concert.PLATES
		var points: Array[Vector2] = []
		if not other: points = trail
		if other:
			for i in 18:
				var pos := r.x-(17-i)*r.vx/120.
				points.append(cart_at(pos,course.height(pos)) if r.grounded else Vector2(course.point(pos).x,r.y-REST))
		for j in 4:
			var run := PackedVector2Array()
			for i in range(1,points.size()):
				var d: Vector2 = (points[i]-points[i-1]).normalized().orthogonal()
				var f := float(i)/points.size()
				var shift := (j-1.5)*(7.-3.*f)+sin(15.*clock+f*10.)*4.*(1.-f)
				run.append(points[i]-cam+d*shift)
			if run.size()>1: draw_polyline(run,Color(colors[j],(.64 if other else .98)*minf(1.,r.ink*3.)),5.)
	elif not other and (r.turbo>0 or r.blast>0 or roll!=0 or slipstream>.35) and trail.size()>1:
		var palette := (Concert.RED if course.stage==5 else Concert.PLATES) if course.score else [RED,YELLOW,BLUE]
		for i in range(1,trail.size()):
			var f := float(i)/trail.size()
			for j in 3:
				var normal := (trail[i]-trail[i-1]).normalized().orthogonal()
				var off := normal*(j-1)*(3*f+slipstream*6*(1.-f))
				draw_line(trail[i-1]-cam+off,trail[i]-cam+off,Color(palette[j].lerp(AMBER,sunset),(.62+.32*slipstream)*f),f*(3+1.6*slipstream)+1)
	var overlap := other and r.upper==player.upper and absf(player.x-r.x)<42 and absf(player.y-r.y)<36
	if overlap and absf(player.x-r.x)<3 and r!=ghost_actor: return
	var slot := number if number>=0 else (0 if other else 1)
	var opacity := .63 if (other and overlap) or (r.recovery>0 and int(clock*14)%2==0) else 1.0
	if r==ghost_actor:
		opacity = .49
		if r.nitro>0 or r.heat>0:
			var text := "PB NITRO" if r.nitro>0 else "PB TURBO"
			var tag_pos := spot+Vector2(0,27 if spot.y<175 else -44)
			slab(tag_pos.x-31,tag_pos.y,62,13,INK,3)
			label(tag_pos.x,tag_pos.y+3,text,BLUE,1,1)
	else: fire_trail(r,spot,roll)
	show_cart(slot,spot,CART_SIZE,angle,frame,opacity)
	var s := carts[slot]
	s.flip_h = r.vx<0
	if course.score:
		s.material.set_shader_parameter("print_ink",minf(1.,r.ink*3.)*(1 if course.stage==4 else -1))
		s.material.set_shader_parameter("cycle",clock)
	if sin(roll)<0:
		s.material.set_shader_parameter("back",true)
		s.material.set_shader_parameter("rail",Vector4(axis(r.x).x-cam.x,axis(r.x).y-cam.y,course.normal(r.x).x,course.normal(r.x).y))
	var squash := sin(PI*clampf(r.airtime/.13,0,1)) if not r.grounded else 0.0
	if r.impact>0 and roll==0: squash = -.65*sin(PI*r.impact/.22)
	if r.grounded and roll==0 and r.spring<course.springs.size():
		var until: float = course.springs[r.spring]-r.x
		if until>0 and until<84:
			squash = -.9*(1-smoothstep(23,84,until))
	# Deform around the contact patch. The rebound trails the cooler.
	var deformation := .09*squash+impatient.z
	if roll==0 and r.spin<=0 and r.cork<=0 and r.trick<0:
		var tire := -.16*squash-.57*impatient.z
		if r.impact>0:
			var u := 1.-clampf(r.impact/.22,0.,1.)
			tire = .34*sin(TAU*u)*(1.-u)
		elif r.grounded:
			tire += .033*(1.+sin(r.wheel))*minf(1.,absf(r.vx)/400.)
		s.material.set_shader_parameter("tire",clampf(tire,-.16,.27))
	s.scale *= Vector2(1-deformation,1+deformation)
	if r.grounded: s.position += course.normal(r.x)*REST*deformation
	if r.fold>0 or r.cabin>0 or (r.shake>0 and r.spin<=0 and r.cork<=0 and r.trick<2 and r.extra<2 and r.rollout<=0):
		split_pose(slot,r,roll)
	elif r.shake>0:
		# Preserve the pre-rendered two-axis spins when chained with Shake.
		var fold := shake_depth(r.shake)
		s.scale *= Vector2(1.+.11*fold,1.-.34*fold)
		if r.grounded: s.position -= course.normal(r.x)*REST*.34*fold*cos(roll)
	if r.shake>0: shake_marks(s,r)
	if (r==ghost_actor and (r.nitro>0 or r.heat>0)) or (other and overlap) or r.fall>0 or spot.y<27 or spot.y>242: return
	if roll!=0:
		# Keep the marker in a stable place while the rider circles the rail.
		if course.stage==4 and course.on_helix(r.x):
			var side := signf(spot.x-240.)
			if absf(spot.x-240.)<30.: side = -1. if r.upper else 1.
			var tip := spot+Vector2(43.*side,0.)
			var color := Concert.M if r.upper else Concert.C
			draw_line(spot+Vector2(20.*side,0.),tip,color,2)
			slab(tip.x-17,tip.y-7,34,14,INK,3)
			var tag := "CPU" if other else "TÚ"
			if number>=0: tag = "J%d"%(number+1)
			elif mode==Mode.SHOW: tag = "2" if other else "1"
			elif r==ghost_actor: tag = "PB"
			label(tip.x,tip.y-3,tag,color,1,1)
			return
		var pin := axis(r.x)-cam+Vector2(-39,-31)
		if pin.y>=33 and pin.y<=215:
			draw_circle(pin,5,INK)
			draw_circle(pin,3,BLUE if other else YELLOW)
		return
	var pos := spot.round()
	if r.cabin>0 or r.shake>0: pos += Vector2(36,26)
	elif absf(sin(r.tilt))>.68 or pos.y<66: pos += Vector2(39,29)
	var y := clampf(pos.y+25 if course.ceiling(r.x) else pos.y-33,34,214)
	if not other and absf(r.pitch)>.12 and not r.grounded:
		var sign_x := signf(r.pitch)
		var mark := pos+Vector2(-30,0)
		draw_arc(mark,10,-1.24,1.24,18,INK,4)
		draw_arc(mark,10,minf(0.,r.pitch*1.2),maxf(0.,r.pitch*1.2),18,YELLOW if sign_x>0 else BLUE,2)
		draw_circle(mark+Vector2.from_angle(r.pitch*1.2)*10,2,WHITE)
	if not other and r.trick==Racer.FREE:
		var miss := absf(fposmod(r.phase+.25,.5)-.25)
		var good := miss<=Racer.CLEAN
		slab(pos.x-39,y,78,13,INK,3)
		label(pos.x,y+3,"CAVA" if absf(r.phase-.5)<=Racer.CLEAN else ("RUEDA" if good else "EJE LIBRE"),BLUE if good else YELLOW,1,1)
		# The three cyan notches are wheel, lid, wheel. The cursor is
		# the live orientation of the axle, including release momentum.
		rect(pos.x-36,y+12,72,5,INK)
		for j in 3: rect(pos.x-33+j*29,y+13,8,2,BLUE)
		rect(pos.x-30+58.*r.phase,y+11,3,6,WHITE if good else RED)
	elif not other and r.trick!=-1:
		var caption: String = Racer.TRICKS[r.trick]
		if r.extra>=0: caption += "+"+Racer.TRICKS[r.extra]
		var w := caption.length()*6+14
		slab(pos.x-w*.5,y,w,13,INK,3)
		label(pos.x,y+3,caption,YELLOW,1,1)
	else:
		slab(pos.x-13,y,26,12,INK,3)
		var tag := "PB" if r==ghost_actor else ("CPU" if other else "TÚ")
		if mode==Mode.SHOW: tag = "2" if other else "1"
		if number>=0: tag = "J%d" % (number+1)
		label(pos.x,y+3,tag,PAINT[field[number].paint] if number>=0 else (BLUE if other else YELLOW),1,1)

func warning():
	if course.score:
		concert.cue(self,course)
		return
	var caption := ""
	var col := RED
	var nearest := 1.0e6
	for hole: Vector2 in course.gaps:
		var dx := hole.x-player.x
		if dx>=0 and dx<nearest:
			caption = "¡A VOLAR, PANA!" if hole.y>250 else "SALTA   /   VACÍO"
			nearest = dx
			if hole.y>250: col = YELLOW
	for trap in course.traps:
		var dx := absi(trap)-player.x
		if dx>=0 and dx<nearest:
			col = RED
			caption = "SALTA   /   JARABE" if trap>0 else "SALTA   /   DESCARGA"
			nearest = dx
	if nearest>maxf(219,player.vx*.84):
		caption = ""
		if player.twist_index<course.twists.size():
			var span: Vector4 = course.twists[player.twist_index]
			var t := (player.x-span.x)/absf(span.y)
			if t>.15 and t<.58 and player.pulse!=player.twist_index and mode!=Mode.SHOW:
				caption = "¡BRINCA EN EL ARO!"
				col = YELLOW if t>.413 else BLUE
	if caption and compact:
		slab(144,197,192,28,INK)
		title(240,204,"SALTA" if caption.begins_with("SALTA") else caption,col)
	elif caption:
		var y := 186 if touch else 211
		slab(160,y,160,17,INK)
		label(240,y+5,caption,col,1,1,1)

func start_signal():
	var go := state==State.RACE
	var t := track_time if go else 1.-fposmod(countdown,1.)
	var w := 182 if go else 108
	var y := 50 if go else 79
	var h := 46 if go else 63
	var accent := YELLOW if go else (Color("ff201d") if course.stage==5 else BLUE)
	slab(240-w*.5-4,y-2,w+8,h+6,WHITE,12)
	slab(240-w*.5+2,y+2,w+4,h+4,accent,12)
	slab(240-w*.5,y,w,h,INK,12)
	for i in 3:
		var lit := go or i>=ceili(countdown)-1
		rect(214+18*i,y+4,16,3,accent if lit else PURPLE)
	var size := 4 if go else (7 if t<.14 else 6)
	var text := "¡YA!" if go else str(ceili(countdown))
	var top := y+(h-size*7)*.5+3
	label(242,top+2,text,accent,size,1)
	label(240,top,text,YELLOW if go else WHITE,size,1)

func nitro_meter(x: float, y: float, w: int):
	slab(x,y,w,28,INK)
	var fuel := player.charge*.01
	var caption := "NITRO %d%%"%player.charge
	var tint := BLUE
	if player.nitro>0:
		caption = "+32%%  %.1f"%player.nitro if player.full_power else "+22%%  %.1f"%player.nitro
		fuel = player.nitro/Racer.NITRO_TIME
		tint = YELLOW
	elif player.spent:
		caption = "USADO"
		tint = DIM
	elif player.charge>=100:
		caption = "NITRO!"
		tint = YELLOW if int(clock*6)%2 else WHITE
	label(x+w*.5,y+(4 if compact or caption=="NITRO!" else 7),caption,tint,2 if compact or caption=="NITRO!" else 1,1)

	for i in 10:
		var step := (w-22.)/10.
		slab(x+10+step*i,y+19,step,5,tint if i<ceili(fuel*10.) else PURPLE,2.)

# Six-way split runs at 320 x 180 per view. Give every label a full two units.
func small_hud():
	slab(-6,4,126,27,INK)
	label(9,11,"J%d"%(focus+1),PAINT[paint],2)
	label(54,11,"%d/%d"%[field[focus].rank,field.size()],WHITE,2)
	slab(128,4,212,27,INK)
	rect(142,16,179,4,PURPLE)
	for p in field:
		if not p.out: rect(139+179*p.r.x/course.length,11,7,13,PAINT[p.paint])
	slab(135+179*player.x/course.length,10,14,15,YELLOW,3)
	slab(346,4,142,27,INK)
	label(411,11,"%06d"%player.points,YELLOW,2,1)
	if player.finish>=0:
		slab(132,102,216,62,INK)
		title(240,113,"META",PAINT[paint])
		title(240,137,time_text(player.finish))
		return
	slab(-6,236,132,29,YELLOW if top_speed else INK)
	label(11,243,"%03d "%roundi(absf(player.vx)*.36)+("MAX" if top_speed else "KM/H"),INK if top_speed else WHITE,2)
	nitro_meter(132,236,170)
	slab(307,236,184,29,INK)
	var reverse: bool = course.line(player.upper).direction(player.x)<0
	var cue := "<< IZQUIERDA" if reverse else "DERECHA >>"
	if limit_time>=0: cue = "CIERRE %02d S"%ceili(maxf(0.,limit_time-track_time))
	label(393,243,cue,BLUE if reverse else YELLOW,2,1)
	if state==State.COUNT:
		start_signal()
		slab(109,195,262,28,INK)
		title(240,201,"MANTÉN D" if field[focus].device==-2 else "MANTÉN DERECHA",WHITE)
	else:
		if track_time<.65: start_signal()
		elif player.message_time>0:
			slab(288,37,202,25,INK)
			label(388,46,player.message,YELLOW,1 if player.message.length()>15 else 2,1)
		warning()

func hud():
	if player.landing_time>0:
		slab(9,37,122,16,INK)
		label(70,42,player.landing,YELLOW if player.landing=="CHUCUTO" else BLUE,1,1,1)
	if compact:
		small_hud()
		return
	var winning := player.x >= cpu.x if cpu.finish < 0 else (player.finish >= 0 and player.finish <= cpu.finish)
	slab(-10,6,92,25,INK)
	if focus>=0:
		label(9,12,"J%d" % (focus+1),PAINT[paint],2)
		label(44,13,"%d/%d" % [field[focus].rank,field.size()],WHITE,1)
	elif mode==Mode.SHOW:
		label(9,15,"EXHIBICIÓN",YELLOW)
	elif mode==Mode.DUEL:
		label(9,12,"1/2" if winning else "2/2",YELLOW,2)
		label(52,15,"POS",DIM)
	else:
		label(12,15,"CRONO",YELLOW,1,0,3)
	slab(88,10,256,17,INK)
	rect(101,17,225,3,PURPLE)
	rect(101,17,225*player.x/course.length,3,PAINT[paint])
	if focus>=0:
		for p in field:
			if p.out: continue
			rect(98+225*p.r.x/course.length,13,6,10,PAINT[p.paint])
	elif mode!=Mode.TRIAL or ghost_active:
		var x := cpu.x if mode!=Mode.TRIAL else ghost_pos.x
		rect(98+225*x/course.length,13,6,10,BLUE)
	slab(96+225*player.x/course.length,13,10,10,YELLOW,3)
	checkers(324,12,3)
	slab(351,6,140,25,INK)
	label(371,12,time_text(player.finish if player.finish>=0 else maxf(.01,track_time)),WHITE,2)
	if focus>=0 and limit_time>=0:
		slab(191,31,96,15,INK)
		label(240,35,"CIERRE %02d S" % ceili(maxf(0.,limit_time-track_time)),YELLOW,1,1)
		if player.finish>=0:
			slab(137,99,206,59,INK)
			title(240,111,"META   J%d" % (focus+1),PAINT[paint])
			title(240,136,time_text(player.finish),WHITE,2)
			return
	slab(-10,237,135,27,INK)
	label(10,244,"%03d" % roundi(absf(player.vx)*.36),YELLOW if top_speed else WHITE,2)
	label(53,249,"KM/H",DIM)
	if player.grinding or player.nitro>0 or player.heat>0:
		slab(78,241,47,19,YELLOW if player.nitro>0 else BLUE)
		label(101,247,"NITRO" if player.nitro>0 else ("GRIND" if player.grinding else "TURBO"),INK,1,1)
	elif top_speed:
		slab(82,241,43,19,YELLOW)
		label(103,244,"MAX",INK,2,1)
	elif player.turbo>0 or player.blast>0:
		label(87,249,"TURBO",YELLOW)
	nitro_meter(128,237,112)
	slab(241,237,98,28,INK)
	var keys := ["X","Y"] if pad else (["P","I"] if focus>=0 and field[focus].device==-2 else ["H","V"])
	if player.cabin>0 and player.throw_kind>=Racer.Throw.AXIS:
		label(290,240,Racer.THROWS[player.throw_kind],YELLOW,1,1)
		label(290,251,"¡DALE CANDELA!",BLUE,1,1)
	elif player.cabin>0 and player.throw_kind>=Racer.Throw.TRE360:
		label(290,240,"720 FLIP" if player.throw_kind==Racer.Throw.TRE720 else "360 FLIP",YELLOW,1,1)
		label(290,251,"¡DOBLE!" if player.throw_kind==Racer.Throw.TRE720 else keys[0]+"+"+keys[1]+"  720",WHITE,1,1)
	elif player.grinding:
		var lr := "L+R" if pad else ("K+J" if focus>=0 and field[focus].device==-2 else "X+Z")
		label(290,240,lr+" TORNADO",BLUE,1,1)
		label(290,251,keys[0]+"+"+keys[1]+" FLIP",YELLOW,1,1)
	else:
		label(290,240,keys[0]+" SHOVE-IT",BLUE,1,1)
		label(290,251,keys[1]+" CABINA",WHITE,1,1)
	rect(250,260,76*maxf(0.,1.-player.cabin_cd/Racer.CABIN_CD),2,RED)
	slab(341,237,150,27,INK)
	label(358,244,"%06d" % player.points,YELLOW,2)
	label(442,249,"PTS",DIM)
	if state==State.RACE and player.x>=900 and not course.score:
		slab(9,38,77,16,INK,4)
		picture("fruit",Vector2(21,46),14)
		label(33,43,"%02d" % player.picked,WHITE)
		label(51,43,"T%02d" % player.rolls,BLUE)
	if player.message_time>0:
		slab(317,39,158,24,INK)
		if player.message=="¡MIRA MAMÁ, SIN MANOS!":
			label(396,42,"¡MIRA MAMÁ,",WHITE,1,1,2)
			label(396,52,"SIN MANOS!",YELLOW,1,1,3)
		elif player.message.length()>12:
			label(396,47,player.message,YELLOW,1,1,1)
		else: title(396,44,player.message,RED if player.message=="¡QUÉ ROLLO!" else YELLOW)
		if player.style or player.perfect:
			var combo := "REBOTE +250" if player.perfect else player.style
			slab(377,63,94,15,NAVY)
			label(386,67,combo,BLUE,1,0,1)
	elif player.chain>0 and player.chain_time>0:
		slab(373,39,102,18,INK)
		label(384,44,"COMBO X%d" % player.chain,YELLOW)
		rect(377,55,91*player.chain_time/1.45,2,YELLOW)
	if state==State.RACE:
		var left: bool = course.line(player.upper).direction(player.x)<0
		if (not course.score and (course.freestyle(player.x) or player.idle>1.8 or course.roll(player.x)!=0)) or left:
			var turn := course.roll(player.x)!=0
			var cue := "TORNILLO" if turn else ("TECHO" if course.ceiling(player.x) else "FLATLAND")
			slab(9,57,79,15,INK)
			label(48,61,"<< "+cue if left else cue+" >>",BLUE if left else YELLOW,1,1)
		warning()
		if track_time<.65:
			start_signal()
		elif mode==Mode.SHOW or focus>=0:
			return
		elif player.x<460 and not touch:
			slab(110,213,260,16,INK)
			label(240,218,"> ACELERA    A SALTA" if pad else "> ACELERA     ESPACIO SALTA",YELLOW,1,1)
		elif player.x<900 and not touch and player.points==0:
			slab(110,213,260,16,INK)
			label(240,218,"EN EL AIRE  LB RB X Y B" if pad else "EN EL AIRE  Z X C V H F G ABAJO",BLUE,1,1)
		if touch:
			for i in 10:
				slab(i*48+1,207,46,26,Color(INK,.84))
				label(i*48+24,217,["FRENO","SALTO","FRONT","BACK","GRIND","CABINA","ROLL","MESA","360","POP"][i],YELLOW,1,1)
			rect(46,8,26,20,INK)
			label(53,15,"II",WHITE)
	if state==State.COAST:
		title(240,58,"¡META!",YELLOW,3)
	if state==State.COUNT:
		slab(120,51,240,26,INK)
		title(240,57,course.title,YELLOW)
		start_signal()
		slab(103,206,274,19,INK)
		var hint := "ACELERACIÓN AUTOMÁTICA" if touch else "MANTÉN > PARA ACELERAR"
		if focus>=0:
			hint = "J%d   /   "%(focus+1)+("MANTÉN D" if field[focus].device==-2 else "MANTÉN DERECHA")
		elif mode==Mode.SHOW:
			hint = "1 " + TEAMS[team] + "    VS    2 " + TEAMS[1-team]
		label(240,212,hint,WHITE,1,1,1)

func overlay():
	if state==State.PAUSE:
		panel(67,156)
		title(240,86,"PAUSA",YELLOW,3)
		label(240,128,"SEGUIR" if touch else ("START   SEGUIR" if pad else "ESC / ENTER   SEGUIR"),WHITE,1,1,1)
		label(240,151,"REINTENTAR" if touch else ("SELECT   REINTENTAR" if pad else "R   REINTENTAR"),BLUE,1,1,1)
		label(240,175,"MENÚ" if touch else ("B   MENÚ" if pad else "Q   MENÚ"),DIM,1,1,1)
		label(240,198,audio_hint(),YELLOW,1,1)
	elif state==State.RESULTS:
		var won := cpu.finish<0 or player.finish<=cpu.finish
		panel(28,219)
		var headline := ("VICTORIA" if won else "SEGUNDO") if mode==Mode.DUEL else "META"
		if mode==Mode.SHOW:
			headline = "GANA " + TEAMS[team if won else 1-team]
		title(240,44,headline,YELLOW,3)
		label(240,78,course.title,WHITE,1,1,2)
		label(240,170,"CEREZAS %d / %d    TWISTS %d / %d" % [player.picked,course.fruit.size(),player.rolls,course.twists.size()],YELLOW,1,1)
		for i in 4:
			var row: String = ["TIEMPO", "MEJOR MARCA", "PUNTOS", "MEJOR COMBO"][i]
			var val: String = [time_text(player.finish), time_text(record), str(player.points), "X%d" % player.best_chain][i]
			label(116,101+i*19,row,DIM)
			label(353,101+i*19,val,WHITE,1,2)
		if is_record:
			label(240,183,"* NUEVO RÉCORD *",BLUE,1,1,1)
		rect(102,197,271,1,PURPLE)
		label(240,214,"REPETIR         MENÚ" if touch else ("A   REPETIR       B   MENÚ" if pad else "ENTER   REPETIR       ESC   MENÚ"),YELLOW,1,1,1)

func _draw():
	if diente: diente.hide()
	if party and party.phase!=0:
		sky.hide()
		for s in carts: s.hide()
		for art in projections: art.hide()
		party.draw()
		return
	sky.show()
	var cover := state==State.MENU or state==State.HELP
	eclipse = 0 if cover else course.light_cut(player.x)*.78
	if course.score and not cover:
		sunset = 0.
		concert.backdrop(self,course)
	else:
		sky.material = original_sky
		sky.material.set_shader_parameter("cover",1.0 if cover else 0.0)
		sky.material.set_shader_parameter("eclipse",eclipse)
		var progress := player.x/course.length
		sunset = 0.0
		if not cover and course.stage==2:
			sunset = smoothstep(.042,.095,progress)-smoothstep(.32,.43,progress)+smoothstep(.59,.68,progress)
		sky.material.set_shader_parameter("stage",float(course.stage%2))
		sky.material.set_shader_parameter("route",float(course.stage))
		sky.material.set_shader_parameter("progress",progress)
		sky.material.set_shader_parameter("dusk",sunset)
		sky.material.set_shader_parameter("pulse",clock)
		sky.material.set_shader_parameter("kick",sound.kick())
		sky.material.set_shader_parameter("drift",Vector2(player.x,camera_floor))
	for s in carts: s.hide()
	for art in projections: art.hide()
	if cover:
		menu()
		if state==State.HELP: controls()
		if mixer: mix_panel()
		return
	if course.score:
		if slipstream>.02: speed_lines()
	else:
		if course.stage!=2: stars(player.x*.39)
		scenery()
	road()
	if focus>=0:
		for i in field.size():
			if i!=focus and not field[i].out: rider(field[i].r,true,i)
	elif mode!=Mode.TRIAL:
		rider(cpu,true)
	elif ghost_active:
		rider(ghost_actor,true)
	rider(player,false,focus)
	for p in particles:
		draw_line(p.pos-cam,p.pos-cam-p.vel*.032,p.color,2)
	hud()
	overlay()
	if mixer: mix_panel()
