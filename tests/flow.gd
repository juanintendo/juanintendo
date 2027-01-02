extends SceneTree

const Game = preload("res://scripts/game.gd")
const S = Game.State
const DT := 1.0/120.0
var failures := 0

func check(ok: bool, what: String):
	if not ok:
		failures += 1
		push_error(what)

func _init():
	call_deferred("run_test")

func run_test():
	var g := Game.new()
	g.save_path = "user://test-%d.cfg" % Time.get_ticks_usec()
	root.add_child(g)
	g.set_physics_process(false)
	check(g.state==S.MENU,"No menu")
	g.key(KEY_B)
	check(g.team==1 and g.paint==0,"Original Tío Rico")
	g.key(KEY_TAB)
	check(g.team==1 and g.paint==1,"Flavour selector")
	g.pointer(Vector2(318,142),0)
	check(g.team==0 and g.paint==1,"Team independent of colour")
	g.pointer(Vector2(268,172),0)
	check(g.team==0 and g.paint==0,"Original EFE")
	g.key(KEY_H)
	check(g.state==S.HELP,"No help")
	g.key(KEY_ESCAPE)
	for stage in Game.Course.TITLES.size():
		check(g.course.stage==stage,"Wrong stage")
		var wall := false
		for twist: Vector4 in g.course.twists:
			var start := twist.x
			var distance := absf(twist.y)
			var radius := Game.HALF+Game.REST
			check(distance>=760 and twist.w>=2,"Short screw")
			for i in 129:
				var x := start + distance*i/128.0
				var pos := g.cart_at(x,g.course.height(x))
				var normal := g.course.normal(x)
				var delta := pos-g.axis(x)
				# At >131072 world pixels adjacent float32 positions are 1/64 px apart.
				var tolerance := maxf(.003,maxf(absf(pos.x),absf(pos.y))*1.3e-7)
				var theta := g.course.roll(x)
				if absf(normal.x)>.995: wall = true
				check(absf(delta.cross(normal))<tolerance,"Drift along the tangent")
				check(absf(delta.dot(normal)-radius*cos(theta))<tolerance,"Wheel detached from cylinder")
				if i==0 or i==128: check(theta==0,"Upright on entry and exit")
			if stage==5 and twist.z==0.:
				check(start>=g.course.orbit.x and start+distance==g.course.orbit.y and absf(g.course.height(start)-g.course.height(start+distance))>4000.,"Descent screw")
			else: check(absf(g.course.height(start)-g.course.height(start+distance))>310,"No vertical climb")
		check(wall,"Missing vertical wall")
		g.touch=true
		g.key(KEY_ENTER)
		check(g.state==S.COUNT,"No countdown")
		for i in 300: g._physics_process(DT)
		check(g.state==S.RACE and g.player.x>0,"Couldn't accelerate")
		var pos := g.player.x
		g.key(KEY_ESCAPE)
		g._physics_process(DT)
		check(g.state==S.PAUSE and g.player.x==pos,"Pause didn't freeze")
		g.key(KEY_ESCAPE)
		g.key(KEY_SPACE)
		g.key(KEY_Z)
		g._physics_process(DT)
		check(not g.player.grounded and g.player.trick==0,"Jump + trick")
		var grind := InputEventKey.new()
		grind.keycode = KEY_C
		grind.pressed = true
		Input.parse_input_event(grind)
		Input.flush_buffered_events()
		g.touch = true
		for i in 30: g._physics_process(DT)
		var release := InputEventKey.new()
		release.keycode = KEY_C
		Input.parse_input_event(release)
		Input.flush_buffered_events()
		g.touch = true
		for i in 65: g._physics_process(DT)
		check(g.player.points==400 and g.player.style=="HÉLICE","Queue and land")
		for i in 45000:
			g._physics_process(DT)
			if g.state==S.RESULTS: break
		check(g.state==S.RESULTS and g.is_record,"Missing result or record")
		print(g.course.title,"  ",g.time_text(g.record),"  ",g.run.size()," ghost samples")
		g.key(KEY_ESCAPE)
		g.key(KEY_UP)
		g.saves.clear()
		check(g.saves.load(g.save_path)==OK,"Save unreadable")
		g.key(KEY_ENTER)
		check(g.mode==Game.Mode.TRIAL and g.ghost_active and g.ghost.size()>300,"No saved ghost")
		check(g.ghost_poses.size()==g.ghost.size()*Game.Replay.SIZE,"Saved replay missing trick poses")
		var seen := false
		for i in 360:
			g._physics_process(DT)
			if g.ghost_actor.trick==0 and g.ghost_actor.grinding: seen = true
		check(seen,"Recorded Hélice not visible in Crono")
		check(g.ghost_pos.x>1,"Ghost does not move")
		g.key(KEY_R)
		check(g.state==S.COUNT and g.player.x==0 and g.track_time==0,"Restart")
		g.key(KEY_ESCAPE)
		g.key(KEY_Q)
		g.key(KEY_UP)
		g.key(KEY_ENTER)
		check(g.mode==Game.Mode.SHOW and g.player.ai,"Spectator selection")
		var best := g.record
		for i in 45000:
			g._physics_process(DT)
			if g.state==S.RESULTS: break
		check(g.state==S.RESULTS and g.player.points>0,"Exhibition finish")
		check(not g.is_record and g.record==best and g.run.size()==1,"Exhibition must not save")
		print("Exhibition ",g.player.finish,"s, CPU ",g.cpu.x,"px, best combo x",g.player.best_chain)
		g.key(KEY_ESCAPE)
		g.key(KEY_UP)
		check(g.mode==Game.Mode.DUEL,"Mode wrap")
		g.key(KEY_RIGHT)
	DirAccess.remove_absolute(g.save_path)
	g.free()
	# Let the dummy mixer drain the voices created by accelerated simulation.
	await create_timer(.4).timeout
	print("Flow failures: ", failures)
	quit(1 if failures else 0)
