extends RefCounted

const Racer = preload("res://scripts/racer.gd")
# Pose samples share the position clock. Playback never runs physics or
# collects items, so a saved time is independent of later tuning.
const VALUES := ["tilt","lean","wheel","phase","extra_phase","spin","cork","cabin",
	"shake","rollout","impact","vx","airtime","fall","stun","heat","nitro","blast","shock","ink"]
const SIZE := 44 # Four header bytes and twenty half-precision values.

static func write(data: PackedByteArray, r: Racer):
	var start := data.size()
	data.resize(start+SIZE)
	data[start] = (r.trick+1) | ((r.extra+1)<<4)
	data[start+1] = int(r.grounded) | (int(r.magnetic_air)<<1) | (int(r.grinding)<<2) | ((r.throw_kind&3)<<3) | ((r.throw_kind&4)<<5) | (int(r.cork_dir<0)<<5) | (int(r.cabin_dir<0)<<6)
	data.encode_half(start+2,r.fall_duration)
	for i in VALUES.size(): data.encode_half(start+4+2*i,r.get(VALUES[i]))

static func read(data: PackedByteArray, index: int, r: Racer):
	var start := index*SIZE
	if start<0 or start+SIZE>data.size(): return false
	var actions := data[start]
	r.trick = clampi((actions&15)-1,-1,7)
	r.extra = clampi((actions>>4)-1,-1,7)
	var flags := data[start+1]
	r.grounded = bool(flags&1)
	r.magnetic_air = bool(flags&2)
	r.grinding = bool(flags&4)
	r.throw_kind = mini(Racer.Throw.TRE720,((flags>>3)&3)|((flags>>5)&4))
	r.fold = float(r.grinding)
	r.cork_dir = -1 if flags&32 else 1
	r.cabin_dir = -1 if flags&64 else 1
	r.fall_duration = maxf(.01,data.decode_half(start+2))
	for i in VALUES.size(): r.set(VALUES[i],data.decode_half(start+4+2*i))
	return true
