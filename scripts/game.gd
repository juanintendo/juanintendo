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
var ghost := PackedVector2Array()
var run := PackedVector2Array()
var jump := false
var move := -1
var second := -1
var held_drive := 0
var special := false
var front_finger := -1
var back_finger := -1

func drive(raw: int) -> float:
	# A held input carries its force through a hairpin. Releasing clears the latch.
	if raw==0:
		held_drive = 0
		return 0
	if raw==held_drive or raw==course.direction(player.x):
		held_drive = raw
		return 1
	held_drive = 0
	return -.5

func trick_input(id: int):
	if move<0: move = id
	elif move!=id: second = id

func button(code: int, device:=0):
	if state==State.RACE and code==JOY_BUTTON_DPAD_UP:
		key(KEY_F)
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
var shake := 0.0
var camera_offset := Vector2(150,151)

func _ready():
	load_art()
	add_child(sound)
	get_window().files_dropped.connect(drop_song)
	if FileAccess.file_exists(save_path):
		saves.load(save_path)
	sound.muted = saves.get_value("prefs","mute",false)
	team = saves.get_value("prefs","team",0)
	paint = saves.get_value("prefs","cart_paint",0)
	touch = DisplayServer.is_touchscreen_available()
	sound.song(course.stage)

func drop_song(files: PackedStringArray):
	if state==State.MENU and not files.is_empty():
		sound.import_song(files[0],course.stage)

func begin():
	state = State.COUNT
	countdown = 2.4
	track_time = 0.0
	camera_floor = 0
	shake = 0
	camera_offset = Vector2(150,151)
	cam = -camera_offset
	player = Racer.new()
	cpu = Racer.new()
	cpu.ai = true
	player.ai = mode==Mode.SHOW
	player.show_pilot = player.ai
	particles.clear()
	trail.clear()
	is_record = false
	jump = false
	move = -1
	second = -1
	held_drive = 0
	brake_finger = -1
	front_finger = -1
	back_finger = -1
	special = false
	record = saves.get_value("vertigo/"+course.title,"best",0.0)
	ghost = saves.get_value("vertigo/"+course.title,"ghost",PackedVector2Array())
	ghost_active = mode == Mode.TRIAL and not ghost.is_empty()
	ghost_pos = Vector2.ZERO
	run = PackedVector2Array([Vector2.ZERO])
	sound.play("tick")
	sound.song(course.stage)
	if sound.music.stream: sound.music.seek(0)

func finish():
	state = State.COAST
	coast = .82
	track_time = player.finish
	sound.play("finish")
	if mode!=Mode.SHOW and (record==0 or record>track_time):
		record = track_time
		is_record = true
		saves.set_value("vertigo/"+course.title,"best",record)
		saves.set_value("vertigo/"+course.title,"ghost",run)
		saves.save(save_path)

func pause():
	before_pause = state
	state = State.PAUSE
	brake_finger = -1
	front_finger = -1
	back_finger = -1
	special = false

func _notification(what: int):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state in [State.RACE,State.COUNT]:
		pause()

func key(k: int):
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
	match state:
		State.MENU:
			if at.y>=246:
				if at.x<80: key(KEY_B)
				elif at.x<160: key(KEY_TAB)
				elif at.x<236: key(KEY_H)
				elif at.x<330: key(KEY_M)
				else: begin()
			elif at.y>=193:
				if at.x<215: key(KEY_LEFT if at.x<176 else KEY_RIGHT)
				elif at.x<340: key(KEY_UP)
				else: begin()
			elif at.x>238:
				key(KEY_B)
			elif at.y>=159:
				if at.x>=19 and at.x<128:
					paint = clampi(int((at.x-20)/18),0,5)-1
				key(KEY_TAB)
			elif at.y>=124:
				if at.x>=68: team = 1 if at.x<128 else 0
				key(KEY_B)
		State.HELP: key(KEY_ESCAPE)
		State.PAUSE:
			if at.y<143: key(KEY_ESCAPE)
			elif at.y<166: key(KEY_R)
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
					trick_input(7 if slot==8 else slot-2)

func _input(e: InputEvent):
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
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.pressed: pointer(to_local(e.position),0)
		else:
			if brake_finger==0: brake_finger = -1
			if front_finger==0: front_finger = -1
			if back_finger==0: back_finger = -1

func fx(id: String):
	sound.play(id)
	if id=="crash": shake = .17
	if id=="return": trail.clear()
	if id not in ["spring","boost","crash","land","jump","fruit","return","jet","slow"]:
		return
	var tint := RED if id=="crash" else (BLUE if id=="fruit" else YELLOW)
	for i in (17 if id in ["crash","boost"] else 5):
		particles.append({
			"pos":cart_at(player.x,player.y,player.grounded),
			"vel":Vector2(randf_range(-139,92),randf_range(-129,-23)),
			"color":tint if i%2 else WHITE,"life":randf_range(.13,.35)
		})

func update_fx(dt: float):
	for i in range(particles.size()-1,-1,-1):
		var p := particles[i]
		p.life -= dt
		p.pos += p.vel*dt
		p.vel.y += 330*dt
		if p.life <= 0:
			particles.remove_at(i)
	trail.append(cart_at(player.x,player.y,player.grounded))
	if trail.size()>26:
		trail.pop_front()
	# Follow arc distance, anticipating the tangent without rotating the horizon.
	var foot := course.point(player.x)
	var ahead := course.point(player.x+104)-foot
	var airborne := clampf(foot.y-player.y-70,0,240)
	var offset := Vector2(92-.87*ahead.x,clampf(-ahead.y*.38,-42,33)+airborne)
	if not player.grounded: offset.y = maxf(airborne,offset.y)
	if course.ceiling(player.x):
		offset.y = -31-airborne-clampf(ahead.y*.35,-28,28)
	for marker in course.portals:
		var frame := 1.0-smoothstep(220,710,absf(marker-player.x))
		offset.y += frame*(44 if course.stage in [0,3] else 21)
	var target := Vector2(150,151)+offset
	camera_offset = camera_offset.lerp(target,1-exp(-dt*12))
	if course.ceiling(player.x):
		camera_offset.y = minf(camera_offset.y,207-(foot.y-player.y))
	else:
		camera_offset.y = maxf(camera_offset.y,foot.y-player.y+62)
	camera_floor = clampf((foot.y-camera_offset.y+151)*.26,-90,90)
	cam = foot-camera_offset
	if shake>0:
		shake -= dt
		cam += Vector2(randf_range(-2,2),randf_range(-2,2))
	cam = cam.round()

func _physics_process(dt: float):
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
		var front := front_finger>=0 or Input.is_key_pressed(KEY_Z)
		var back := back_finger>=0 or Input.is_key_pressed(KEY_X)
		for device in Input.get_connected_joypads():
			front = front or Input.is_joy_button_pressed(device,JOY_BUTTON_RIGHT_SHOULDER)
			back = back or Input.is_joy_button_pressed(device,JOY_BUTTON_LEFT_SHOULDER)
			var axis := Input.get_joy_axis(device,JOY_AXIS_LEFT_X)
			accel = accel or axis>.32 or Input.is_joy_button_pressed(device,JOY_BUTTON_DPAD_RIGHT)
			brake = brake or axis<-.32 or Input.is_joy_button_pressed(device,JOY_BUTTON_DPAD_LEFT)
		if jump and (front or back) and (move<0 or move in [2,3,4,7]):
			if move>=0: second = move
			move = 5 if front and back else (1 if back else 0)
		var throttle := drive(-1 if brake else (1 if accel else 0))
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
		player.tick(dt,course,track_time,throttle,jump,move,second,shoulder,special)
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
		if ghost_active:
			var idx := int(frame)
			if idx+1<ghost.size():
				ghost_pos = ghost[idx].lerp(ghost[idx+1],frame-idx)
			else:
				ghost_active = false
		update_fx(dt)
		if player.finish>=0:
			finish()

func _process(_delta: float):
	queue_redraw()
