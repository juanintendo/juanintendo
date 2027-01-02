extends RefCounted

const Course = preload("res://scripts/course.gd")
const C := Color("00bceb")
const M := Color("ff0073")
const Y := Color("ffdd00")
const K := Color("16121d")
const R := Color("ee0a26")
const W := Color("fffdfa")
const PLATES := [C,M,Y,K]
const RED := [R,W,R,K]
var material := ShaderMaterial.new()
var beat := 0.
var red := false
var pop := 0.
var phase := 0
const Video = preload("res://scripts/video.gd")
var sign_id := -1
const PREVIEW := Course.PREVIEW
var seconds := 0.
var window := PREVIEW
var detail := ""
var flight := false
var mission := -10.

func _init():
	material.shader = preload("res://scripts/concert.gdshader")
	material.set_shader_parameter("props",preload("res://art/sabores.png"))
	material.set_shader_parameter("dance",preload("res://art/boogie.png"))
	material.set_shader_parameter("calls",preload("res://art/voces.png"))
	material.set_shader_parameter("blocks",preload("res://art/rotulos.png"))
	material.set_shader_parameter("band",preload("res://art/banda.png"))
	material.set_shader_parameter("bricks",preload("res://art/bricks.png"))
	material.set_shader_parameter("titles",preload("res://art/titles.png"))

func backdrop(g, c: Course):
	red = c.stage==5
	var t := c.score.song_time(g.track_time)
	beat = maxf(0,c.score.beat_at(t))
	phase = c.score.phrase(g.player.x)
	var cut := Video.shot(red,t)
	var head: int = cut[1]
	if not red and cut[2]<0 and cut[3]==1: head = phase%4
	var text := [0,1,2,4,3,8,13,5,12,9][phase%10] as int
	if red: text = [10,6,3,5,7,0,4,11][phase%8]
	mission = -10.
	if red:
		var x: float = g.player.x
		mission = (x-c.orbit.y)/1040. if x>=c.orbit.y else 5.*(x-c.orbit.y)/(c.orbit.y-c.orbit.x)
	material.set_shader_parameter("mission",mission)
	direct(g,c)
	if mission>=-5. and mission<6.1: sign_id = -1
	if c.pair_at(g.player.x).y>0.: sign_id = -1
	material.set_shader_parameter("height",clampf((c.line(g.player.upper).height(g.player.x)-g.player.y)/75.,0.,1.))
	var angle: float = c.line(g.player.upper).angle_at(g.player.x)
	material.set_shader_parameter("slope",smoothstep(.15,.83,angle))
	var braid := 0.
	if c.helix.y>0:
		braid = smoothstep(c.helix.x-300.,c.helix.x,g.player.x)*(1.-smoothstep(c.helix.y,c.helix.y+250.,g.player.x))
	material.set_shader_parameter("braid",braid)
	material.set_shader_parameter("wall",smoothstep(.42,.94,absf(sin(angle))))
	material.set_shader_parameter("age",t-cut[0])
	material.set_shader_parameter("shot",float(cut[3]))
	material.set_shader_parameter("lyric",float(cut[2]))
	var headline := sign_id
	if sign_id==24 and seconds>.58:
		headline = 32 if detail=="HUECO" else (33 if detail=="PÚAS" else 34)
	material.set_shader_parameter("sign_id",float(headline))
	material.set_shader_parameter("approach",clampf(1.-seconds/window,0.,1.))
	var caption := (12 if phase%2==0 else 10) if red else (12 if phase%3==2 else 9)
	if caption==text: caption = 0 if text==12 else 12
	var clearway := 0.
	for hole in c.gaps:
		if g.player.x<hole.x+hole.y+160:
			clearway = 1.-smoothstep(230.,980.,hole.x-g.player.x)
			break
	for mark in c.traps:
		if g.player.x<absi(mark)+180:
			clearway = maxf(clearway,1.-smoothstep(230.,980.,absi(mark)-g.player.x))
			break
	material.set_shader_parameter("clearway",maxf(.58 if sign_id>=0 else 0.,clearway))
	material.set_shader_parameter("caption",float(caption))
	g.sky.material = material
	material.set_shader_parameter("beat",beat)
	material.set_shader_parameter("section",float(phase))
	material.set_shader_parameter("word",float(text))
	material.set_shader_parameter("head",float(head))
	material.set_shader_parameter("red",red)
	material.set_shader_parameter("scroll",g.player.x)
	material.set_shader_parameter("kick",g.sound.kick())
	pop = .55*exp(-fposmod(beat,1.)*7.)+.45*g.sound.kick()

func missing(c: Course,x: float) -> bool:
	if c.in_flight(x) or (c.final_air(x) and x<c.length-36.): return true
	if c.on_secret(x):
		return x<c.secret.x+(c.secret.z if c.high else Course.CATCH_OFFSET)
	return c.gap_at(x)

func draw_linework(g,c: Course,lo: int,hi: int,color: Color,far: bool):
	var segment := PackedVector2Array()
	for x in range(lo,hi+4,4):
		var hole := missing(c,x)
		if hole or x==hi:
			if segment.size()>=2:
				g.draw_polyline(segment,W,19)
				g.draw_polyline(segment,K,15)
				g.draw_polyline(segment,color,10)
				g.draw_polyline(segment,Color(W,.77),2)
			segment.clear()
		if not hole: segment.append(c.point(x)-c.normal(x)*6.-g.cam)
	# Ribbing is stamped in arc space, so it remains rigid on a wall.
	for x in range(ceili(float(lo)/24)*24,hi,24):
		if missing(c,x): continue
		var point: Vector2 = c.point(x)-g.cam
		g.draw_set_transform(point,c.angle_at(x))
		var collar := c.roll(x)!=0
		if red and c.pair_at(x).y>0:
			g.rect(-12,1,24,10,W if c.high else R)
			g.draw_line(Vector2(-6,1),Vector2(6,11),K,4)
			g.rect(-9,2,7,2,R if c.high else W)
		elif red:
			g.rect(-11,1,22,10,R if posmod(x,48)==0 else W)
			for s in [-6,5]:
				g.draw_circle(Vector2(s+1,7),3,Color(K,.46))
				g.draw_circle(Vector2(s,6),3,W if collar else R)
				g.draw_circle(Vector2(s-1,5),1,W)
		elif c.on_helix(x):
			# Short oblique seams and a specular stripe in the lane colour.
			var dx := 4 if c.high else -4
			g.draw_line(Vector2(-dx,1),Vector2(dx,11),K,4)
			g.draw_line(Vector2(-dx+2,1),Vector2(dx+2,11),W,2)
			g.rect(-9,2,7,2,W)
			continue
		elif collar:
			for j in 3: g.rect(-10+j*7,1,6,10,PLATES[j])
		else:
			g.rect(-2,1,3,10,K)
			g.rect(-1,1,1,10,W)
		if far: g.rect(-6,4,12,4,K)
	g.draw_set_transform_matrix(Transform2D.IDENTITY)

func braid_crossings(g,c: Course,x: float):
	if c.helix.y<=0 or x<c.helix.x-440 or x>c.helix.y+440: return
	# Draw the bridge last, independent of which camera is watching.
	# Each successive crossover swaps which colour passes in front.
	for i in range(1,6):
		var mid := lerpf(c.helix.x,c.helix.y,i/6.)
		if absf(x-mid)>360: continue
		var rail: Course = c.line(i%2==1)
		var start := roundi(mid/4.)*4
		var color := (W if rail.high else R) if red else (M if rail.high else C)
		draw_linework(g,rail,start-36,start+36,color,false)
		for edge in [-28,28]:
			var at: int = start+edge
			g.draw_set_transform(rail.point(at)-g.cam,rail.angle_at(at))
			g.rect(-4,-2,8,16,K)
			g.rect(-2,-1,4,14,Y)
			g.draw_set_transform_matrix(Transform2D.IDENTITY)

func gate(g, c: Course, x: float):
	g.draw_set_transform(c.point(x)-g.cam,c.angle_at(x))
	var colors := RED if red else PLATES
	for i in 4:
		var col: Color = colors[i]
		var dx := i*10-15
		g.rect(dx-5,-99,10,99,K)
		g.rect(dx-4,-98,8,95,col)
		for j in 6:
			var y := fposmod(j*16+beat*42,88)-93
			g.rect(dx-2,y,4,6,W)
	g.slab(-42,-114,85,21,K)
	g.label(0,-107,"IGNICIÓN" if red else "CMYK",W,1,1,2)
	for j in 7:
		var p := Vector2(sin(j*2.7+beat)*27,-87+fposmod(beat*35+j*13,74))
		g.draw_circle(p,2+pop*2,colors[j%4])
	g.draw_set_transform_matrix(Transform2D.IDENTITY)

func chevron(g, pos: Vector2, height: float, color: Color):
	var pts := PackedVector2Array([pos+Vector2(-height,height),pos,pos+Vector2(height,height)])
	g.draw_polyline(pts,W,7)
	g.draw_polyline(pts,K,5)
	g.draw_polyline(pts,color,3)

func ignition(g,c: Course,start: float):
	# Stamp each tooth along the curve, all the way to the launch point.
	for j in 13:
		var x := start+6.+j*12.
		g.draw_set_transform(c.point(x)-g.cam,c.angle_at(x))
		var hot := posmod(j-int(beat*9),8)<3
		g.rect(-7,-3,14,20,K)
		g.rect(-6,-1,12,16,W if hot else Y)
		var tooth := PackedVector2Array([Vector2(-4,1),Vector2(3,7),Vector2(-4,13)])
		g.draw_polyline(tooth,R if red else M,4)
		g.rect(-6,16,12,3,C if not red else R)
	g.draw_set_transform_matrix(Transform2D.IDENTITY)
	var tip: Vector2 = c.point(start+152)-g.cam
	for i in 3:
		var p := tip+Vector2(7+i*14,-12-i*13-3*pop)
		chevron(g,p,8-i,Y)

func underpass(g,c: Course,x: float,lip: float):
	var lane: Course = c.line(true)
	var end := c.return_end(lip)
	var start := maxi(lip+4,floori(x/4)*4-712)
	var stop := mini(end,floori(x/4)*4+712)
	draw_linework(g,lane,start,stop,W if red else Y,false)
	# A tunnel of three moving hoops rises with the rescue rail.
	for j in 3:
		var at := lerpf(lip,end,.53+.11*j)
		if absf(x-at)>480: continue
		var point := lane.point(at)
		g.draw_set_transform(point-g.cam,lane.angle_at(at))
		var radius := 44.+5.*pop
		g.draw_arc(Vector2.ZERO,radius,-PI,0,36,K,11)
		g.draw_arc(Vector2.ZERO,radius,-PI,0,36,RED[j] if red else PLATES[j],6)
		for k in 5:
			var a := -PI*fposmod(k*.2+beat*.16,1.)
			g.draw_circle(Vector2.from_angle(a)*radius,2.4,Y)
	g.draw_set_transform_matrix(Transform2D.IDENTITY)

func road(g, c: Course):
	var x: float = g.player.x
	var chosen: Course = c.line(g.player.upper)
	var plates := RED if red else PLATES
	var main := R if red else (M if g.player.upper else C)
	if g.player.return_at>0:
		chosen = c
		main = R if red else C
		for drop in c.ramps:
			if c.return_end(drop.y)==g.player.return_at:
				underpass(g,c,x,drop.y)
				break
	var lip := c.secret.x
	if lip>0 and x>lip-712 and x<c.secret.y+712:
		var other: Course = c.line(not g.player.upper)
		var left := maxi(lip,floori(x/4)*4-712)
		var right := mini(c.secret.y,floori(x/4)*4+712)
		if other.high or x>lip+450:
			draw_linework(g,other,left,right,W,true)
		if absf(x-lip)<620:
			takeoff(g,c,lip)
			var ledge: Vector2 = c.line(true).point(lip+c.secret.z)-g.cam
			for i in 4:
				g.rect(ledge.x+i*12,ledge.y,12,16,K)
				g.rect(ledge.x+i*12+1,ledge.y+1,8,11,Y if i%2==0 else W)
				chevron(g,ledge+Vector2(7+i*12,-8-4*pop),6,Y)
		if x>lip+465 and not g.player.upper and x<lip+1400:
			var catch: Vector2 = c.point(lip+880)-g.cam
			for i in 3:
				g.draw_arc(catch,46+i*10+6*pop,-PI,0,24,[K,R,Y][i],6)
	for f in c.forks:
		if x<f.x-720 or x>f.y+720: continue
		var alt: Course = c.line(not g.player.upper)
		var lo := maxi(f.x,floori(x/4)*4-712)
		var hi := mini(f.y,floori(x/4)*4+712)
		draw_linework(g,alt,lo,hi,W if red else (C if g.player.upper else M),true)
		if f.z!=3. and absf(x-f.x)<550 and x<f.x+50:
			var start: Vector2 = c.point(f.x)-g.cam
			g.slab(start.x-48,start.y-91,96,19,K)
			g.label(start.x,start.y-85,"SALTA IZQ." if f.z==2 else "SALTO / ALTA",W,1,1)
			for i in 3: chevron(g,start-Vector2(0,27+i*14),8,M if not red else R)
		if absf(x-f.y)<530 and f.z!=3.:
			var p: Vector2 = c.point(f.y)-g.cam
			g.draw_arc(p,40,0,TAU,32,W,7)
			g.draw_arc(p,40,0,TAU,32,K,3)
	if c.booster.y>0.:
		if absf(x-c.booster.y)<720.: ignition(g,c,c.booster.y-152.)
		# Teal teeth show that the entire runway will carry the rider.
		for k in range(maxi(0,floori((x-c.booster.x-530.)/56.)),ceili((x-c.booster.x+530.)/56.)):
			var at := c.booster.x+56.*k
			if at>=c.booster.y-152.: break
			g.draw_set_transform(c.point(at)-g.cam,c.angle_at(at))
			g.rect(-9,-1,22,14,K)
			for j in 2:
				var p := Vector2(-7+9*j,0)
				g.draw_polyline(PackedVector2Array([p,p+Vector2(7,6),p+Vector2(0,12)]),Color("00ffdb") if j==0 else W,3)
		g.draw_set_transform_matrix(Transform2D.IDENTITY)
	for gx in c.portals:
		if absf(x-gx)<580: gate(g,c,gx)
	draw_linework(g,chosen,floori(x/4)*4-696,floori(x/4)*4+728,main,false)
	# Print a metronome on the tube. Every fourth notch is a downbeat.
	var marks := c.score.markers
	for i in range(maxi(0,marks.bsearch(x-530)),mini(marks.size(),marks.bsearch(x+565))):
		var gx: float = marks[i]
		if missing(chosen,gx) or c.on_helix(gx): continue
		g.draw_set_transform(chosen.point(gx)-g.cam,chosen.angle_at(gx))
		g.rect(-4,-2,8,17,K)
		g.rect(-2,-1,4,15,Y if i%4==0 else W)
		if i%4==0:
			for j in 4: g.rect(-6+j*3,17,3,5+5*pop,plates[j])
	g.draw_set_transform_matrix(Transform2D.IDENTITY)
	braid_crossings(g,c,x)
	for h in c.gaps:
		if x<h.x-640 or x>h.x+h.y+640: continue
		if g.player.return_at>0 and c.is_lip(h.x): continue
		var launch := c.is_lip(h.x)
		var span: float = c.score.cap(h.x)*(1.70 if not red else 1.62) if launch else h.y
		for i in 21:
			var t := i/20.
			var p: Vector2 = c.point(h.x+t*span)-g.cam-Vector2(0,10+((274 if not red else 247) if launch else (114 if h.y>c.score.cap(h.x)*.75 else 78))*4*t*(1-t))
			g.draw_circle(p,4,W)
			g.draw_circle(p,3.3,K)
			g.draw_circle(p,2,plates[i%3])
		if h.y<c.score.cap(h.x)*.75: takeoff(g,c,h.x)
	for hazard in c.traps:
		if absf(x-absi(hazard))<600: takeoff(g,c,absi(hazard))
	g.draw_set_transform_matrix(Transform2D.IDENTITY)

func takeoff(g,c: Course,at: float):
	var unit := c.score.cap(at)
	var pos: Vector2 = c.point(at)-g.cam
	for i in 4:
		var p := pos-Vector2(unit*(.32-.065*i),14)
		chevron(g,p,7,Y if red else M)
		g.rect(p.x-4,p.y+16,8,8,K)
		g.rect(p.x-3,p.y+17,6,6,Y)
	for j in 3: chevron(g,pos-Vector2(0,35+13*j+3*pop),8,R)

func direct(g,c: Course):
	var x: float = g.player.x
	var v := maxf(270.,g.player.vx)
	sign_id = -1
	seconds = PREVIEW
	window = PREVIEW
	flight = false
	if g.player.dropping or g.player.vx<0: return
	if x<c.secret.x and c.secret.x-x<v*seconds:
		sign_id = 24
		seconds = (c.secret.x-x)/v
		detail = "HUECO"
	else: detail = ""
	for gx in c.springs:
		if gx>x and gx-x<v*seconds:
			sign_id = 25
			detail = "¡DEJA QUE TE LANCE, PANA!"
			seconds = (gx-x)/v
			break
	for h in c.gaps:
		var dx: float = h.x-x
		if dx<=0: continue
		if c.is_lip(h.x):
			if dx<v*seconds:
				seconds = dx/v
				sign_id = 26
				detail = "¡PÚYALO QUE VA EN BAJADA!"
		elif dx<v*seconds and h.y<c.score.cap(h.x)*.75:
			seconds = dx/v
			sign_id = 24
			detail = "HUECO"
		break
	for mark in c.traps:
		var dx := absi(mark)-x
		if dx>0 and dx<v*seconds:
			seconds = dx/v
			sign_id = 24
			detail = "PÚAS" if mark<0 else "JARABE"
			break
	for f in c.forks:
		if not c.on_secret(x) and x<f.x and f.x-x<v*seconds:
			sign_id = 28
			seconds = (f.x-x)/v
			detail = "BRINCA IZQ / SIGUE DER" if f.z==2 else "BRINCA ARRIBA / SIGUE ABAJO"
			if f.z==3.:
				sign_id = 41
				detail = "¡DOS VÍAS, TÚ DALE!"
	flight = g.player.big_air and not g.player.grounded and g.player.fall<=0
	# Fit three pulses between successive decisions, even in a short combo.
	if sign_id>=0:
		var target := x+v*seconds
		var previous := 0.
		for event in c.traps:
			if absi(event)<=x: previous = maxf(previous,absi(event))
		for hole in c.gaps:
			if hole.x<=x: previous = maxf(previous,hole.x)
		for spring in c.springs:
			if spring<=x: previous = maxf(previous,spring)
		for branch in c.forks:
			if branch.x<=x: previous = maxf(previous,branch.x)
		window = clampf((target-previous)/v,.42,PREVIEW)
		return
	if flight or g.player.runout>0:
		sign_id = 27 if flight else 35
		seconds = PREVIEW-g.player.airtime if flight else .38+g.player.runout
		detail = "VUELO LIBRE" if flight else "ZONA SEGURA"
	elif sign_id<0:
		for drop in c.ramps:
			if x>drop.x and x<drop.y and g.player.grounded and x-drop.x<v*PREVIEW:
				sign_id = 39
				seconds = PREVIEW-(x-drop.x)/v
				detail = "¡A FONDO!"
		for span in c.twists:
			if 0<span.x-x and span.x-x<v*PREVIEW and absf(span.z)==180:
				sign_id = 29
				seconds = (span.x-x)/v
				detail = "¡NO SUELTES LA CHOLA!"
				break
		for jet in c.jets:
			if jet>88 and 0.<x-jet and x-jet<v*PREVIEW and sign_id<0 and g.player.grounded and not c.roll(x):
				sign_id = 30
				seconds = PREVIEW-(x-jet)/v
				detail = "¡A FONDO!"
				break
		if sign_id==30:
			# Never tell the rider to coast through a decision or a hazard.
			for h in c.gaps:
				if x<h.x and h.x-x<2.1*v and not c.is_lip(h.x): sign_id = -1
			for danger in c.traps:
				if x<absi(danger) and absi(danger)-x<2.1*v: sign_id = -1
			for f in c.forks:
				if x<f.x and f.x-x<2.1*v: sign_id = -1
		if sign_id==30:
			sign_id = [30,36,37,38][phase%4]
		if x>c.length-PREVIEW*v and x<c.length:
			sign_id = 31
			seconds = (c.length-x)/v
			detail = "¡A FONDO!"

	if c.ignition(x):
		sign_id = 40 if not c.final_air(x) else 31
		seconds = maxf(0.,((c.length if c.final_air(x) else c.booster.y)-x)/v)
		window = 3.1
	elif sign_id<0 or sign_id in [30,36,37,38]:
		for wave in c.waves:
			if wave.x>x+v: break
			if wave.z>0 and wave.x-x<v and x<wave.x+wave.y*.32:
				sign_id = 39
				window = 1.+wave.y*.32/v
				seconds = (wave.x+wave.y*.32-x)/v
				break

func cue(g,_c: Course):
	if mission>=-5. and mission<6.:
		var countdown := mission<0.
		var left := -mission if countdown else 6.-mission
		var accent := W if countdown else Color("00ffdb")
		var width := 112. if countdown else 96.
		var anchor := 81. if countdown else 400.
		g.slab(anchor-width*.5-3,63,width+6,75,W,5)
		g.slab(anchor-width*.5,65,width,71,K,5)
		g.label(anchor,72,"DESPEGUE" if countdown else "AIR TIME",accent,1,1,2)
		if countdown:
			g.title(anchor,84,str(ceili(left)),W,5)
			g.label(anchor,124,"GRIND  /  "+("B" if g.pad else ("L" if g.focus>=0 and g.field[g.focus].device==-2 else "C")),W,1,1)
		else:
			g.title(anchor,87,"%04.1f"%left,accent,3)
			for i in 12:
				g.rect(anchor-36+i*6,117,4,8,accent if left*2>i else Color("423946"))
			if mission<1.3:
				g.slab(134,40,208,34,K,8)
				g.title(238,46,"¡A VOLAR!",W,3)
		if countdown and left>2.:
			g.slab(102,209,276,19,K)
			g.label(240,215,"¡PÚYALO QUE VA EN BAJADA!",Color("00ffdb"),1,1,2)
		elif not countdown and left>1. and left<4.8:
			g.slab(122,201,236,23,K)
			g.label(240,209,"¡LÚCETE CON LOS TRUCOS, MI PANA!",Color("00ffdb"),1,1,1)
		return
	if _c.final_air(g.player.x) and g.player.finish<0:
		var time_left: float = maxf(0.,_c.length-g.player.x)/_c.score.cap(g.player.x)
		g.slab(341,83,118,43,K)
		g.label(400,89,"PA' LA META",W,1,1,1)
		g.title(400,102,"%.2f"%time_left,Color("00ffdb"),2)
		return
	if _c.pair_at(g.player.x).y>0.:
		var pair := _c.pair_at(g.player.x)
		if _c.pair_mix(g.player.x)>.95 and g.player.x<pair.x+g.player.vx*2.7:
			g.slab(178,124,251,20,K)
			g.label(303,131,"¡LÚCETE CON LOS TRUCOS, MI PANA!",Color("00ffdb"),1,1,1)
		return
	if sign_id<0: return
	var y := 181 if g.touch else 225
	if sign_id in [30,31,35,36,37,38,40]: return
	if sign_id==27: detail = "¡HAZ TRUCOS AHORA, MI PANA!"
	if sign_id==39: detail = "¡PÚYALO QUE VA EN BAJADA!"
	if sign_id!=24:
		g.slab(133,y-4,214,15,K)
		g.label(240,y,detail,Y if sign_id in [25,26] else W,1,1)
		return
	# The moving note meets the gold bracket 210 ms before the edge.
	var hit := absf(seconds-.21)<=.105
	g.slab(132,y-5,216,16,K)
	g.label(144,y,detail,Y)
	g.rect(207,y+2,126,3,W)
	g.rect(215,y-3,21,13,Y)
	g.rect(223,y-4,4,15,K)
	var px := 207+minf(seconds,.43)*88+maxf(0.,seconds-.43)*46
	g.draw_circle(Vector2(px,y+3),7,W)
	g.draw_circle(Vector2(px,y+3),5,C if hit else M)
	if hit:
		g.rect(265,y-2,46,12,Y)
		g.label(288,y,"¡YA!",K,1,1)
