extends RefCounted

const LENGTH := [12000.0, 15000.0]
const TITLES := ["SIERRA NEÓN", "FUNDICIÓN 13"]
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
const SPRINGS := [
	[765, 1760, 2930, 4640, 5950, 7050, 8000, 9170, 10110, 11240],
	[510, 1190, 2090, 2840, 3740, 4820, 5510, 6540, 7350, 8140, 8850, 9590, 10940, 11650, 12470, 13420, 14220]
]
const SPIKES := [
	[1420, 2500, 3840, 4330, 5470, 6630, 7640, 8670, 9770, 10840, 11710],
	[940, 1700, 2510, 3390, 4340, 5230, 6160, 7030, 7800, 8510, 9270, 10110, 10520, 11350, 12110, 13050, 13860, 14700]
]

var stage: int
var length: float
var title: String
var springs: Array
var spikes: Array
var profile: Array

func _init(index: int):
	stage = index
	length = LENGTH[index]
	title = TITLES[index]
	springs = SPRINGS[index]
	spikes = SPIKES[index]
	profile = PROFILES[index]

# Interpolate height and slope from the same continuous track.
func height(x: float) -> float:
	var u := clampf(x / SPACING, 0, profile.size() - 1)
	var i := int(u)
	var t := u - i
	var last := profile.size() - 1
	var a: float = profile[maxi(i-1, 0)]
	var b: float = profile[i]
	var c: float = profile[mini(i+1, last)]
	var d: float = profile[mini(i+2, last)]
	return b + .5*t*((c-a)+t*((2*a-5*b+4*c-d)+t*(3*b-a-3*c+d)))

func slope(x: float) -> float:
	return (height(x+2) - height(x-2)) * .25
