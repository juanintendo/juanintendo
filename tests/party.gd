extends SceneTree
# Launch with godot --headless -s tests/party.gd on a machine with UDP 28761 free.
const Game = preload("res://scripts/game.gd")
const Room = preload("res://scripts/room.gd")
const Pilot = preload("res://scripts/pilot.gd")
const DT := 1./120.
var rooms: Array[Room] = []
var failures := 0

func _init(): call_deferred("go")

func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)

func create() -> Room:
	var game := Game.new()
	game.save_path = "user://test-room.cfg"
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.sound.toggle()
	game.key(KEY_N)
	game.party.testing = true
	rooms.append(game.party)
	return game.party

func advance(frames: int):
	for i in frames:
		for r in rooms: r.tick(DT)
		if i%6==0: await process_frame

func go():
	var home := create()
	home.act(KEY_ENTER,-1)
	home.act(KEY_SPACE,-1)
	home.act(KEY_W,-1)
	for i in 5: home.act(KEY_SPACE,i)
	check(home.pilots.size()==6,"Local limit")
	home.start()
	await advance(370)
	home.act(KEY_ESCAPE,-1)
	var before := home.elapsed
	await advance(10)
	check(home.elapsed==before,"Pause")
	home.act(KEY_ESCAPE,-1)
	var joy := InputEventJoypadButton.new()
	joy.pressed = true
	joy.device = 3
	joy.button_index = JOY_BUTTON_A
	home.handle(joy)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_W
	home.handle(key)
	home.tick(DT)
	for i in 6:
		check(home.pilots[i].r.grounded==(i not in [1,5]),"Separate inputs %d"%i)
		home.pilots[i].held = 2
	for i in 18000:
		home.tick(DT)
		if home.phase==Room.Phase.BOARD: break
	check(home.phase==Room.Phase.BOARD and home.order.back().r.finish>0,"Six finish")
	home.rematch()
	home.close()
	check(Pilot.STRIDE==Pilot.FIELDS.size()+5,"Packet stride")
	check(2+4*(3+6*Pilot.STRIDE)+96<=1392,"Six-player packet fits MTU")
	home.enter()
	if not home.open_host():
		check(false,"UDP 28761")
		done()
		return
	for i in 5: create().join("127.0.0.1")
	await advance(180)
	for r in rooms:
		check(r.phase==Room.Phase.LOBBY and r.pilots.size()==6,"Six LAN peers")
	if failures:
		done()
		return
	var last := rooms[5]
	last.act(KEY_TAB,-1)
	home.act(KEY_RIGHT,-1)
	await advance(60)
	check(last.g.course.stage==home.g.course.stage and home.pilots[last.me].paint==last.pilots[last.me].paint,"Stage & paint")
	home.start()
	await advance(410)
	for r in rooms:
		check(r.phase==Room.Phase.RUN,"Race started")
		r.pilots[r.me].held = 2
	await advance(120)
	last.pilots[last.me].edges = 1024
	await advance(24)
	check(home.pilots[last.me].r.cabin>0 and last.pilots[last.me].r.cabin>0,"Remote trick")
	for r in rooms:
		check(r.pilots[r.me].r.x>80 and absf(r.pilots[r.me].r.x-home.pilots[r.me].r.x)<50,"Remote travel")
	# Remote pad down, neutral and up must survive the LAN input mask.
	var remote := last.pilots[last.me]
	remote.held = Pilot.PAD_INPUT|512
	await advance(5)
	remote.held = Pilot.PAD_INPUT
	await advance(4)
	remote.held = Pilot.PAD_INPUT|Pilot.STICK_UP
	await advance(18)
	check(home.pilots[last.me].r.shake>0 and remote.r.shake>0,"Remote shake")
	var seat := last.me
	last.close()
	await advance(60)
	check(home.pilots[seat].out and rooms[1].pilots[seat].out,"Dropout")
	for i in 400:
		await advance(42)
		if home.phase==Room.Phase.BOARD: break
	await advance(40)
	for i in 5:
		var r := rooms[i]
		check(r.phase==Room.Phase.BOARD and r.order[0].r.finish>0,"Results")
		for k in 6:
			check(is_equal_approx(r.pilots[k].r.finish,home.pilots[k].r.finish),"Time")
			check(r.pilots[k].rank==home.pilots[k].rank,"Server placement")
	home.rematch()
	await advance(40)
	for i in 5: check(rooms[i].pilots.size()==5 and rooms[i].phase==Room.Phase.LOBBY,"Rematch")
	# On the encore, take opposite routes in the new CMYK stage.
	home.g.course = Game.Course.new(4)
	home.broadcast_lobby()
	await advance(30)
	home.start()
	await advance(390)
	for i in 5: rooms[i].pilots[rooms[i].me].held = 2
	var branch: Vector3 = home.g.course.forks[0]
	var guest := rooms[1].me
	await advance(980)
	rooms[1].pilots[guest].edges = 4
	await advance(240)
	for i in 5:
		var r := rooms[i]
		var high := r.pilots[guest].r
		var low := r.pilots[0].r
		check(high.upper and not low.upper and high.x>branch.x,"LAN route selection")
		check(high.y+70<low.y,"Different rails")
	await advance(510)
	for i in 5:
		var racer := rooms[i].pilots[guest].r
		check(not racer.upper and racer.x>branch.y and racer.ink>0,"LAN rejoin + paint")
	home.close()
	await advance(40)
	check(rooms[1].phase==Room.Phase.PICK,"Closed room")
	done()

func done():
	print("Party failures ",failures)
	for r in rooms:
		r.close()
		r.g.free()
	rooms.clear()
	await create_timer(.4).timeout
	quit(int(failures>0))
