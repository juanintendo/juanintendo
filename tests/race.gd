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
	for i in 12000:
		var jump := false
		var action := -1
		if style in ["jump","combo","expert"]:
			if r.cherry<course.fruit.size():
				var dx: float = course.fruit[r.cherry]-r.x
				jump = r.grounded and dx>0 and dx<.28*r.vx
			if style=="expert" and r.grounded and r.chain_time<.65:
				jump = true
			if style in ["combo","expert"] and not r.grounded and r.trick<0:
				if r.sequence.is_empty():
					action = 0
				elif r.sequence.size()==1 and r.vy<100:
					action = 2
		r.tick(DT,course,i*DT,1.0,jump,action)
		if "crash" in r.events: crashes+=1
		if "boost" in r.events: boosts+=1
		check(r.y<=course.height(r.x)+.01,"Below road")
		check(r.vx>=0 and r.vx<430,"Illegal speed")
		if r.finish>=0:
			break
	check(r.finish>0 and r.x>=course.length, "Unfinished: "+style)
	if style=="flat":
		check(crashes==0 and r.rolls==course.twists.size() and r.rolls==boosts,"Complete all chrome sections on the ground")
	if style=="jump":
		check(r.picked>2,"Catch cherries above the lane")
	if style=="combo":
		check(r.best_chain>=2 and boosts>1 and r.points>0,"Combo failed")
	print("%s %s %.2fs   %d crashes   %d boosts   x%d   %d points" % [course.title,style,r.finish,crashes,boosts,r.best_chain,r.points])
	return r.finish

func _init():
	edge_cases()
	for stage in 2:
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
	# A jump at the midpoint continues the cart's pose, but forfeits the ground bonus.
	for stage in 2:
		var course := Course.new(stage)
		for span: Vector2 in course.twists:
			r = Racer.new()
			r.x = span.x + absf(span.y)*.5
			r.y = course.height(r.x)
			r.vx = Racer.CRUISE
			r.twist_index = course.twists.find(span)
			r.spring = course.springs.bsearch(r.x)
			r.cherry = course.fruit.bsearch(r.x)
			r.tick(DT,course,0,1,true,-1)
			check(not r.grounded and is_equal_approx(absf(r.air_roll),PI),"No snap at takeoff")
			for i in 74: r.tick(DT,course,i*DT,1,false,-1)
			check(is_zero_approx(r.air_roll) and r.rolls==0 and not r.message.begins_with("TWIST"),"No mid-air twist bonus")
