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
	g.pointer(Vector2(79,142),0)
	check(g.team==0 and g.paint==1,"Team independent of colour")
	g.pointer(Vector2(29,172),0)
	check(g.team==0 and g.paint==0,"Original EFE")
	g.key(KEY_H)
	check(g.state==S.HELP,"No help")
	g.key(KEY_ESCAPE)
	for stage in 2:
		check(g.course.stage==stage,"Wrong stage")
		for twist: Vector2 in g.course.twists:
			var start := twist.x
			var halfway := start+absf(twist.y)*.5
			var h := g.course.height(halfway)
			check(g.cart_at(start,g.course.height(start)).y<g.course.height(start),"Upright on entry")
			check(is_equal_approx(g.course.roll(halfway),PI*signf(twist.y)),"Roll midpoint")
			for i in 65:
				var x := start + absf(twist.y)*i/64.0
				var pos := g.cart_at(x,h)
				check(is_equal_approx(g.course.height(x),h),"Rail must stay level")
				check(is_equal_approx(pos.x,x) and pos.y<h-13,"Roll stays above rail")
				check(is_equal_approx(g.cart_at(x,h-25,false).y,h-43),"Jump independent of roll")
			check(is_zero_approx(g.course.roll(start+absf(twist.y))),"Upright on exit")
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
		g.key(KEY_C)
		for i in 95: g._physics_process(DT)
		check(g.player.points==300 and g.player.style=="HÉLICE","Queue and land")
		for i in 11000:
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
		for i in 360: g._physics_process(DT)
		check(g.ghost_pos.x>1,"Ghost does not move")
		g.key(KEY_R)
		check(g.state==S.COUNT and g.player.x==0 and g.track_time==0,"Restart")
		g.key(KEY_ESCAPE)
		g.key(KEY_Q)
		g.key(KEY_UP)
		g.key(KEY_ENTER)
		check(g.mode==Game.Mode.SHOW and g.player.ai,"Spectator selection")
		var best := g.record
		for i in 11000:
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
