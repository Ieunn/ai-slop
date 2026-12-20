extends RefCounted
## Drive values are hundredths of a segment. All counters advance on live ticks.
const R=preload("res://scripts/rules.gd")
const EXHAUST:=660
const PARRY_COST:=50
const RAW:=100
const CANCEL:=300
const OD:=200
const BREAK:=200
const HIT_COST:={"sa1":50,"sa2":100,"super":150}
const RUSH_SPEED:=[36,42,33,30,39,34,40,32]
const RUN:=[19,19,17,18,19,18,18,17]
const DI_SPEED:=[9,10,8,8,9,9,10,8]

static func gain(p:Dictionary,amount:int):
	if p.burn==0:
		p.drive=mini(R.DRIVE,p.drive+amount)
	else:
		# Playing actively shortens fatigue, but cannot start a new OD mid-string.
		p.burn=maxi(1,p.burn-amount)

static func tick(p:Dictionary,now:int) -> bool:
	if p.gray>0 and p.grey_wait<=0 and p.a in ["idle","walk","crouch","jump"]:
		var heal:int=mini(2,p.gray)
		p.hp=mini(p.max_hp,p.hp+heal)
		p.gray-=heal
	if p.burn>0:
		if not p.dizzy:
			p.burn-=1
			if p.burn==0:
				p.drive=R.DRIVE
				return true
	elif p.delay==0 and p.a in ["idle","walk","crouch","jump"]:
		if now%2==0 or p.walk==p.face: gain(p,1)
	return false

static func counter_cost(h:Dictionary) -> int:
	if h.a=="impact":
		if h.grade in ["return","crush"]: return 150
		return 120 if h.grade=="punish" else 100
	if h.a in R.ULTIMATES: return HIT_COST[h.a] if h.k==0 else 0
	if h.grade=="punish":
		if h.m[10]=="grab": return 100
		return 45 if h.a in R.LIGHTS else (65 if h.a in R.MEDIUMS else 90)
	return 0

static func block_cost(h:Dictionary) -> int:
	if h.a=="impact": return 50
	if h.a in R.LIGHTS: return 6
	if h.a in R.MEDIUMS: return 14
	if h.a in R.HEAVIES: return 29
	return 10 if not h.final else (32 if h.od or h.a in R.ULTIMATES else 21)

static func contact_gain(h:Dictionary) -> int:
	if h.od or h.a in R.ULTIMATES or h.a in ["impact","reversal"] or h.boost: return 0
	if not h.final: return 4
	return 8 if h.a in R.LIGHTS else (14 if h.a in R.MEDIUMS else 21)

static func parry_refund(h:Dictionary) -> int:
	if h.a=="impact" or h.a in R.ULTIMATES: return 200
	return 50 if h.shot else 100

static func guard(q:Dictionary,level:String,projectile:bool) -> String:
	if q.perfect>0:
		if projectile: return "deflect"
		var back:bool=R.direction(q.held)==-q.face
		var down:bool=bool(q.held&R.DOWN)
		if back and (level=="mid" or (level=="low" and down) or (level=="high" and not down)):
			return "perfect"
	return "parry"

static func grade(p:Dictionary) -> String:
	if p.burn>0: return "力竭"
	if p.drive<100: return "见底"
	if p.drive<200: return "不足两格"
	return ""
