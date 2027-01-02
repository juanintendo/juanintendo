extends SceneTree
const Racer = preload("res://scripts/racer.gd")
const Course = preload("res://scripts/course.gd")
const Pilot = preload("res://scripts/pilot.gd")
const Replay = preload("res://scripts/replay.gd")
const DT := 1./120.
var failures := 0
var c := Course.new(0)

func check(ok: bool, message: String):
	if not ok:
		failures+=1
		push_error(message)

func drive(p: Pilot, keys: int, frames: int):
	p.edges |= keys & ~p.held
	p.held = keys
	for i in frames: p.simulate(c,DT,i*DT)

func pose(p: Pilot):
	var ghost := Racer.new()
	var tape := PackedByteArray()
	Replay.write(tape,p.r)
	Replay.read(tape,0,ghost)
	var packet := PackedFloat32Array()
	var client := Pilot.new(1,2,0,1)
	p.append_state(packet)
	client.receive(packet,0,c)
	for r in [client.r,ghost]:
		check(r.trick==p.r.trick and absf(r.phase-p.r.phase)<.001 and r.throw_kind==p.r.throw_kind,"Pose differs after serialization")
	if p.r.landing_time>0: check(client.r.landing==p.r.landing,"Landing grade on the guest")

func _init():
	for first in [8,16]:
		for held in [12,22,32,49]:
			var p := Pilot.new(0,1,0,0)
			drive(p,4|first,13)
			drive(p,24,held)
			check(p.r.trick==Racer.FREE,"Delayed second shoulder")
			pose(p)
			drive(p,0,87-held-13)
			match held:
				12:
					check(p.r.trick==Racer.BUNNY and p.r.points==250 and not p.r.grounded,"Cooler touchdown")
					pose(p)
					drive(p,0,215)
					check(p.r.grounded and p.r.hop==3 and p.r.stun==0,"Three hops and recovery")
				22: check(p.r.landing=="CHUCUTO" and p.r.stun==0 and p.r.points==0,"Sloppy")
				32: check(p.r.stun>0 and p.r.points==0,"Sideways crash")
				49: check(p.r.landing=="¡FINO! +100" and p.r.points>=100 and p.r.stun==0,"Wheels down")
	var table := Pilot.new(0,1,0,0)
	drive(table,4|24,12)
	check(table.r.trick==5,"Immediate shoulders still perform a table")
	for button in [8,16,24]:
		var p := Pilot.new(0,1,0,0)
		p.r.x = c.twists[0].x+40.
		p.r.y = c.height(p.r.x)
		p.r.vx = Racer.BLAST
		drive(p,34|button,25)
		var expected := Racer.Throw.AXIS if button==16 else (Racer.Throw.BARREL if button==8 else Racer.Throw.FUSION)
		check(p.r.throw_kind==expected and p.r.cabin>0 and p.r.grounded,"Grind shoulder move")
		check(p.r.vx>Racer.BLAST*1.50,"Speed on the uphill screw")
		pose(p)
		drive(p,34,61)
		check(p.r.points>=Racer.THROW_POINTS[expected],"Grind points")
	print("Chola failures ",failures)
	quit(1 if failures else 0)
