extends SceneTree

const Duel=preload("res://scripts/duel.gd")
const R=preload("res://scripts/rules.gd")
const Brain=preload("res://scripts/bot.gd")
var checks:=0
var errors:=0

func verify(condition:bool, label:String):
	checks+=1
	if not condition:
		print("FAIL ",label)
		errors+=1

func match_at(a:int=0,b:int=1,d:int=180):
	var sim=Duel.new()
	sim.new_match(a,b,false,true)
	sim.s.p[0].x=700
	sim.s.p[1].x=700+d
	return sim

func run(sim, frames:int, in0:int=0,in1:int=0):
	for t in frames:
		sim.step(in0,in1)

func mechanics():
	var sim=match_at()
	run(sim,15,R.LP)
	verify(sim.s.p[1].hp==967, "single light")
	sim=match_at()
	run(sim,14,R.HP,R.LEFT)
	verify(sim.s.p[1].hp<sim.s.p[1].max_hp, "moving forward is not guard")
	sim=match_at(0,1,159)
	run(sim,20,R.HP,R.RIGHT)
	verify(sim.s.p[1].hp==sim.s.p[1].max_hp and sim.s.p[1].a=="block", "hold back")
	sim=match_at(0,1,159)
	run(sim,22,R.DOWN|R.HK,R.RIGHT)
	verify(sim.s.p[1].hp<sim.s.p[1].max_hp, "low vs stand")
	sim=match_at()
	run(sim,22,R.DOWN|R.HK,R.DOWN|R.RIGHT)
	verify(sim.s.p[1].hp==sim.s.p[1].max_hp, "crouch block")
	sim=match_at()
	run(sim,9,R.HP)
	run(sim,4,0,R.PARRY|R.RIGHT)
	verify(sim.s.p[1].hp==sim.s.p[1].max_hp and sim.s.p[1].meter==115 and sim.s.p[0].a=="break","perfect defense")
	sim=match_at(0,1,159)
	run(sim,57,R.GRAB,R.RIGHT)
	verify(sim.s.p[1].hp<sim.s.p[1].max_hp,"throw guard")
	sim=match_at()
	run(sim,14,R.GRAB,R.GRAB)
	verify(sim.s.p[0].hp==sim.s.p[0].max_hp and sim.s.p[1].hp==sim.s.p[1].max_hp,"tech")
	sim=match_at(0,0)
	run(sim,15,R.LP,R.LP)
	verify(sim.s.p[0].hp==sim.s.p[1].hp and sim.s.p[0].hp<967,"equal counter-hit trades")
	sim=match_at()
	for t in 60: sim.step(R.LP if t in [0,8,19] else 0,0)
	verify(sim.s.p[0].best==3 and sim.s.p[1].hp<910, "light chain %s" % sim.s.p[1].hp)
	sim=match_at()
	sim.step(R.RIGHT,0)
	sim.step(0,0)
	sim.step(R.RIGHT,0)
	verify(sim.s.p[0].a=="dash","double tap")
	sim=match_at()
	sim.step(R.UP|R.RIGHT,0)
	run(sim,41)
	verify(sim.s.p[0].y==0 and sim.s.p[0].x>sim.s.p[1].x and sim.s.p[0].face==-1,"cross-up and face")
	sim=match_at()
	run(sim,42,R.UP|R.RIGHT)
	verify(sim.s.p[0].y>0 and sim.s.p[0].face==-1,"holding up jumps again")
	sim=match_at()
	run(sim,18,R.SUPER|R.DOWN)
	verify(sim.s.p[0].a!="super" and sim.s.p[0].meter==0,"needs energy")
	sim=match_at()
	sim.s.p[0].hp=1
	sim.s.p[1].hp=1
	run(sim,200,R.LP,R.LP)
	verify(sim.s.wins==[0,0] and sim.s.round==2,"draw")
	sim=match_at()
	sim.s.clock=1
	sim.s.p[0].hp=1
	sim.step(0,0)
	verify(sim.s.wins==[0,1] and sim.s.finish=="时间到","timeout")
	sim=Duel.new()
	sim.new_match(0,0,true)
	run(sim,12,R.LP)
	sim.s.p[1].hp=2
	run(sim,120)
	verify(sim.s.p[1].hp==sim.s.p[1].max_hp and sim.s.clock==R.TIME*60,"practice heal")

func test_roster():
	for c in R.ROSTER.size():
		for bits in [R.LP,R.HP,R.DOWN|R.LP,R.DOWN|R.HP,R.GRAB,R.SPECIAL,R.SPECIAL|R.RIGHT,R.SPECIAL|R.DOWN,R.SUPER|R.DOWN]:
			var sim=match_at(c)
			sim.s.p[0].meter=R.MAX_BAR
			if c==5 and bits&R.SPECIAL: run(sim,36,R.LEFT|R.DOWN)
			sim.step(bits,0)
			run(sim,164)
			verify(sim.s.p[1].hp<sim.s.p[1].max_hp, "hit c%s input %s" % [c,bits])
			if bits==(R.SUPER|R.DOWN):
				verify(sim.s.p[0].meter==0 and sim.s.p[1].hp<878, "super c%s %s" % [c,sim.s.p[1].hp])
		for bits in [R.LP,R.HP,R.SPECIAL]:
			var sim=match_at(c)
			run(sim,R.ROSTER[c].jump-7,R.UP)
			sim.step(bits,0)
			run(sim,80)
			verify(sim.s.p[1].hp<sim.s.p[1].max_hp, "air c%s input %s" % [c,bits])
	for c in R.SHOT_IDS:
		var sim=match_at(c,0,600)
		if c==5: run(sim,36,R.LEFT|R.DOWN)
		run(sim,85,R.SPECIAL)
		verify(sim.s.p[1].hp<sim.s.p[1].max_hp and sim.s.shots.size()==0,"projectile %s"%c)

func stability():
	var tick_count:=0
	var wins:Array=[]
	wins.resize(R.ROSTER.size())
	wins.fill(0)
	for a in R.ROSTER.size():
		for b in R.ROSTER.size():
			var sim=Duel.new()
			sim.new_match(a,b)
			var p1=Brain.new(1,100+a*8+b)
			var p2=Brain.new(1,450+a*8+b)
			var inputs:Array=[]
			var snapshot:Dictionary
			var ok:=true
			for t in 23500:
				if t==120: snapshot=sim.s.duplicate(true)
				var i0:int=p1.think(sim,0)
				var i1:int=p2.think(sim,1)
				if t>=120 and t<480:
					inputs.append([i0,i1])
				if t==480:
					var alt=Duel.new()
					alt.s=snapshot
					for x in inputs: alt.step(x[0],x[1])
					verify(alt.s==sim.s,"deterministic replay %d/%d"%[a,b])
				sim.step(i0,i1)
				tick_count+=1
				for p in sim.s.p:
					if p.hp<0 or p.hp>p.max_hp or p.meter>3000 or p.drive>600 or p.drive<0 or p.meter<0 or p.x<R.LEFT_WALL or p.x>R.RIGHT_WALL or p.y<0 or p.y>500:
						ok=false
				if sim.s.phase=="result":
					wins[sim.s.cast[sim.s.victor]]+=1
					break
			verify(ok and sim.s.phase=="result","match %d/%d invalid"%[a,b])
	print("Matches ",R.ROSTER.size()**2," total simulation frames ",tick_count," wins ",wins)

func _initialize():
	mechanics()
	test_roster()
	if not "--short" in OS.get_cmdline_user_args(): stability()
	print("Combat ",checks," checks, ",errors," failures")
	quit(int(errors>0))
