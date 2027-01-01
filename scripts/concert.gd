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

func _init():
	material.shader = preload("res://scripts/concert.gdshader")
	material.set_shader_parameter("band",preload("res://art/banda.png"))
	material.set_shader_parameter("bricks",preload("res://art/bricks.png"))
	material.set_shader_parameter("titles",preload("res://art/titles.png"))

func backdrop(g, c: Course):
	red = c.stage==5
	beat = maxf(0,c.score.beat_at(fposmod(g.track_time,126.72 if red else 283.992)))
	phase = c.score.phrase(g.player.x)
	var name: String = c.score.phrases[phase]
	var head := [0,1,3,2,0,3,1,2][phase%8] as int
	var text := [0,1,2,4,3,8,13,5,12,9][phase%10] as int
	if red:
		head = [0,1,3,5,4,2,0,3,1,2,4,0,5][phase%13]
		text = [10,6,3,5,7,0,4,11][phase%8]
	if name=="fork": text = 14
	if name=="flight": text = 5
	if name in ["break","dance"]: text = 15
	if name=="finale": text = 11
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
	material.set_shader_parameter("clearway",clearway)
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

func draw_linework(g,c: Course,lo: int,hi: int,color: Color,far: bool):
	var segment := PackedVector2Array()
	for x in range(lo,hi+4,4):
		var hole := c.gap_at(x)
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
		if c.gap_at(x): continue
		var point: Vector2 = c.point(x)-g.cam
		g.draw_set_transform(point,c.angle_at(x))
		var collar := c.roll(x)!=0
		if red:
			g.rect(-11,1,22,10,R if posmod(x,48)==0 else W)
			for s in [-6,5]:
				g.draw_circle(Vector2(s+1,7),3,Color(K,.46))
				g.draw_circle(Vector2(s,6),3,W if collar else R)
				g.draw_circle(Vector2(s-1,5),1,W)
		elif collar:
			for j in 3: g.rect(-10+j*7,1,6,10,PLATES[j])
		else:
			g.rect(-2,1,3,10,K)
			g.rect(-1,1,1,10,W)
		if far: g.rect(-6,4,12,4,K)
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

func road(g, c: Course):
	var x: float = g.player.x
	var chosen: Course = c.line(g.player.upper)
	var plates := RED if red else PLATES
	var main := R if red else (M if g.player.upper else C)
	for f in c.forks:
		if x<f.x-720 or x>f.y+720: continue
		var alt: Course = c.line(not g.player.upper)
		var lo := maxi(f.x,floori(x/4)*4-712)
		var hi := mini(f.y,floori(x/4)*4+712)
		draw_linework(g,alt,lo,hi,W if red else (C if g.player.upper else M),true)
		if absf(x-f.x)<550 and x<f.x+50:
			var start: Vector2 = c.point(f.x)-g.cam
			g.slab(start.x-48,start.y-91,96,19,K)
			g.label(start.x,start.y-85,"SALTO / ALTA",W,1,1)
			for i in 3: chevron(g,start-Vector2(0,27+i*14),8,M if not red else R)
		if absf(x-f.y)<530:
			var p: Vector2 = c.point(f.y)-g.cam
			g.draw_arc(p,40,0,TAU,32,W,7)
			g.draw_arc(p,40,0,TAU,32,K,3)
	for gx in c.portals:
		if absf(x-gx)<580: gate(g,c,gx)
	draw_linework(g,chosen,floori(x/4)*4-696,floori(x/4)*4+728,main,false)
	# Print a metronome on the tube. Every fourth notch is a downbeat.
	var marks := c.score.markers
	for i in range(maxi(0,marks.bsearch(x-530)),mini(marks.size(),marks.bsearch(x+565))):
		var gx: float = marks[i]
		if c.gap_at(gx): continue
		g.draw_set_transform(chosen.point(gx)-g.cam,chosen.angle_at(gx))
		g.rect(-4,-2,8,17,K)
		g.rect(-2,-1,4,15,Y if i%4==0 else W)
		if i%4==0:
			for j in 4: g.rect(-6+j*3,17,3,5+5*pop,plates[j])
	g.draw_set_transform_matrix(Transform2D.IDENTITY)
	for h in c.gaps:
		if x<h.x-640 or x>h.x+h.y+640: continue
		for i in 19:
			var t := i/18.
			var p: Vector2 = c.point(h.x+t*h.y)-g.cam-Vector2(0,10+(114 if h.y>c.score.cap(h.x)*.75 else 78)*4*t*(1-t))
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
		chevron(g,p,7,R if red else M)
		g.rect(p.x-4,p.y+16,8,8,K)
		g.rect(p.x-3,p.y+17,6,6,Y)
	for j in 3: chevron(g,pos-Vector2(0,35+13*j+3*pop),8,R)

func cue(g,c: Course):
	# A shrinking runway gives advance notice before a gap enters the camera.
	var x: float = g.player.x
	var distance := 1.e6
	var symbol := ""
	for h in c.gaps:
		if h.x>x:
			distance = h.x-x
			symbol = "MUELLE" if h.y>c.score.cap(h.x)*.75 else "AIRE"
			break
	for hazard in c.traps:
		if absi(hazard)>x:
			if absi(hazard)-x<distance:
				distance = absi(hazard)-x
				symbol = "!"
			break
	for f in c.forks:
		if x<f.x and f.x-x<distance:
			distance = f.x-x
			symbol = "BIFURCACIÓN"
	var seconds := distance/maxf(270.,g.player.vx)
	if seconds>1.3: return
	var y := 181 if g.touch else 208
	g.slab(152,y,176,23,K)
	if symbol=="BIFURCACIÓN":
		g.label(240,y+8,"SALTA ARRIBA / SIGUE ABAJO",W,1,1)
	elif symbol=="MUELLE":
		g.label(240,y+8,"MUELLE   /   PREPARA TRUCO",Y,1,1)
	else:
		g.label(164,y+8,symbol,W)
		g.rect(198,y+9,116,6,R)
		g.rect(198,y+9,38,6,Y)
		g.rect(198+88*seconds,y+5,4,14,W)
		chevron(g,Vector2(212,y+7),6,M)
