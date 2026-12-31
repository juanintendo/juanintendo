extends RefCounted

const Course = preload("res://scripts/course.gd")
const TRICKS := ["FRONT", "BACK", "GIRO", "COMETA"]
const DURATIONS := [.30, .30, .225, .39]
const CRUISE := 240.0
const MAX_SPEED := 405.0
const GRAVITY := 810.0

var x := 0.0
var y := 0.0 # contact patch
var vx := 0.0
var vy := 0.0
var grounded := true
var wheel := 0.0
var tilt := 0.0
var air_roll := 0.0
var jump_buffer := 0.0
var queued := -1
var trick := -1
var phase := 0.0
var sequence: Array[int] = []
var last_trick := -1
var style := ""
var perfect := false
var chain := 0
var chain_time := 0.0
var points := 0
var best_chain := 0
var turbo := 0.0
var stun := 0.0
var impact := 0.0
var spring := 0
var cherry := 0
var picked := 0
var twist_index := 0
var clean_roll := true
var rolls := 0
var finish := -1.0
var message := ""
var message_time := 0.0
var ai := false
var show_pilot := false
var events: Array[String] = []

func signal_event(what: String, caption: String = ""):
	events.append(what)
	if caption:
		if what != "boost":
			style = ""
			perfect = false
		message = caption
		message_time = .88

func launch(power: float):
	grounded = false
	vy = -power
	jump_buffer = 0.0
	sequence.clear()
	signal_event("spring" if power > 400 else "jump")

func crash():
	vx = minf(vx * .44, 104)
	stun = .34
	turbo = 0
	chain = 0
	chain_time = 0
	last_trick = -1
	trick = -1
	queued = -1
	sequence.clear()
	signal_event("crash", "¡GOLPE!")

func combo_name() -> String:
	if sequence.size() < 2:
		return ""
	if sequence.has(3) and sequence.has(2):
		return "SUPERNOVA"
	if sequence.has(0) and sequence.has(1):
		return "PÉNDULO"
	if sequence.has(2) and (sequence.has(0) or sequence.has(1)):
		return "HÉLICE"
	if sequence.has(3) and (sequence.has(0) or sequence.has(1)):
		return "ECLIPSE"
	return "DOBLE" if sequence.size() == 2 else "RÁFAGA"

func land():
	grounded = true
	air_roll = 0
	impact = .14
	# Snap the last few degrees to upright.
	if trick != -1 and phase < .86:
		crash()
		return
	if trick != -1:
		sequence.append(trick)
	trick = -1
	queued = -1
	if sequence.is_empty():
		signal_event("land")
		return
	var earned := 0
	for move in sequence:
		chain += 1
		var base := 180 if move == 3 else 100
		earned += (base if move != last_trick else int(base*.6)) * mini(chain, 8)
		last_trick = move
	style = combo_name()
	# Press jump just before touchdown to bounce into the next combo.
	perfect = jump_buffer > 0
	if perfect:
		earned += 250
		turbo += .35
	points += earned
	best_chain = maxi(best_chain, chain)
	chain_time = 1.45
	turbo = minf(3.0, turbo + .43*sequence.size() + minf(.4,chain*.05))
	vx = minf(MAX_SPEED, vx + 45*sequence.size())
	signal_event("boost", "X%d  +%d" % [chain, earned])
	sequence.clear()

func autopilot(track: Course):
	if grounded:
		if cherry < track.fruit.size():
			var dx: float = track.fruit[cherry]-x
			if dx < vx*(.33 if show_pilot else .28) and dx > 0 and (show_pilot or cherry%7 != 5):
				jump_buffer = .09
	elif trick == -1 and sequence.size() < (2 if show_pilot or track.stage == 1 else 1):
		var id := (spring+cherry+sequence.size())%3
		if show_pilot: id = (id+1+int(cherry/2.0))%4
		var dt: float = DURATIONS[id]
		if y + vy*dt + .5*GRAVITY*dt*dt < track.height(x+vx*dt)-9:
			queued = id

func tick(dt: float, track: Course, elapsed: float, throttle: float, jump: bool, action: int):
	events.clear()
	if finish >= 0:
		return
	stun = maxf(0, stun-dt)
	impact = maxf(0, impact-dt)
	message_time = maxf(0, message_time-dt)
	turbo = maxf(0, turbo-dt)
	jump_buffer = maxf(0, jump_buffer-dt)
	chain_time = maxf(0, chain_time-dt)
	if chain_time == 0 and grounded:
		chain = 0
		last_trick = -1
	if ai:
		autopilot(track)
	if jump:
		jump_buffer = .115
	if action >= 0 and stun == 0 and (not grounded or jump_buffer > 0):
		queued = action
	var slope := track.slope(x)
	if grounded:
		tilt = atan(slope)
		var on_pad := spring < track.springs.size() and absf(track.springs[spring]-x)<=25
		if jump_buffer > 0 and stun == 0 and not on_pad:
			# Carry the pose into the jump, then settle upright along the same rotation.
			var angle := track.roll(x)
			air_roll = angle-signf(angle)*TAU
			launch(309 - minf(slope * vx*.43, 0))
	else:
		tilt = move_toward(tilt,0,dt*3)
		air_roll = move_toward(air_roll,0,dt*TAU*3.1)
	var target := (CRUISE if turbo <= 0 else MAX_SPEED) * throttle
	if grounded:
		# Gravity contributes on either side of the cruising speed, including hills.
		target *= 1.0+.14*sin(atan(slope))
	if ai and not show_pilot:
		target *= (.88 if track.stage == 0 else .96)
	if stun > 0:
		target = 90
	var acceleration := 320.0 if grounded else 180.0
	if throttle < 0:
		acceleration = 550
	vx = move_toward(vx,maxf(0,target),dt*acceleration)
	if grounded and vx > 1:
		vx = clampf(vx + slope*dt*184, 0, MAX_SPEED+24)
	var prev := x
	x += vx*dt
	wheel = fmod(wheel + vx*dt/4.7, TAU)
	var ground := track.height(x)
	if grounded:
		y = ground
	else:
		if trick == -1 and queued >= 0:
			trick = queued
			queued = -1
			phase = 0.0
			signal_event("trick")
		if trick != -1:
			phase += dt / DURATIONS[trick]
			if phase >= 1:
				sequence.append(trick)
				trick = -1
		vy += GRAVITY*dt
		y += vy*dt
		if y >= ground:
			y = ground
			land()
	if spring < track.springs.size():
		var s: float = track.springs[spring]
		if grounded and stun == 0 and absf(x-s)<=25:
			launch(424)
			spring += 1
		elif x > s+25:
			spring += 1
	if cherry < track.fruit.size():
		var z: float = track.fruit[cherry]
		if absf(x-z) < 25 and absf(ground-y-52) < 39:
			picked += 1
			points += 150
			turbo = minf(3.0,turbo+.49)
			vx = minf(MAX_SPEED,vx+41)
			signal_event("fruit")
			cherry += 1
		elif x > z+25:
			cherry += 1
	if twist_index < track.twists.size():
		var span: Vector2 = track.twists[twist_index]
		if x >= span.x:
			clean_roll = clean_roll and grounded and stun == 0
			if x >= span.x + absf(span.y):
				if clean_roll and vx > 185:
					rolls += 1
					points += 500
					turbo = minf(3.0,turbo+.65)
					signal_event("boost","TWIST +500")
					style = ""
					perfect = false
				twist_index += 1
				clean_roll = true
	if x >= track.length:
		finish = elapsed + dt*(track.length-prev)/maxf(.001,x-prev)
