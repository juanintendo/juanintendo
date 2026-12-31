extends SceneTree

const Game = preload("res://scripts/game.gd")
const Course = preload("res://scripts/course.gd")
const Racer = preload("res://scripts/racer.gd")
const DT := 1.0/120.0
var failures := 0

func check(condition: bool, message: String):
	if not condition:
		push_error(message)
		failures += 1

func _init():
	call_deferred("exercise")

func exercise():
	var g := Game.new()
	g.save_path = "user://magnet-test.cfg"
	root.add_child(g)
	g.set_physics_process(false)
	for stage in 2:
		g.course = Course.new(stage)
		g.begin()
		g.state = Game.State.RACE
		g.button(JOY_BUTTON_A)
		g.button(JOY_BUTTON_LEFT_SHOULDER)
		g.button(JOY_BUTTON_B)
		g._physics_process(DT)
		check(g.player.trick==1 and g.player.extra==2,"Shoulder and cooler together")
		for i in 103: g._physics_process(DT)
		check(g.player.best_chain==2 and g.player.stun==0,"Compound landing")
		g.button(JOY_BUTTON_RIGHT_SHOULDER)
		check(g.move==0,"Right shoulder")
		g.button(JOY_BUTTON_BACK)
		check(g.state==Game.State.COUNT,"Select restarts")
		for base in g.course.extensions:
			g.player.x = base
			check(g.drive(1)==1,"Right approach")
			for s in range(base,base+Course.EXTRA,12):
				g.player.x = s
				check(g.drive(1)==1,"Dropped held direction")
			g.player.x = base+5440
			check(g.course.ceiling(g.player.x),"Missing ceiling")
			check(g.drive(0)==0 and g.drive(1)<0 and g.drive(-1)==1,"New direction after release")
			var h := g.course.height(g.player.x)
			check(g.cart_at(g.player.x,h-64,false).y>h+64,"Jump away from the ceiling")
			check(g.cart_at(g.player.x,h).y>h,"Inverted contact")
			g.player.x = base+Course.EXTRA
			check(g.drive(-1)==1,"Left input across exit")
			g.drive(0)
	var c := Course.new(0)
	var r := Racer.new()
	for i in 380: r.tick(DT,c,0,0,false,-1)
	check(r.idle>3 and absf(r.lean)>.01,"Idle pose")
	for action in [0,1,2,3,4,5,7]:
		r = Racer.new()
		for i in 106:
			r.tick(DT,c,0,0,i==0,action if i==0 else -1)
		check(r.grounded and r.best_chain==1 and r.points>0,"Aerial move %d" % action)
	r = Racer.new()
	r.tick(DT,c,0,0,false,4)
	check(r.rollout>0 and r.grounded,"Rollout")
	r = Racer.new()
	for i in 180:
		r.tick(DT,c,0,0,i==0 or i==84,0 if i==73 else -1)
	check(r.bounced and r.points>0,"Head bounce")
	g.free()
	await create_timer(.4).timeout
	print("Magnet failures: ",failures)
	quit(1 if failures else 0)
