extends SceneTree

const Game = preload("res://scripts/game.gd")
const Course = preload("res://scripts/course.gd")
const Racer = preload("res://scripts/racer.gd")
const DT := 1.0/120.0
var failures := 0

func check(ok: bool, why: String):
	if not ok:
		push_error(why)
		failures += 1

func _init():
	call_deferred("exercise")

func exercise():
	var g := Game.new()
	g.save_path = "user://vertigo-test.cfg"
	root.add_child(g)
	g.set_physics_process(false)
	g.begin()
	g.state = Game.State.RACE
	g.button(JOY_BUTTON_A)
	g.button(JOY_BUTTON_X)
	g._physics_process(DT)
	check(g.player.spin>0 and g.player.rollout==0,"A+X activates counterspin")
	for i in 100: g._physics_process(DT)
	var score := g.player.points
	g.button(JOY_BUTTON_A)
	g.button(JOY_BUTTON_X)
	g._physics_process(DT)
	check(g.player.spin==0 and g.player.cooldown>0 and g.player.points==score,"Cooldown bypass")
	for i in 270: g._physics_process(DT)
	g.key(KEY_C)
	g.key(KEY_H)
	g._physics_process(DT)
	check(g.player.spin>0,"H after cooldown")
	g.begin()
	g.state = Game.State.RACE
	g.button(JOY_BUTTON_DPAD_UP)
	g._physics_process(DT)
	check(g.player.rollout>0 and g.player.grounded,"Roll still accessible")
	g.begin()
	g.state = Game.State.RACE
	for i in 600: g._physics_process(DT)
	check(g.player.x==0 and g.player.y==0 and g.player.grounded,"Idle moved the body")
	check(g.idle_pose(3.99).y>9 and g.idle_pose(4.48).y>14 and g.idle_pose(4.48).x==1,"Two impatient hops")
	var c := Course.new(0)
	var times := []
	for dir in [-1,0,1]:
		var r := Racer.new()
		for i in 170:
			var move := (1 if dir<0 else 0) if i==0 else -1
			r.tick(DT,c,i*DT,0,i==0,move,-1,dir)
			if i==55:
				check(absf(r.pitch-dir)<.02,"Wrong pitch")
				check(r.trick<0 and r.sequence.size()==1,"Holding repeated flip")
			if r.grounded: break
		check(r.stun==0 and r.best_chain==1,"Single flip failed")
		times.append(r.airtime)
	check(times[0]>times[1] and times[1]>times[2],"Pitch should change landing time")
	print("LB / tap / RB flight seconds ",times)
	var spins := 0
	for stage in Course.TITLES.size():
		c = Course.new(stage)
		for span: Vector4 in c.twists:
			var r := Racer.new()
			r.x = span.x+absf(span.y)*.5
			r.vx = 480
			r.y = c.height(r.x)
			r.twist_index = c.twists.find(span)
			r.trap = c.traps.size()
			r.gap = c.gaps.size()
			r.portal = c.portals.size()
			r.tick(DT,c,0,1,false,-1,-1,0,true)
			check(r.grounded and r.spin_on_rail and r.rings==1 and r.points==950,"Missed Vortex")
			for i in 70:
				r.tick(DT,c,i*DT,1,false,-1)
				check(r.grounded and r.vx>=480,"Counter detached or braked")
				var frame := g.counter_frame(c.roll(r.x),r.spin)
				check(frame>=104 and frame<616,"Counter atlas overflow")
			spins+=1
		# Remove mistakes from this simulation and check every physics step.
		var clean := Racer.new()
		c.gaps.clear()
		c.traps.clear()
		clean.vx=610.
		clean.blast=.2
		for i in 42000:
			# The temporary secret boost may decay, never below chart speed.
			var before := minf(clean.vx,c.score.cap(clean.x)) if c.score else clean.vx
			clean.tick(DT,c,i*DT,1,false,-1)
			if clean.vx<before:
				check(false,"Clean run lost speed at %s %d" % [c.title,clean.x])
				break
			if clean.finish>=0: break
		check(clean.finish>=0,"Clean run failed")
	print("Tested helix entries ",spins)
	g.free()
	await create_timer(.4).timeout
	print("Vértigo failures: ",failures)
	quit(1 if failures else 0)
