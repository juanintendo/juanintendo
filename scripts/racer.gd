extends RefCounted

const Course = preload("res://scripts/course.gd")
const TRICKS := ["FRONT", "BACK", "CAVA", "Z FLIP", "ROLL", "MESA", "REBOTE", "360", "SHAKE", "EJE LIBRE", "BUNNY INVERTIDO"]
const DURATIONS := [.30, .30, .225, .39, .29, .32, .36, .265]
const CRUISE := 330.0
const SPIN_TIME := .58
const COOLDOWN := 3.0
const HOLD_DELAY := .145
const JET_SPEED := 512.0
const MAX_SPEED := 442.0
const BLAST := 628.0
const GRAVITY := 874.0
const CRASH_TIME := .38
const RETURN_TIME := .52

# Shake is an overlay: no trick slot or rotation is consumed.
const SHAKE_ID := 8
const SHAKE_TIME := .60
const SHAKE_CD := 1.15
var shake := 0.
var shake_cd := 0.
var shake_counted := false

# The normal, reverse and end-over-end throws share the sprung fork.
enum Throw { FLIP, POP, REVERSE, IMPOSSIBLE, TRE360, TRE720, AXIS, BARREL, FUSION }
const THROWS := ["CABINA FLIP","POP SHOVE-IT","REVERSE","IMPOSSIBLE","360 FLIP","720 FLIP","EJE","TIRABUZÓN","TORNADO"]
const THROW_POINTS := [550,550,550,550,850,1600,550,550,1050]
const BOTH := 2
const FREE := 9
const BUNNY := 10
const CLEAN := .066
const SLOPPY := .155
var free_dir := 1
var free_speed := 0.
var hop := 0
const LANDINGS := ["","¡FINO! +100","CHUCUTO","¡DE CABEZA! +250"]
var landing := ""
var landing_time := 0.
var shoulder_window := 0.
var fold := 0.
var dive_power := 0.
var ramp_speed := 0.
var no_hands := false
var throw_kind := Throw.FLIP
var next_throw := -1
var throw_buffer := 0.
var grinding := false
var grind_time := 0.
var charge := 0
var spent := false
var nitro := 0.
var full_power := false
var heat := 0.
const NITRO_TIME := 3.2
const HEAT_TIME := 1.15
var last_style := -1

const CABIN_TIME := .69
const CABIN_CD := .78
var cabin := 0.
var cabin_cd := 0.
var cabin_dir := 1
const CORK_TIME := .69
const CORK_CD := 3.4
var cork := 0.
var cork_cd := 0.
var cork_dir := 1
var magnetic_air := false
var dropping := false
var secret_seen := false
var shortcut := 0.
const SHORTCUT_TIME := 1.22
const SHORTCUT_GAIN := .07
var return_at := 0.
var launch_lock := false
var rhythm_hits := 0
var big_air := false
var runout := 0.
var top_lane := true
var upper := false
var fork := 0
var ink := 0.
var limit := BLAST
var x := 0.0
var y := 0.0 # contact patch
var vx := 0.0
var vy := 0.0
var grounded := true
var wheel := 0.0
var tilt := 0.0
var coyote := 0.0
var lift := 0.0
var lean := 0.0
var lean_rate := 0.0
var fall := 0.0
var fall_duration := RETURN_TIME
var recovery := 0.0
var blast := 0.0
var syrup := 0.0
var shock := 0.0
var jet := 0
var portal := 0
var last_gate := -1
var trap := 0
var gap := 0
var falls := 0
var dodges := 0
var jets_hit := 0
var airtime := 0.0
var pulse := -1
var rings := 0
var jump_buffer := 0.0
var queued := -1
var trick := -1
var phase := 0.0
var extra := -1
var extra_phase := 0.0
var idle := 0.0
var spin := 0.0
var cooldown := 0.0
var spin_on_rail := false
var hold_dir := 0
var hold_time := 0.0
var pitch := 0.0
var rollout := 0.0
var bounced := false
var sequence: Array[int] = []
var last_trick := -1
var style := ""
var perfect := false
var chain := 0
var chain_time := 0.0
var points := 0
var best_chain := 0
var turbo := 0.0
var stun := 0.0
var impact := 0.0
var spring := 0
var cherry := 0
var picked := 0
var twist_index := 0
var clean_roll := true
var rolls := 0
var finish := -1.0
var message := ""
var message_time := 0.0
var ai := false
var show_pilot := false
var show_partner := false
var events: Array[String] = []

func signal_event(what: String, caption: String = ""):
	events.append(what)
	if caption:
		if what != "boost" and not (what=="jet" and chain_time>0):
			style = ""
			perfect = false
		message = caption
		message_time = .88

func launch(power: float, pad:=false):
	no_hands = false
	big_air = false
	grounded = false
	coyote = 0
	airtime = 0
	lift = clampf(vx/BLAST,0,1)
	vy = -power
	jump_buffer = 0.0
	sequence.clear()
	bounced = false
	rollout = 0
	signal_event("spring" if pad else "jump")

func update_pitch(dt: float, direction: int):
	if direction!=hold_dir:
		hold_dir = direction
		hold_time = 0.
	hold_time = hold_time+dt if direction!=0 else 0.
	var aim := direction*smoothstep(HOLD_DELAY,.38,hold_time)
	pitch = move_toward(pitch,aim,dt*(6.8 if direction==0 else 5.3))

func shoulders(dt: float, held: int, edge: int, grind: bool) -> int:
	# Two simultaneous edges still make a table. Stagger the second
	# shoulder after holding the first to take control of both axes.
	shoulder_window = maxf(0.,shoulder_window-dt)
	if trick==BUNNY: return -1
	if grind and edge in [0,1,5] and trick!=FREE:
		var move := Throw.FUSION if edge==5 or held==BOTH else (Throw.BARREL if edge==0 else Throw.AXIS)
		if shoulder_window>0 and throw_kind in [Throw.AXIS,Throw.BARREL] and move!=throw_kind:
			throw_kind = Throw.FUSION
			signal_event("counter","TORNADO")
		elif cabin_cd<=0.:
			cabin_flip(1,move)
			shoulder_window = .095
		return -1
	if not grounded and not grind and held==BOTH and trick!=FREE:
		if hold_time>=.08 and trick in [-1,0,1] and extra<0 and spin<=0 and cabin<=0 and cork<=0:
			free_dir = hold_dir
			phase = fposmod(free_dir*smoothstep(0.,1.,phase),1.) if trick>=0 else 0.
			free_speed = 1.57*free_dir
			trick = FREE
			queued = -1
			signal_event("trick","¡LÚCETE!")
		elif edge in [0,1,5]:
			if trick in [0,1] and phase<.29:
				trick = 5
				return -1
			return 5
	if trick==FREE:
		var rate := free_dir*1.57 if held==BOTH else held*.54
		free_speed = move_toward(free_speed,rate,dt*22.)
		var advance := phase+dt*free_speed
		if advance>=1. or advance<0.:
			if absf(free_speed)>1.: sequence.append(FREE)
		phase = fposmod(advance,1.)
		return -1
	return edge

func counterspin(locked: bool):
	if cabin>0 or cork>0 or cooldown>0 or stun>0 or shock>0 or fall>0: return
	if trick>=2 or extra>=2 or queued>=2: return
	rollout = 0
	spin = SPIN_TIME
	cooldown = COOLDOWN
	spin_on_rail = locked and grounded
	points += 350 if spin_on_rail else 150
	vx = maxf(vx,minf(limit,vx+(72 if spin_on_rail else 32)))
	turbo = maxf(turbo,.85)
	reward(15,9)
	signal_event("counter","ÓRBITA +350" if spin_on_rail else "CONTRA +150")

func corkscrew(direction: int):
	if cabin>0 or cork_cd>0 or spin>0 or shock>0 or stun>0 or fall>0: return
	cork_dir = signi(direction)
	cork = CORK_TIME
	cork_cd = CORK_CD
	rollout = 0
	points += 450 if grounded else 700
	turbo = maxf(turbo,.85)
	vx = maxf(vx,minf(limit,vx+54))
	reward(14,11)
	signal_event("counter","TIRABUZÓN")

func cabin_flip(direction: int, kind := Throw.FLIP):
	if cabin_cd>0 or spin>0 or cork>0 or shock>0 or stun>0 or fall>0: return
	if trick>=2 or extra>=2 or queued>=2: return
	throw_kind = kind
	cabin_dir = signi(direction)
	cabin = CABIN_TIME
	cabin_cd = CABIN_CD
	rollout = 0.
	signal_event("counter",THROWS[kind])

func reward(id: int, amount: int):
	# A repeated move pays less than switching tricks. The boost can exceed
	# the musical cruise speed, including when a rider is already at MAX.
	if ai: return
	if not spent:
		charge = mini(100,charge+(amount if id!=last_style else maxi(1,amount/2)))
	last_style = id
	heat = HEAT_TIME
	turbo = maxf(turbo,.85)

func gain() -> float:
	var extra_speed := .065*smoothstep(0.,.32,heat)
	if grinding and grounded: extra_speed = maxf(extra_speed,dive_power)
	if nitro>0: extra_speed = maxf(extra_speed,(.32 if full_power else .22)*smoothstep(0.,.4,nitro))
	return 1.+extra_speed

func freestyle(dt: float, pressed: bool, magnetic: bool, grind: bool, power: int):
	var active := fall<=0 and stun<=0 and shock<=0 and syrup<=0
	shake_cd = maxf(0.,shake_cd-dt)
	shake = maxf(0.,shake-dt)
	heat = maxf(0.,heat-dt)
	nitro = maxf(0.,nitro-dt)
	if pressed and shake_cd<=0 and active:
		shake = SHAKE_TIME
		shake_cd = SHAKE_CD
		shake_counted = false
		signal_event("trick","SHAKE")
	if shake>0 and not grounded and not shake_counted:
		sequence.append(SHAKE_ID)
		shake_counted = true
	grinding = active and grind
	fold = move_toward(fold,float(grinding),dt*(6.8 if grinding else 5.7))
	if grinding and not grounded and not no_hands and fold>.72:
		no_hands = true
		sequence.append(2)
		signal_event("counter","¡MIRA MAMÁ, SIN MANOS!")
	if grinding and grounded and (magnetic or dive_power>0.) and vx>80.:
		if grind_time==0.: signal_event("counter","GRIND")
		grind_time += dt
		if grind_time>=.45:
			grind_time -= .45
			points += 175
			reward(16,6)
	else:
		grind_time = 0.
	if active and power>0 and charge>=100 and not spent:
		spent = true
		charge = 0
		nitro = NITRO_TIME
		full_power = power==2
		signal_event("jet","NITRO +32%" if full_power else "NITRO +22%")
	limit *= gain()

func crash():
	throw_buffer = 0.
	shake = 0.
	grinding = false
	grind_time = 0.
	heat = 0.
	nitro = 0.
	cabin = 0.
	launch_lock = false
	cork = 0
	spin = 0
	pitch = 0
	vx = minf(vx * .44, 104)
	stun = CRASH_TIME
	blast = 0
	turbo = 0
	chain = 0
	chain_time = 0
	last_trick = -1
	trick = -1
	extra = -1
	queued = -1
	sequence.clear()
	signal_event("crash", "¡QUÉ ROLLO!")

func combo_name() -> String:
	if sequence.size() < 2:
		return ""
	if sequence.has(SHAKE_ID): return "SHAKE MIX"
	if sequence.has(6): return "CABEZA"
	if sequence.has(5): return "MESA"
	if sequence.has(4) and sequence.has(2): return "TURBINA"
	if sequence.count(sequence[0])==sequence.size():
		return (["","","DOBLE","TRIPLE","MEGA"][mini(4,sequence.size())]+" "+TRICKS[sequence[0]])
	if sequence.has(3) and sequence.has(2):
		return "SUPERNOVA"
	if sequence.has(0) and sequence.has(1):
		return "PÉNDULO"
	if sequence.has(2) and (sequence.has(0) or sequence.has(1)):
		return "HÉLICE"
	if sequence.has(3) and (sequence.has(0) or sequence.has(1)):
		return "ECLIPSE"
	return "DOBLE" if sequence.size() == 2 else "RÁFAGA"

func start_bunny():
	# One clean upside-down touchdown starts three progressively shorter
	# hops. The final one flips the axle back under the cooler.
	points += 250
	landing = LANDINGS[3]
	landing_time = .92
	hop = 0
	launch_lock = false
	magnetic_air = true
	trick = BUNNY
	extra = -1
	queued = -1
	phase = 0.
	jump_buffer = 0.
	vy = -146.
	vx *= .83
	impact = .13
	signal_event("spring","BUNNY INV.")

func land():
	var bonus := 0
	var sloppy := false
	var protected := big_air or magnetic_air or runout>0.
	if trick==BUNNY:
		hop += 1
		if hop<3:
			vy = -126. if hop==1 else -164.
			vx *= .93
			impact = .12
			signal_event("spring")
			return
		sequence.append(BUNNY)
		trick = -1
	elif trick==FREE or trick in [0,1] or extra in [0,1]:
		var free := trick==FREE
		var turn := phase if free else smoothstep(0.,1.,phase if trick in [0,1] else extra_phase)
		var inverse := absf(turn-.5)
		var error := minf(inverse,minf(turn,1.-turn))
		if inverse<=CLEAN and not grinding and not protected:
			start_bunny()
			return
		if error<=CLEAN:
			bonus = 100
		elif error<=SLOPPY:
			sloppy = true
		elif not protected:
			grounded = true
			crash()
			return
		if free:
			if bonus>0 and (sequence.is_empty() or sequence[-1]!=FREE): sequence.append(FREE)
			trick = -1
		elif trick in [0,1] and phase<.86: trick = -1
		elif extra in [0,1] and extra_phase<.86: extra = -1
	elif not sequence.is_empty() or (airtime>.25 and not dropping):
		bonus = 100
	launch_lock = false
	magnetic_air = false
	dropping = false
	if big_air:
		runout = 1.05
		# Complete the dismount, but only score tricks that finished.
		if phase<.86: trick = -1
		if extra_phase<.86: extra = -1
		big_air = false
	grounded = true
	coyote = 0
	impact = .22
	# Snap the last few degrees to upright.
	var assist := pitch*.14 if trick==0 else (-pitch*.14 if trick==1 else 0.)
	var assist_extra := pitch*.14 if extra==0 else (-pitch*.14 if extra==1 else 0.)
	if (trick!=-1 and phase+maxf(0,assist)<.86) or (extra!=-1 and extra_phase+maxf(0,assist_extra)<.86):
		crash()
		return
	if trick != -1:
		sequence.append(trick)
	if extra!=-1: sequence.append(extra)
	trick = -1
	extra = -1
	queued = -1
	if bonus>0 or sloppy:
		landing = LANDINGS[1] if bonus>0 else LANDINGS[2]
		landing_time = .85
		points += bonus
	if sequence.is_empty():
		signal_event("land")
		return
	bank_combo()

func bank_combo():
	var earned := 0
	for move in sequence:
		chain += 1
		var base := 180 if move in [3,5,6] else 100
		earned += (base if move != last_trick else int(base*.6)) * mini(chain, 8)
		last_trick = move
	style = combo_name()
	# Press jump just before touchdown to bounce into the next combo.
	perfect = grounded and jump_buffer>0
	if perfect:
		earned += 250
		turbo += .35
	points += earned
	best_chain = maxi(best_chain, chain)
	chain_time = 1.45
	# Style points count, but an ordinary-air tuck cannot award speed.
	var powered := sequence.size()-sequence.count(SHAKE_ID)
	if powered>0:
		for id in sequence:
			if id!=SHAKE_ID: reward(id,9)
		turbo = minf(3.0, turbo + .54*powered + minf(.4,chain*.05))
		vx = minf(limit, vx + 44*powered)
	signal_event("boost", "X%d  +%d" % [chain, earned])
	sequence.clear()

func jam_pilot(track: Course):
	# A clean demonstration uses the same jump, trick and landing rules.
	if grounded:
		if track.secret.x>0 and x<track.secret.x and track.secret.x-x<vx*.21 and not show_partner:
			jump_buffer = .09
			return
		if gap<track.gaps.size():
			var d: float = track.gaps[gap].x-x
			if d>0 and d<vx*.216 and not track.is_lip(track.gaps[gap].x):
				if spring>=track.springs.size() or track.springs[spring]>track.gaps[gap].x:
					jump_buffer = .09
					return
		if trap<track.traps.size():
			var d := absi(track.traps[trap])-x
			if d>0 and d<vx*.216 and (show_pilot or show_partner or trap%7!=5): jump_buffer = .1
		if track.freestyle(x) and cherry<track.fruit.size():
			var d: float = track.fruit[cherry]-x
			if d>0 and d<vx*.3: jump_buffer = .1
		if cooldown<=0 and twist_index<track.twists.size():
			var span: Vector4 = track.twists[twist_index]
			var t := (x-span.x)/absf(span.y)
			if t>.31 and t<.41: counterspin(true)
	elif trick==-1 and shock<=0 and spin<=0 and cabin<=0 and y<track.height(x)-5:
		var id := [0,2,1,7,5,4,3][(gap+trap+cherry+sequence.size())%7] as int
		var duration: float = DURATIONS[id]+.03
		if y+vy*duration+.5*GRAVITY*duration*duration<track.height(x+vx*duration)-6:
			queued = id

func autopilot(track: Course):
	if track.score:
		jam_pilot(track)
		return
	if show_pilot and grounded and cooldown<=0 and twist_index<track.twists.size():
		var span: Vector4 = track.twists[twist_index]
		var along := (x-span.x)/absf(span.y)
		if along>.31 and along<.42: counterspin(true)
	if grounded:
		if gap<track.gaps.size():
			var dx: float = track.gaps[gap].x-x
			if dx>0 and dx<=maxf(10,vx*.095):
				jump_buffer = .09
				return
		if trap<track.traps.size():
			var dx: float = absi(track.traps[trap])-x
			if dx>0 and dx<vx*.19 and (show_pilot or trap%4!=2):
				jump_buffer = .09
				return
		if portal<track.portals.size() and track.portals[portal]-x<658:
			return
		if cherry<track.fruit.size() and track.roll(x)==0:
			var dx: float = track.fruit[cherry]-x
			if dx>0 and dx<vx*.28 and (show_pilot or cherry%5!=3):
				jump_buffer = .09
	elif spin<=0 and trick==-1 and shock<=0 and sequence.size()<(2 if show_pilot or track.stage%2==1 else 1):
		var id := (spring+cherry+sequence.size())%3
		if show_pilot: id = (id+1+int(cherry/2.0))%6
		var dt: float = DURATIONS[id]
		var target := track.height(x+vx*dt)
		if y+vy*dt+.5*GRAVITY*dt*dt<target-11:
			queued = id
			if show_pilot and id<2 and track.freestyle(x): request_trick(2)

func respawn(dt: float, track: Course):
	fall = maxf(0,fall-dt)
	if fall>0: return
	var hole: Vector2 = track.gaps[gap]
	x = hole.x+hole.y+12
	gap += 1
	y = track.height(x)
	vy = 0
	vx = limit*.86 if track.score else CRUISE*.78
	grounded = true
	impact = .22
	recovery = .48
	signal_event("return","¡DE VUELTA!")

func handle_gap(track: Course):
	if gap>=track.gaps.size(): return
	var hole: Vector2 = track.gaps[gap]
	if x<hole.x: return
	if y>track.height(x)+7 and coyote<=0 and vy>0:
		if track.is_lip(hole.x):
			# Commit only once the wheel has actually missed the top surface.
			# Keep vertical velocity and progress instead of invoking respawn.
			return_at = track.return_end(hole.x)
			upper = true
			dropping = true
			big_air = true
			magnetic_air = false
			launch_lock = false
			gap += 1
			return
		fall_duration = maxf(RETURN_TIME,hole.y/track.score.cap(x)+.26) if track.score else RETURN_TIME
		big_air = false
		fall = fall_duration
		falls += 1
		crash()
		stun = 0
		grounded = false
		vx = 0
		message = "¡CAÍDA!"
		return
	if x>=hole.x+hole.y:
		gap += 1
		var mega := hole.y>250
		points += 800 if mega else 350
		signal_event("fruit","VUELO +800" if mega else "VUELO +350")
	elif grounded:
		if runout>0:
			launch(420.,true)
			return
		grounded = false
		coyote = (.145 if track.score else .095)+.046*clampf(vx/BLAST,0,1)
		vy = 0
		airtime = 0

func surfaces(track: Course):
	if portal<track.portals.size() and x>=track.portals[portal]:
		# The gate never blocks a jump. Ride through its centre for the kick.
		if grounded and stun<=0:
			last_gate = portal
			if track.stage==3 and portal==1: launch(394,true)
			points += 400
			blast = 1.24
			vx = minf(limit,maxf(480,vx+25))
			if track.score: ink = 6.
			signal_event("jet", ["OSO","ECO","MAREA","OVNI" if portal==0 else "FLÍPER","CMYK","BLOQUE"][track.stage]+" +400")
		portal += 1
	if jet<track.jets.size():
		var start: float = track.jets[jet]
		if x>=start and x<=start+152 and grounded and stun<=0:
			jet += 1
			jets_hit += 1
			blast = 1.12
			syrup = 0
			vx = limit if track.score else maxf(475,vx)
			if not events.has("jet"): signal_event("jet","¡PÚYALO!")
		elif x>start+152:
			jet += 1
	if trap<track.traps.size():
		var marker: int = track.traps[trap]
		var dx := x-absi(marker)
		if dx>=-24 and dx<=24 and grounded and recovery<=0 and runout<=0:
			trap += 1
			blast = 0
			turbo = 0
			chain = 0
			chain_time = 0
			vx *= .74 if track.score else .5
			if marker>0:
				syrup = .41 if track.score else .8
				signal_event("slow","¡JARABE!")
			else:
				launch(249)
				shock = .45
				signal_event("slow","¡DESCARGA!")
		elif dx>24:
			trap += 1
			dodges += 1
			points += 200
			signal_event("fruit","SALTO +200")
	if spring<track.springs.size():
		var sx: float = track.springs[spring]
		if grounded and stun<=0 and absf(x-sx)<=22:
			if track.score: vx = limit
			if spring==1:
				blast = .68
				vx = maxf(470,vx)
			launch(419+vx*.083,true)
			big_air = track.score!=null
			spring += 1
		elif x>sx+22: spring += 1
	if cherry<track.fruit.size():
		var z: float = track.fruit[cherry]
		if absf(x-z)<25 and absf(track.height(z)-y-57)<36:
			picked += 1
			points += 150
			turbo = minf(3.0,turbo+.49)
			vx = maxf(vx,minf(550,vx+30))
			signal_event("fruit")
			cherry += 1
		elif x>z+25: cherry += 1

func screw(track: Course, jump: bool):
	if twist_index>=track.twists.size(): return
	var span: Vector4 = track.twists[twist_index]
	var t := (x-span.x)/absf(span.y)
	if t<0: return
	# A rider may still be landing the jump that chose the left fork.
	# Keep that entry eligible, but a jump inside the screw breaks the ride.
	var boarding := not grounded and t<.24 and track.on_helix(x) and x-vx*airtime<span.x
	var takeoff := launch_lock and track.in_flight(x) and span.x+absf(span.y)==track.orbit.y
	clean_roll = clean_roll and (grounded or boarding or takeoff) and stun<=0
	# Jumping on the centre collar adds a second thrust.
	if absf(t-.5)<.087 and (jump or ai or spin>0) and pulse!=twist_index and (grounded or (jump and magnetic_air)):
		pulse = twist_index
		rings += 1
		points += 600 if spin>0 else 250
		vx = maxf(vx,minf(limit,vx+88)) if spin>0 else maxf(vx,minf(562.,vx+24))
		blast = .74
		signal_event("jet","VÓRTICE +600" if spin>0 else "PULSO +250")
	if t>=1:
		if clean_roll and vx>185:
			rolls += 1
			points += 500
			turbo = minf(3,turbo+.72)
			style = ""
			perfect = false
			signal_event("boost","¡BRUTAL! +500")
		twist_index += 1
		clean_roll = true

func request_trick(action: int):
	if (cork>0 or spin>0 or cabin>0) and action>=2: return
	if action<0 or action>=DURATIONS.size() or shock>0 or stun>0: return
	if trick<0 and queued<0:
		queued = action
		return
	var current := trick if trick>=0 else queued
	# Independent rotation channels allow turning the cooler during a somersault.
	if extra<0 and current!=action and ((current<2 and action>=2) or (current>=2 and action<2)):
		extra = action
		extra_phase = 0
	else:
		queued = action

func junction(track: Course, jump: bool):
	if return_at>0:
		if x<return_at: return
		return_at = 0.
		upper = false
	if track.on_secret(x): return
	if track.secret.x>0 and x<track.secret.x and x>track.secret.x-32: upper = false
	if track.secret.y>0 and x>=track.secret.y and x<track.secret.y+32: upper = false
	if fork>0 and x<track.forks[fork-1].y: fork -= 1
	if fork>=track.forks.size(): return
	var span := track.forks[fork]
	if x>=span.y:
		fork += 1
		upper = false
	elif span.z==3.:
		if x>=span.x-64.: upper = top_lane
	elif x>=span.x-maxf(270.,vx)*Course.PREVIEW and x<=span.x+8:
		# A jump for an earlier hazard cannot commit the next fork.
		if trap<track.traps.size() and x<absi(track.traps[trap]) and absi(track.traps[trap])<span.x: return
		if gap<track.gaps.size() and x<track.gaps[gap].x and track.gaps[gap].x<span.x: return
		if ai or jump:
			upper = (show_pilot == (fork%2==0)) if ai else true

func ground_launch(track: Course) -> bool:
	if not grounded or not track.score: return false
	if track.orbit.y>0 and x>=track.orbit.x and x<track.orbit.y: return true
	for run in track.ramps:
		if x>=run.x and x<run.y: return true
	return false

func sync_jump(track: Course, elapsed: float):
	# A late racer can still play on the next musical pulse. Award the
	# larger response when wheel, cue and music all coincide.
	var t := track.score.song_time(elapsed)
	if t>track.score.end_time or elapsed<.65: return
	var beat := roundi(track.score.beat_at(t))
	if absf(track.score.time(beat)-t)>.105: return
	var accent := false
	for mark in track.notes:
		if mark.x>x+limit*.125: break
		if absf(mark.x-x)<=limit*.125:
			accent = true
			break
	rhythm_hits += 1
	points += 500 if accent else 125
	turbo = minf(3.,turbo+(.8 if accent else .25))
	vx = minf(limit,vx+60.)
	signal_event("fruit","RITMO +500" if accent else "RITMO +125")

func tick(dt: float, track: Course, elapsed: float, throttle: float, jump: bool, action: int, second: int = -1, shoulder: int = 0, special: bool = false, spiral: int = 0, flip: int = 0, tuck: bool = false, board: int = -1, grind := false, power := 0):
	events.clear()
	landing_time = maxf(0.,landing_time-dt)
	if finish>=0: return
	var base := track
	limit = BLAST
	if track.score:
		ink = maxf(0,ink-dt)
		junction(track,jump)
		track = track.line(upper)
		shortcut = maxf(0.,shortcut-dt)
		limit = track.score.cap(x)*(1.+SHORTCUT_GAIN*smoothstep(0.,.40,shortcut))
	message_time = maxf(0,message_time-dt)
	spin = maxf(0,spin-dt)
	cork = maxf(0.,cork-dt)
	cork_cd = maxf(0.,cork_cd-dt)
	cabin_cd = maxf(0.,cabin_cd-dt)
	if cabin>0:
		cabin = maxf(0.,cabin-dt)
		if cabin<=0:
			var award: int = THROW_POINTS[throw_kind]
			points += award
			reward(20+throw_kind,award/75+ (5 if grinding or not grounded else 0))
			signal_event("land",THROWS[throw_kind]+" +"+str(award))
	cooldown = maxf(0,cooldown-dt)
	if stun<=0 and fall<=0 and shock<=0:
		action = shoulders(dt,shoulder,action,grind)
		if second in [0,1,5] and grind: second = shoulders(0.,shoulder,second,true)
		if trick in [FREE,BUNNY]: second = -1
	update_pitch(dt,shoulder if not grind and shoulder!=BOTH and trick!=FREE and stun<=0 and fall<=0 else 0)
	if fall>0:
		respawn(dt,track)
		return
	stun = maxf(0,stun-dt)
	impact = maxf(0,impact-dt)
	blast = maxf(0,blast-dt)
	shock = maxf(0,shock-dt)
	syrup = maxf(0,syrup-dt)
	recovery = maxf(0,recovery-dt)
	runout = maxf(0,runout-dt)
	coyote = maxf(0,coyote-dt)
	turbo = maxf(0,turbo-dt)
	jump_buffer = maxf(0,jump_buffer-dt)
	chain_time = maxf(0,chain_time-dt)
	if chain_time==0 and grounded:
		chain = 0
		last_trick = -1
	var angle := track.angle_at(x)
	var locked := track.roll(x)!=0
	if fork<track.forks.size():
		var span := track.forks[fork]
		if x>=span.x and x<=span.y:
			if not grounded: magnetic_air = true
			locked = true
	# Catch slightly early presses as the cooler snaps back onto the fork.
	throw_buffer = maxf(0.,throw_buffer-dt)
	if board==Throw.TRE360 and cabin>0 and throw_kind==Throw.TRE360:
		# Extend the clock by a full revolution, retaining the current pose.
		throw_kind = Throw.TRE720
		throw_buffer = 0.
		cabin += CABIN_TIME
		cabin_cd += CABIN_TIME
		signal_event("counter","720 FLIP")
		board = -1
	elif board==Throw.TRE360:
		# Upgrade a slightly staggered pair of button presses in place.
		if cabin>CABIN_TIME-.10 and throw_kind<Throw.TRE360:
			throw_kind = Throw.TRE360
			cabin_dir = 1
			signal_event("counter","360 FLIP")
			board = -1
		if spin>SPIN_TIME-.10: spin = 0.
		if cork>CORK_TIME-.10: cork = 0.
	if board>=0:
		next_throw = board
		throw_buffer = .17
	if throw_buffer>0 and cabin_cd<=0 and spin<=0 and cork<=0:
		cabin_flip(-1 if next_throw==Throw.REVERSE else 1,next_throw)
		if cabin>0: throw_buffer = 0.
	elif flip: cabin_flip(flip)
	if spiral: corkscrew(spiral)
	if ai and show_pilot and (launch_lock or (locked and twist_index%3==0)) and cabin_cd<=0:
		cabin_flip(1 if gap%2==0 else -1)
	if ai and show_pilot and cooldown>0 and spin<=0 and cork_cd<=0 and locked:
		corkscrew(1 if twist_index%2==0 else -1)
	if special: counterspin(locked)
	if ai and not track.ignition(x): autopilot(track)
	if jump and not track.ignition(x) and trick!=BUNNY: jump_buffer = .115
	rollout = maxf(0,rollout-dt)
	if grounded and jump_buffer<=0 and not locked and spin<=0 and cabin<=0 and action==4 and rollout<=0 and stun<=0:
		rollout = .36
		vx = minf(limit,vx+35)
		signal_event("trick","ROLLOUT")
	if (not grounded or jump_buffer>0) and trick not in [FREE,BUNNY]:
		request_trick(action)
		request_trick(second)
	if grounded or coyote>0:
		var on_pad := spring<track.springs.size() and absf(track.springs[spring]-x)<=25
		if jump_buffer>0 and stun<=0 and not on_pad:
			if dropping and coyote>0 and return_at<=0:
				# A last-frame jump can still recover the visible platform.
				upper = true
				dropping = false
				track = base.line(true)
				y = track.height(x)
			magnetic_air = locked or track.ceiling(x) or track.on_secret(x)
			var lip: bool = gap<track.gaps.size() and track.is_lip(track.gaps[gap].x) and track.gaps[gap].x-x<vx
			launch((182. if track.pair_at(x).y>0 else 296.) if magnetic_air else 305+absf(vx)*.12-(0. if lip else minf(sin(angle)*vx*.28,0)))
			if track.score: sync_jump(track,elapsed)
	var magnetic := locked or track.ceiling(x)
	var magnet_power := .085 if magnetic else 0.
	if track.roll(x)!=0 or track.pair_at(x).y>0: magnet_power = .68
	dive_power = maxf(magnet_power,.78*smoothstep(.15,.96,sin(angle)))
	# Preserve speed through the last upturned metres of a launch ramp.
	if ground_launch(track):
		ramp_speed = maxf(ramp_speed,dive_power) if grind else 0.
		dive_power = maxf(dive_power,ramp_speed)
	else: ramp_speed = 0.
	freestyle(dt,tuck,magnetic,grind,power)
	# Drive sets a minimum speed, never an upper limit. Ramps, uphill rails
	# and the end of a boost all preserve momentum while the throttle is held.
	var target := (MAX_SPEED if turbo>0 else CRUISE)*throttle
	if ai and not show_pilot: target *= .85 if track.stage==0 else .9
	if blast>0 and throttle>0: target = maxf(target,JET_SPEED)
	if launch_lock:
		# Carry takeoff momentum to the protected landing.
		limit = maxf(limit,vx)
		target = limit
	if throttle>0: target = maxf(target,vx)
	if syrup>0: target = minf(target,122)
	if stun>0: target = 90
	if locked and throttle>0: target = maxf(target,334)
	if throttle<0 and not launch_lock: target = -CRUISE
	var acceleration := 412.0 if grounded else 172.0
	if blast>0: acceleration = 1210
	if throttle<0: acceleration = maxf(1760.,limit*2.35)
	if (nitro>0 or (grinding and grounded and dive_power>0) or heat>0) and throttle>=0 and stun<=0 and shock<=0 and syrup<=0:
		if throttle>0 or grinding or nitro>0:
			target = limit
			acceleration = maxf(acceleration,limit*2.7)
	if grinding and grounded and dive_power<=0. and throttle>=0 and not launch_lock:
		# The cooler scrapes a level surface, even with the throttle held.
		target = minf(target,68.)
		acceleration = maxf(540.,limit*.93)*smoothstep(0.,.7,fold)
	vx = move_toward(vx,clampf(target,-CRUISE,limit),dt*acceleration)
	if grounded and throttle>0 and stun<=0 and syrup<=0:
		var dive := maxf(0,sin(angle))
		vx = maxf(vx,minf(530.,vx+dive*dt*87))
	if track.in_flight(x): vx = (track.orbit.z-track.orbit.y)/6.
	if track.ignition(x):
		# Both stages share the song clock. Braking, scraping or a late
		# change of direction cannot strand a cart on the last pad.
		vx = track.score.cap(x)
		limit = vx
	var prev := x
	x = maxf(minf(0.,prev),x+vx*dt)
	if x==0. and vx<0: vx = 0.
	if track.booster.y>0 and prev<track.booster.y and x>=track.booster.y:
		# The second stage catches even an early jumper. Start from the lip
		# with the remaining part of this physics step already integrated.
		y = track.height(track.booster.y)
		magnetic_air = false
		launch(275.,true)
		big_air = true
		launch_lock = true
		signal_event("jet","¡A VOLAR!")
	if track.orbit.y>0 and prev<track.orbit.y and x>=track.orbit.y:
		vx = (track.orbit.z-track.orbit.y)/6.
		x = track.orbit.y+(x-track.orbit.y)*vx/maxf(.1,limit)
		launch(1060.,true)
		launch_lock = true
		magnetic_air = false
		big_air = true
		signal_event("jet")
	# Crossing the lip decides which rail is live. A missed jump falls
	# ballistically to the lower track, with no reset or loss of momentum.
	if track.secret.x>0 and prev<track.secret.x and x>=track.secret.x:
		upper = not grounded and y<=track.height(prev) and vy<260.
		track = track.line(upper)
		if not upper:
			dropping = true
			grounded = false
			airtime = 0.
			coyote = .13
			vy = maxf(0.,vy)
			big_air = true
			lift = 0.
	if track.score and (throttle>0 or track.ignition(x)) and stun<=0:
		# Velocity changes on the beat of a gear shift, never on a down-slope.
		var next := track.score.cap(x)
		if (prev<88. and x>=88.) or next>track.score.cap(prev):
			limit = next if track.ignition(x) else next*gain()
			vx = limit
			blast = 1.2
			signal_event("jet","¡DALE CHOLA!")
	wheel = fmod(wheel+vx*dt/9.3,TAU)
	var ground := track.height(x)
	if grounded:
		y = ground
		tilt = track.angle_at(x)
	else:
		airtime += dt
		# Magnetic jumps integrate height along the local outward normal.
		# The rail's arc distance stays independent of the vertical impulse.
		if magnetic_air:
			y += ground-track.height(prev)
			tilt = track.angle_at(x)
		if not magnetic_air: tilt = move_toward(tilt,0.,dt*4.8)
		if trick==-1 and queued>=0:
			trick = queued
			queued = -1
			phase = 0
			signal_event("trick")
		if trick==BUNNY:
			# The last hop spends its second half righting the cart.
			phase = (float(hop)+clampf((164.+vy)/328.,0.,1.))/3.
		elif trick!=-1 and trick!=FREE:
			phase += dt*(1+.11*lift)/DURATIONS[trick]
			if phase>=1:
				sequence.append(trick)
				trick = -1
		if extra!=-1:
			extra_phase += dt*(1+.11*lift)/DURATIONS[extra]
			if extra_phase>=1:
				if trick!=-1 and phase>.85:
					sequence.append(trick)
					trick = -1
				sequence.append(extra)
				extra = -1
		# Promote the longer spin only after both axes have advanced together.
		if trick==-1 and extra>=0:
			trick = extra
			phase = extra_phase
			extra = -1
		var apex := 1.0-smoothstep(0,110,absf(vy))
		# Held shoulders alter both silhouette and descent in the local gravity frame.
		var fall_control := 1. if big_air else 1.+pitch*smoothstep(-155,70,vy)*.48
		vy += GRAVITY*dt*(1.0-apex*(.2+.33*lift))*fall_control
		y += vy*dt
		# The magnetic throat seats a late airborne rider before the vertical climb.
		if track.roll(x)!=0 and not magnetic_air:
			if absf(track.angle_at(x))>.38:
				y = ground
			else:
				y = move_toward(y,ground,dt*1380)
		# A jump started too early can come down short of the platform.
		# Transfer the same world-space fall to the concealed rail.
		if upper and track.on_secret(x) and x<track.secret.x+track.secret.z and y>=ground:
			upper = false
			track = base
			ground = track.height(x)
			dropping = true
			big_air = true
			magnetic_air = false
		var clear := not track.gap_at(x)
		if dropping and x>=track.secret.x and x<track.secret.x+track.secret.z: clear = false
		if gap<track.gaps.size() and x>=track.gaps[gap].x and y>ground+7:
			clear = false
		if track.final_air(x):
			var duration := (track.length-track.booster.y)/track.score.cap(x)
			var u := clampf((x-track.booster.y)/(track.length-track.booster.y),0.,1.)
			y = ground-390.*u*(1.-u)-64.*u
			vy = (780.*u-454.)/duration
			clear = false
		elif track.in_flight(x):
			# Shared trajectory for all players. The shoulder and trick
			# clocks continue, while steering cannot cut the flight short.
			var u := inverse_lerp(track.orbit.y,track.orbit.z,x)
			y = ground-6360.*u*(1.-u)
			vy = 1060.*(2.*u-1.)
			clear = false
		elif track.in_flight(prev):
			y = ground
			jump_buffer = 0.
		if y>=ground and clear:
			y = ground
			if not bounced and jump_buffer>0 and trick in [0,1] and phase>.33 and phase<.67 and not locked:
				bounced = true
				vy = -254-vx*.11
				jump_buffer = 0
				sequence.append(6)
				signal_event("spring","CABEZA")
			else:
				# The magnetic collar aligns the wheel on entry. Only completed tricks score.
				if track.roll(x)!=0 or magnetic_air:
					if phase<.86 and trick not in [FREE,BUNNY]: trick = -1
					if extra_phase<.86: extra = -1
				var found := dropping and return_at<=0 and not secret_seen
				land()
				if found:
					secret_seen = true
					points += 900
					shortcut = SHORTCUT_TIME
					limit = track.score.cap(x)*(1.+SHORTCUT_GAIN)*gain()
					vx = limit
					blast = SHORTCUT_TIME
					signal_event("jet","ATAJO +7%")
				tilt = track.angle_at(x)
	# The takeoff turbo works at any approach speed with the wheel on the lip.
	if grounded and gap<track.gaps.size() and prev<track.gaps[gap].x and x>=track.gaps[gap].x:
		if track.is_lip(track.gaps[gap].x):
			# The final strip also catches a rider who touches down on its
			# last frame. Preserve its horizontal launch speed to touchdown.
			vx = limit
			blast = 1.85
			launch_lock = true
			tilt = track.angle_at(track.gaps[gap].x-Course.STEP)
			launch(686. if track.stage==4 else 651.,true)
			big_air = true
			message = "¡DESPEGUE!"
			message_time = .73
	if vx<0:
		# Previously collected gates are one-shot. Backing up never re-arms them.
		var boundary: float = track.gaps[gap-1].x+track.gaps[gap-1].y if gap>0 else 0.
		if return_at>0: boundary = track.gaps[gap-1].x+8.
		if track.on_secret(prev) and not dropping:
			var edge := track.secret.x+(track.secret.z if upper else Course.CATCH_OFFSET)
			if prev>=edge: boundary = maxf(boundary,edge)
		if x<boundary:
			x = boundary
			vx = 0.
			if grounded: y = track.height(x)
		if return_at<=0 and not track.on_secret(x) and fork<track.forks.size() and x<track.forks[fork].x: upper = false
		lean = move_toward(lean,-.48,dt*4.)
		idle = 0.
		return
	handle_gap(track)
	if fall>0: return
	surfaces(track)
	screw(track,jump)
	idle = idle+dt if grounded and absf(vx)<3 and stun<=0 and spin<=0 and cork<=0 and cabin<=0 and shake<=0 and not locked else 0.0
	var desired := .78*smoothstep(45,BLAST,vx) if grounded and not locked else -.1
	if not grounded:
		desired = -.055+pitch*1.03
	elif not locked:
		desired = clampf(desired+pitch*.45,-.58,.82)
	if trick in [BUNNY,FREE]: desired = 0.
	if grinding: desired = .065 if grounded else -.16
	if spin>0 or cabin>0 or shake>0: desired *= .16
	if cork>0: desired = .9*sin(PI*cork/CORK_TIME)
	if idle>0:
		desired = .12*sin(idle*4.7)
		if idle>2.2:
			var beat := fposmod(idle-2.2,3.8)
			desired += .65*pow(maxf(0,sin(beat*3.1)),3) if beat<1.02 else 0.
	lean_rate += ((desired-lean)*188-lean_rate*19)*dt
	lean = clampf(lean+lean_rate*dt,-.58 if grounded else -1.12,.82 if grounded else 1.03)
	if x>=track.length:
		# There is no landing past the flag to cash in this last combo.
		if track.final_air(x) and not sequence.is_empty(): bank_combo()
		finish = elapsed+dt*(track.length-prev)/maxf(.001,x-prev)
