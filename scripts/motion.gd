extends RefCounted

# One recognizer per rider. A down tap remains a 360. Wait for the
# diagonal before deciding whether the player meant a quarter circle.
var phase := 0
var side := 0
var remaining := 0.
var coast := 0.
var cork := 0
var turn := false
var previous := false
var buffered := false
var carry := 0
var button_buffer := 0.
var buffered_x := false
var cabin := 0

const SWEEP := .30
const HOLD := .22
var shake := false
var swept := false
var window := 0.
var jump_time := 0.
var was_down := false
var was_up := false
var delayed_turn := false

# Read the vertical axis separately. Crossing dead centre must not spend
# the down press on a 360 before the stick has reached the opposite pole.
func vertical(dt: float, down: bool, up: bool, held_jump: bool):
	shake = false
	window = maxf(0.,window-dt)
	if down and not was_down:
		window = SWEEP
		delayed_turn = false
	swept = up and not was_up and window>0
	if swept:
		shake = true
		window = 0.
	was_down = down
	was_up = up
	if held_jump:
		if jump_time<HOLD and jump_time+dt>=HOLD: shake = true
		jump_time += dt
	else:
		jump_time = 0.

func sample(dt: float, horizontal: int, down: bool, y: bool, driving: int, x:=false) -> bool:
	cabin = 0
	cork = 0
	turn = delayed_turn and window<=0
	if turn: delayed_turn = false
	if swept:
		delayed_turn = false
		turn = false
		phase = 0
		button_buffer = 0.
		buffered = false
		previous = down
		coast = .16
		return false
	remaining -= dt
	button_buffer = maxf(0.,button_buffer-dt)
	coast = maxf(0.,coast-dt)
	if phase>0 and remaining<=0:
		turn = buffered and (side==0 or side==carry)
		buffered = false
		phase = 0
	if down and not previous:
		buffered = true
		phase = 1
		side = 0
		remaining = .46
		carry = driving
	# A rolling stick can pass through the old diagonal on its way down.
	if down and horizontal!=0 and (phase==1 or phase==2):
		side = horizontal
		phase = 2
	if phase==2 and (x or y):
		buffered_x = x
		button_buffer = .08
	if phase==2 and not down and horizontal==side:
		phase = 3
		remaining = .23
	if phase==1 and not down:
		turn = buffered
		buffered = false
		phase = 0
	if turn and window>0:
		delayed_turn = true
		turn = false
	if phase==3 and (x or y or button_buffer>0) and (horizontal==side or horizontal==0):
		window = 0.
		delayed_turn = false
		if x or (buffered_x and button_buffer>0): cabin = side
		else: cork = side
		button_buffer = 0.
		phase = 0
		buffered = false
		coast = .19
	if phase!=0 and driving!=0: coast = .13
	previous = down
	return cork!=0 or cabin!=0 or (button_buffer>0 and (x or y))

func steering(raw: int, correct: int) -> int:
	if raw==correct: return raw
	if coast>0 and carry!=0: return carry
	return raw
