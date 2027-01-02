extends SceneTree

const Pilot = preload("res://scripts/pilot.gd")
const Course = preload("res://scripts/course.gd")
const Racer = preload("res://scripts/racer.gd")
const Replay = preload("res://scripts/replay.gd")
const DT := 1./120.
var failures := 0

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)

func step(p: Pilot,c: Course,bits: int,n:=1):
	p.edges |= bits & ~p.held
	p.held = bits
	for i in n: p.simulate(c,DT,i*DT)

func start(c: Course,x:=340.) -> Pilot:
	var p := Pilot.new(0,1,1,0)
	p.r.x = x
	p.r.y = c.height(x)
	p.r.vx = c.score.cap(x)
	p.r.jet = c.jets.bsearch(x)
	p.r.cherry = c.fruit.bsearch(x)
	p.drive = 1
	return p

func _init():
	var c := Course.new(4)
	check(Pilot.PAD[2]==JOY_BUTTON_A and Pilot.PAD[5]==JOY_BUTTON_B,"Jump / grind bindings")
	check(Replay.SIZE==4+2*Replay.VALUES.size(),"Replay stride")
	for id in 4:
		var p := start(c)
		var button := 1024 if id in [1,2] else 64
		if id>=2: button |= 512
		step(p,c,button|6,18)
		check(p.r.cabin>0 and p.r.throw_kind==id,"Throw %d"%id)
		var tape := PackedByteArray()
		var ghost := Racer.new()
		check(not Replay.read(tape,0,ghost),"Position-only replay")
		Replay.write(tape,p.r)
		check(Replay.read(tape,0,ghost) and ghost.throw_kind==id and absf(ghost.cabin-p.r.cabin)<.001 and not ghost.grounded,"Ghost throw")
		step(p,c,2,75)
		check(p.r.charge>0 and p.r.heat>0 and p.r.vx>c.score.cap(p.r.x) and p.r.stun==0,"Speed beyond music cap")
		check(p.r.trick<0 and p.r.queued<0,"No stray 360")
	var grind := start(c,c.twists[0].x+25)
	step(grind,c,34,60)
	check(grind.r.grinding and grind.r.charge>=6 and grind.r.vx>c.score.cap(grind.r.x),"Rail grind")
	step(grind,c,34|1024)
	check(grind.r.spin>0 and grind.r.grinding,"Counterspin on grind")
	step(grind,c,38)
	check(grind.r.grinding and not grind.r.grounded,"Jump keeps wheel folded")
	for side in [1,2]:
		for button in [64,1024]:
			var p := start(c)
			for i in 12: p.r.reward(i%2,9)
			step(p,c,512,6)
			step(p,c,512|side,7)
			step(p,c,side,4)
			step(p,c,side|button,1)
			step(p,c,2,23)
			check(p.r.full_power and p.r.spent and p.r.charge==0 and p.r.nitro>0 and p.r.vx>=c.score.cap(p.r.x)*1.31,"Full nitro")
			var packet := PackedFloat32Array()
			p.append_state(packet)
			var client := Pilot.new(-1,2,0,0)
			client.receive(packet,0,c)
			check(client.r.spent and client.r.full_power and absf(client.r.nitro-p.r.nitro)<.01 and absf(client.r.vx-p.r.vx)<.1,"Boost over LAN")
			step(p,c,2,400)
			for i in 12: p.r.reward(i%2,9)
			check(p.r.spent and p.r.charge==0 and p.r.nitro==0,"Once per race")
	var alt := start(c)
	alt.r.charge = 100
	step(alt,c,512,6)
	step(alt,c,128,5)
	check(not alt.r.spent and alt.r.shake>0,"Shake alone saves nitro")
	step(alt,c,66,21)
	check(alt.r.spent and not alt.r.full_power and is_equal_approx(alt.r.gain(),1.22),"Quick nitro")
	var safe := start(c)
	safe.r.charge = 100
	step(safe,c,514,8)
	step(safe,c,66)
	check(not safe.r.spent and safe.r.cabin>0,"Drive + down is not a quarter circle")
	var trick := start(c)
	step(trick,c,6|64|1024)
	check(trick.r.throw_kind==Racer.Throw.TRE360 and trick.r.cabin>0,"360 flip chord")
	print("Freestyle failures ",failures)
	quit(1 if failures else 0)
