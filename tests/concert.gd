extends SceneTree
const Course = preload("res://scripts/course.gd")
const Racer = preload("res://scripts/racer.gd")
const Pilot = preload("res://scripts/pilot.gd")
const DT := 1./120.
var failures := 0

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		if failures<=10: push_error(label)

func _init():
	for i in [4,5]:
		var c := Course.new(i)
		for f in c.forks:
			var upper: Course = c.line(true)
			var mid := (f.x+f.y)/2.
			for x in ([f.x,f.y] if f.z in [2.,3.] else [f.x,mid,f.y]):
				check(c.point(x).distance_to(upper.point(x))<.2,"Seam %s"%x)
			if f.z==3.:
				check(c.height(f.x+410)>upper.height(f.x+410)+166,"Opposing platforms")
			elif f.z==2:
				var top := lerpf(f.x,f.y,.55)
				check(c.direction(top)==1 and upper.direction(top)==-1,"Opposite exits")
				var crossings := 0
				var last := 0
				for j in range(2,39):
					var at := lerpf(f.x,f.y,j*.01)
					var side := signi(roundi(c.point(at).x-upper.point(at).x))
					if last*side<0: crossings+=1
					if side: last = side
				check(crossings>=2,"Braided climb")
			else:
				check(c.angle_at(mid)<-1 and upper.angle_at(mid)>1,"Opposing tangents")
				check(c.height(f.x+410)>upper.height(f.x+410)+70,"Distinct paths")
			var local := Pilot.new(-1,1,1,0)
			var client := Pilot.new(-1,2,0,1)
			local.r.upper = true
			local.r.x = mid-130
			local.r.y = upper.height(local.r.x)
			local.r.ink = 4.
			local.r.vx = c.score.cap(local.r.x)
			var values := PackedFloat32Array()
			local.append_state(values)
			client.receive(values,0,c)
			client.interpolate(c,DT)
			check(client.r.upper and absf(client.r.y-local.r.y)<.2 and client.r.ink==4 and client.r.vx==local.r.vx,"LAN branch")
		for mode in 3:
			var r := Racer.new()
			r.top_lane = mode!=1
			r.ai = mode==0
			r.show_pilot = r.ai
			var start := 0
			var last := 0.
			var painted := false
			var split := 0
			var worst := 0.
			for j in 45000:
				var jump := false
				if not r.ai and r.grounded:
					# Benchmark the chart itself on the visible platform.
					if r.x<c.secret.x and c.secret.x-r.x<r.vx*.21: jump = true
					if r.gap<c.gaps.size() and c.gaps[r.gap].y<c.score.cap(r.x)*.75 and c.gaps[r.gap].x-r.x<r.vx*.21: jump = true
					if r.trap<c.traps.size() and absi(c.traps[r.trap])-r.x<r.vx*.23: jump = true
					if mode==2 and r.fork<c.forks.size():
						var dx := c.forks[r.fork].x-r.x
						if dx>0 and dx<r.vx*.44: jump = true
				var high := r.upper
				r.tick(DT,c,j*DT,1.,jump,-1)
				if r.upper and not high and not c.on_secret(r.x): split+=1
				if r.ink>0: painted = true
				if r.vx<last-.001: check(false,"Lost speed")
				last = r.vx
				while start<c.score.markers.size() and r.x>=c.score.markers[start]:
					if start>=2: worst=maxf(worst,absf((j+1)*DT-c.score.time(start)))
					start+=1
				if r.finish>=0: break
			check(worst<.032 and absf(r.finish-c.score.end_time)<.016,"Music cue drift")
			check(painted and r.falls==0 and r.dodges==c.traps.size(),"Hazards")
			check(r.vx>Racer.BLAST and r.rolls==c.twists.size(),"Drive")
			if mode==2: check(split==c.forks.size(),"Missed high route")
			if mode==1: check(split==0,"Missed low route")
			print(c.title," mode ",mode," time ",r.finish," max beat error ",worst," upper ",split," speed ",r.vx*.36)
	print("Concert failures: ",failures)
	quit(1 if failures else 0)
