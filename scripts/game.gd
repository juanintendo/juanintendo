extends "res://scripts/view.gd"

var save_path := "user://marcas.cfg"
const TRICK_KEYS := [KEY_Z, KEY_X, KEY_C, KEY_V, KEY_F, KEY_G, KEY_DOWN]
const BUTTONS := {
	JOY_BUTTON_A: KEY_SPACE, JOY_BUTTON_X: KEY_H, JOY_BUTTON_Y: KEY_V,
	JOY_BUTTON_B: KEY_C, JOY_BUTTON_RIGHT_SHOULDER: KEY_Z,
	JOY_BUTTON_LEFT_SHOULDER: KEY_X, JOY_BUTTON_BACK: KEY_R, JOY_BUTTON_START: KEY_ESCAPE,
	JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT, JOY_BUTTON_DPAD_LEFT: KEY_LEFT,
	JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN,
}
var saves := ConfigFile.new()
const Replay = preload("res://scripts/replay.gd")
var poses := PackedByteArray()
var ghost_poses := PackedByteArray()
var ghost := PackedVector2Array()
var run := PackedVector2Array()
var lines := PackedByteArray()
var ghost_lines := PackedByteArray()
var jump := false
var move := -1
var second := -1
var held_drive := 0
const Motion = preload("res://scripts/motion.gd")
var motion := Motion.new()
var down_edge := false
var pad_up_edge := false
var pad_down_edge := false
var steering_grace := 0.
var special := false
var front_finger := -1
var grind_finger := -1
var back_finger := -1

func drive(raw: int) -> float:
	# A held input carries its force through a hairpin. Releasing clears the latch.
	if raw==0:
		held_drive = 0
		return 0
	if raw==held_drive or raw==course.line(player.upper).direction(player.x):
		held_drive = raw
		return 1
	held_drive = 0
	return -.5

func trick_input(id: int):
	if move<0: move = id
	elif move!=id: second = id

func button(code: int, device:=0):
	if mixer:
		key(KEY_M if code==JOY_BUTTON_X else BUTTONS.get(code,0))
		return
	if state in [State.MENU,State.PAUSE] and code==JOY_BUTTON_RIGHT_SHOULDER:
		key(KEY_F2)
		return
	if state==State.MENU and code==JOY_BUTTON_BACK:
		party.device = device
		party.enter()
		return
	if state==State.RACE and code in [JOY_BUTTON_A,JOY_BUTTON_B]:
		key(KEY_SPACE if code==JOY_BUTTON_A else KEY_C)
		return
	if state==State.RACE and code==JOY_BUTTON_DPAD_DOWN:
		pad_down_edge = true
		return
	if state==State.RACE and code==JOY_BUTTON_DPAD_UP:
		pad_up_edge = true
		return
	if state==State.RACE and code in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		var other := JOY_BUTTON_RIGHT_SHOULDER if code==JOY_BUTTON_LEFT_SHOULDER else JOY_BUTTON_LEFT_SHOULDER
		if Input.is_joy_button_pressed(device,other):
			if player.trick in [0,1] and player.phase<.27:
				player.trick = 5
			else:
				move = 5
				second = -1
			return
	if state in [State.MENU,State.HELP]:
		if code==JOY_BUTTON_X:
			key(KEY_Z)
			return
		if code==JOY_BUTTON_Y:
			key(KEY_X)
			return
		if code in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_BACK]: return
	key(BUTTONS.get(code,0))

var before_pause := State.RACE
var brake_finger := -1
var coast := 0.0
const Room = preload("res://scripts/room.gd")

func _exit_tree():
	if party and party.net: party.net.close()

func _ready():
	sound = Sound.new()
	party = Room.new(self)
	load_art()
	add_child(sound)
	get_window().files_dropped.connect(drop_song)
	if FileAccess.file_exists(save_path):
		saves.load(save_path)
	sound.muted = saves.get_value("prefs","mute",false)
	for i in 3:
		sound.mix[i] = clampi(saves.get_value("prefs",Sound.FADERS[i],Sound.MIX_DEFAULTS[i]),0,100)
	sound.apply_mix()
	team = saves.get_value("prefs","team",0)
	paint = saves.get_value("prefs","cart_paint",0)
	touch = DisplayServer.is_touchscreen_available()
	sound.song(course.stage)

func drop_song(files: PackedStringArray):
	if state==State.MENU and not files.is_empty():
		sound.import_song(files[0],course.stage)

func record_group() -> String:
	if course.stage==5: return "orbit/"+course.title
	return ("cabina/" if course.score else "vertigo/")+course.title

func begin():
	state = State.COUNT
	countdown = 2.4
	track_time = 0.0
	camera_floor = 0
	shake = 0
	slipstream = 0.
	top_speed = false
	camera_offset = Vector2(150,151)
	cam = -camera_offset
	player = Racer.new()
	cpu = Racer.new()
	cpu.ai = true
	if course.score and mode==Mode.SHOW:
		cpu.x = -28.
		cpu.show_partner = true
	player.ai = mode==Mode.SHOW
	player.show_pilot = player.ai
	particles.clear()
	trail.clear()
	is_record = false
	jump = false
	move = -1
	second = -1
	held_drive = 0
	motion = Motion.new()
	steering_grace = 0.
	down_edge = false
	pad_up_edge = false
	pad_down_edge = false
	brake_finger = -1
	front_finger = -1
	back_finger = -1
	grind_finger = -1
	special = false
	record = saves.get_value(record_group(),"best",0.0)
	ghost = saves.get_value(record_group(),"ghost",PackedVector2Array())
	ghost_active = mode == Mode.TRIAL and not ghost.is_empty()
	ghost_pos = Vector2.ZERO
	ghost_actor = Racer.new()
	poses = PackedByteArray()
	Replay.write(poses,player)
	ghost_poses = saves.get_value(record_group(),"poses14",PackedByteArray())
	run = PackedVector2Array([Vector2.ZERO])
	lines = PackedByteArray([0])
	ghost_lines = saves.get_value(record_group(),"routes",PackedByteArray())
	sound.play("tick")
	sound.cue_grid(course.stage)

func finish():
	state = State.COAST
	coast = .82
	track_time = player.finish
	sound.play("finish")
	if mode!=Mode.SHOW and (record==0 or record>track_time):
		record = track_time
		is_record = true
		saves.set_value(record_group(),"best",record)
		saves.set_value(record_group(),"ghost",run)
		saves.set_value(record_group(),"routes",lines)
		saves.set_value(record_group(),"poses14",poses)
		saves.save(save_path)

func pause():
	before_pause = state
	state = State.PAUSE
	brake_finger = -1
	front_finger = -1
	back_finger = -1
	grind_finger = -1
	special = false

func _notification(what: int):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if party and party.phase==Room.Phase.RUN and not party.net: party.paused = true
		elif state in [State.RACE,State.COUNT]: pause()

func set_level(index: int, value: int):
	fader = index
	sound.mix[index] = clampi(value,0,100)
	sound.apply_mix()
	saves.set_value("prefs",Sound.FADERS[index],sound.mix[index])
	saves.save(save_path)
	sound.play("click")

func key(k: int):
	if k==KEY_F2 and state in [State.MENU,State.PAUSE]:
		mixer = not mixer
		return
	if mixer and k!=KEY_M:
		match k:
			KEY_DOWN,KEY_UP: fader = posmod(fader+(1 if k==KEY_DOWN else -1),3)
			KEY_LEFT,KEY_RIGHT: set_level(fader,sound.mix[fader]+(5 if k==KEY_RIGHT else -5))
			KEY_C,KEY_ESCAPE,KEY_ENTER,KEY_SPACE: mixer = false
			KEY_R,KEY_V:
				for i in 3: set_level(i,Sound.MIX_DEFAULTS[i])
		return
	if state==State.MENU and k==KEY_N and party.phase==Room.Phase.OFF:
		party.enter()
		return
	if k == KEY_M:
		sound.toggle()
		saves.set_value("prefs","mute",sound.muted)
		saves.save(save_path)
		return
	var accept := k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]
	match state:
		State.MENU:
			if accept or (pad and k==KEY_ESCAPE):
				begin()
				return
			match k:
				KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D:
					var delta := -1 if k in [KEY_LEFT,KEY_A] else 1
					course = Course.new(posmod(course.stage+delta,Course.TITLES.size()))
					sound.song(course.stage)
				KEY_UP,KEY_DOWN,KEY_W,KEY_S:
					var direction := 1 if k in [KEY_UP,KEY_W] else -1
					mode = posmod(mode+direction,MODES.size()) as Mode
				KEY_B,KEY_C:
					team = 1-team
					saves.set_value("prefs","team",team)
					saves.save(save_path)
				KEY_TAB,KEY_X:
					paint = (paint+1)%PAINT.size()
					saves.set_value("prefs","cart_paint",paint)
					saves.save(save_path)
				KEY_H,KEY_Z: state = State.HELP
				_: return
			sound.play("click")
		State.HELP:
			if accept or k in [KEY_H,KEY_ESCAPE,KEY_C,KEY_Z]:
				state = State.MENU
				sound.play("click")
		State.COUNT,State.RACE:
			if k in [KEY_ESCAPE,KEY_P]:
				pause()
			elif k==KEY_R:
				begin()
			elif state==State.RACE and mode!=Mode.SHOW:
				if k in [KEY_SPACE,KEY_W,KEY_UP]:
					jump = true
				elif k==KEY_H:
					special = true
				elif k==KEY_DOWN:
					down_edge = true
				elif k in TRICK_KEYS:
					var id := TRICK_KEYS.find(k)
					trick_input(7 if id==6 else id)
		State.PAUSE:
			if k==KEY_R:
				begin()
			elif k in [KEY_C,KEY_Q]:
				state = State.MENU
			elif accept or k in [KEY_ESCAPE,KEY_P]:
				state = before_pause
		State.RESULTS:
			if accept or k==KEY_R:
				begin()
			elif k in [KEY_ESCAPE,KEY_C,KEY_Q]:
				state = State.MENU

func pointer(at: Vector2, finger: int):
	if mixer:
		if at.y>=79 and at.y<181 and at.x>=171 and at.x<=351:
			set_level(floori((at.y-79)/34),roundi((at.x-181)/8)*5)
		elif at.y>=190 and at.y<=217:
			key(KEY_M if at.x<196 else (KEY_R if at.x<290 else KEY_ESCAPE))
		else: mixer = false
		return
	match state:
		State.MENU:
			if at.x>=378 and at.y<38: key(KEY_N)
			elif at.y>=246:
				if at.x<80: key(KEY_B)
				elif at.x<160: key(KEY_TAB)
				elif at.x<236: key(KEY_H)
				elif at.x<330: key(KEY_F2)
				else: begin()
			elif at.y>=193:
				if at.x<215: key(KEY_LEFT if at.x<176 else KEY_RIGHT)
				elif at.x<340: key(KEY_UP)
				else: begin()
			elif at.x<SELECTOR_X: return
			elif at.y>=159:
				if at.x>=SELECTOR_X+19 and at.x<SELECTOR_X+128:
					paint = clampi(int((at.x-SELECTOR_X-20)/18),0,5)-1
				key(KEY_TAB)
			elif at.y>=124:
				if at.x>=SELECTOR_X+68: team = 1 if at.x<SELECTOR_X+128 else 0
				key(KEY_B)
			else: key(KEY_B)
		State.HELP: key(KEY_ESCAPE)
		State.PAUSE:
			if at.y<143: key(KEY_ESCAPE)
			elif at.y<166: key(KEY_R)
			elif at.y>=188: key(KEY_F2)
			else: key(KEY_Q)
		State.RESULTS:
			key(KEY_ENTER if at.x<240 else KEY_ESCAPE)
		State.COUNT,State.RACE:
			if at.y<43:
				pause()
			elif touch and at.y>195 and mode!=Mode.SHOW:
				var slot := clampi(int(at.x*10/480),0,9)
				if slot==0:
					brake_finger = finger
				elif slot==1:
					jump = true
				elif slot==9:
					special = true
				else:
					if slot==2: front_finger = finger
					if slot==3: back_finger = finger
					if slot==4: grind_finger = finger
					trick_input(7 if slot==8 else slot-2)

func _input(e: InputEvent):
	if party.phase!=Room.Phase.OFF:
		party.handle(e)
		return
	if e is InputEventKey and e.pressed and not e.echo:
		pad = false
		touch = false
		key(e.keycode)
	elif e is InputEventJoypadButton and e.pressed:
		pad = true
		touch = false
		button(e.button_index,e.device)
	elif e is InputEventScreenTouch:
		pad = false
		touch = true
		if e.pressed: pointer(to_local(e.position),e.index)
		else:
			if e.index==brake_finger: brake_finger = -1
			if e.index==front_finger: front_finger = -1
			if e.index==back_finger: back_finger = -1
			if e.index==grind_finger: grind_finger = -1
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.pressed: pointer(to_local(e.position),0)
		else:
			if brake_finger==0: brake_finger = -1
			if front_finger==0: front_finger = -1
			if back_finger==0: back_finger = -1
			if grind_finger==0: grind_finger = -1

func _physics_process(dt: float):
	if party.phase!=Room.Phase.OFF:
		clock += dt
		party.tick(dt)
		return
	sound.mix_drive(dt,absf(player.vx)/Racer.BLAST if state==State.RACE else 0.,player.grounded,course.line(player.upper).roll(player.x)!=0)
	if course.score:
		if state==State.PAUSE: sound.sync_grid(track_time,true)
		elif state==State.MENU: sound.leave_grid()
		elif state==State.RACE and (sound.music.stream_paused or track_time==0): sound.sync_grid(track_time,false)
	if state==State.PAUSE:
		return
	clock += dt
	sound.notice_time = maxf(0,sound.notice_time-dt)
	if state==State.COUNT:
		var old := ceili(countdown)
		countdown -= dt
		if countdown<=0:
			state = State.RACE
			sound.play("go")
		elif old != ceili(countdown):
			sound.play("tick")
	elif state==State.COAST:
		coast -= dt
		player.vx = move_toward(player.vx,0,dt*620)
		player.x += dt*player.vx*.57
		player.wheel = fmod(player.wheel+dt*player.vx/9.3,TAU)
		player.y = move_toward(player.y,course.height(player.x),dt*470)
		player.tilt = move_toward(player.tilt,0,dt*5)
		player.lean = move_toward(player.lean,0,dt*2)
		player.trick = -1
		player.grounded = true
		player.message_time = 0
		if coast<=0: state = State.RESULTS
	elif state==State.RACE:
		var accel := Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
		var brake := brake_finger>=0 or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
		var down := down_edge or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
		down_edge = false
		var grind := grind_finger>=0 or Input.is_key_pressed(KEY_C)
		var held_jump := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
		var pad_down := pad_down_edge
		var pad_up := pad_up_edge
		var front := front_finger>=0 or Input.is_key_pressed(KEY_Z)
		var back := back_finger>=0 or Input.is_key_pressed(KEY_X)
		for device in Input.get_connected_joypads():
			grind = grind or Input.is_joy_button_pressed(device,JOY_BUTTON_B)
			front = front or Input.is_joy_button_pressed(device,JOY_BUTTON_RIGHT_SHOULDER)
			back = back or Input.is_joy_button_pressed(device,JOY_BUTTON_LEFT_SHOULDER)
			var vertical := Input.get_joy_axis(device,JOY_AXIS_LEFT_Y)
			pad_down = pad_down or Input.is_joy_button_pressed(device,JOY_BUTTON_DPAD_DOWN) or vertical>.42
			pad_up = pad_up or Input.is_joy_button_pressed(device,JOY_BUTTON_DPAD_UP) or vertical<-.55
			var axis := Input.get_joy_axis(device,JOY_AXIS_LEFT_X)
			accel = accel or axis>.32 or Input.is_joy_button_pressed(device,JOY_BUTTON_DPAD_RIGHT)
			brake = brake or axis<-.32 or Input.is_joy_button_pressed(device,JOY_BUTTON_DPAD_LEFT)
		motion.vertical(dt,pad_down,pad_up,held_jump)
		if pad_up_edge and not motion.swept: trick_input(4)
		pad_up_edge = false
		pad_down_edge = false
		down = down or pad_down
		if jump and (front or back) and (move<0 or move in [2,3,4,7]):
			if move>=0: second = move
			move = 5 if front and back else (1 if back else 0)
		var raw := int(accel)-int(brake)
		var held_grind := grind or move==2 or second==2
		motion.sample(dt,raw,down,move==3 or second==3,held_drive,special,held_grind,player.charge>=100)
		if move in [2,3]: move = -1
		if second in [2,3]: second = -1
		if motion.turn: trick_input(7)
		var prev := held_drive
		var throttle := drive(motion.steering(raw,course.line(player.upper).direction(player.x)))
		if throttle>0: steering_grace = .115
		elif steering_grace>0 and player.vx>0:
			steering_grace -= dt
			throttle = 1.
			held_drive = prev
		if touch: throttle = -.5 if brake else 1.
		if move in [0,1] and second==1-move:
			move = 5
			second = -1
		var opponent_throttle := 1.0
		if mode==Mode.SHOW:
			# The two pilots set the pace for each other only in spectator mode.
			var lead := player.x-cpu.x
			throttle = 1.05 - .36*smoothstep(83,154,lead)
			opponent_throttle = clampf(1.0 + lead*.0025, .76, 1.55)
		var shoulder := int(front)-int(back) if mode!=Mode.SHOW else 0
		if mode==Mode.SHOW:
			player.tick(dt,course,track_time,throttle,false,-1)
		else:
			player.tick(dt,course,track_time,throttle,jump,move,second,shoulder,motion.counter,motion.cork,0,motion.shake,motion.board,held_grind,motion.power)
		special = false
		jump = false
		move = -1
		second = -1
		for id in player.events: fx(id)
		if mode!=Mode.TRIAL:
			cpu.tick(dt,course,track_time,opponent_throttle,false,-1)
		track_time += dt
		var frame := track_time*20
		if mode!=Mode.SHOW and frame>=run.size() and run.size()<12000:
			run.append(Vector2(player.x,player.y))
			lines.append(int(player.upper))
			Replay.write(poses,player)
		if ghost_active:
			var idx := int(frame)
			if idx+1<ghost.size():
				ghost_upper = idx<ghost_lines.size() and ghost_lines[idx]!=0
				ghost_pos = ghost[idx].lerp(ghost[idx+1],frame-idx)
				ghost_actor.x = ghost_pos.x
				ghost_actor.y = ghost_pos.y
				ghost_actor.upper = ghost_upper
				if not Replay.read(ghost_poses,idx,ghost_actor):
					var lane: Course = course.line(ghost_upper)
					ghost_actor.grounded = absf(ghost_actor.y-lane.height(ghost_actor.x))<1
					ghost_actor.tilt = lane.angle_at(ghost_actor.x)
					ghost_actor.wheel = ghost_actor.x/9.3
			else:
				ghost_active = false
		update_fx(dt)
		if player.finish>=0:
			finish()

var last_check := -1.
func _process(_delta: float):
	if course.score and state==State.RACE and absf(track_time-last_check)>1.:
		last_check = track_time
		sound.sync_grid(track_time,false)
	queue_redraw()
