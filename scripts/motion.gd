extends RefCounted

const Racer = preload("res://scripts/racer.gd")
const SWEEP := .30
const HOLD := .22

var shake := false
var swept := false
var window := 0.
var jump_time := 0.
var was_down := false
var was_up := false
var turn := false
var board := -1
var chord_time := 0.
var chord_key := 0
var counter := false
var cork := 0
var power := 0
var previous := false
var phase := 0
var side := 0
var remaining := 0.
var coast := 0.
var carry := 0
var quick := 0.
var pending_turn := false
var pure_down := false

func vertical(dt: float, down: bool, up: bool, held_jump: bool):
	window = maxf(0.,window-dt)
	if down and not was_down: window = SWEEP
	swept = up and not was_up and window>0
	shake = swept or (held_jump and jump_time<HOLD and jump_time+dt>=HOLD)
	if swept: window = 0.
	was_down = down
	was_up = up
	jump_time = jump_time+dt if held_jump else 0.

# The same recognizer runs in solo and on the authoritative LAN host.
# A held driving direction + down must not accidentally spend the only nitro.
func sample(dt: float, horizontal: int, down: bool, y: bool, driving: int, x: bool, grind: bool, ready: bool):
	board = -1
	chord_time = maxf(0.,chord_time-dt)
	counter = false
	cork = 0
	power = 0
	turn = false
	remaining -= dt
	coast = maxf(0.,coast-dt)
	quick = maxf(0.,quick-dt)
	if down and not previous:
		pending_turn = true
		pure_down = false
		phase = 1
		side = 0
		remaining = .46
		carry = driving
		quick = 0.
	if phase>0 and remaining<=0:
		phase = 0
	if phase==1 and down and horizontal==0: pure_down = true
	if down and horizontal!=0 and phase in [1,2]:
		side = horizontal
		phase = 2
	elif not down and phase in [1,2]:
		if phase==2 and horizontal==side and pure_down:
			phase = 3
			remaining = .23
		else:
			phase = 0
	if phase!=0 and carry!=0: coast = .16
	if swept:
		pending_turn = false
		phase = 0
		coast = .16
	if shake and ready: quick = .19
	if x or y:
		# Accept two separate button edges even across a network input tick.
		var key := 1 if x else 2
		var together := (x and y) or (chord_time>0 and key!=chord_key)
		chord_time = 0. if together else .085
		chord_key = key
		if together:
			board = Racer.Throw.TRE360
		elif ready and phase==3 and horizontal in [side,0]:
			power = 2
		elif ready and quick>0:
			power = 1
		if power or together: chord_time = 0.
		elif down:
			board = Racer.Throw.REVERSE if x else Racer.Throw.IMPOSSIBLE
		elif grind:
			counter = x
			if not x: cork = driving if driving else 1
		else:
			board = Racer.Throw.POP if x else Racer.Throw.FLIP
		pending_turn = false
		window = 0.
		phase = 0
		quick = 0.
	if pending_turn and phase==0 and window<=0:
		turn = true
		pending_turn = false
	previous = down

func steering(raw: int, correct: int) -> int:
	if raw==correct: return raw
	if coast>0 and carry!=0: return carry
	return raw
