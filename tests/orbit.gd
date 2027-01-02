extends SceneTree
const Racer = preload("res://scripts/racer.gd")
const Course = preload("res://scripts/course.gd")
const Replay = preload("res://scripts/replay.gd")
const Pilot = preload("res://scripts/pilot.gd")
const DT := 1./120.
var failures := 0

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)

func advance(p: Pilot, c: Course, bits: int, frames:=1):
	p.edges |= bits & ~p.held
	p.held = bits
	for frame in frames: p.simulate(c,DT,frame*DT)

func start(c: Course, x: float) -> Pilot:
	var p := Pilot.new(0,1,1,0)
	var r := p.r
	p.drive = 1
	r.x = x
	r.vx = c.score.cap(x)
	r.y = c.height(x)
	r.jet = c.jets.bsearch(x)
	r.cherry = c.fruit.bsearch(x)
	r.spring = c.springs.bsearch(x)
	while r.fork<c.forks.size() and c.forks[r.fork].y<x: r.fork+=1
	while r.gap<c.gaps.size() and c.gaps[r.gap].x<x: r.gap+=1
	while r.twist_index<c.twists.size() and c.twists[r.twist_index].x<x: r.twist_index+=1
	return p

func _init():
	var c := Course.new(5)
	print("Rock forks ",c.forks.size()," screw count ",c.twists.size())
	check(c.traps.is_empty() and c.pairs.size()==2,"Two automatic pairs")
	for pair in c.pairs:
		var low := start(c,pair.x-180.)
		var high := start(c,pair.x-180.)
		low.r.top_lane = false
		for i in 2000:
			advance(low,c,2)
			advance(high,c,2)
			var x := low.r.x
			if x>=pair.y+40.: break
			if x>=pair.x+755 and x<pair.y-755:
				check(high.r.upper and not low.r.upper,"Fixed assignment")
				check(c.alternate.roll(x)==PI and c.roll(x)==0.,"Opposing rails")
				check(low.r.y-high.r.y>166 and absf(high.r.x-x)<.01,"Clearance and equal pace")
		check(not low.r.upper and not high.r.upper and low.r.x>=pair.y,"Rejoin")
	var flat := start(c,c.score.at(241))
	advance(flat,c,34,120)
	check(flat.r.vx<170 and flat.r.fold>.99,"Flat grind friction")
	advance(flat,c,2,28)
	check(flat.r.fold==0. and flat.r.vx>170,"Unfold and accelerate")
	for keys in [2,34,6,38]:
		var p := start(c,c.score.at(241))
		advance(p,c,keys|1024,5)
		advance(p,c,keys|64)
		check(p.r.throw_kind==Racer.Throw.TRE360 and p.r.cabin>0,"Staggered 360")
		advance(p,c,keys,14)
		advance(p,c,keys|64|1024)
		check(p.r.throw_kind==Racer.Throw.TRE720 and p.r.cabin>Racer.CABIN_TIME,"Second revolution")
		var tape := PackedByteArray()
		Replay.write(tape,p.r)
		var ghost := Racer.new()
		Replay.read(tape,0,ghost)
		var net := PackedFloat32Array()
		p.append_state(net)
		var peer := Pilot.new(0,2,0,0)
		peer.receive(net,0,c)
		check(ghost.throw_kind==5 and peer.r.throw_kind==5 and absf(peer.r.fold-p.r.fold)<.01,"Replay and network 720")
		advance(p,c,2,170)
		check(p.r.cabin==0 and p.r.points>=1600,"Combo scores")
	for grind in [false,true]:
		var p := start(c,c.orbit.x+16.)
		var air := 0
		var peak := 0.
		for i in 1680:
			if p.r.x>=c.orbit.z: break
			advance(p,c,34 if grind else 2)
			peak = maxf(peak,p.r.vx)
			if c.in_flight(p.r.x): air+=1
		print("Flight ",air*DT," peak ",peak*.36)
		check(absi(air-720)<=1 and p.r.grounded and p.r.falls==0,"Six second safe flight")
		if grind: check(peak>1700 and p.r.no_hands,"Grind power and air trick")
	for inputs in [0,1,2,34,38]:
		var p := start(c,c.booster.x+8.)
		p.r.vx = 0.
		var flight := 0.
		for i in 860:
			if p.r.finish>=0: break
			advance(p,c,inputs)
			if c.final_air(p.r.x): flight+=DT
		check(p.r.finish>=0 and not p.r.grounded and p.r.falls==0 and p.r.y<c.height(c.length)-50.,"Flying finish")
		check(flight>2.32 and flight<2.48,"Room for three tricks")
	var funk := Course.new(4)
	for ramp in funk.ramps:
		var p := start(funk,ramp.x+100.)
		for i in 1700:
			advance(p,funk,34 if p.r.x<ramp.y else 2)
			if p.r.x>=ramp.y: break
		check(p.r.launch_lock and p.r.vx>1.45*funk.score.cap(ramp.y),"Funk grind launch")
		advance(p,funk,2,240)
		check(p.r.grounded and p.r.falls==0,"Funk landing")
	print("Orbit failures ",failures)
	quit(1 if failures else 0)
