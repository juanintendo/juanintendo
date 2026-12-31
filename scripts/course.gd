extends RefCounted

const LENGTH := [12000.0, 15000.0]
const TITLES := ["OSO ÁCIDO", "BOCA DISCO"]
const SPACING := 120.0
const PROFILES := [
	[0,0,0,22,55,54,10,-10,38,77,51,10,5,0,-38,-53,-10,25,48,54,
	 31,0,-8,-38,-50,8,66,79,43,10,-23,-43,-8,0,24,46,16,8,-33,-40,
	 8,35,34,10,32,55,80,40,4,-32,-53,-4,45,77,61,24,14,-10,-20,-34,
	 -14,28,66,78,40,11,-37,-43,12,39,54,12,0,10,29,-5,-25,-33,-1,33,
	 60,81,44,0,-36,-60,-25,0,0,20,51,65,21,-4,-31,10,54,41,20,0,0],
	[0,0,0,-19,-54,-40,20,65,65,0,-22,-9,45,94,58,16,-14,-44,-50,-15,
	 30,46,-7,-37,-30,9,65,96,55,26,0,-56,-60,14,66,47,19,45,69,11,
	 -24,-16,48,82,42,-30,-66,-30,0,13,72,78,23,11,-35,-42,10,60,90,44,
	 -23,-68,-53,8,44,18,-20,12,-16,40,80,48,10,-45,-72,-19,31,64,23,-22,
	 -47,0,30,62,38,-24,18,73,93,42,-6,-64,-72,0,40,30,10,-18,25,71,
	 84,24,-19,-50,-27,20,47,88,45,0,-49,-34,29,79,81,34,-8,-19,-30,-28,
	 28,58,27,0,0,0]
]
# Static chrome sections. The sign of the length controls the cart's rotation.
const TWISTS := [
	[Vector2(1032,208),Vector2(3112,-192),Vector2(5092,240),Vector2(7480,-224),Vector2(9560,208),Vector2(10900,-192)],
	[Vector2(920,-192),Vector2(2572,224),Vector2(4092,-208),Vector2(4772,192),Vector2(6872,240),Vector2(8452,-224),Vector2(10112,208),Vector2(11740,-208),Vector2(13792,224)]
]
const PINS := [[769, 2770, 6650, 9100, 10520],[650, 2220, 3680, 6350, 7880, 10890, 13200]]
const MOULDS := [[357, 2230, 4160, 6220, 8420, 10110, 11790],[314, 1790, 3330, 5640, 8260, 9540, 11350, 12720, 14700]]
const SPRINGS := [
	[1760, 2580, 3780, 4640, 5950, 7050, 8250, 9170, 10290, 11540],
	[1500, 1960, 3180, 3540, 5350, 6010, 6470, 7630, 9180, 9760, 10730, 11210, 12500, 13420, 14440]
]
const FRUIT := [
	[552, 2000, 2840, 3980, 4370, 4900, 6320, 6830, 7330, 8750, 9410, 10740, 11710],
	[420, 1730, 2270, 3400, 3880, 5610, 6270, 6740, 8030, 9430, 9970, 11050, 11550, 12880, 13600, 14770]
]

var stage: int
var length: float
var title: String
var springs: Array
var fruit: Array
var twists: Array
var pins: Array
var moulds: Array
var profile: Array

func _init(index: int):
	stage = index
	length = LENGTH[index]
	title = TITLES[index]
	springs = SPRINGS[index]
	fruit = FRUIT[index]
	twists = TWISTS[index]
	pins = PINS[index]
	moulds = MOULDS[index]
	profile = PROFILES[index]

# Interpolate height and slope from the same continuous track.
func terrain(x: float) -> float:
	var u := clampf(x / SPACING, 0, profile.size() - 1)
	var i := int(u)
	var t := u - i
	var last := profile.size() - 1
	var a: float = profile[maxi(i-1, 0)]
	var b: float = profile[i]
	var c: float = profile[mini(i+1, last)]
	var d: float = profile[mini(i+2, last)]
	return b + .5*t*((c-a)+t*((2*a-5*b+4*c-d)+t*(3*b-a-3*c+d)))

func height(x: float) -> float:
	var h := terrain(x)*.79
	for p in moulds:
		var dx: float = x-p
		if absf(dx)<171:
			# The top of the jelly mould is part of the drivable surface.
			var crest := -39.0 + .0034*dx*dx
			h = lerpf(crest,h,smoothstep(58,171,absf(dx)))
	for p in pins:
		var dx: float = x-p
		if absf(dx)<259:
			h = lerpf(-.065*dx,h,smoothstep(145,259,absf(dx)))
	# Blend into a level run-in and run-out. Rendering and collisions use this same surface.
	for span: Vector2 in twists:
		if x < span.x-188: break
		var distance := maxf(span.x-x,x-span.x-absf(span.y))
		if distance < 188:
			return h*smoothstep(24,188,distance)
	return h

func roll(x: float) -> float:
	for span: Vector2 in twists:
		if x<span.x: break
		if x<span.x+absf(span.y):
			var t := (x-span.x)/absf(span.y)
			return signf(span.y)*TAU*lerpf(t,smoothstep(0,1,t),.38)
	return 0.0

func light_cut(x: float) -> float:
	# Entrance and exit of a backlit stretch, independent of frame rate.
	var local := fposmod(x+90,2550 if stage==0 else 2180)
	return smoothstep(980,1230,local)*(1-smoothstep(1580,1900,local))

func slope(x: float) -> float:
	return (height(x+2) - height(x-2)) * .25
