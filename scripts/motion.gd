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
var y_buffer := 0.

func sample(dt: float, horizontal: int, down: bool, y: bool, driving: int) -> bool:
	cork = 0
	turn = false
	remaining -= dt
	y_buffer = maxf(0.,y_buffer-dt)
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
	if phase==2 and y:
		y_buffer = .08
	if phase==2 and not down and horizontal==side:
		phase = 3
		remaining = .23
	if phase==1 and not down:
		turn = buffered
		buffered = false
		phase = 0
	if phase==3 and (y or y_buffer>0) and (horizontal==side or horizontal==0):
		cork = side
		y_buffer = 0.
		phase = 0
		buffered = false
		coast = .19
	if phase!=0 and driving!=0: coast = .13
	previous = down
	return cork!=0 or y_buffer>0 and y

func steering(raw: int, correct: int) -> int:
	if raw==correct: return raw
	if coast>0 and carry!=0: return carry
	return raw
