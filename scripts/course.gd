extends RefCounted

# Distances are measured along the rail, even when it points straight up.
const LENGTH := [16000.0, 19200.0, 18000.0, 21000.0]
const TITLES := ["OSO ÁCIDO", "PULSO POLAR", "SOL DE SAL", "FLÍPER LUNAR", "DAME LA COLA", "OFF THE RAILS"]
const STEP := 4
# Start, signed length (spin direction), angle of the climb in degrees, revolutions.
const SCREWS := [
	[Vector4(896,768,-62,2),Vector4(3176,-960,90,3),Vector4(5680,1088,-94,3),
	 Vector4(8224,-832,68,2),Vector4(11120,1216,-91,3),Vector4(13904,-1120,89,3)],
	[Vector4(768,-928,83,2),Vector4(2688,1024,-93,3),Vector4(5152,-1152,96,3),
	 Vector4(7488,960,-84,3),Vector4(9936,-1280,98,4),Vector4(12560,1152,-104,3),
	 Vector4(15040,992,89,3),Vector4(17248,-1248,-90,4)],
	[Vector4(1544,960,79,2),Vector4(4024,-1088,-94,3),Vector4(6600,848,85,2),
	 Vector4(8816,-1216,98,4),Vector4(11808,992,-82,3),Vector4(13904,-888,-90,2),Vector4(15808,1040,91,3)],
	[Vector4(1088,-1024,-90,3),Vector4(3584,832,72,2),Vector4(5032,-1168,104,4),Vector4(7872,880,-98,2),
	 Vector4(10016,-992,-74,3),Vector4(12424,1200,92,4),Vector4(14688,-880,90,3),
	 Vector4(17120,960,-94,3),Vector4(18576,-1056,-92,3)]
]
# Small hills, deep dips and ski jumps, with tangent joins to the level straights.
const WAVES := [
	[Vector3(212,536,-.55),Vector3(1744,672,.76),Vector3(4208,432,-.46),
	 Vector3(6912,380,.59),Vector3(9200,608,-1.02),Vector3(10368,448,.72),
	 Vector3(12520,568,-.91),Vector3(15248,512,.83)],
	[Vector3(188,448,.72),Vector3(1712,448,.68),Vector3(3752,340,.42),
	 Vector3(4512,400,.48),Vector3(6496,528,-1.10),Vector3(8592,576,.83),
	 Vector3(11408,400,.69),Vector3(13888,512,.93),Vector3(16192,456,-.72),Vector3(18560,420,.82)],
	[Vector3(280,1040,-.72),Vector3(2576,728,.90),Vector3(5200,660,-.65),Vector3(5976,516,.51),
	 Vector3(7552,704,-.93),Vector3(10144,536,.87),Vector3(10800,808,-.6),Vector3(12912,568,.71),
	 Vector3(14912,580,-1.00),Vector3(16912,936,-.77)],
	[Vector3(268,560,.68),Vector3(2192,672,-.65),Vector3(4496,388,.42),Vector3(6384,768,-.91),
	 Vector3(8832,596,.84),Vector3(11152,884,-1.1),Vector3(13728,676,.58),
	 Vector3(15632,784,-.88),Vector3(18168,368,.49),Vector3(19744,932,1.02)]
]
const SPRINGS := [[1860,4412,9424,12672,15352],[1752,3920,6680,8704,13976,16284],
	[2792,5432,7840,11088,15104,17064], [2432,6704,9096,11568,13904,16016,20136]
]
const FRUIT := [[464,2008,2832,4552,5216,7152,7632,9580,10208,12824,13544,15516],
	[428,1960,2404,4052,4608,6816,7220,8872,9500,11968,14120,14724,16432,16892,18832],
	[544,1144,2968,3736,5616,6096,7744,8376,10456,11200,13248,13648,15328,17160,17792],
	[500,900,2608,3264,4712,6864,7496,9272,9760,11640,12104,14088,14400,16144,16784,18304,20064,20624]
]
# A boost lane charges on contact. Its final push continues onto the next helix.
const JETS := [[648,2904,5368,7848,10704,13648],[552,2472,4832,7300,9600,12224,14812,16928],
	[1256,3720,6192,8504,11472,13632,14904,16888], [768,3200,4744,7552,9728,12036,14272,16784,18112,20544]
]
const GAPS := [[Vector2(2784,104),Vector2(4456,300),Vector2(5168,128),Vector2(7552,152),Vector2(10136,144),Vector2(13464,152)],
	[Vector2(2344,120),Vector2(3960,320),Vector2(9464,128),Vector2(11896,160),Vector2(14640,156),Vector2(16800,168)],
	[Vector2(3600,124),Vector2(5476,324),Vector2(8392,140),Vector2(10656,136),Vector2(13504,124),Vector2(17832,108)],
	[Vector2(3104,132),Vector2(6744,304),Vector2(7416,128),Vector2(9552,156),Vector2(12176,128),Vector2(14312,112),Vector2(16656,128),Vector2(20432,108)]
]
# Negative = shock spring. Positive = syrup.
const TRAPS := [[2416,-4892,7280,-9800,13104,-15712],[-4488,7048,-8976,11388,-14248,16568,-19072],
	[-1344,3424,-6256,8616,-10416,13112,15664,17408], [880,-2880,4608,-7296,8912,-9840,11200,-13800,16376,-18280,19992]
]
const CUTS := [[3380,6176,8544,11456,14000],[1248,3104,5584,7968,10528,13056,15536,17792],
	[2224,4880,7176,9600,12160,14320,16592],[1720,3936,5720,8360,10584,12928,15424,17680,19200]
]

var stage: int
var length: float
var title: String
var springs: Array
var fruit: Array
var twists: Array
var gaps: Array
var jets: Array
var traps: Array
var path := PackedVector2Array()
var tangents := PackedFloat32Array()

# Each extension starts on a safe straight. The two hairpins use signed
# tangents, so distance along the tube remains monotonic even on the ceiling.
const INSERTS := [[1664,4136,9056,12336],[1696,3712,8448,13712],
	[2504,10032,14792], [2112,6200,13624]
]
const EXTRA := 10240
# Entry to first bend, exit bend and inclination of the first drop.
# A long landing after a technical run, or a short lead-in and a longer roof.
const BENDS := [
	[Vector3i(2208,5888,1),Vector3i(1488,5376,-1),Vector3i(3040,7408,1),Vector3i(1920,6624,-1)],
	[Vector3i(1552,5408,-1),Vector3i(2848,6896,1),Vector3i(1680,6144,1),Vector3i(2512,5696,-1)],
	[Vector3i(2880,6784,1),Vector3i(1536,5136,1),Vector3i(2496,7488,-1)],
	[Vector3i(1696,6464,-1),Vector3i(3008,6624,1),Vector3i(1952,5424,-1)]]
var rests: Array[Vector2] = []
var portals: Array[int] = []
var extensions: Array[int] = []
var waves: Array[Vector3] = []
var cuts: Array[int] = []

func extended(s: float) -> int:
	var result := int(s)
	for start in INSERTS[stage]:
		if s>=start: result += EXTRA
	return result

const Score = preload("res://scripts/score.gd")
var score: Score
var notes: Array[Vector2] = []
var ramps: Array[Vector3] = []
# The second line carries a catch under each launch gap. Both lines
# share song distance so the return reaches the next cue at the same beat.
const UNDER_TIME := 2.60
const DEPTH := 316.
func return_end(lip: float) -> float:
	return lip+snappedf(UNDER_TIME*score.cap(lip),STEP)

func is_lip(x: float) -> bool:
	for drop in ramps:
		if drop.y==x: return true
	return false

var forks: Array[Vector3] = []
var alternate
var high := false
var helix := Vector2.ZERO
var orbit := Vector3.ZERO
var pairs: Array[Vector2] = []
var booster := Vector2.ZERO

func pair_at(x: float) -> Vector2:
	for pair in pairs:
		if x>=pair.x and x<pair.y: return pair
	return Vector2.ZERO

func pair_mix(x: float) -> float:
	var pair := pair_at(x)
	if pair.y==0.: return 0.
	return smoothstep(0.,640.,minf(x-pair.x,pair.y-x))

func ignition(x: float) -> bool:
	return booster.x>0 and x>=booster.x

func final_air(x: float) -> bool:
	return booster.y>0 and x>=booster.y

func in_flight(x: float) -> bool:
	return orbit.z>0 and x>=orbit.y and x<orbit.z

func parallel_angle(x: float, branch: Vector3) -> float:
	# Two symmetric eases integrate to the same horizontal distance, with
	# 174 px between lanes and a level tangent through the central run.
	var d := minf(x-branch.x,branch.y-x)
	if d>=340.: return 0.
	var side := -1. if high else 1.
	return side*(1. if x-branch.x<branch.y-x else -1.)*.41*sin(PI*d/340.)

func on_helix(x: float) -> bool:
	return helix.y>0 and x>=helix.x and x<helix.y

const PREVIEW := 2.24
const CATCH_OFFSET := 560.
var secret := Vector3.ZERO

func on_secret(x: float) -> bool:
	return secret.x>0 and x>=secret.x and x<secret.y

func braid(x: float) -> bool:
	for f in forks:
		if f.z==2. and x>=f.x and x<f.y: return true
	return false

# The same arc-length budget drives both lanes. On the wall each sine cycle
# has zero lateral integral. At the crown the two lobes have equal length
# and opposite lateral displacement, with different curvature on each line.
func tower(x: float, branch: Vector3) -> float:
	var vertical := -PI*.5
	var side := -1. if high else 1.
	if x<helix.x: return vertical*smoothstep(branch.x,helix.x,x)
	if x<helix.y:
		var u := inverse_lerp(helix.x,helix.y,x)
		var phase := TAU*3.*u
		# Each half-wave has equal lateral area. Ease into the first
		# and last lobes from vertical without leaving a sideways drift.
		var bend := cos(phase)
		if u<1./12.: bend = sin(2.*phase)
		if u>11./12.: bend = -sin(2.*phase)
		return vertical+side*1.06*bend
	var crown := lerpf(branch.x,branch.y,.92)
	if x<crown:
		var u := inverse_lerp(helix.y,crown,x)
		return vertical+side*1.66*sin(TAU*u*(1. if high else 2.))
	return vertical*(1.-smoothstep(crown,branch.y,x))

func secret_pitch(x: float) -> float:
	var span := secret.y-secret.x
	var travel := snappedf(span*.68,STEP)
	var u := (x-(secret.y-travel if high else secret.x))/travel
	if u<=0 or u>=1: return 0.
	return (-1. if high else 1.)*.95*sin(TAU*u)


func line(upper: bool):
	return alternate if upper and alternate else self

func _init(index: int, upper:=false):
	stage = index
	title = TITLES[index]
	high = upper
	if index>=4:
		score = Score.new(index==5)
		score.build(self)
		jets.sort()
		if not high: alternate = get_script().new(index,true)
	else: classic(index)
	trace()

func classic(index: int):
	length = extended(LENGTH[index])
	for x in SPRINGS[index]: springs.append(extended(x))
	for x in FRUIT[index]: fruit.append(extended(x))
	for x in JETS[index]: jets.append(extended(x))
	for x in TRAPS[index]: traps.append(signi(x)*extended(absi(x)))
	for x in CUTS[index]: cuts.append(extended(x))
	for g: Vector2 in GAPS[index]: gaps.append(Vector2(extended(g.x),g.y))
	for w: Vector3 in WAVES[index]: waves.append(Vector3(extended(w.x),w.y,w.z))
	for s: Vector4 in SCREWS[index]: twists.append(Vector4(extended(s.x),s.y,s.z,s.w))
	for i in INSERTS[stage].size():
		var base: int = INSERTS[stage][i]+EXTRA*i
		extensions.append(base)
		var bend: Vector3i = BENDS[stage][i]
		var first := bend.x
		var second := bend.y
		var side := bend.z
		twists.append(Vector4(base+first,1280,side*180,3))
		twists.append(Vector4(base+second,-1280,side*180,3))
		for pos in [first+552,second+512]: cuts.append(base+pos)
		var middle := (first+second+1280)>>1
		var exit := second+1280
		# Give the player time to land a trick before the pitch changes.
		var rest: int = (stage+i)%3
		if rest==0:
			rests.append(Vector2(base,base+first-244))
		elif first>=2400:
			# The first crest rolls straight into a descending helical chute.
			waves.append(Vector3(base+96,first-1584,-.92))
			twists.append(Vector4(base+first-1384,-1040,86,3))
			cuts.append(base+first-844)
		else:
			waves.append(Vector3(base+120,first-528,side*1.04))
		if rest==1:
			rests.append(Vector2(base+first+1440,base+second-128))
		else:
			waves.append(Vector3(base+first+1520,896,side*.59))
			if second-first>4000:
				waves.append(Vector3(base+second-1176,896,-side*.71))
		if rest==2:
			rests.append(Vector2(base+exit+184,base+EXTRA-180))
		else:
			var size := EXTRA-exit
			if size>2536:
				# Alternate double dips and a long corkscrew dive after the roof.
				if (stage+i)%2==0:
					twists.append(Vector4(base+exit+460,1184,94,3))
					waves.append(Vector3(base+exit+1800,size-1976,-.93))
				else:
					waves.append(Vector3(base+exit+176,1040,-side*1.03))
					waves.append(Vector3(base+exit+1408,size-1616,side*1.04))
			else:
				waves.append(Vector3(base+exit+148,size-296,-side*.96))
		for pos in [248,first-292,first+1480,middle,second-248,exit+256,EXTRA-580]:
			jets.append(base+pos)
		for pos in [832,first+1912,middle+456,exit+740,EXTRA-236]:
			fruit.append(base+pos)
		# Single-use interactive scenery, with a clear approach and run-out.
		if stage==0 and i==0: portals.append(base+1120)
		if stage==1 and i==1: portals.append(base+exit+1100)
		if stage==2 and i==0: portals.append(base+exit+1060)
		if stage==3 and i==0: portals.append(base+968)
		if stage==3 and i==2: portals.append(base+exit+1168)
	cuts.sort()
	jets.sort()
	fruit.sort()
	twists.sort_custom(func(a,b): return a.x<b.x)
	waves.sort_custom(func(a,b): return a.x<b.x)
	# Keep fruit in jumpable air, outside the magnetic sections.
	fruit = fruit.filter(func(pos): return roll(pos)==0)

func trace():
	var p := Vector2.ZERO
	var last := 0.0
	var px := 0.
	var py := 0.
	var section := 0
	var wave_index := 0
	var fork_index := 0
	var drop_index := 0
	var seam := 0.
	for x in range(0,int(length)+STEP,STEP):
		var angle := 0.0
		if section<twists.size():
			var span: Vector4 = twists[section]
			var t := (x-span.x)/absf(span.y)
			if absf(span.z)==180:
				# Vertical plateau between the two diagonal banks.
				var u := clampf(t,0,1) if span.y>0 else 1-clampf(t,0,1)
				angle = deg_to_rad(span.z)*.5*(smoothstep(0,.37,u)+smoothstep(.63,1,u))
			elif t>=0:
				angle = deg_to_rad(span.z)*smoothstep(0,.35,minf(t,1-t))
			if t>=1: section += 1
		if wave_index<waves.size():
			var wave := waves[wave_index]
			var t := (x-wave.x)/wave.y
			if t>=0 and t<1: angle += wave.z*sin(TAU*t)
			if t>=1: wave_index += 1
		if drop_index<ramps.size():
			var run := ramps[drop_index]
			var left := run.y-x
			if left<=0:
				drop_index += 1
			elif x>=run.x:
				# Positive screen Y is downhill. A quarter pipe rounds into an uphill lip.
				angle = run.z*smoothstep(0,320,x-run.x)
				angle = lerpf(angle,-.69 if stage==4 else -.60,1.-smoothstep(40,430,left))
		if orbit.y>0 and x>=orbit.x and x<orbit.y:
			var descent := 1.43*smoothstep(0.,510.,x-orbit.x)
			angle = lerpf(-1.22,descent,smoothstep(35.,710.,orbit.y-x))
		if ignition(x) and x<booster.y:
			angle = -.51*smoothstep(0.,470.,x-booster.y+470.)
		if on_secret(x): angle = secret_pitch(x)
		var rejoin := false
		if fork_index<forks.size():
			var branch := forks[fork_index]
			if x>=branch.x:
				if x==branch.x: seam = p.y
				var t := (x-branch.x)/(branch.y-branch.x)
				# Integrate the tangent by distance: two short arcs counter a
				# double-length centre arc. Its steepest point is the crossover.
				var a := sin(4*PI*t) if t<.25 else (-sin(2*PI*(t-.25)) if t<.75 else sin(4*PI*(t-.75)))
				angle = tower(x,branch) if branch.z==2. else a*branch.z*(-1 if high else 1)
				if branch.z==3.: angle = parallel_angle(x,branch)
				if t>=1:
					rejoin = true
					fork_index += 1
					angle = 0.
		if x>0:
			px += cos((last+angle)*.5)*STEP
			py += sin((last+angle)*.5)*STEP
			p = Vector2(px,py)
		if rejoin and forks[fork_index-1].z!=2.:
			p.y = seam
			py = seam
		path.append(p)
		tangents.append(angle)
		last = angle

	if high:
		for drop in ramps:
			var lip := drop.y
			var start := lip+score.cap(lip)*1.61
			var end := return_end(lip)
			for k in range(roundi(lip/STEP),roundi(end/STEP)):
				var u := clampf((k*STEP-start)/(end-start),0.,1.)
				path[k].y += DEPTH*(1.-smoothstep(0.,1.,u))
				tangents[k] = atan(-6.*DEPTH*u*(1.-u)/(end-start))

func direction(x: float) -> int:
	return -1 if absf(angle_at(x))>PI*.5+.001 else 1

func ceiling(x: float) -> bool:
	return absf(angle_at(x))>PI*.6 and roll(x)==0

func freestyle(x: float) -> bool:
	for zone in rests:
		if x>=zone.x and x<zone.y: return true
	return false

func point(x: float) -> Vector2:
	if x<=0: return Vector2(x,0)
	if x>=length: return path[-1]+Vector2(x-length,0)
	var i := floori(x/STEP)
	return path[i].lerp(path[i+1],x/STEP-i)

func angle_at(x: float) -> float:
	if x<=0 or x>=length: return 0
	var i := floori(x/STEP)
	return lerpf(tangents[i],tangents[i+1],x/STEP-i)

func normal(x: float) -> Vector2:
	return Vector2.UP.rotated(angle_at(x))

func height(x: float) -> float:
	return point(x).y

func roll(x: float) -> float:
	if high and not pairs.is_empty():
		var pair := pair_at(x)
		if pair.y>0.: return PI*smoothstep(315.,755.,minf(x-pair.x,pair.y-x))
	for span: Vector4 in twists:
		if x<span.x: break
		if x<span.x+absf(span.y):
			var t := (x-span.x)/absf(span.y)
			return signf(span.y)*TAU*span.w*lerpf(t,smoothstep(0,1,t),.21)
	return 0.0

func gap_at(x: float) -> bool:
	for gap: Vector2 in gaps:
		if x<gap.x: break
		if x<gap.x+gap.y: return not (high and is_lip(gap.x))
	return false

func light_cut(x: float) -> float:
	for cut: int in cuts:
		var d := absf(x-cut)
		if d<470: return 1.0-smoothstep(180,470,d)
	return 0.0
