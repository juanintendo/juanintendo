extends Node2D

const Racer = preload("res://scripts/racer.gd")
const Course = preload("res://scripts/course.gd")
const Sound = preload("res://scripts/sound.gd")
const FONT = preload("res://art/type.png")
const LOGO = preload("res://art/logo.png")
const INK := Color("100c25")
const NAVY := Color("21163b")
const PURPLE := Color("534570")
const WHITE := Color("fffae8")
const YELLOW := Color("ffda41")
const RED := Color("ff3753")
const BLUE := Color("47f5ef")
const DIM := Color("bfb4d9")
const PAINT := [Color("ff4639"), Color("30edff"), Color("fe64de"), Color("ffb11c")]
const MODES := ["DUELO CPU", "CRONO"]
enum State { MENU, HELP, COUNT, RACE, PAUSE, RESULTS }

var state := State.MENU
var course := Course.new(0)
var player := Racer.new()
var cpu := Racer.new()
var sound := Sound.new()
var mode := 0
var paint := 0
var track_time := 0.0
var clock := 0.0
var countdown := 0.0
var cam := Vector2.ZERO
var lens := 1.0
var world := Transform2D.IDENTITY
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

func load_art():
	for i in 2:
		for key in ["sky","hills","near"]:
			images[key+str(i)] = load("res://art/%s%d.png" % [key,i])
		for j in 4:
			for key in ["wheel","fork","pedal"]:
				images[key+str(j)+str(i)] = load("res://art/%s%d%d.png" % [key,j,i])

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

func skyline(offset: Vector2):
	var id := str(course.stage)
	draw_texture(images["sky"+id],Vector2(0,-10))
	for key in ["hills","near"]:
		var img: Texture2D = images[key+id]
		var factor := .15 if key=="hills" else .42
		var x := -roundf(fposmod(offset.x*factor,img.get_width()))
		var y := roundf(-14-offset.y*factor)
		draw_texture(img, Vector2(x,y))
		if x+img.get_width() < 480:
			draw_texture(img, Vector2(x+img.get_width(),y))
	# Embers and drifting dust at different depths.
	for i in 32:
		var px := fposmod(i*113-offset.x*.66-clock*(9+i%22),480)
		var py := 89+fposmod(i*51-clock*(8+i%6),182)
		rect(px,py,1+i%3,1,Color(1,.82,.6,.38+.3*sin(i+clock*3)))

func bike(pos: Vector2, color: int, rotation_angle: float, roll: float, big:=false, twist:=1.0, kick:=0.0, alpha:=1.0):
	var key := str(color)+("0" if big else "1")
	var radius := 64 if big else 20
	var modulate_color := Color(1,1,1,alpha)
	var u := Vector2(-radius,-radius)
	var f := Vector2(-radius,-116 if big else -36)
	var base := Transform2D(rotation_angle,pos.round()).scaled_local(Vector2(twist,1))
	draw_set_transform_matrix(world*base.rotated_local(roll))
	draw_texture(images["wheel"+key],u,modulate_color)
	draw_set_transform_matrix(world*base.rotated_local(roll*.5))
	draw_texture(images["pedal"+key],u,modulate_color)
	draw_set_transform_matrix(world*base.rotated_local(kick))
	draw_texture(images["fork"+key],f,modulate_color)
	draw_set_transform_matrix(world)

func menu_art():
	skyline(Vector2(clock*10,8))
	for i in range(7):
		var y := 144+i*6
		var col: Color = [Color("fb3167"),Color("e32a57"),INK,YELLOW][i%4]
		var x := int(fposmod(i*571-clock*190,114))
		slab(x-32,y,338-x,2+i%4,col,4)
	# Tilted, striped rail.
	for i in 76:
		var x := i*7-20
		var y := 232-floori(x*.12)
		rect(x,y,7,80,INK)
		rect(x,y,7,3,WHITE)
		rect(x,y+3,7,5,RED)
		rect(x,y+10,7,3,PURPLE)
		if (i+int(clock*22))%4 < 2:
			rect(x,y+4,7,3,YELLOW)
	var pos := Vector2(363,126+sin(clock*4))
	for i in 55:
		var t := fposmod(clock*(.63+i%7*.1)+i*.351,1)
		var p := Vector2(372-205*t,186+t*26-(i%10)*24*t*(1-t))
		draw_line(p,p+Vector2(3+t*14,(i%7)*.4),[WHITE,YELLOW,PAINT[paint]][i%3],1+i%2)
	bike(pos,paint,.39+.035*sin(clock*3),clock*2.7,true)
	draw_texture(LOGO,Vector2(4,29))
	label(150,19,"JODAGRÁFICA",WHITE,1,1,4)
	for x in [57,210]:
		for i in 3:
			slab(x+i*7,19,6,7,YELLOW,3)
	slab(18,158,183,17,INK)
	label(109,163,"UNA RUEDA. CERO MIEDO.",YELLOW,1,1,1)

func menu():
	menu_art()
	quad([Vector2(0,193),Vector2(480,202),Vector2(480,270),Vector2(0,270)],INK)
	rect(0,200,480,1,PURPLE)
	rect(11,209,2,30,RED)
	label(24,209,"CIRCUITO 0%d / 02" % (course.stage+1),DIM)
	label(174,209,"%.1f KM" % (course.length/10000.0),YELLOW,1,2)
	label(19,224,course.title,WHITE,2)
	label(192,221,"< >",YELLOW,2,1)
	rect(214,209,1,30,PURPLE)
	label(228,209,"MODO",DIM)
	label(228,225,MODES[mode],WHITE,1,0,1)
	label(309,225,"^",YELLOW)
	label(321,225,"_",YELLOW)
	slab(340,210,129,33,RED,10)
	slab(340,206,129,33,YELLOW,10)
	label(360,216,"JUGAR",INK,2)
	for j in 2:
		var x := 431+9*j+roundi(sin(clock*6)*2)
		draw_polyline(PackedVector2Array([Vector2(x,217),Vector2(x+6,223),Vector2(x,229)]),INK,3)
	rect(0,247,480,23,NAVY)
	label(13,255,"COLOR" if touch else ("Y COLOR" if pad else "TAB COLOR"),PAINT[paint])
	label(112,255,"CONTROLES" if touch else ("X CONTROLES" if pad else "H CONTROLES"),WHITE)
	label(231,255,("AUDIO " if touch else "M AUDIO ") + ("NO" if sound.muted else "SÍ"),DIM)
	label(462,255,"JUGAR" if touch else ("A  JUGAR" if pad else "ENTER  JUGAR"),YELLOW,1,2)
	if sound.notice_time>0:
		slab(96,176,292,18,INK)
		label(241,181,sound.notice,BLUE,1,1)
	elif sound.music.playing:
		slab(211,174,79,16,INK)
		label(251,179,"TEMA ACTIVO",BLUE,1,1)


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
	label(237,200,"AZUL = MUELLE    /    ROJO = SALTA LOS PINCHOS",BLUE,1,1)
	label(237,214,"ARRASTRA TU MP3 U OGG AL MENÚ PARA PONER MÚSICA.",DIM,1,1)
	label(237,231,"A  VOLVER" if pad else "ENTER  VOLVER",YELLOW,1,1,1)

func track_point(x: float) -> Vector2:
	return (Vector2(x,course.height(x))-cam).round()

func stripe(a: Vector2,b: Vector2,y: float,h: float,col: Color):
	var u := Vector2(0,y)
	var v := Vector2(0,y+h)
	quad([a+u,b+u,b+v,a+v],col)

func checkers(x: int,y: int,n: int):
	for i in n:
		for j in 3:
			rect(x+i*4,y+j*4,4,4,WHITE if (i+j)%2==0 else INK)

func road():
	var hot := Color("fb325e") if course.stage==0 else Color("11ded6")
	var pale := Color("ffae46") if course.stage==0 else Color("88ffb2")
	var start := floori(cam.x/12)*12-12
	for i in range(start,start+ceili(480/lens)+36,12):
		var a := track_point(i)
		var b := track_point(i+12)
		var l := floori(i/12.0)
		if l%8==0:
			rect(a.x-6,a.y,12,120,INK)
			rect(a.x-2,a.y,3,118,NAVY)
			draw_line(a+Vector2(0,20),a+Vector2(94,104),INK,6)
			draw_line(a+Vector2(0,20),a+Vector2(-94,104),INK,6)
		if l%28==0 and absf(i-course.length)>90 and i>1:
			rect(a.x-3,a.y-39,6,36,INK)
			slab(a.x-19,a.y-45,43,21,INK,4)
			for j in 3:
				var p := a+Vector2(j*10-12,-41)
				draw_polyline(PackedVector2Array([p,p+Vector2(6,6),p+Vector2(0,12)]),pale,3)
	for i in range(start,start+ceili(480/lens)+36,12):
		var a := track_point(i)
		var b := track_point(i+12)
		var l := floori(i/12.0)
		stripe(a,b,-2,25,INK)
		stripe(a,b,0,3,WHITE)
		stripe(a,b,3,6,pale if l%4<2 else hot)
		stripe(a,b,10,3,PURPLE)
		stripe(a,b,14,6,NAVY)
		stripe(a,b,20,1,hot)
		if l%2==0:
			rect(a.x+4,a.y+15,3,3,INK)
			rect(a.x+4,a.y+15,2,1,DIM)
	for gx in [0.0,course.length]:
		if absf((gx-cam.x)*lens-240)>305:
			continue
		var p := track_point(gx)
		rect(p.x-3,p.y-98,6,96,INK)
		rect(p.x,p.y-97,1,94,DIM)
		rect(p.x-49,p.y-118,98,27,INK)
		for j in [-1,1]:
			checkers(int(p.x)+j*38-8,int(p.y)-111,4)
		label(p.x,p.y-108,"SALIDA" if gx==0 else "META",WHITE,1,1)
		rect(p.x-1,p.y,3,20,WHITE)
	for gx in course.springs:
		if absf((gx-cam.x)*lens-240)>275:
			continue
		var p := track_point(gx)
		draw_set_transform_matrix(world*Transform2D(atan(course.slope(gx)),p))
		rect(-26,-6,52,14,INK)
		rect(-24,-4,48,4,BLUE)
		rect(-23,2,46,3,Color("328be7"))
		for j in 3:
			var a := Vector2(-19+j*14,-8-int(clock*22)%6)
			draw_polyline(PackedVector2Array([a,a+Vector2(5,-5),a+Vector2(10,0)]),BLUE,2)
		draw_set_transform_matrix(world)
	for gx in course.spikes:
		if absf((gx-cam.x)*lens-240)>290:
			continue
		var p := track_point(gx)
		draw_set_transform_matrix(world*Transform2D(atan(course.slope(gx)),p))
		rect(-22,-5,44,10,INK)
		rect(-20,-3,40,6,RED)
		for j in 3:
			var x := j*13-13
			quad([Vector2(x-8,-4),Vector2(x,-27),Vector2(x+8,-4)],INK)
			quad([Vector2(x-5,-4),Vector2(x,-22),Vector2(x+5,-4)],RED)
			draw_line(Vector2(x,-20),Vector2(x-3,-7),WHITE,2)
		draw_set_transform_matrix(world)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		var warning := (p*lens).round()
		slab(warning.x-8,warning.y-48,16,14,INK,2)
		label(warning.x,warning.y-45,"!",YELLOW if int(clock*6)%2 else RED,1,1)
		draw_set_transform_matrix(world)

func rider(r: Racer, other: bool):
	var color := (paint+1)%4 if other else paint
	var pos := Vector2(r.x,r.y-20)-cam
	if pos.x < -24 or pos.x > 480/lens+24:
		return
	var angle := r.tilt*.73+clampf(r.vx/2400.0,0,.2)
	var twist := 1.0
	var kick := 0.0
	var t := smoothstep(0,1,r.phase)
	match r.trick:
		0: angle += TAU*t
		1: angle -= TAU*t
		2: twist = cos(TAU*t)
		3:
			kick = TAU*t
			angle -= PI*sin(t*PI)*.37
	if r.stun > 0:
		angle += r.stun*TAU/.34
	elif r.impact > 0:
		angle += sin(r.impact*PI/.14)*.23
	var spot := track_point(r.x)
	draw_line(spot-Vector2(16,0),spot+Vector2(16,0),Color("12052888"),3)
	if not other and r.turbo>0 and trail.size()>1:
		for i in range(1,trail.size()):
			var f := float(i)/trail.size()
			draw_line(trail[i-1]-cam,trail[i]-cam,Color(PAINT[paint],f*.78),f*13+1)
			draw_line(trail[i-1]-cam,trail[i]-cam,Color(YELLOW,f),f*4+1)
	var overlap := absf(player.x-cpu.x)<38 and absf(player.y-cpu.y)<49
	if other and overlap:
		pos += Vector2(9,-9)
	bike(pos,color,angle,r.wheel,false,twist,kick,.65 if other and overlap else 1.0)
	if other and overlap:
		return
	# Keep pixel lettering on the native grid even when the camera pulls back.
	draw_set_transform_matrix(Transform2D.IDENTITY)
	pos = (pos*lens).round()
	var y := maxf(34,pos.y-roundf(55*lens))
	if y>pos.y-45*lens: pos.x += 45
	if not other and r.trick!=-1:
		slab(pos.x-26,y,52,13,INK,3)
		label(pos.x,y+3,Racer.TRICKS[r.trick],YELLOW,1,1)
	else:
		slab(pos.x-13,y,26,12,INK,3)
		label(pos.x,y+3,"CPU" if other else "TÚ",BLUE if other else YELLOW,1,1)
	draw_set_transform_matrix(world)

func hud():
	var winning := player.x >= cpu.x if cpu.finish < 0 else (player.finish >= 0 and player.finish <= cpu.finish)
	slab(-10,6,92,25,INK)
	if mode==0:
		label(9,12,"1/2" if winning else "2/2",YELLOW,2)
		label(52,15,"POS",DIM)
	else:
		label(12,15,"CRONO",YELLOW,1,0,3)
	slab(88,10,256,17,INK)
	rect(101,17,225,3,PURPLE)
	rect(101,17,225*player.x/course.length,3,PAINT[paint])
	if mode==0 or ghost_active:
		var x := cpu.x if mode==0 else ghost_pos.x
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
		elif player.x<460 and not touch:
			slab(110,213,260,16,INK)
			label(240,218,"> ACELERA    A SALTA" if pad else "> ACELERA     ESPACIO SALTA",YELLOW,1,1)
		elif player.x<1250 and not touch and player.points==0:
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
		label(240,212,"ACELERACIÓN AUTOMÁTICA" if touch else "MANTÉN > PARA ACELERAR",WHITE,1,1,1)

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
		var headline := ("VICTORIA" if won else "SEGUNDO") if mode==0 else "META"
		title(240,44,headline,YELLOW,3)
		label(240,78,course.title,WHITE,1,1,2)
		for i in 4:
			var row: String = ["TIEMPO", "MEJOR MARCA", "PUNTOS", "MEJOR COMBO"][i]
			var val: String = [time_text(player.finish), time_text(record), str(player.points), "X%d" % player.best_chain][i]
			label(116,101+i*19,row,DIM)
			label(353,101+i*19,val,WHITE,1,2)
		if is_record:
			label(240,180,"* NUEVO RÉCORD *",BLUE,1,1,1)
		rect(102,197,271,1,PURPLE)
		label(240,214,"REPETIR         MENÚ" if touch else ("A   REPETIR       B   MENÚ" if pad else "ENTER   REPETIR       ESC   MENÚ"),YELLOW,1,1,1)

func _draw():
	if state==State.MENU or state==State.HELP:
		menu()
		if state==State.HELP:
			controls()
		return
	skyline(Vector2(player.x-114,camera_floor))
	world = Transform2D.IDENTITY.scaled(Vector2.ONE*lens)
	draw_set_transform_matrix(world)
	road()
	if mode==0:
		rider(cpu,true)
	elif ghost_active:
		bike(ghost_pos-cam-Vector2(0,20),1,0,ghost_pos.x/19,false,1,0,.38)
	rider(player,false)
	for p in particles:
		draw_line(p.pos-cam,p.pos-cam-p.vel*.032,p.color,2)
	world = Transform2D.IDENTITY
	draw_set_transform_matrix(world)
	hud()
	overlay()
