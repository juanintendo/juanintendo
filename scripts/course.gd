extends RefCounted

# Distances are measured along the rail, even when it points straight up.
const LENGTH := [16000.0, 19200.0]
const TITLES := ["OSO ÁCIDO", "PULSO POLAR"]
const STEP := 4
# Start, signed length (spin direction), angle of the climb in degrees, revolutions.
const SCREWS := [
	[Vector4(896,768,-62,2),Vector4(3176,-960,90,3),Vector4(5680,1088,-94,3),
	 Vector4(8224,-832,68,2),Vector4(11120,1216,-91,3),Vector4(13904,-1120,89,3)],
	[Vector4(768,-928,83,2),Vector4(2688,1024,-93,3),Vector4(5152,-1152,96,3),
	 Vector4(7488,960,-84,3),Vector4(9936,-1280,98,4),Vector4(12560,1152,-104,3),
	 Vector4(15040,992,89,3),Vector4(17248,-1248,-90,4)]
]
# Small hills, deep dips and ski jumps, with tangent joins to the level straights.
const WAVES := [
	[Vector3(212,536,-.55),Vector3(1744,672,.76),Vector3(4208,432,-.46),
	 Vector3(6912,380,.59),Vector3(9200,608,-1.02),Vector3(10368,448,.72),
	 Vector3(12520,568,-.91),Vector3(15248,512,.83)],
	[Vector3(188,448,.72),Vector3(1712,448,.68),Vector3(3752,340,.42),
	 Vector3(4512,400,.48),Vector3(6496,528,-1.10),Vector3(8592,576,.83),
	 Vector3(11408,400,.69),Vector3(13888,512,.93),Vector3(16192,456,-.72),Vector3(18560,420,.82)]
]
const SPRINGS := [[1860,4412,9424,12672,15352],[1752,3920,6680,8704,13976,16284]]
const FRUIT := [[464,2008,2832,4552,5216,7152,7632,9580,10208,12824,13544,15516],
	[428,1960,2404,4052,4608,6816,7220,8872,9500,11968,14120,14724,16432,16892,18832]]
# A boost lane charges on contact. Its final push continues onto the next helix.
const JETS := [[648,2904,5368,7848,10704,13648],[552,2472,4832,7176,9600,12224,14812,16928]]
const GAPS := [[Vector2(2784,104),Vector2(4456,300),Vector2(5168,128),Vector2(7552,152),Vector2(10136,144),Vector2(13464,152)],
	[Vector2(2344,120),Vector2(3960,320),Vector2(9464,128),Vector2(11896,160),Vector2(14640,156),Vector2(16800,168)]]
# Negative = shock spring. Positive = syrup.
const TRAPS := [[2416,-4892,7280,-9800,13104,-15712],[-4488,7048,-8976,11388,-14248,16568,-19072]]
const CUTS := [[3380,6176,8544,11456,14000],[1248,3104,5584,7968,10528,13056,15536,17792]]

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

func _init(index: int):
	stage = index
	length = LENGTH[index]
	title = TITLES[index]
	springs = SPRINGS[index]
	fruit = FRUIT[index]
	twists = SCREWS[index]
	gaps = GAPS[index]
	jets = JETS[index]
	traps = TRAPS[index]
	var p := Vector2.ZERO
	var last := 0.0
	for x in range(0,int(length)+STEP,STEP):
		var angle := 0.0
		for span: Vector4 in twists:
			if x<span.x: break
			var t := (x-span.x)/absf(span.y)
			if t<=1:
				# Steep central wall with a gentle lead-in and a curling exit.
				angle = deg_to_rad(span.z)*smoothstep(0,.35,minf(t,1-t))
				break
		for wave: Vector3 in WAVES[index]:
			if x<wave.x: break
			var t := (x-wave.x)/wave.y
			if t<=1:
				angle = wave.z*sin(TAU*t)
				break
		if x>0: p += Vector2.from_angle((last+angle)*.5)*STEP
		path.append(p)
		tangents.append(angle)
		last = angle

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
	for span: Vector4 in twists:
		if x<span.x: break
		if x<span.x+absf(span.y):
			var t := (x-span.x)/absf(span.y)
			return signf(span.y)*TAU*span.w*lerpf(t,smoothstep(0,1,t),.21)
	return 0.0

func gap_at(x: float) -> bool:
	for gap: Vector2 in gaps:
		if x<gap.x: break
		if x<gap.x+gap.y: return true
	return false

func light_cut(x: float) -> float:
	for cut in CUTS[stage]:
		var d := absf(x-cut)
		if d<470: return 1.0-smoothstep(180,470,d)
	return 0.0
