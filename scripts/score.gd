extends RefCounted

# Time in the two supplied mixes, including encoder lead-in. Each phrase is 16
# pulses long. The faster cut uses eighth notes at ~99 quarter notes per minute.
const FUNK := [Vector2(0,0),Vector2(32,15.18),Vector2(128,60.18),
	Vector2(256,120.17),Vector2(384,180.14),Vector2(480,225.13),
	Vector2(560,262.57),Vector2(592,277.56),Vector2(600,281.31)]
const ROCK := [Vector2(0,.27),Vector2(16,5.15),Vector2(64,19.58),Vector2(128,39.04),
	Vector2(192,58.45),Vector2(272,82.76),Vector2(320,97.25),Vector2(384,116.88),Vector2(406,123.47)]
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
	if fast: phrases = BRICKS.split(" ")
	end_time = chart[-1].y
	# After 78 ticks at 412 px/s², the first boost strip catches the wheel.
	speeds = [Vector2(88.,628.)]
	for change in ([Vector2(8,740),Vector2(64,840),Vector2(176,925),Vector2(320,1040),Vector2(388,1380)] if fast else [Vector2(96,676),Vector2(352,724),Vector2(544,800)]):
		speeds.append(Vector2(at(change.x),change.y))
	for beat in range(int(chart[-1].x)+1):
		markers.append(at(beat))

func song_time(elapsed: float) -> float:
	return fposmod(elapsed,126.72 if fast else 283.992)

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
	return clampi((markers.bsearch(x,true)-1)>>4,0,(markers.size()-2)>>4)

func twist(c, beat: float, beats: float, degrees: float, revs: int, sign_spin:=1):
	var start := at(beat)
	c.twists.append(Vector4(start,sign_spin*(at(beat+beats)-start),degrees,revs))

func wave(c, beat: float, beats: float, slope: float):
	c.waves.append(Vector3(at(beat),at(beat+beats)-at(beat),slope))

# A note is a physical takeoff line. Place the hazard just after the
# musical accent, leaving room for the player to press on the actual beat.
func note(c,b: float, obstacle:=0):
	var x := at(b)
	var unit := cap(x)
	var edge := snappedf(x+unit*.21,4)
	c.notes.append(Vector2(x,b))
	if obstacle==0:
		c.gaps.append(Vector2(edge,snappedf(unit*.48,4)))
	else:
		c.traps.append(int(edge)*obstacle)
	c.fruit.append(int(x+unit*.27))

func plunge(c,start: float,lip: float,angle: float):
	var x := at(lip)
	c.ramps.append(Vector3(at(start),x,deg_to_rad(angle)))
	c.jets.append(int(at(start+1)))
	c.jets.append(int(x)-152)
	c.gaps.append(Vector2(x,snappedf(cap(x)*1.44,4)))
	c.jets.append(int(at(lip+5)))

func split(c,start: float,end: float,slope: float):
	c.forks.append(Vector3(at(start),at(end),slope))
	c.portals.append(int(at(end+1)))

func roof(c,start: float,end: float,duration: float,sign_y: int):
	twist(c,start,duration,180*sign_y,3)
	twist(c,end-duration,duration,180*sign_y,3,-1)

# Through-composed in pulses. Calls, answers and solos have their own lengths.
func sabores(c):
	c.portals.append(int(at(4)))
	wave(c,5,4,-.79)
	twist(c,10,5,92,3)
	split(c,19,29,1.43)
	# Bass pickup, then a descending call into the first brass hit.
	for b in [34,38,42]: note(c,b)
	twist(c,45,7,-82,4)
	plunge(c,53,64,55)
	twist(c,70,6,96,3,-1)
	twist(c,76,4,-70,2)
	note(c,82,-1)
	note(c,86)
	wave(c,90,6,-1.03)
	# Avenida, maní, mango y parchita.
	c.portals.append(int(at(97)))
	wave(c,98,6,.83)
	for b in [106,110,114,118]: note(c,b,int(b==110))
	twist(c,121,7,-91,3)
	c.rests.append(Vector2(at(128),at(133)))
	plunge(c,134,144,55)
	split(c,151,162,1.26)
	for b in [166,170,174,177]: note(c,b,-1 if b==170 else 0)
	twist(c,181,9,101,5)
	# Guitar climbs, horns turn the world upside down.
	roof(c,193,211,6,-1)
	wave(c,212,3,-.93)
	wave(c,215,5,1.31)
	twist(c,220,8,-104,5,-1)
	note(c,231)
	note(c,236,1)
	c.portals.append(int(at(240)))
	wave(c,242,5,-.7)
	wave(c,247,4,1.12)
	twist(c,251,5,-77,3)
	split(c,257,265,1.51)
	note(c,268)
	note(c,272)
	twist(c,275,7,93,4,-1)
	twist(c,282,5,-103,2)
	# Chorus dives straight into a brass exchange.
	plunge(c,289,304,60)
	roof(c,310,323,4,1)
	# Percussion break. COCO / FRESA / LO QUE SEA / APÚRATE.
	for b in [326,330,334,338,344]: note(c,b)
	c.portals.append(int(at(348)))
	twist(c,350,10,-97,6)
	split(c,362,376,2.)
	# Six pulses, one crossover per beat. Both rails consume the same
	# arc length, but the cooler circles its own tube the opposite way.
	twist(c,363,6,0,4,-1 if c.high else 1)
	c.helix = Vector2(at(363),at(369))
	twist(c,378,4,87,2)
	twist(c,382,6,-102,3,-1)
	c.springs.append(int(at(390)))
	c.gaps.append(Vector2(at(390)+76,snappedf(.86*cap(at(390)),4)))
	c.fruit.append(int(at(391)))
	c.rests.append(Vector2(at(396),at(400)))
	c.fruit.append(int(at(399)))
	note(c,402,1)
	note(c,405,-1)
	note(c,410)
	note(c,413)
	twist(c,416,9,106,5)
	wave(c,425,5,-.84)
	roof(c,431,447,5,-1)
	# The fridge opens. Save the longest free flight for the band reveal.
	plunge(c,448,464,55)
	c.portals.append(int(at(470)))
	for b in [474,478,482]: note(c,b,1 if b==478 else 0)
	twist(c,486,6,88,3)
	twist(c,492,5,-78,2,-1)
	twist(c,497,4,95,2)
	split(c,503,515,1.36)
	wave(c,517,6,1.41)
	note(c,525)
	note(c,528,-1)
	twist(c,531,10,-93,6)
	c.portals.append(int(at(543)))
	roof(c,545,559,5,1)
	for b in [562,566,569,574]: note(c,b)
	plunge(c,578,590,58)
	c.portals.append(int(at(596)))
	for beat in [16,32,68,96,120,128,165,180,192,212,240,274,325,352,389,416,430,472,486,519,544,560]:
		c.jets.append(int(at(beat)))
	c.jets.sort()

func build(c):
	c.length = markers[-1]
	c.jets.append(88)
	if not fast:
		sabores(c)
		return
	for i in phrases.size():
		var b := i*16
		var side := 1 if i%2==0 else -1
		var bar := phrases[i]
		var unit := cap(at(b+4))
		if i: c.jets.append(int(at(b)))
		# Break the short track into runs of different lengths.
		if i in [3,16]:
			plunge(c,b+1,b+8,55 if i==3 else 62)
			continue
		if i==9:
			# Shared lip, upper platform, concealed catch below.
			c.secret = Vector3(at(b+2),at(b+15),snappedf(unit*.265,4.))
			continue
		if i==18:
			orbit(c)
			break
		if i==17:
			roof(c,b+1,b+15,4,-1)
			continue
		match bar:
			"intro":
				c.portals.append(int(at(4)))
				wave(c,4,6,1.05)
				twist(c,10,5,92,3)
			"fork":
				# Both paths have equal arc length and cross at the same beat.
				c.forks.append(Vector3(at(b+3),at(b+(12 if i==10 else 13)),1.43 if i%3 else 1.17))
				c.portals.append(int(at(b+14)))
			"slide","dive":
				twist(c,b+1,6,104 if bar=="dive" else -86,4,side)
				twist(c,b+7,5,-91 if bar=="dive" else 98,3,-side)
				wave(c,b+12,4,.85)
			"roof","turn":
				var direction := -180 if bar=="roof" else 180
				twist(c,b+1,5,direction,3)
				twist(c,b+10,5,direction,3,-1)
				c.jets.append(int(at(b+7)))
			"flight":
				c.springs.append(int(at(b+1)))

				c.fruit.append(int(at(b+4)))
				c.jets.append(int(at(b+7)))
				wave(c,b+8,7,-.94)
				c.portals.append(int(at(b+15)))
			"steps":
				parallel(c,b+1,b+15)
			"break","dance":
				c.rests.append(Vector2(at(b+1),at(b+8)))
				for j in [2,6,10,14]: c.fruit.append(int(at(b+j)))
				c.portals.append(int(at(b+8)))
				wave(c,b+8,7,1.14)
				c.jets.append(int(at(b+12)))
			"weave","mirror":
				if i==7:
					# Long plunge, a banked climb, then room to set up for the ceiling.
					wave(c,b+1,9,1.24)
					twist(c,b+10,5,-78,3,-1)
					continue
				var a := 1.32 if bar=="weave" else -.95
				wave(c,b+1,4,a)
				twist(c,b+5,5,side*90,3,side)
				wave(c,b+10,3,-a)
				wave(c,b+13,3,a)
			"skates":
				wave(c,b+1,4,-1.16)
				c.springs.append(int(at(b+5)))
				wave(c,b+13,3,-.54)

func parallel(c, first: int, last: int):
	# A fixed pair of rails. The upper cart rides beneath its rail.
	c.forks.append(Vector3(at(first),at(last),3.))
	c.pairs.append(Vector2(at(first),at(last)))

func orbit(c):
	wave(c,288,8,1.22)
	wave(c,296,7,-.85)
	parallel(c,304,350)
	for b in [305,320,342,350]: c.jets.append(int(at(b)))
	# Last gear is 1040 px/s. Twenty pulses are very nearly six seconds.
	var lip := at(368)
	c.orbit = Vector3(at(351),lip,lip+cap(lip)*6.)
	# The tangent comes from the descent. The screw adds only axial roll.
	twist(c,352,16,0,6)
	c.booster = Vector2(at(388),at(398))
	c.rests.append(Vector2(c.orbit.z,c.booster.y-480.))
	c.jets.append(int(c.booster.x))
