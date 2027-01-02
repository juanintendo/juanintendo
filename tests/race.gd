extends SceneTree

const Racer = preload("res://scripts/racer.gd")
const Course = preload("res://scripts/course.gd")
const DT := 1.0/120.0

var failures := 0

func check(ok: bool, what: String):
	if not ok:
		failures += 1
		push_error(what)

func simulate(stage: int, style: String) -> float:
	var course := Course.new(stage)
	var r := Racer.new()
	r.ai = style=="cpu"
	var crashes := 0
	var boosts := 0
	for i in 35000:
		var jump := false
		var action := -1
		if style in ["jump","combo","expert"]:
			if r.gap<course.gaps.size() and course.gaps[r.gap].x-r.x<22 and r.grounded:
				jump = true
			if r.trap<course.traps.size() and absi(course.traps[r.trap])-r.x<64 and r.grounded:
				jump = true
			if r.twist_index<course.twists.size():
				var span: Vector4 = course.twists[r.twist_index]
				if absf(r.x-span.x-absf(span.y)*.5)<6: jump = true
		if style in ["jump","combo","expert"]:
			if r.cherry<course.fruit.size():
				var dx: float = course.fruit[r.cherry]-r.x
				jump = jump or (r.grounded and dx>0 and dx<.28*r.vx)
			if style=="expert" and r.grounded and r.chain_time<.65:
				jump = true
			if style in ["combo","expert"] and not r.grounded and r.trick<0:
				# On a bank the surface may arrive well before the jump apex.
				var next := 0 if r.sequence.is_empty() else 2
				var dt: float = Racer.DURATIONS[next]
				var landing := course.height(r.x+r.vx*dt)
				if r.sequence.size()<2 and r.y+r.vy*dt+.5*Racer.GRAVITY*dt*dt<landing-8:
					action = next
		r.tick(DT,course,i*DT,1.0,jump,action)
		if "crash" in r.events: crashes+=1
		if "boost" in r.events: boosts+=1
		check(not r.grounded or is_equal_approx(r.y,course.height(r.x)),"Below road")
		check(r.vx>=0 and r.vx<=r.limit+.001 and r.limit<=Racer.BLAST*1.065+.001,"Exceeded trick speed cap")
		if r.finish>=0:
			break
	check(r.finish>0 and r.x>=course.length, "Unfinished: "+style)
	if style=="flat":
		check(r.rolls==course.twists.size() and r.rolls==boosts,"Complete all chrome sections on the ground")
		check(r.falls==course.gaps.size()-1 and r.jets_hit==course.jets.size(),"Gaps and accelerators")
	if style=="jump":
		check(r.picked>2,"Catch cherries above the lane")
	if style=="combo":
		check(r.best_chain>=2 and boosts>1 and r.points>0,"Combo failed")
	print("%s %s %.2fs   %d crashes   %d boosts   x%d   %d points" % [course.title,style,r.finish,crashes,boosts,r.best_chain,r.points])
	return r.finish

func _init():
	edge_cases()
	for stage in Course.LENGTH.size(): # Classic CPU balance. See concert.gd for timed stages.
		var track := Course.new(stage)
		var max_step := 0.0
		for i in int(track.length):
			max_step = maxf(max_step,absf(track.height(i+1)-track.height(i)))
		print("Largest step: ",max_step)
		check(max_step<1.6,"Broken bridge transition")
		var cpu := simulate(stage,"cpu")
		var flat := simulate(stage,"flat")
		var jump := simulate(stage,"jump")
		var combo := simulate(stage,"combo")
		var expert := simulate(stage,"expert")
		check(combo<jump and jump<flat,"Clean tricks and jumps should pay off")
		check(minf(expert,combo)<cpu and cpu<flat,"CPU difficulty")
	print("Failures: ",failures)
	quit(1 if failures else 0)

func edge_cases():
	var c := Course.new(0)
	var r := Racer.new()
	for i in 120:
		r.tick(DT,c,0,-.5,false,-1)
	check(r.x==0 and r.vx==0,"Brake should hold still")
	r.tick(DT,c,0,1,true,3)
	for i in 83: r.tick(DT,c,0,1,false,-1)
	r.tick(DT,c,0,1,true,-1)
	for i in 10: r.tick(DT,c,0,1,false,-1)
	check(r.perfect and not r.grounded and r.points==430,"Buffered bounce")
	r = Racer.new()
	r.tick(DT,c,0,1,true,-1)
	for i in 83: r.tick(DT,c,0,1,false,-1)
	r.tick(DT,c,0,1,false,0)
	for i in 10: r.tick(DT,c,0,1,false,-1)
	check(r.stun>0 and r.points==0 and r.chain==0,"Unfinished trick must crash")
	for stage in Course.TITLES.size():
		var course := Course.new(stage)
		for span: Vector4 in course.twists:
			r = Racer.new()
			r.x = span.x + absf(span.y)*.5
			r.y = course.height(r.x)
			r.vx = Racer.CRUISE
			r.twist_index = course.twists.find(span)
			r.gap = course.gaps.size()
			r.tick(DT,course,0,1,true,-1)
			check(not r.grounded and r.magnetic_air and r.rings==1 and r.blast>0,"Pulse on the wall")
			r.tick(DT,course,0,1,true,-1)
			check(r.rings==1,"Duplicate pulse")
		for idx in course.gaps.size():
			var hole: Vector2 = course.gaps[idx]
			if hole.y>250: continue
			r = Racer.new()
			r.x = hole.x-1
			r.vx = Racer.CRUISE
			r.y = course.height(r.x)
			r.gap = idx
			for i in 8: r.tick(DT,course,0,1,false,-1)
			check(r.coyote>0 and not r.grounded,"Coyote window")
			r.tick(DT,course,0,1,true,2)
			check(r.vy<0 and r.coyote==0,"Late jump")
			for i in 85: r.tick(DT,course,0,1,false,-1)
			check(r.gap>idx and r.falls==0,"Missed late gap jump")
	# The same jump gains airtime with speed.
	var slow := Racer.new()
	var fast := Racer.new()
	fast.vx = Racer.MAX_SPEED
	fast.turbo = 1
	for i in 145:
		slow.tick(DT,c,i*DT,1,i==0,-1)
		fast.tick(DT,c,i*DT,1,i==0,-1)
	check(fast.airtime>slow.airtime,"Speed should affect hang time")
