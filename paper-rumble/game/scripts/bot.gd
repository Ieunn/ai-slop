extends RefCounted
## Uses the same button and shortcut inputs as a human. Decisions are based
## on the visible pose, stage position, gauges and projectiles.
const R=preload("res://scripts/rules.gd")
const Commands=preload("res://scripts/commands.gd")
const Styles=preload("res://scripts/styles.gd")
var difficulty:int
var rng:=RandomNumberGenerator.new()
var wait:=0
var hold:=0
var prev:=0
var decide_in:=0
var response:=0
var guard_ticks:=0


func _init(level:int=1,seed_value:int=0):
	difficulty=clampi(level,0,2)
	if seed_value: rng.seed=seed_value
	else: rng.randomize()

func chance(percent:int) -> bool:
	return rng.randi_range(1,100)<=percent

func tap(mask:int) -> int:
	prev=mask
	return mask

func pick(options:Array) -> int:
	return options[rng.randi_range(0,options.size()-1)]

func think(sim,side:int=1) -> int:
	var s:Dictionary=sim.s
	if s.phase!="fight":
		wait=0
		return tap(0)
	var p:Dictionary=s.p[side]
	var q:Dictionary=s.p[1-side]
	var d:=absi(p.x-q.x)
	var front:int=R.facing_bit(1 if q.x>p.x else -1)
	var back:int=R.LEFT if front==R.RIGHT else R.RIGHT
	var level:int=difficulty
	if p.a=="caught" and s.n%4==0 and chance([3,14,37][level]): return tap(R.GRAB)
	if s.freeze>0: return prev
	var turtle:int=back|R.DOWN
	var charged:bool=p.c==5 and p.charge_y>=Commands.CHARGE
	if p.a=="down" and p.left<5 and p.cmd=="" and d<250 and chance([4,13,24][level]):
		if p.c==5:
			if charged and p.drive>162 and chance(55): return tap(R.UP|R.LK|R.MK)
			return tap(turtle)
		if p.c!=2 and p.drive>0 and chance(46): return tap(R.DOWN|R.ASSIST|R.SPECIAL)
		return tap(turtle)
	if p.a=="block" and p.cmd=="" and p.drive>245 and d<254 and chance([0,2,4][level]): return tap(front|R.IMPACT)
	if guard_ticks>0:
		guard_ticks-=1
		return tap(response)
	decide_in-=1
	if decide_in<=0:
		var interval:int=[17,10,6][level]
		decide_in=rng.randi_range(maxi(2,interval-4),interval+3)
		# A charged flash kick intercepts the descent before the jumper presses a button.
		if charged and q.y>76 and q.dy<=1 and d<324 and p.a in ["crouch","idle","walk"] and chance([25,66,86][level]):
			wait=0
			return tap(R.UP|R.HK|(R.MK if p.drive>300 and chance(44) else 0))
		if q.a=="impact" and q.t>=[14,9,6][level] and q.t<25 and d<470 and chance([13,48,79][level]):
			if p.burn==0: return tap(R.IMPACT)
			return tap(R.UP|front if d>250 else R.GRAB)
		if q.a in R.ATTACK and q.m[10]=="grab" and p.y==0 and d<415 and q.t>=[15,9,5][level] and chance([13,41,71][level]):
			if q.a=="throw": return tap(R.GRAB)
			return tap(R.UP|(front if d>244 else 0))
		var danger:bool=q.a in R.ATTACK and d<326 and q.t<q.m[0]+q.m[1]
		var projectile:=false
		var low_wave:=false
		for shot in s.shots:
			if shot.owner!=side and absi(shot.x-p.x)<318 and shot.wait<=6:
				danger=true
				projectile=true
				low_wave=shot.m[10]=="low"
		if danger and p.y==0 and p.a in ["walk","idle","crouch"] and q.a not in ["throw","impact"] and d<259:
			if p.c==0 and not projectile and q.t>=2 and chance([4,13,19][level]):
				return tap(back|R.SPECIAL)
			if p.c==3 and not projectile and chance([6,19,23][level]):
				return tap(back|R.SPECIAL)
		if danger and chance([21,52,72][level]):
			if q.y>85 and d<274 and chance(65):
				if p.c==5: return tap(R.UP|R.HK if charged else turtle|R.HP)
				return tap(R.DOWN|R.SPECIAL if chance(61) else R.DOWN|R.HP)
			if projectile and p.y==0 and d>275 and chance(47): return tap(front|R.UP)
			if q.a=="throw" and chance(54): return tap(R.GRAB)
			var low:bool=low_wave if projectile else q.a in R.ATTACK and q.m[10]=="low"
			response=back|(R.DOWN if low or (q.y==0 and chance(28)) else 0)
			if p.burn==0 and chance(41 if projectile else 23): response|=R.PARRY
			guard_ticks=rng.randi_range(6,13)
			return tap(response)
	if p.a in ["hurt","launched","down","block","break","recover","wall","stun","crumple","caught"]:
		wait=mini(wait,4)
		if p.c==5 and q.y<32 and (q.a not in R.ATTACK or q.m[10]!="high"): return tap(turtle)
		return tap(back if chance(24+level*20) else 0)
	if p.a in R.ATTACK:
		var option:=Styles.choice(p,front,back,d)
		if option and p.cmd=="" and chance([8,34,65][level]): return tap(option)
		if p.contact=="hit" and p.cmd=="" and p.t%3==0 and chance([24,66,85][level]):
			if p.meter>=3000 and p.c!=3 and d<266 and chance(75): return tap(R.DOWN|R.SUPER)
			if p.meter>=1100 and d<235 and chance(26): return tap(R.SUPER)
			if p.a in R.LIGHTS: return tap(R.MP if chance(67) else R.LP)
			if p.a in ["palm","lift"]: return tap(R.HP)
			if R.cancellable(p.c,p.a):
				if p.c==5 and p.charge_x>=Commands.CHARGE: return tap(front|R.MK|(R.LK if p.drive>313 and chance(55) else 0))
				if p.drive>=350 and chance(31): return tap(R.PARRY)
				if p.c==5: return tap(turtle)
				if p.c==4 and d<283: return tap(R.SPECIAL|(R.ASSIST if p.drive>=320 and chance(45) else 0))
				if p.c in [0,1,4,7] and chance(50): return tap(R.SPECIAL)
				return tap(front|R.SPECIAL)
		if p.contact=="block" and p.c==1 and d<=236 and R.cancellable(p.c,p.a) and p.cmd=="" and chance(8): return tap(back|R.SPECIAL)
		if p.contact=="block" and p.t%4==0 and level>0 and p.drive>=345 and chance(9): return tap(R.PARRY)
		return tap(turtle if p.c==5 and p.y==0 else 0)
	if p.a=="drive" and p.t>=2 and d<274:
		return tap(pick([R.MP,R.DOWN|R.MK,R.HP,R.GRAB]))
	if p.y>0:
		if p.c==6 and q.y>0 and d<213 and absi(q.y-p.y)<109 and chance(42): return tap(R.GRAB)
		if p.c==6 and not p.extra_jump and p.dy<=0 and d>274 and chance(32): return tap(R.UP|front)
		if p.c==2 and d>286 and d<523 and p.dy<=3 and chance(40): return tap(R.SPECIAL|(R.ASSIST if p.stock and p.drive>=290 else 0))
		if d<304 and p.dy<9 and not p.jump_attack and chance(44):
			return tap(pick([R.HK,R.SPECIAL,R.MK,R.HP]))
		if p.c==6 and d>310 and p.dy<=2 and chance(38): return tap(back|R.SPECIAL)
		return tap(front)
	if wait>0:
		wait-=1
		if hold==front and d<202: hold=0
		return tap(hold)
	wait=rng.randi_range(2,[15,9,6][level])
	hold=0
	if level==0 and chance(25):
		wait+=12
		return tap(0)
	# Vary the neutral plan. A grappler closes space, the long-range
	# partners stay outside poke range and change the level of their attack.
	if p.c==5:
		if q.y>37 and d<335 and q.dy<7:
			return tap(R.UP|R.HK if charged else turtle|R.HP)
		if p.charge_x>=Commands.CHARGE and d>202 and q.y<90 and q.a!="down":
			hold=turtle
			if d<427 and chance(62):
				return tap(front|R.MK|(R.HK if p.drive>=320 and chance(43) else 0))
			return tap(front|pick([R.LP,R.HP,R.MP]))
		if d>=343 and q.y==0 and p.charge_x<12 and chance(31):
			hold=turtle
			return tap(back|R.SPECIAL)
		if d>309 and chance(77):
			wait=mini(9,maxi(2,Commands.CHARGE-p.charge_x))
			hold=turtle
			return tap(hold)
		if d<313 and chance(43):
			hold=turtle
			return tap(turtle|pick([R.LP if d<201 else R.HK,R.MK,R.HK]))
	if p.c==3:
		if d>305 and p.meter>=2000 and not p.mode and chance(49): return tap(back|R.SUPER)
		if d<(258 if p.mode else 224) and q.y==0 and q.a not in ["block","hurt","down","back"] and chance(49):
			return tap(R.DOWN|R.SUPER if p.meter>=3000 else R.SPECIAL)
		if d>246 and d<511 and chance(58 if p.mode else 38): return tap(front|R.SPECIAL|(R.ASSIST if p.drive>=271 and chance(49) else 0))
		if d<375 and q.y==0 and chance(27): return tap(back|R.SPECIAL)
	if p.c==4 and d<278 and q.y==0 and q.a not in ["down","impact","parry"] and chance(38):
		return tap(R.SPECIAL if chance(69) else R.HK)
	if p.c==4 and p.stock<3 and (d>490 or q.a=="down") and chance(71):
		return tap(back|R.SPECIAL|(R.ASSIST if p.stock<=1 and p.drive>=360 and chance(42) else 0))
	if p.c in [4,7] and q.y==0 and d<(320 if p.c==7 else 225) and chance(35 if q.low else 6):
		return tap(back|R.SPECIAL)
	if p.c==7 and p.stock<34 and d>397 and chance(38):
		hold=back
		wait+=9
		return tap(hold)
	if p.c==7 and q.y==0 and d>304 and d<417 and q.a not in ["impact","down"] and chance(46):
		return tap(R.SPECIAL|(R.ASSIST if p.drive>=300 and chance(31) else 0))
	if p.c==1 and d>534 and p.meter>=2000 and q.a in R.ATTACK and chance(61): return tap(back|R.SUPER)
	if p.c==1 and d<229 and q.y==0:
		if chance(11): return tap(back|R.SPECIAL)
		if chance(31): return tap(R.SPECIAL)
	if p.c==2 and d>=288 and q.y==0:
		if d>537 and p.stock==0 and chance(60): return tap(back|R.SPECIAL)
		if d>485 and p.stock>0 and p.drive>=230 and chance(44): return tap(R.ASSIST|R.SPECIAL)
		if d>460 and chance(30): return tap(R.SPECIAL)
		if d<413 and chance(19): return tap(back|R.UP)
		for star in s.shots:
			if star.owner==side and star.a=="trick" and star.wait>=6 and (star.x-p.x)*p.face>0 and chance(74):
				return tap(front|R.SPECIAL)
		if d>=306 and d<=397 and chance(24): return tap(back|R.SPECIAL)
	if p.meter>=1000 and (d<(213 if p.c==3 else 285) or (p.c in [2,5,7] and d<406)) and chance(41):
		if p.meter>=3000: return tap(R.SUPER|R.DOWN)
		return tap(R.SUPER|back if p.meter>=2000 and chance(68) else R.SUPER)
	if d<197:
		if p.c==5 and q.y==0 and chance(59):
			hold=turtle
			return tap(pick([R.GRAB,turtle|R.LK,turtle|R.LP,turtle|R.MK]))
		if chance(18) or (q.a in ["parry","block","crouch"] and chance(54)):
			return tap(R.SPECIAL if p.c==3 else R.GRAB)
		if chance(35): return tap(pick([R.LP,R.MP,R.DOWN|R.LK]))
		if chance(33): return tap(pick([R.DOWN|R.HK,front|R.MP,R.DOWN|R.SPECIAL]))
		if chance(31):
			hold=back
			wait=5
			return tap(hold)
		return tap(R.SPECIAL if chance(45) else R.HP)
	if d<364 and p.burn==0 and chance(16+level*2): return tap(R.IMPACT)
	if p.c in [2,5] and d>334 and chance(16): return tap(back|R.SPECIAL)
	if d<290 and chance(64): return tap(pick([R.MK,R.DOWN|R.MK,R.HP,R.DOWN|R.HK]))
	if ((p.c in R.SHOT_IDS and p.c!=5 and (p.c!=6 or p.mode==0) and d<900) or (d<418 and p.c==7 and q.y==0)) and chance(28 if p.c==6 else 43): return tap(R.SPECIAL)
	if d<490 and p.c!=5 and chance(30): return tap(front|R.SPECIAL)
	if d>317 and d<678 and chance(28): return tap(front|R.UP)
	if d>384 and p.dash_cd==0 and chance(40):
		if p.drive>200 and chance(41): return tap(front|R.PARRY|R.DASH)
		return tap(front|R.DASH)
	hold=back if (d<320 and chance(13)) else front
	wait+=3
	return tap(hold)
