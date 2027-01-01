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

func place(c: Course, x: float, device: int) -> Pilot:
	var p := Pilot.new(device,1,1,0)
	var r := p.r
	r.x = x
	r.y = c.height(x)
	r.vx = c.score.cap(x) if c.score else Racer.BLAST
	r.jet = c.jets.bsearch(x)
	r.cherry = c.fruit.bsearch(x)
	r.spring = c.springs.bsearch(x)
	while r.gap<c.gaps.size() and c.gaps[r.gap].x<x: r.gap+=1
	while r.trap<c.traps.size() and absi(c.traps[r.trap])<x: r.trap+=1
	while r.twist_index<c.twists.size() and c.twists[r.twist_index].x+absf(c.twists[r.twist_index].y)<x: r.twist_index+=1
	while r.fork<c.forks.size() and c.forks[r.fork].y<x: r.fork+=1
	p.drive = 1
	return p

func step(p: Pilot,c: Course,bits: int,n: int):
	p.edges |= bits & ~p.held
	p.held = bits
	for i in n: p.simulate(c,DT,i*DT)

func sweep(p: Pilot,c: Course,up: int):
	step(p,c,512,6)
	step(p,c,0,4)
	step(p,c,up,1)
	step(p,c,2,18)

func _init():
	var c := Course.new(4)
	for up in [128,Pilot.STICK_UP]:
		var p := place(c,350,0)
		step(p,c,6,3)
		sweep(p,c,up)
		check(p.r.shake>0 and not p.r.shake_field and p.r.vx<500,"Air brake")
		check(p.r.trick==-1 and p.r.queued==-1 and p.r.rollout==0,"Sweep ate both directions")
		check(p.r.sequence==[Racer.SHAKE_ID],"Aerial style")
		step(p,c,10,5)
		step(p,c,2,90)
		check(p.r.best_chain>=2 and p.r.stun==0,"Front + Shake")
	for device in [-1,-2]:
		var p := place(c,350,device)
		step(p,c,6,18)
		check(p.r.shake==0 and not p.r.grounded,"Tap remains jump")
		step(p,c,6,12)
		check(p.r.shake>0 and not p.r.shake_field,"Held keyboard jump triggers brake")
		step(p,c,6,170)
		check(p.r.shake_cd==0 and p.r.shake==0,"Only one activation per hold")
		step(p,c,2,3)
		step(p,c,6,29)
		check(p.r.shake>0,"Release rearms hold")
	# Jump hold and the last input of a Cabina Flip can coincide.
	var combo := place(c,350,-1)
	step(combo,c,6,16)
	step(combo,c,516,5)
	step(combo,c,518,5)
	step(combo,c,1030,1)
	check(combo.r.shake>0 and combo.r.cabin>0,"Keyboard Shake with Cabina Flip")
	var plain := place(c,350,0)
	step(plain,c,6,34)
	check(plain.r.shake==0,"Holding gamepad A is still jump")
	var down := place(c,350,0)
	step(down,c,4,1)
	step(down,c,512,5)
	step(down,c,0,34)
	check(down.r.trick==7 and down.r.shake==0,"Single down still spins")
	var roll := place(c,350,0)
	step(roll,c,130,2)
	check(roll.r.rollout>0 and roll.r.shake==0,"Single up still rolls")
	var roof := -1.
	for x in range(0,int(c.length),16):
		if c.ceiling(x) and c.ceiling(x+240):
			roof = x
			break
	check(roof>0,"Ceiling section")
	for x in [c.twists[0].x+35.,c.forks[3].x+650.,roof]:
		var p := place(c,x,0)
		var base := p.r.vx
		step(p,c,6,2)
		sweep(p,c,128)
		check(p.r.shake_field and p.r.vx>=base*1.15,"Magnetic boost at %s"%x)
		var snap := PackedFloat32Array()
		p.append_state(snap)
		var peer := Pilot.new(-1,2,0,1)
		peer.receive(snap,0,c)
		check(snap.size()==Pilot.STRIDE and peer.r.shake_field and absf(peer.r.shake-p.r.shake)<.001 and absf(peer.r.vx-p.r.vx)<.01,"Remote boost")
	var classic := Course.new(0)
	var fast := place(classic,classic.twists[0].x+20,0)
	sweep(fast,classic,Pilot.STICK_UP)
	check(fast.r.grounded and fast.r.vx>Racer.BLAST,"Classic grounded helix")
	step(fast,classic,2,95)
	check(fast.r.vx<=Racer.BLAST and fast.r.shake==0,"Boost expires")
	for course in [c,Course.new(5)]:
		for ramp in course.ramps:
			var p := place(course,ramp.y-70,-1)
			step(p,course,2,14)
			check(p.r.launch_lock,"Auto takeoff")
			step(p,course,6,180)
			step(p,course,2,70)
			check(p.r.grounded and p.r.falls==0 and p.r.return_at<=0,"Aerial brake keeps clean jump safe")
	print("Shake failures ",failures)
	quit(1 if failures else 0)
