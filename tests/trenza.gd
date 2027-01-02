extends SceneTree

const Pilot = preload("res://scripts/pilot.gd")
const Course = preload("res://scripts/course.gd")
const Racer = preload("res://scripts/racer.gd")
const Concert = preload("res://scripts/concert.gd")
const DT := 1./120.
var failures := 0
var player := Racer.new()

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)

func controls(c: Course):
	var p := Pilot.new(0,1,0,0)
	p.r.x = 1150
	p.r.vx = 220
	p.held = 2
	p.simulate(c,DT,0.)
	p.held = 1
	for tick in 90: p.simulate(c,DT,tick*DT)
	check(p.r.vx<0,"Reverse after boost")
	for tick in range(90,120): p.simulate(c,DT,tick*DT)
	check(p.r.vx<0 and p.r.x<1150,"Left reverses the cart")
	for direction in [-1,1]:
		var side := 1 if direction<0 else 2
		p.reset()
		p.r.x = 300
		p.r.vx = 500
		p.r.cooldown = 2.
		p.drive = direction
		p.held = side|32
		p.edges = 64
		p.simulate(c,DT,.2)
		check(p.r.cork>0 and p.r.cork_dir==direction and p.r.cooldown>0,"Grind + Y with counterspin cooling")
		check(p.r.vx>=500 and p.r.trick<0,"Tirabuzón preserves momentum")
		var buf := PackedFloat32Array()
		p.append_state(buf)
		var client := Pilot.new(0,2,1,0)
		client.receive(buf,0,c)
		check(buf.size()==Pilot.STRIDE and client.r.cork_dir==direction and client.r.cork>0,"Spin snapshot")
		var cd := p.r.cork_cd
		p.r.corkscrew(-direction)
		check(p.r.cork_cd==cd and p.r.cork_dir==direction,"Cooldown")
	var span := c.forks[3]
	for high in [false,true]:
		var rider := Racer.new()
		rider.x = lerpf(span.x,span.y,.55)
		rider.y = c.line(high).height(rider.x)
		rider.upper = high
		rider.fork = 3
		rider.vx = 610
		rider.tick(DT,c,0.,1.,true,-1)
		check(rider.magnetic_air and not rider.grounded and rider.vy<0,"Wall jump")
		rider.tick(DT,c,DT,1.,false,-1,-1,0,false,-1)
		check(rider.cork>0 and rider.magnetic_air,"Spin in magnetic jump")
	var ceiling := -1.
	for x in range(0,int(c.length),12):
		if c.ceiling(x):
			ceiling=x
			break
	check(ceiling>0,"Ceiling present")
	var r := Racer.new()
	r.x = ceiling
	r.y = c.height(ceiling)
	r.tick(DT,c,0.,1.,true,-1)
	check(r.magnetic_air and not r.grounded and c.normal(ceiling).y>0,"Jump away from ceiling")
	r = Racer.new()
	r.x = c.twists[0].x+absf(c.twists[0].y)*.38
	r.y = c.height(r.x)
	r.tick(DT,c,0.,1.,false,-1,-1,0,false,1)
	check(r.cork>0 and r.grounded and c.roll(r.x)!=0,"Spin on screw")

func gap(c: Course):
	var route := c.secret
	var unit := c.score.cap(route.x)
	var video := Concert.new()
	player.vx = unit
	player.x = route.x-unit*2.15
	video.direct(self,c)
	check(video.sign_id==24 and video.detail=="HUECO" and video.seconds>2.,"Jump cue, lower route concealed")
	var ticks := []
	for jump_at in [-1,95,130]:
		var r := Racer.new()
		r.x = route.x-unit
		r.y = c.height(r.x)
		r.vx = unit
		r.gap = c.gaps.size()
		r.trap = c.traps.size()
		r.spring = c.springs.size()
		r.jet = c.jets.size()
		r.fork = c.forks.size()
		var fell := false
		var reached_top := false
		var duration := 0
		var top_speed := unit
		while r.x<route.y+24 and duration<900:
			r.tick(DT,c,duration*DT,1.,duration==jump_at,-1)
			duration+=1
			top_speed = maxf(r.vx,top_speed)
			if r.dropping and r.y>c.height(route.x)+180: fell = true
			if r.upper and r.grounded and c.on_secret(r.x): reached_top = true
		check(fell==(jump_at<0) and r.secret_seen==fell and reached_top==(jump_at>=0),"Route choice %d"%jump_at)
		check(r.falls==0 and not r.upper and r.grounded and r.x>=route.y,"Safe merge")
		ticks.append(duration)
		var expected := unit*(1.+Racer.SHORTCUT_GAIN if fell else 1.)
		check(absf(top_speed-expected)<.01 and r.shortcut==0.,"Only original shortcut pays a temporary boost")
	check(ticks[1]==ticks[2] and ticks[1]-ticks[0] in range(7,11),"Small shortcut advantage")
	check(c.point(route.y).distance_to(c.line(true).point(route.y))<.2,"Secret seam")

func double_screw(c: Course):
	var alt: Course = c.line(true)
	var fork := c.forks[3]
	var a := c.helix.x
	var b := c.helix.y
	var crossings := 0
	var side := 0
	var widest := 0.
	for i in range(1,240):
		var x := lerpf(a,b,i/240.)
		var d := c.point(x)-alt.point(x)
		var next := signi(roundi(d.x))
		if next*side<0: crossings+=1
		if next: side = next
		widest = maxf(widest,absf(d.x))
		check(absf(d.y)<.2,"Vertical sync")
		check(c.roll(x)>0 and is_equal_approx(c.roll(x),-alt.roll(x)),"Opposite spin")
	check(crossings==5 and widest>120 and widest<260,"Visible double helix")
	check(c.point(fork.y).distance_to(alt.point(fork.y))<.2,"Rejoin")
	var times := []
	for high in [false,true]:
		var rider := Racer.new()
		rider.x = a-42
		rider.upper = high
		rider.y = c.line(high).height(rider.x)
		rider.vx = c.score.cap(a)
		rider.fork = 3
		while c.twists[rider.twist_index].x<a: rider.twist_index+=1
		rider.trap = c.traps.size()
		rider.gap = c.gaps.size()
		rider.jet = c.jets.size()
		rider.spring = c.springs.size()
		rider.portal = c.portals.size()
		var ticks := 0
		while rider.x<fork.y+6 and ticks<1200:
			rider.tick(DT,c,ticks*DT,1.,false,-1)
			ticks+=1
		check(rider.rolls==1 and not rider.upper and rider.falls==0 and ticks<1200,"Complete tower")
		times.append(ticks)
	check(times[0]==times[1],"Same crossing time")
	print("Crossings ",crossings," widest ",widest," ticks ",times)

func _init():
	double_screw(Course.new(4))
	controls(Course.new(4))
	gap(Course.new(5))
	print("Trenza failures ",failures)
	quit(1 if failures else 0)
