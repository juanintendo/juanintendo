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
	check(Pilot.STRIDE==Pilot.FIELDS.size()+3,"Packet stride")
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
	check(home.pilots[last.me].r.spin>0 and last.pilots[last.me].r.spin>0,"Remote trick")
	for r in rooms:
		check(r.pilots[r.me].r.x>80 and absf(r.pilots[r.me].r.x-home.pilots[r.me].r.x)<50,"Remote travel")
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
