extends SceneTree

const Game = preload("res://scripts/game.gd")
const Course = preload("res://scripts/course.gd")
const Racer = preload("res://scripts/racer.gd")
const DT := 1./120.
var failures := 0

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)

func _init():
	call_deferred("go")

func go():
	var game := Game.new()
	game.save_path = "user://test-mix-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	game.set_physics_process(false)
	game.button(JOY_BUTTON_RIGHT_SHOULDER)
	check(game.mixer,"RB opens mixer")
	game.key(KEY_DOWN)
	game.key(KEY_RIGHT)
	check(game.sound.mix[1]==65,"Fader")
	game.key(KEY_ESCAPE)
	game.key(KEY_ENTER)
	game.pause()
	game.key(KEY_F2)
	game.pointer(Vector2(181,96),0)
	check(game.sound.mix[0]==0 and AudioServer.is_bus_mute(game.sound.bed_bus),"Music floor")
	game.pointer(Vector2(240,198),0)
	var saved := ConfigFile.new()
	check(saved.load(game.save_path)==OK and saved.get_value("prefs","ambience")==60,"Saved defaults")
	game.set_level(1,100)
	game.sound.music.play()
	game.sound.mix_drive(.1,1.,true,true)
	game.sound._process(.1)
	check(AudioServer.get_bus_volume_db(game.sound.bed_bus)<=-12,"Bed gain at maximum")
	DirAccess.remove_absolute(game.save_path)
	game.free()
	for stage in [4,5]:
		var course := Course.new(stage)
		var total := 0
		for ramp in course.ramps:
			check(course.angle_at((ramp.x+ramp.y)/2.)>=deg_to_rad(54.9),"Downhill slope")
			for mode in 2:
				var racer := Racer.new()
				racer.x = ramp.y-250.
				racer.vx = course.score.cap(racer.x)
				racer.y = course.height(racer.x)
				racer.gap = 0
				while course.gaps[racer.gap].x<ramp.y: racer.gap += 1
				for i in 300:
					racer.tick(DT,course,i*DT,1.,mode==1 and i==5,-1)
					if racer.falls>0 or racer.runout>0: break
				check(racer.falls==mode,"Jump versus ride at %s"%ramp.y)
		var player := Racer.new()
		player.ai = true
		player.show_pilot = true
		for i in 40000:
			var landing := player.big_air
			player.tick(DT,course,i*DT,1.,false,-1)
			if landing and player.grounded:
				total+=1
				for step in range(0,int(player.vx*1.05),4):
					var pos := player.x+step
					check(not course.gap_at(pos) and absf(course.angle_at(pos))<.01,"Landing must be level at %s"%pos)
					for hazard in course.traps:
						check(absf(absi(hazard)-pos)>24.,"No landing hazard")
			if player.finish>=0: break
		check(total==course.ramps.size()+course.springs.size(),"All launches")
		check(player.rhythm_hits>=course.notes.size(),"Scored jumps")
		print(course.title, " landings ",total," on beat ",player.rhythm_hits)
	await create_timer(.45).timeout
	print("Sabores failures ",failures)
	quit(1 if failures else 0)
