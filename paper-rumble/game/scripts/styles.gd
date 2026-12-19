extends RefCounted
## Fighter-specific decisions. No scene state, local clock, or random rolls.
## hits and route are scoped to the current action and saved in the rollback state.
const R=preload("res://scripts/rules.gd")
const TIP_DISTANCE:=308
const TRIPLE:=3

static func confirm(p:Dictionary,q:Dictionary):
	p.hits+=1
	match p.c:
		0: p.route=p.a=="reply"
		4: p.route=p.a=="skill" and p.hits==TRIPLE
		7: p.route=p.a=="skill" and absi(q.x-p.x)>=TIP_DISTANCE

static func follow(p:Dictionary) -> String:
	# Evaluate a buffered command on the first live tick after hitstop.
	var a:String=p.cmd
	match p.c:
		0:
			if p.route and p.t<=p.m[0]+8 and (a=="jump" or p.held&R.UP): return "jump"
		1:
			if p.a=="skill" and p.hit==0 and p.contact in ["hit","block"] and p.t<=p.m[0]+p.m[13]:
				if a in ["rush","trick"]: return a
		3:
			if p.a=="trick" and p.absorbed>0 and p.t<=p.m[0] and a=="throw": return "skill"
		4:
			if p.route and p.t<=R.end_active(p.m)+6 and a in ["rush","rise","trick"]: return a
		6:
			# This is a whiff cancel. The sword must already have left the wing.
			if p.a=="trick" and p.y>0 and p.t>p.m[0] and a=="dive": return a
		7:
			if p.route and p.t<=R.end_active(p.m)+6 and a in ["drive","dash"] and not p.hold_guard: return "dash"
	return ""

static func release(p:Dictionary,shots:Array)->bool:
	if p.c!=5 or p.cmd!="trick" or p.y!=0 or p.a not in ["walk","crouch","idle","trick"]: return false
	for shot in shots:
		if shot.owner==p.i and shot.a=="trick" and shot.wait>0:
			shot.wait=0
			return true
	return false

static func roll_truck(p:Dictionary,shots:Array) -> bool:
	# The star is stationary. It ignites only when the front bumper reaches it.
	if p.t<3 or p.t>=R.end_active(p.m): return false
	if p.contact=="":
		p.dx=p.face*mini(p.m[11]+6,2*(p.t-2))
	var nose:int=p.x+p.dx+p.face*p.m[4]
	for shot in shots:
		if shot.owner==p.i and shot.a=="trick" and shot.wait>0 and absi(shot.x-nose)<=R.HURT_W:
			shot.wait=0
			return true
	return false

static func choice(p:Dictionary,front:int,back:int,d:int) -> int:
	# CPU shortcuts are the same as the player's. Never bypass input or costs.
	match p.c:
		0:
			if p.route: return R.UP|front
		1:
			if p.a=="skill" and p.hit==0:
				if p.contact=="hit": return front|R.SPECIAL
				if p.contact=="block": return back|R.SPECIAL
		3:
			if p.a=="trick" and p.absorbed>0 and d<219: return R.GRAB
		4:
			if p.route: return front|R.SPECIAL
		5:
			if p.a=="trick" and p.t>=p.m[0]+6 and d<470: return back|R.SPECIAL
		6:
			if p.a=="trick" and p.t>=p.m[0]+1 and d<458: return R.SPECIAL
		7:
			if p.route: return R.DASH
	return 0
