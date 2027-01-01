extends SceneTree

const Pilot = preload("res://scripts/pilot.gd")
const Course = preload("res://scripts/course.gd")
const Racer = preload("res://scripts/racer.gd")
const DT := 1./120.
var failures := 0

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)

func gesture(c: Course, direction: int, mode: int):
	var p := Pilot.new(0,1,1,0)
	var side := 1 if direction<0 else 2
	var r := p.r
	r.x = 340 if mode!=2 else c.twists[0].x+absf(c.twists[0].y)*.38
	r.y = c.height(r.x)
	r.vx = 500
	r.cooldown = 1.
	p.held = 1 if c.direction(r.x)<0 else 2
	p.edges = 4 if mode==1 else 0
	p.simulate(c,DT,0.)
	for bits in [512,512|side,side]:
		p.held = bits
		if bits==side: p.edges = 1024
		for i in 5: p.simulate(c,DT,i*DT)
	check(r.cabin>0 and r.cabin_dir==direction and r.spin<=0 and r.cork<=0,"Quarter circle + X")
	check(r.cooldown>0 and r.cabin_cd>2 and r.vx>=500,"Independent cooldown and momentum")
	if mode==1: check(not r.grounded,"Air flip")
	if mode==2: check(c.roll(r.x)!=0 and r.grounded,"Screw flip")
	var buf := PackedFloat32Array()
	p.append_state(buf)
	var remote := Pilot.new(-1,2,1,0)
	remote.receive(buf,0,c)
	check(remote.r.cabin_dir==direction and absf(remote.r.cabin-r.cabin)<.001 and buf.size()==Pilot.STRIDE,"LAN animation")
	var before := r.points
	p.held = 1 if c.direction(r.x)<0 else 2
	for i in 90: p.simulate(c,DT,i*DT)
	check(r.cabin==0 and r.points>=before+550 and r.stun<=0,"Reattachment")
	r.cabin_flip(-direction)
	check(r.cabin==0,"No repeat during cooldown")

func _init():
	var c := Course.new(4)
	for side in [-1,1]:
		for mode in 3: gesture(c,side,mode)
	var p := Pilot.new(0,1,0,0)
	p.edges = 1024
	p.simulate(c,DT,0.)
	check(p.r.spin>0 and p.r.cabin==0,"Plain X remains counterspin")
	print("Cabina failures ",failures)
	quit(1 if failures else 0)
