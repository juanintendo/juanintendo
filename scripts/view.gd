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
enum State { MENU, HELP, COUNT, RACE, PAUSE, RESULTS }

var state := State.MENU
var course := Course.new(0)
var player := Racer.new()
var cpu := Racer.new()
var sound := Sound.new()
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
var ghost_pos := Vector2.ZERO
var ghost_active := false
var camera_floor := 0.0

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
var sky := ColorRect.new()
var projections: Array[Sprite2D] = []
var lane_mesh := ArrayMesh.new()
var eclipse := 0.0
const TEAMS := ["EFE","TÍO RICO"]
const FLAVOURS := ["ORIGINAL","MENTA","FRESA","MANGO","UVA","LIMA"]

func load_art():
	for name in ["hero0","hero1","cart0","cart1","bear","pin","mouth","fruit","lane0","lane1","city0","city1"]:
		images[name] = load("res://art/%s.png" % name)
	sky.size = Vector2(480,270)
	sky.show_behind_parent = true
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.material = ShaderMaterial.new()
	sky.material.shader = preload("res://scripts/prism.gdshader")
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sky)
	for i in 2:
		var art := Sprite2D.new()
		art.show_behind_parent = true
		art.material = ShaderMaterial.new()
		art.material.shader = preload("res://scripts/print.gdshader")
		art.material.set_shader_parameter("glyphs",FONT)
		add_child(art)
		projections.append(art)
	for i in 2:
		var s := Sprite2D.new()
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.material = ShaderMaterial.new()
		s.material.shader = preload("res://scripts/gel.gdshader")
		add_child(s)
		carts.append(s)

func show_cart(slot: int, pos: Vector2, width: float, angle: float, frame: int, opacity:=1.0):
	var s := carts[slot]
	var side := team if slot==1 else 1-team
	var big := frame<0
	var tint := paint if slot==1 else 0
	s.visible = state in [State.MENU,State.COUNT,State.RACE]
	s.texture = images[("hero" if big else "cart")+str(side)]
	s.hframes = 1 if big else 10
	s.vframes = 1 if big else 8
	s.frame = maxi(0,frame)
	s.position = pos
	s.rotation = angle
	s.scale = Vector2.ONE*width/(720 if big else 160)
	var mat: ShaderMaterial = s.material
	var cast := BLUE.lerp(RED,.5+.5*sin(clock*1.8+slot))
	if not big: cast = cast.lerp(PAINT[tint] if tint else (RED if side==0 else BLUE),.40)
	mat.set_shader_parameter("flavour",PAINT[tint])
	mat.set_shader_parameter("paint_mix",0.0 if tint==0 else .96)
	mat.set_shader_parameter("eclipse",0.0 if big else eclipse)
	mat.set_shader_parameter("neon",cast)
	mat.set_shader_parameter("width_px",8.0 if big else 2.4)
	mat.set_shader_parameter("ghost",opacity)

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

func menu():
	stars(clock*8)
	var bob := sin(floorf(clock*12)*.27)
	show_cart(1,Vector2(350,97+1.5*bob),219,-.12+.02*bob,-1)
	glint(Vector2(443,45),12,INK)
	glint(Vector2(443,45),9,WHITE)
	glint(Vector2(268,47),9,INK)
	glint(Vector2(268,47),6,WHITE)
	picture("bear" if course.stage==0 else "mouth",Vector2(450,161+bob*2),82,.34)
	picture("fruit",Vector2(241,140-bob*2),38,-.31)
	slab(28,9,175,15,INK)
	label(116,13,"JODAGRÁFICA PRESENTA",WHITE,1,1,2)
	draw_texture_rect(LOGO,Rect2(8,21,236,104),false)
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
	rect(0,192,480,78,INK)
	for i in 24:
		rect(i*20,192,20,3,[RED,YELLOW,BLUE,WHITE][i%4])
	label(15,204,"CIRCUITO 0%d / 02" % (course.stage+1),BLUE)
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
	label(249,254,("AUDIO " if touch else "M AUDIO ") + ("NO" if sound.muted else "SÍ"),DIM)
	label(462,254,"JUGAR" if touch else ("A JUGAR" if pad else "ENTER JUGAR"),YELLOW,1,2)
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
		["ACELERAR / FRENAR",">  /  <","CRUCETA"],
		["SALTAR","ESPACIO","A"],
		["FRONT / BACK","Z  /  X","X  /  Y"],
		["GIRO / COMETA","C  /  V","B  /  RB"],
		["PAUSA / REINTENTAR","ESC / R","START / LB"]
	]
	for i in rows.size():
		var y := 68+i*18
		label(95,y,rows[i][0])
		label(227,y,rows[i][1],YELLOW)
		label(320,y,rows[i][2],BLUE)
	rect(93,158,289,1,PURPLE)
	label(237,170,"EN EL AIRE, ENLAZA TRUCOS. ATERRIZA RECTO.",WHITE,1,1)
	label(237,185,"CADA COMBO DA TURBO. REPETIR PUNTÚA MENOS.",WHITE,1,1)
	label(237,200,"AMARILLO SALTA / ACERO AZUL GIRA Y SUMA 500",BLUE,1,1)
	label(237,214,"ARRASTRA TU MP3 U OGG AL MENÚ PARA PONER MÚSICA.",DIM,1,1)
	label(237,231,"A  VOLVER" if pad else "ENTER  VOLVER",YELLOW,1,1,1)

func checkers(x: int,y: int,n: int):
	for i in n:
		for j in 3:
			rect(x+i*4,y+j*4,4,4,WHITE if (i+j)%2==0 else INK)

func scenery():
	var skyline := images["city"+str(course.stage)] as Texture2D
	var horizon := 202-roundf(camera_floor*.16)
	var offset := roundf(fposmod(cam.x*.18,960))
	draw_texture_rect_region(skyline,Rect2(0,horizon-112,480,112),Rect2(offset,0,480,112))
	rect(0,horizon,480,1,Color("c357ff") if course.stage else Color("ff4480"))
	# Halftone projections drift behind the skyline, with room between motifs.
	var advance := cam.x*.31
	for j in 2:
		var i := floori((advance+104)/422)+j
		var art := projections[j]
		art.visible = true
		art.texture = images["mouth" if course.stage else "bear"]
		art.position = Vector2(i*422+104-advance,102-camera_floor*.18+5*sin(clock*.9))
		art.rotation = -.22+.09*sin(clock*.63)
		art.scale = Vector2.ONE*(146.0 if course.stage else 156.0)/art.texture.get_width()
		art.material.set_shader_parameter("stage",float(course.stage))
		art.material.set_shader_parameter("pulse",clock)
		art.material.set_shader_parameter("letters",bool(posmod(i+course.stage,2)))
	var tint := Color("ceb6ea").lerp(Color("7767a5"),eclipse*.74)
	for p in course.moulds:
		if p<cam.x-170 or p>cam.x+650: continue
		var center := Vector2(p,course.height(p))-cam
		if course.stage==0:
			picture("bear",center+Vector2(-19,78),235,-.19,tint)
		else:
			picture("mouth",center+Vector2(0,83),245,-.04,tint)
	for p in course.pins:
		if p<cam.x-218 or p>cam.x+698: continue
		picture("pin",Vector2(p,course.height(p)+66)-cam,396,1.66,tint)

const CART_SIZE := 60.0
# Distance from axle animation pivot to silhouette bottom in each 160px studio frame.
const CONTACT := [48,54,57,58,57,55,50,44,38,38,43,48,51,55,56,57,56,58,59,56,51,47,42,38,38,44,50,55,57,58,57,54]

func roll_pose(angle: float) -> int:
	return posmod(roundi(angle*32.0/TAU),32)

func cart_at(x: float,y: float,grounded:=true) -> Vector2:
	var roll := course.roll(x) if grounded else 0.0
	var radius: float = CONTACT[roll_pose(roll)] * CART_SIZE/160.0
	var up := Vector2(course.slope(x),-1).normalized() if grounded else Vector2.UP
	return Vector2(x,y)+up*radius

# Build once per circuit. The mesh contains no moving parts. Each section selects
# its own row of the material atlas, with two distinct UVs at a shared seam.
var lane_stage := -1
func build_lane():
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var upper := Vector2(-512,course.height(-512))
	var depth := Vector2(0,12)
	var section := 0
	for x in range(-512,int(course.length)+512,4):
		var next := Vector2(x+4,course.height(x+4))
		var t := 0.0
		var u := x/128.0
		if section<course.twists.size():
			var span: Vector2 = course.twists[section]
			if x>=span.x:
				t = .5
				u = (x-span.x)/128.0
				if x+4>=span.x+absf(span.y):
					section += 1
		var v := u+4.0/128.0
		vertices.append_array([upper,upper+depth,next,next,upper+depth,next+depth])
		uvs.append_array([Vector2(u,t),Vector2(u,t+.5),Vector2(v,t),
			Vector2(v,t),Vector2(u,t+.5),Vector2(v,t+.5)])
		upper = next
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = uvs
	lane_mesh.clear_surfaces()
	lane_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	lane_stage = course.stage

func road():
	if lane_stage!=course.stage: build_lane()
	var stop := cam.x+516
	var top := PackedVector2Array()
	for x in range(floori(cam.x/4)*4-8,ceili(stop),4):
		top.append(Vector2(x,course.height(x)+6)-cam)
	draw_polyline(top,Color("61145954"),21,true)
	draw_polyline(top,Color("08031f"),15,true)
	draw_mesh(lane_mesh,images["lane"+str(course.stage)],Transform2D(0,-cam))
	for span: Vector2 in course.twists:
		if span.x>stop: break
		if span.x+absf(span.y)<cam.x-20: continue
		var entry := Vector2(span.x,course.height(span.x))-cam
		for edge in [entry,entry+Vector2(absf(span.y),0)]:
			rect(edge.x-2,edge.y-1,4,14,BLUE)
			rect(edge.x-1,edge.y-1,2,14,Color.WHITE)
		# Luminous chevrons on the approach, clear of the driving line.
		for j in 3:
			var p := entry+Vector2(8+j*9,20)
			var col := BLUE if int(clock*8)%3==j else Color("6374c8")
			draw_polyline(PackedVector2Array([p+Vector2(-4,-3),p,p+Vector2(-4,3)]),col,2)
	for gx in [0.0,course.length]:
		if gx==0 and state==State.COUNT: continue
		if absf((gx-cam.x)-240)>305: continue
		var p := Vector2(gx,course.height(gx))-cam
		rect(p.x-3,p.y-98,6,92,INK)
		rect(p.x,p.y-97,1,87,DIM)
		rect(p.x-49,p.y-118,98,27,INK)
		for j in [-1,1]:
			checkers(int(p.x)+j*38-8,int(p.y)-111,4)
		label(p.x,p.y-108,"SALIDA" if gx==0 else "META",WHITE,1,1)
		checkers(int(p.x)-6,int(p.y)-6,3)
	for gx in course.springs:
		if absf((gx-cam.x)-240)>278: continue
		var p := Vector2(gx,course.height(gx))-cam
		draw_set_transform_matrix(Transform2D(atan(course.slope(gx)),p))
		slab(-28,-2,56,16,INK)
		slab(-26,-1,52,14,YELLOW)
		for j in 3:
			var a := Vector2(-19+j*14,10-int(clock*18)%3)
			draw_polyline(PackedVector2Array([a,a+Vector2(5,-6),a+Vector2(10,0)]),INK,3)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in range(player.cherry,course.fruit.size()):
		var gx: float = course.fruit[i]
		if gx>stop: break
		var p := Vector2(gx,course.height(gx)-65+sin(clock*5)*3)-cam
		draw_circle(p,19,Color("270b39c0"))
		draw_arc(p,19,0,TAU,32,YELLOW,1.5,true)
		picture("fruit",p,32,sin(clock*4)*.1)
		glint(p+Vector2(-12,-13),4.5,WHITE)

func rider(r: Racer, other: bool):
	var spot := cart_at(r.x,r.y,r.grounded)-cam
	if spot.x < -48 or spot.x > 480+48: return
	var t := smoothstep(0,1,r.phase)
	var angle := r.tilt + .023*sin(r.wheel*.37)*r.vx/405 - .105*smoothstep(180,410,r.vx)
	var frame := posmod(roundi(r.wheel*8.0/TAU),8)
	var roll := course.roll(r.x) if r.grounded else r.air_roll
	if roll!=0:
		frame = 8+roll_pose(roll)
		angle = 0
	if r.stun>0:
		angle += TAU*r.stun/.34
	elif r.impact>0 and roll==0:
		frame = 64+clampi(roundi(15*(1-r.impact/.14)),0,15)
	match r.trick:
		0: angle += TAU*t
		1: angle -= TAU*t
		2: frame = 40+posmod(roundi(t*24),24)
		3:
			frame = 8+posmod(roundi(t*32),32)
			angle -= PI*sin(t*PI)*.33
	var p := Vector2(r.x,course.height(r.x))-cam
	var dx := Vector2(18,course.slope(r.x)*18)
	draw_line(p-dx,p+dx,Color("1205289f"),2,true)
	if not other and r.turbo>0 and trail.size()>1:
		for i in range(1,trail.size()):
			var f := float(i)/trail.size()
			for j in 3:
				var off := Vector2(0,(j-1)*4*f)
				draw_line(trail[i-1]-cam+off,trail[i]-cam+off,Color([RED,YELLOW,BLUE][j],.86*f),f*5+1)
	var overlap := absf(player.x-cpu.x)<60 and absf(player.y-cpu.y)<49
	if other and overlap and absf(player.x-cpu.x)<3: return
	show_cart(0 if other else 1,spot,CART_SIZE,angle,frame,.65 if other and overlap else 1.0)
	if other and overlap: return
	var pos := spot.round()
	var y := maxf(34,pos.y-38)
	if y>pos.y-34: pos.x += 52
	if not other and r.trick!=-1:
		slab(pos.x-26,y,52,13,INK,3)
		label(pos.x,y+3,Racer.TRICKS[r.trick],YELLOW,1,1)
	else:
		slab(pos.x-13,y,26,12,INK,3)
		var tag := "CPU" if other else "TÚ"
		if mode==Mode.SHOW: tag = "2" if other else "1"
		label(pos.x,y+3,tag,BLUE if other else YELLOW,1,1)

func hud():
	var winning := player.x >= cpu.x if cpu.finish < 0 else (player.finish >= 0 and player.finish <= cpu.finish)
	slab(-10,6,92,25,INK)
	if mode==Mode.SHOW:
		label(9,15,"EXHIBICIÓN",YELLOW)
	elif mode==Mode.DUEL:
		label(9,12,"1/2" if winning else "2/2",YELLOW,2)
		label(52,15,"POS",DIM)
	else:
		label(12,15,"CRONO",YELLOW,1,0,3)
	slab(88,10,256,17,INK)
	rect(101,17,225,3,PURPLE)
	rect(101,17,225*player.x/course.length,3,PAINT[paint])
	if mode!=Mode.TRIAL or ghost_active:
		var x := cpu.x if mode!=Mode.TRIAL else ghost_pos.x
		rect(98+225*x/course.length,13,6,10,BLUE)
	slab(96+225*player.x/course.length,13,10,10,YELLOW,3)
	checkers(324,12,3)
	slab(351,6,140,25,INK)
	label(371,12,time_text(maxf(.01,track_time)),WHITE,2)
	slab(-10,237,135,27,INK)
	label(10,244,"%03d" % roundi(player.vx*.36),WHITE,2)
	label(53,249,"KM/H",DIM)
	label(91,249,"TURBO",YELLOW if player.turbo>0 else PURPLE)
	for i in 12:
		slab(124+i*9,247,10,11,(YELLOW if i<9 else RED) if i<ceil(player.turbo*4) else NAVY,3)
	slab(341,237,150,27,INK)
	label(358,244,"%06d" % player.points,YELLOW,2)
	label(442,249,"PTS",DIM)
	if state==State.RACE and player.x>=900:
		slab(9,38,77,16,INK,4)
		picture("fruit",Vector2(21,46),14)
		label(33,43,"%02d" % player.picked,WHITE)
		label(51,43,"T%02d" % player.rolls,BLUE)
	if player.message_time>0:
		slab(317,39,158,24,INK)
		title(396,44,player.message,RED if player.message=="¡GOLPE!" else YELLOW)
		if player.style or player.perfect:
			var combo := "REBOTE +250" if player.perfect else player.style
			slab(377,63,94,15,NAVY)
			label(386,67,combo,BLUE,1,0,1)
	elif player.chain>0 and player.chain_time>0:
		slab(373,39,102,18,INK)
		label(384,44,"COMBO X%d" % player.chain,YELLOW)
		rect(377,55,91*player.chain_time/1.45,2,YELLOW)
	if state==State.RACE:
		if track_time<.65:
			title(240,62,"¡YA!",YELLOW,3)
		elif mode==Mode.SHOW:
			return
		elif player.x<460 and not touch:
			slab(110,213,260,16,INK)
			label(240,218,"> ACELERA    A SALTA" if pad else "> ACELERA     ESPACIO SALTA",YELLOW,1,1)
		elif player.x<900 and not touch and player.points==0:
			slab(110,213,260,16,INK)
			label(240,218,"EN EL AIRE  X  Y  B  RB" if pad else "EN EL AIRE  Z  X  C  V",BLUE,1,1)
		if touch:
			for i in 6:
				slab(i*80+1,207,78,26,Color(INK,.84))
				label(i*80+39,217,["FRENO","SALTO","FRONT","BACK","GIRO","COMETA"][i],YELLOW,1,1)
			rect(46,8,26,20,INK)
			label(53,15,"II",WHITE)
	if state==State.COUNT:
		slab(120,51,240,26,INK)
		title(240,57,course.title,YELLOW)
		title(240,88,str(ceili(countdown)),WHITE,5)
		slab(103,206,274,19,INK)
		var hint := "ACELERACIÓN AUTOMÁTICA" if touch else "MANTÉN > PARA ACELERAR"
		if mode==Mode.SHOW:
			hint = "1 " + TEAMS[team] + "    VS    2 " + TEAMS[1-team]
		label(240,212,hint,WHITE,1,1,1)

func overlay():
	if state==State.PAUSE:
		panel(67,137)
		title(240,86,"PAUSA",YELLOW,3)
		label(240,128,"SEGUIR" if touch else ("START   SEGUIR" if pad else "ESC / ENTER   SEGUIR"),WHITE,1,1,1)
		label(240,151,"REINTENTAR" if touch else ("LB   REINTENTAR" if pad else "R   REINTENTAR"),BLUE,1,1,1)
		label(240,175,"MENÚ" if touch else ("B   MENÚ" if pad else "Q   MENÚ"),DIM,1,1,1)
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
	var cover := state==State.MENU or state==State.HELP
	eclipse = 0 if cover else course.light_cut(player.x)*.78
	sky.material.set_shader_parameter("cover",1.0 if cover else 0.0)
	sky.material.set_shader_parameter("eclipse",eclipse)
	sky.material.set_shader_parameter("stage",float(course.stage))
	sky.material.set_shader_parameter("pulse",clock)
	sky.material.set_shader_parameter("drift",Vector2(player.x,camera_floor))
	for s in carts: s.hide()
	for art in projections: art.hide()
	if cover:
		menu()
		if state==State.HELP: controls()
		return
	stars(player.x*.39)
	scenery()
	road()
	if mode!=Mode.TRIAL:
		rider(cpu,true)
	elif ghost_active:
		var grounded := absf(ghost_pos.y-course.height(ghost_pos.x))<1
		var frame := 8+roll_pose(course.roll(ghost_pos.x)) if grounded else 0
		show_cart(0,(cart_at(ghost_pos.x,ghost_pos.y,grounded)-cam),CART_SIZE,atan(course.slope(ghost_pos.x)),frame,.42)
	rider(player,false)
	for p in particles:
		draw_line(p.pos-cam,p.pos-cam-p.vel*.032,p.color,2)
	hud()
	overlay()
