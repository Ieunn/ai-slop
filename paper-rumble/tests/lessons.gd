extends SceneTree
const R=preload("res://scripts/rules.gd")
const Duel=preload("res://scripts/duel.gd")
const School=preload("res://scripts/school.gd")

func _initialize():
	var fails:=0
	var checks:=0
	for c in 8:
		for face in [1,-1]:
			for modern in [false,true]:
				for lesson in [1,2,3]:
					var g=Duel.new()
					g.new_match(c,(c+3)%8,true)
					g.s.p[0].face=face
					g.s.p[1].face=-face
					g.s.p[1].planted=true
					var school=School.new()
					school.reset(c,modern,lesson,true)
					g.s.p[0].x=800-(school.distance()>>1)*face
					g.s.p[1].x=g.s.p[0].x+school.distance()*face
					var log_:Array=[]
					for n in 236:
						var defender:int=R.facing_bit(face) if g.s.p[1].regen>0 else 0
						if lesson==3: defender=school.partner(g.s.p[0])
						g.step(school.sample(face),defender)
						school.observe(g.events,g.s)
						for ev in g.events:
							if ev.kind in ["start","drive","hit","guard","style","jump","swing","armor"]: log_.append(str(n)+" "+ev.kind+"/"+ev.a)
						if school.finished: break
					checks+=1
					if not school.finished:
						print("FAIL trial ",c," ",face," ",modern," ",lesson," ",log_)
						fails+=1
	print("Trials ",checks," checks, ",fails," failures")
	quit(int(fails>0))
