extends RefCounted

const Racer = preload("res://scripts/racer.gd")
const Course = preload("res://scripts/course.gd")
# Left, right, jump, front, back, cooler, Z, roll, table, spin, counter.
const KEYS := [
	[KEY_LEFT,KEY_RIGHT,KEY_SPACE,KEY_Z,KEY_X,KEY_C,KEY_V,KEY_F,KEY_G,KEY_DOWN,KEY_H],
	[KEY_A,KEY_D,KEY_W,KEY_J,KEY_K,KEY_L,KEY_I,KEY_U,KEY_O,KEY_S,KEY_P]]
const PAD := [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_A,
	JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_B,JOY_BUTTON_Y,
	JOY_BUTTON_DPAD_UP,-1,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_X]
const ACTIONS := [-1,-1,-1,0,1,2,3,4,5,7,-1]
const EVENTS := ["jump","trick","counter","land","crash","boost","jet","slow","spring","fruit","return"]
# Compact host snapshots. No peer can submit game state or a finish time.
const FIELDS := ["x","y","vx","tilt","lean","wheel","grounded","spin","impact","stun",
	"fall","recovery","shock","rollout","pitch","airtime","idle","phase","extra_phase",
	"turbo","blast","cooldown","chain_time","finish","message_time","trick","extra",
	"points","rolls","picked","chain","cherry","spring","twist_index","pulse","last_gate","perfect","upper","ink","fall_duration","runout","big_air","cork","cork_cd","cork_dir","magnetic_air","dropping",
	"cabin","cabin_cd","cabin_dir","shortcut","return_at"]
const STRIDE := 55
var r := Racer.new()
var device := -1 # -1 and -2 are the two keyboard zones.
var peer := 0
var team := 0
var paint := 0
var out := false
var rank := 1
const Motion = preload("res://scripts/motion.gd")
var motion := Motion.new()
var grace := 0.
var drive := 0
var held := 0
var edges := 0
var events := 0
var sent := -1
var net_x := 0.
var net_height := 0.

func _init(input_id: int, id: int, side: int, color: int):
	device = input_id
	peer = id
	team = side
	paint = color

func reset():
	r = Racer.new()
	drive = 0
	motion = Motion.new()
	grace = 0.
	held = 0
	edges = 0
	sent = -1
	events = 0
	net_x = 0.
	net_height = 0.

func read_device():
	var bits := 0
	if device<0:
		for i in 11:
			if Input.is_key_pressed(KEYS[-1-device][i]): bits |= 1<<i
	else:
		var axis := Input.get_joy_axis(device,JOY_AXIS_LEFT_X)
		if Input.get_joy_axis(device,JOY_AXIS_LEFT_Y)>.42: bits |= 512
		if axis<-.32: bits |= 1
		if axis>.32: bits |= 2
		for i in 11:
			if PAD[i]>=0 and Input.is_joy_button_pressed(device,PAD[i]): bits |= 1<<i
	edges |= bits & ~held
	held = bits

func capture(e: InputEvent):
	# A quick press and release between two physics frames still counts.
	var i := -1
	if device<0 and e is InputEventKey and e.pressed and not e.echo:
		i = KEYS[-1-device].find(e.keycode)
	elif device>=0 and e is InputEventJoypadButton and e.pressed and e.device==device:
		i = PAD.find(e.button_index)
	if i>=2: edges |= 1<<i

func simulate(course: Course, dt: float, elapsed: float):
	if out or r.finish>=0: return
	var raw := int(bool(held&2))-int(bool(held&1))
	var correct: int = course.line(r.upper).direction(r.x)
	if motion.sample(dt,raw,bool((held|edges)&512),bool(edges&64),drive,bool(edges&1024)): edges &= ~(64|1024)
	raw = motion.steering(raw,correct)
	var accel := 0.
	var old := drive
	if raw==0:
		drive = 0
	elif drive==raw or raw==correct:
		accel = 1.
		drive = raw
	else:
		accel = -.5
		drive = 0
	if accel>0: grace = .115
	elif grace>0 and r.vx>0:
		grace -= dt
		accel = 1.
		drive = old
	var flip := int(bool(held&8))-int(bool(held&16))
	var first := -1
	var second := -1
	var jump := bool(edges&4)
	if jump: edges |= held&24
	if ((held|edges)&24)==24 and (edges&24)!=0:
		edges &= ~24
		if r.trick in [0,1] and r.phase<.27: r.trick = 5
		else: first = 5
	if motion.turn: first = 7
	for i in range(3,9):
		if edges&(1<<i):
			if first<0: first = ACTIONS[i]
			else: second = ACTIONS[i]
	r.tick(dt,course,elapsed,accel,jump,first,second,flip,bool(edges&1024),motion.cork,motion.cabin)
	edges = 0
	for event in r.events:
		var i := EVENTS.find(event)
		if i>=0: events |= 1<<i

func append_state(buffer: PackedFloat32Array):
	for key in FIELDS: buffer.append(float(r.get(key)))
	buffer.append(events)
	buffer.append(float(out))
	buffer.append(rank)

func receive(buffer: PackedFloat32Array, index: int, course: Course):
	var offset := index
	net_x = clampf(buffer[offset],0.,course.length+8)

	for i in range(2,FIELDS.size()):
		var key: String = FIELDS[i]
		var value := buffer[offset+i]
		if key=="grounded" or key=="perfect" or key=="upper" or key in ["big_air","magnetic_air","dropping"]: r.set(key,bool(value))
		elif i>=25 and key not in ["ink","fall_duration","runout","big_air","cork","cork_cd","cork_dir","magnetic_air","dropping","cabin","cabin_cd","shortcut","return_at"]: r.set(key,int(value))
		else: r.set(key,value)
	r.trick = clampi(r.trick,-1,Racer.TRICKS.size()-1)
	r.extra = clampi(r.extra,-1,Racer.TRICKS.size()-1)
	r.spring = clampi(r.spring,0,course.springs.size())
	r.cherry = clampi(r.cherry,0,course.fruit.size())
	r.twist_index = clampi(r.twist_index,0,course.twists.size())
	r.fall_duration = maxf(r.fall_duration,Racer.RETURN_TIME)
	r.limit = course.score.cap(net_x) if course.score else Racer.BLAST
	if r.shortcut>0: r.limit *= 1.+Racer.SHORTCUT_GAIN*smoothstep(0.,.40,r.shortcut)
	r.vx = clampf(r.vx,-Racer.CRUISE,r.limit)
	course = course.line(r.upper)
	net_height = buffer[offset+1]-course.height(net_x)
	events |= int(buffer[offset+FIELDS.size()])
	out = bool(buffer[offset+FIELDS.size()+1])
	rank = clampi(int(buffer[offset+FIELDS.size()+2]),1,6)

func interpolate(course: Course, dt: float):
	# Smooth along the tube rather than through empty space on a hairpin.
	course = course.line(r.upper)
	var above := r.y-course.height(r.x)
	var weight := 1.-exp(-dt*48.)
	r.x = net_x if absf(r.x-net_x)>80 or r.finish>=0 else lerpf(r.x,net_x,weight)
	r.y = course.height(r.x)+(0. if r.grounded else lerpf(above,net_height,weight))
	if r.grounded: r.tilt = course.angle_at(r.x)
