extends RefCounted

# Time in the two supplied mixes, including encoder lead-in. Each phrase is 16
# pulses long. The faster cut uses eighth notes at ~99 quarter notes per minute.
const FUNK := [Vector2(0,0),Vector2(32,15.18),Vector2(128,60.18),
	Vector2(256,120.17),Vector2(384,180.14),Vector2(480,225.13),
	Vector2(560,262.57),Vector2(592,277.56),Vector2(600,281.31)]
const ROCK := [Vector2(0,.27),Vector2(16,5.15),Vector2(64,19.58),Vector2(128,39.04),
	Vector2(192,58.45),Vector2(272,82.76),Vector2(320,97.25),Vector2(384,116.88),Vector2(406,123.47)]
# Phrase order doubles as the backdrop cue sheet.
const DISCO := "intro fork slide flight mirror dance dive steps fork roof break flight weave skates dive mirror fork flight turn dance steps roof break weave slide fork steps flight dive turn mirror skates fork weave roof flight finale"
const BRICKS := "intro dive fork flight roof steps weave mirror turn flight fork slide skates dive roof break flight mirror fork steps weave dive turn flight finale"
var chart: Array
var phrases: PackedStringArray
var markers := PackedFloat32Array()
var speeds: Array[Vector2] = []
var fast: bool
var end_time: float

func _init(red: bool):
	fast = red
	chart = ROCK if fast else FUNK
	phrases = (BRICKS if fast else DISCO).split(" ")
	end_time = chart[-1].y
	# After 78 ticks at 412 px/s², the first boost strip catches the wheel.
	speeds = [Vector2(88.,628.)]
	for change in ([Vector2(8,740),Vector2(64,840),Vector2(176,925),Vector2(320,1040)] if fast else [Vector2(96,676),Vector2(352,724),Vector2(544,800)]):
		speeds.append(Vector2(at(change.x),change.y))
	for beat in range(int(chart[-1].x)+1):
		markers.append(at(beat))

func time(beat: float) -> float:
	for i in range(1,chart.size()):
		var end: Vector2 = chart[i]
		var start: Vector2 = chart[i-1]
		if beat<=end.x: return remap(beat,start.x,end.x,start.y,end.y)
	return end_time

func beat_at(seconds: float) -> float:
	for i in range(1,chart.size()):
		var end: Vector2 = chart[i]
		var start: Vector2 = chart[i-1]
		if seconds<=end.y: return remap(seconds,start.y,end.y,start.x,end.x)
	return chart[-1].x

func at(beat: float) -> float:
	var remaining := time(beat)-.65
	if remaining<0: return 0.
	for i in speeds.size()-1:
		var duration := (speeds[i+1].x-speeds[i].x)/speeds[i].y
		if remaining<duration: return snappedf(speeds[i].x+remaining*speeds[i].y,4.)
		remaining -= duration
	return snappedf(speeds[-1].x+remaining*speeds[-1].y,4.)

func cap(x: float) -> float:
	for i in range(speeds.size()-1,0,-1):
		if x>=speeds[i].x: return speeds[i].y
	return 628.

func phrase(x: float) -> int:
	return clampi((markers.bsearch(x,true)-1)>>4,0,phrases.size()-1)

func twist(c, beat: float, beats: float, degrees: float, revs: int, sign_spin:=1):
	var start := at(beat)
	c.twists.append(Vector4(start,sign_spin*(at(beat+beats)-start),degrees,revs))

func wave(c, beat: float, beats: float, slope: float):
	c.waves.append(Vector3(at(beat),at(beat+beats)-at(beat),slope))

func build(c):
	c.length = markers[-1]
	c.jets.append(88)
	for i in phrases.size():
		var b := i*16
		var side := 1 if i%2==0 else -1
		var bar := phrases[i]
		var unit := cap(at(b+4))
		if i: c.jets.append(int(at(b)))
		match bar:
			"intro":
				c.portals.append(int(at(4)))
				wave(c,5,4,-.79)
				twist(c,10,5,92,3)
			"fork":
				# Both paths have equal arc length and cross at the same beat.
				c.forks.append(Vector3(at(b+3),at(b+13),1.43 if i%3 else 1.17))
				c.portals.append(int(at(b+14)))
			"slide","dive":
				twist(c,b+1,6,104 if bar=="dive" else -86,4,side)
				twist(c,b+7,5,-91 if bar=="dive" else 98,3,-side)
				c.traps.append(-int(at(b+14)))
			"roof","turn":
				var direction := -180 if bar=="roof" else 180
				twist(c,b+1,5,direction,3)
				twist(c,b+10,5,direction,3,-1)
				c.jets.append(int(at(b+7)))
			"flight":
				c.springs.append(int(at(b+2)))
				c.gaps.append(Vector2(at(b+2)+80,snappedf(.86*unit,4)))
				c.fruit.append(int(at(b+4)))
				c.jets.append(int(at(b+7)))
				c.gaps.append(Vector2(at(b+10),snappedf(.57*unit,4)))
				c.fruit.append(int(at(b+10)+unit*.27))
				c.portals.append(int(at(b+15)))
			"steps":
				for j in 3:
					var v := int(at(b+3+j*5))
					if j==1:
						c.gaps.append(Vector2(v,snappedf(unit*.48,4)))
					else: c.traps.append(v if j==0 else -v)
					c.fruit.append(v+int(.22*unit))
			"break","dance":
				c.rests.append(Vector2(at(b+1),at(b+8)))
				for j in [2,6,10,14]: c.fruit.append(int(at(b+j)))
				c.portals.append(int(at(b+8)))
				c.jets.append(int(at(b+12)))
			"weave","mirror":
				var a := 1.32 if bar=="weave" else -.95
				wave(c,b+1,4,a)
				twist(c,b+5,5,side*90,3,side)
				wave(c,b+10,3,-a)
				wave(c,b+13,3,a)
			"skates":
				wave(c,b+1,4,-1.16)
				c.springs.append(int(at(b+6)))
				c.gaps.append(Vector2(at(b+6)+88,snappedf(.80*unit,4)))
				twist(c,b+11,4,side*94,3)
			"finale":
				c.portals.append(int(at(b+2)))
				twist(c,b+4,6,92,4)
				c.jets.append(int(at(b+11)))
				c.springs.append(int(at(b+13)))
				c.gaps.append(Vector2(at(b+13)+80,snappedf(.9*unit,4)))
				c.fruit.append(int(at(b+15)))
