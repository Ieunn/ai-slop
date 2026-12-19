extends RefCounted
## Uses the same button and shortcut inputs as a human. Decisions are based
## on the visible pose, stage position, gauges and projectiles.
const R=preload("res://scripts/rules.gd")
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
	if p.a=="down" and p.left<5 and p.cmd=="" and d<250 and chance([4,13,24][level]):
		if p.drive>0 and chance(46): return tap(R.DOWN|R.ASSIST|R.SPECIAL)
		return tap(back|R.DOWN)
	if p.a=="block" and p.cmd=="" and p.drive>245 and d<254 and chance([0,2,4][level]): return tap(front|R.IMPACT)
	if guard_ticks>0:
		guard_ticks-=1
		return tap(response)
	decide_in-=1
	if decide_in<=0:
		var interval:int=[17,10,6][level]
		decide_in=rng.randi_range(maxi(2,interval-4),interval+3)
		if q.a=="impact" and q.t>=[14,9,6][level] and q.t<25 and d<470 and chance([13,48,79][level]):
			if p.burn==0: return tap(R.IMPACT)
			return tap(R.UP|front if d>250 else R.GRAB)
		var danger:bool=q.a in R.ATTACK and d<326 and q.t<q.m[0]+q.m[1]
		var projectile:=false
		for shot in s.shots:
			if shot.owner!=side and absi(shot.x-p.x)<318 and shot.wait<=6:
				danger=true
				projectile=true
		if danger and p.y==0 and p.a in ["walk","idle","crouch"] and q.a not in ["throw","impact"] and d<259:
			if p.c==0 and not projectile and q.t>=2 and chance([4,13,19][level]):
				return tap(back|R.SPECIAL)
			if p.c==3 and not projectile and chance([6,19,23][level]):
				return tap(back|R.SPECIAL)
		if danger and chance([21,52,72][level]):
			if q.y>85 and d<240 and chance(55): return tap(R.DOWN|R.HP)
			if projectile and p.y==0 and d>275 and chance(47): return tap(front|R.UP)
			if q.a=="throw" and chance(54): return tap(R.GRAB)
			var low:bool=(q.a in R.ATTACK and q.m[10]=="low") or (q.c==5 and projectile)
			response=back|(R.DOWN if low or (q.y==0 and chance(28)) else 0)
			if p.burn==0 and chance(22): response=R.PARRY
			guard_ticks=rng.randi_range(6,13)
			return tap(response)
	if p.a in ["hurt","launched","down","block","break","recover","wall","stun","crumple","caught"]:
		wait=mini(wait,4)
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
				if p.drive>=350 and chance(31): return tap(R.PARRY)
				if p.c in [0,1,4,7] and chance(50): return tap(R.SPECIAL)
				return tap(front|R.SPECIAL)
		if p.contact=="block" and p.c==1 and d<=236 and R.cancellable(p.c,p.a) and p.cmd=="" and chance(8): return tap(back|R.SPECIAL)
		if p.contact=="block" and p.t%4==0 and level>0 and p.drive>=345 and chance(9): return tap(R.PARRY)
		return tap(0)
	if p.a=="drive" and p.t>=2 and d<274:
		return tap(pick([R.MP,R.DOWN|R.MK,R.HP,R.GRAB]))
	if p.y>0:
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
	if p.c==3:
		if d<224 and q.y==0 and q.a not in ["block","hurt","down","back"] and chance(49):
			return tap(R.DOWN|R.SUPER if p.meter>=3000 else R.SPECIAL)
		if d>259 and d<500 and chance(28): return tap(front|R.SPECIAL)
		if d<375 and q.y==0 and chance(27): return tap(back|R.SPECIAL)
	if p.c in [4,7] and q.y==0 and d<(320 if p.c==7 else 225) and chance(35 if q.low else 6):
		return tap(back|R.SPECIAL)
	if p.c==7 and q.y==0 and d>304 and d<417 and q.a not in ["impact","down"] and chance(46):
		return tap(R.SPECIAL|(R.ASSIST if p.drive>=300 and chance(31) else 0))
	if p.c==1 and d<229 and q.y==0:
		if chance(11): return tap(back|R.SPECIAL)
		if chance(31): return tap(R.SPECIAL)
	if p.c==2 and d<468 and q.y==0:
		for star in s.shots:
			if star.owner==side and star.a=="trick" and star.wait>=6 and (star.x-p.x)*p.face>0 and chance(74):
				return tap(front|R.SPECIAL)
		if d>=306 and d<=397 and chance(24): return tap(back|R.SPECIAL)
	if p.meter>=1000 and (d<(213 if p.c==3 else 285) or (p.c in [2,5,7] and d<406)) and chance(41):
		if p.meter>=3000: return tap(R.SUPER|R.DOWN)
		return tap(R.SUPER|back if p.meter>=2000 and chance(68) else R.SUPER)
	if d<197:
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
	if ((p.c in R.SHOT_IDS and d<900) or (d<418 and p.c==7 and q.y==0)) and chance(28 if p.c==6 else 43): return tap(R.SPECIAL)
	if d<490 and chance(30): return tap(front|R.SPECIAL)
	if d>317 and d<678 and chance(28): return tap(front|R.UP)
	if d>384 and p.dash_cd==0 and chance(40):
		if p.drive>200 and chance(41): return tap(front|R.PARRY|R.DASH)
		return tap(front|R.DASH)
	hold=back if (d<320 and chance(13)) else front
	wait+=3
	return tap(hold)
