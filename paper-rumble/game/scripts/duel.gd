extends RefCounted
## Deterministic 60 Hz fight. Every timer, input edge and projectile needed to
## replay a tick is in s. The renderer and bot have no authority over outcomes.
const R=preload("res://scripts/rules.gd")
const C=preload("res://scripts/commands.gd")
const Styles=preload("res://scripts/styles.gd")
const Drive=preload("res://scripts/drive.gd")
const Talents=preload("res://scripts/talents.gd")
const Shots=preload("res://scripts/shots.gd")
const Throws=preload("res://scripts/throws.gd")
const FREE:=["idle","walk","crouch","jump"]
const STUN:=["hurt","block","break","caught","crumple","wall","stun","down","launched"]
const FALL:=["launched","down","wall","crumple","stun"]
const MAX_BURN:=Drive.EXHAUST
var s:Dictionary
var events:Array=[]

func new_match(c1:int,c2:int,practice:bool=false,skip_intro:bool=false):
	s={"n":0,"time":0,"round":1,"wins":[0,0],"cast":[c1,c2],"practice":practice,
		"history":[],"victor":-1,"finish":"","infinite":true}
	start_round(skip_intro)

func _fighter(i:int,c:int,meter:int) -> Dictionary:
	var p:Dictionary={"i":i,"c":c,"x":522+i*556,"y":0,"face":1-2*i,"dx":0,"dy":0,
		"hp":R.HEALTH[c],"max_hp":R.HEALTH[c],"meter":meter,"drive":R.DRIVE,"delay":0,"burn":0,
		"a":"idle","m":[],"t":0,"left":0,"low":false,"walk":0,"str":1,"od":false,"easy":false,
		"safe":0,"throw_safe":0,"armor":0,"absorbed":0,"reflected":false,"counter_di":false,
		"perfect":0,"parry_cd":0,"guard_hold":0,"dizzy":false,"gray":0,"grey_wait":0,"scale":100,"ca":false,"grab_cd":0,"dash_cd":0,"wake":0,"roll":false,"hard_down":false,
		"planted":false,"boost":false,"boost_t":0,"dr_cancel":false,"inv_air":false,"back_throw":false,"jump_attack":false,
		"contact":"","hits":0,"route":false,"hit":-1,"combo":0,"sum":0,"best":0,"clear":0,"juggle":0,
		"label":"","label_t":0,"flash":0,"regen":0,"counter":false,"last_dmg":0,
		"last_action":"","prev":"","punished":false,"auto":false}
	p.merge(C.seed())
	p.merge(Talents.seed(c))
	return p

func start_round(skip_intro:bool=false):
	var old:Array=s.get("p",[])
	var fighters:Array=[]
	for i in 2:
		var meter:int=R.MAX_BAR if s.practice else (old[i].meter if not old.is_empty() else 0)
		var p:=_fighter(i,s.cast[i],meter)
		if old.size(): p.best=old[i].best
		fighters.append(p)
	s.merge({"p":fighters,"shots":[],"clock":R.TIME*60,"freeze":0,"cut":-1,"cut_span":0,
		"phase":"fight" if (s.practice or skip_intro) else "intro","phase_t":0,"winner":-1,
		"finish":"","last":"","first":true,"grab":{},"review":{},"pause_fx":"","focus":-1},true)
	events.clear()

func _event(kind:String,i:int,x:int,y:int,a:String="",value:int=0,grade:String=""):
	events.append({"kind":kind,"i":i,"x":x,"y":y,"a":a,"value":value,"frame":s.n,"grade":grade,"c":s.p[i].c})

func _act(p:Dictionary,a:String,length:int=0):
	p.prev=p.a
	p.a=a
	p.t=0
	p.left=length
	p.contact=""
	p.hit=-1
	p.hits=0
	p.route=false
	p.armor=0
	p.absorbed=0
	p.inv_air=false
	p.counter_di=false
	p.ca=false
	p.invest=0
	p.air_throw=false
	p.guard_hold=0
	p.reflected=false
	p.boost=false
	p.od=false
	p.easy=false
	p.auto=false
	p.walk=0
	p.low=a in R.CROUCH or a=="crouch" or (p.c in [1,7] and a=="rush") or (p.c==1 and a=="trick")
	if a not in R.ATTACK: p.m=[]

func _notice(p:Dictionary,word:String,t:int=48):
	p.label=word
	p.label_t=t

func _meter(p:Dictionary,amount:int):
	p.meter=mini(R.MAX_BAR,p.meter+amount)

func _spend(p:Dictionary,amount:int,delay:int=58) -> bool:
	if p.burn>0: return false
	p.delay=maxi(delay,p.delay)
	p.drive=maxi(0,p.drive-amount)
	if p.drive==0:
		p.burn=MAX_BURN
		_event("burn",p.i,p.x,p.y+132)
		_notice(p,"力竭",69)
	return true

func _restore(p:Dictionary,amount:int):
	Drive.gain(p,amount)

func _timer(p:Dictionary):
	Talents.tick(p)
	for k in ["buffer","grey_wait","guard_hold","safe","throw_safe","perfect","parry_cd","dash_cd","grab_cd","label_t","flash","regen","clear","wake","boost_t","delay"]:
		if p[k]>0: p[k]-=1
	if p.buffer==0: C.forget(p)
	if p.clear==0 and p.a not in STUN:
		p.combo=0
		p.sum=0
		p.scale=100
	if Drive.tick(p,s.time):
		_event("recover_drive",p.i,p.x,p.y+144)
		_notice(p,"斗气恢复")
	if s.practice:
		if p.regen==0 and p.a not in STUN:
			p.hp=p.max_hp
			p.gray=0
		if s.infinite:
			if p.a not in R.ULTIMATES: p.meter=R.MAX_BAR
			if p.a in FREE:
				p.drive=R.DRIVE
				p.burn=0
				p.delay=0

func _can_start(p:Dictionary,a:String) -> bool:
	if not Talents.ready(p,a): return false
	if a in R.ULTIMATES and p.meter<R.COST[a]: return false
	if a in ["impact","drive","reversal","parry"] and p.burn>0: return false
	if R.ranged(p.c,a):
		for shot in s.shots:
			if shot.owner==p.i and shot.a==a and not shot.cancel: return false
	return true

func _reject(p:Dictionary):
	if not Talents.ready(p,p.cmd): _notice(p,"剑还没回来" if p.c==6 else "还在遨游",23)
	elif p.cmd in R.ULTIMATES: _notice(p,"能量不足",30)
	elif p.burn>0: _notice(p,"力竭",30)
	C.forget(p)

func _attack(p:Dictionary,a:String):
	if not _can_start(p,a):
		_reject(p)
		return
	var level:int=p.cmd_str
	var od:bool=p.cmd_od and a in R.SPECIALS and a not in R.ULTIMATES and p.burn==0
	var boost:bool=(p.a=="drive" or p.boost_t>0) and a in R.NORMALS
	var auto:bool=p.cmd_auto
	var easy:bool=p.cmd_easy
	var q:Dictionary=s.p[1-p.i]
	var reversal:bool=p.wake>0 and (a=="rise" or a=="reversal" or a in R.ULTIMATES)
	var m:=R.move(p.c,a,level,od).duplicate()
	if a=="impact": m[11]=Drive.DI_SPEED[p.c]
	if a=="reversal" and p.wake>0: m[0]=18
	_act(p,a,R.total(m))
	p.m=m
	p.last_action=a
	p.str=level
	p.boost=boost
	p.boost_t=0
	p.od=od
	p.auto=auto
	p.easy=easy
	p.back_throw=p.cmd_dir<0 and a=="throw"
	C.forget(p)
	p.perfect=0
	p.safe=0
	if p.y==0: p.dx=0
	else: p.jump_attack=true
	if od:
		_spend(p,Drive.OD)
		_event("od",p.i,p.x,p.y+127,a)
	if a in R.ULTIMATES:
		p.meter-=R.COST[a]
		p.ca=a=="super" and p.hp*4<=p.max_hp
		if p.ca: m[3]=roundi(m[3]*1.16)
		p.safe=m[0]+2
		s.cut=p.i
		s.cut_span={"sa1":17,"sa2":25,"super":44 if p.ca else 36}[a]
		s.freeze=s.cut_span
		_event("super",p.i,p.x,p.y+120,a,1 if p.ca else 0)
	elif a=="impact":
		p.armor=2
		_spend(p,100)
		p.counter_di=q.a=="impact" and q.t>0 and q.t<R.end_active(q.m)+4
		if p.counter_di:
			_notice(p,"反迸",56)
			_stop(9,"answer",p.i)
		else: _notice(p,"迸发",37)
		_event("impact",p.i,p.x,p.y+128,a,0,"return" if p.counter_di else "")
	elif a=="reversal":
		_spend(p,Drive.BREAK)
		p.safe=m[0]+m[1]
		_notice(p,"斗反")
		_event("reversal",p.i,p.x,p.y+118,a)
	elif a=="rise":
		p.inv_air=true
		if od: p.safe=m[0]+5
	elif a=="trick" and p.c==3: p.armor=2 if od else 1
	elif a=="trick" and p.c==1:
		p.throw_safe=9
		if od: p.safe=8
	elif a=="reply":
		p.safe=11
	if p.c==3 and a=="sa2": p.safe=m[0]
	if a in R.SPECIALS and p.burn==0: _notice(p,("OD " if od else "")+R.move_label(p.c,a),47)
	Talents.prepare(p,q)
	if reversal:
		_event("wake",p.i,p.x,p.y+127,a)
		_notice(p,"起身反击",48)
	_event("start",p.i,p.x,p.y,a)

func _drive(p:Dictionary,cancel:bool):
	if p.burn>0:
		_reject(p)
		return
	# A raw rush totals one segment including the parry start cost.
	var cost:int=Drive.CANCEL if cancel else (Drive.RAW-Drive.PARRY_COST if p.a=="parry" else Drive.RAW)
	_act(p,"drive",Drive.RUN[p.c]-(3 if cancel else 0))
	p.dr_cancel=cancel
	p.dx=Drive.RUSH_SPEED[p.c]*p.face
	p.boost_t=21
	p.perfect=0
	_spend(p,cost,72)
	C.forget(p)
	_notice(p,"取消绿冲" if cancel else "绿冲",33)
	_event("drive",p.i,p.x,p.y,"drive",cost,"cancel" if cancel else "raw")
	_stop(7 if cancel else 5,"green",p.i)

func _follow(p:Dictionary,action:String):
	_event("style",p.i,p.x,p.y+118,action)
	if action=="jump":
		_act(p,"jump")
		C.forget(p)
		p.dx=12*p.face
		p.dy=22
		p.jump_attack=false
		_notice(p,"空接",24)
		_event("jump",p.i,p.x,0)
	elif action=="dash":
		_act(p,"dash",9)
		C.forget(p)
		p.dx=p.face*32
		p.dash_cd=12
		_notice(p,"尾流",26)
		_event("dash",p.i,p.x,0,p.a)
	else:
		_attack(p,action)

func _cancel(p:Dictionary):
	var route:=Styles.follow(p)
	if route!="":
		_follow(p,route)
		return
	if p.cmd=="" or p.contact not in ["hit","block","armor"]: return
	if p.y>0 or p.t>R.end_active(p.m)+8: return
	var a:String=p.cmd
	if not _can_start(p,a):
		_reject(p)
		return
	if p.a in R.SPECIALS and p.a not in R.ULTIMATES and a in R.ULTIMATES:
		if p.m[10]!="grab" and (a=="super" or (a=="sa2" and p.od) or p.cmd_auto):
			_attack(p,a)
		return
	if not R.cancellable(p.c,p.a): return
	if a=="drive":
		_drive(p,true)
		return
	if a in R.SPECIALS or a=="impact":
		if not R.airborne(p.c,a) and not (a in ["skill","rush"] and p.c==3): _attack(p,a)
		return
	if p.a in R.LIGHTS and a in R.LIGHTS and (p.contact!="hit" or s.p[1-p.i].combo<3):
		_attack(p,a)
	elif p.a in R.LIGHTS and a=="palm" and p.contact=="hit":
		_attack(p,a)
	elif p.a in ["lift","palm"] and a=="heavy" and p.contact=="hit":
		_attack(p,a)

func _free(p:Dictionary):
	var d:=R.direction(p.held)
	var low:bool=bool(p.held&R.DOWN)
	if p.y>0 and p.from_jump and p.cmd in ["rise","skill","super"] and p.t<=3:
		p.y=0
		p.dy=0
		p.from_jump=false
	if p.y>0:
		if p.c==6 and p.cmd=="jump" and p.a=="jump" and p.t>5 and not p.extra_jump:
			p.extra_jump=true
			p.dy=23
			p.dx=16*d
			p.jump_attack=false
			C.forget(p)
			_event("flap",p.i,p.x,p.y,"jump")
		elif ((p.c==6 and p.cmd=="throw") or R.airborne(p.c,p.cmd)) and not p.jump_attack:
			_attack(p,p.cmd)
		return
	p.dx=0
	p.walk=0
	if p.cmd!="" and not _can_start(p,p.cmd): _reject(p)
	var cmd:String=p.cmd
	if cmd in R.ATTACK and not R.airborne(p.c,cmd):
		_attack(p,cmd)
	elif cmd=="jump" or (cmd=="" and p.held&R.UP):
		p.dy=R.ROSTER[p.c].jump+5
		p.dx=R.ROSTER[p.c].speed*d
		if p.a=="drive": p.dx+=p.face*3
		p.jump_attack=false
		p.boost_t=0
		C.forget(p)
		_act(p,"jump")
		_event("jump",p.i,p.x,0)
	elif cmd in ["dash","back"] and p.dash_cd==0:
		var away:bool=cmd=="back"
		_act(p,cmd,11 if away else 10)
		C.forget(p)
		p.dx=p.face*(-23 if away else R.BODY[p.c][4])
		if away: p.throw_safe=11
		p.dash_cd=13
		_event("dash",p.i,p.x,0,p.a)
	elif cmd=="drive":
		_drive(p,false)
	elif cmd=="parry":
		_act(p,"parry")
		p.perfect=2 if p.parry_cd==0 else 0
		p.parry_cd=26
		C.forget(p)
		_spend(p,Drive.PARRY_COST)
		_event("stance",p.i,p.x,p.y+132)
	elif low:
		if p.a!="crouch": _act(p,"crouch")
	elif d:
		if p.a!="walk": _act(p,"walk")
		p.walk=d
		p.dx=(R.ROSTER[p.c].walk if p.face==d else R.ROSTER[p.c].walk-3)*d
		if p.planted and s.practice: p.walk=0; p.dx=0; p.a="idle"
	else:
		if p.a!="idle": _act(p,"idle")

func _attack_step(p:Dictionary):
	var m:Array=p.m
	var end:int=R.end_active(m)
	var windup:int=maxi(0,m[0]-(9 if p.a in ["rush","sa1","sa2","super"] else 4))
	if p.a=="impact": windup=4
	if p.a=="trick" and p.c==3: windup=9
	if p.a=="rush" and p.c==3: windup=5
	if p.y==0:
		p.dx=p.face*m[11] if p.t>=windup and p.t<end and p.contact=="" else 0
		if p.boost and p.t<=4: p.dx+=p.face*(16-p.t*2)
	if p.c==2 and p.a=="rush" and Styles.roll_truck(p,s.shots):
		_event("style",p.i,p.x,p.y+89,"rush")
	if p.a=="dive" and p.c!=2 and p.t>=3 and p.contact=="":
		p.dy=-19
		p.dx=p.face*m[11]
	if p.a=="trick" and p.c==4 and p.t>=7 and p.t<16: p.throw_safe=2
	if p.t==m[0]:
		if Talents.active(p): _event("stock",p.i,p.x,p.y+172,p.a)
		if p.a=="rise" and p.c not in [2,3]:
			p.dy=[17,19,0,0,14,21,15,12][p.c]
			p.dx=p.face*6
		if p.a=="sa1" and p.c==1: p.dy=16
		if p.a=="sa2" and p.c==6: p.dy=16
		_event("swing",p.i,p.x,p.y,p.a,0,"heavy" if p.a in R.HEAVIES else "")
	if p.c==0 and p.a=="sa2" and p.t==m[0]+m[13]:
		_event("swing",p.i,p.x,p.y,p.a,1)
	if R.ranged(p.c,p.a) and p.fired<m[12] and p.t==m[0]+p.fired*m[13]:
		Shots.create(p,s.p[1-p.i],s.shots)
		_event("fire",p.i,p.x,p.y+140,p.a,p.fired)
	if p.t>=end:
		p.armor=0
		p.inv_air=false

func _update_action(p:Dictionary,q:Dictionary):
	_timer(p)
	p.t+=1
	if p.left>0:
		p.left-=1
		if p.a=="down" and (p.held&R.DASH or p.throw_key or (p.held&R.SIX and (p.held&R.SIX)&((p.held&R.SIX)-1))): p.roll=true
		if p.left==0:
			if p.a in ["wall","crumple"]:
				_act(p,"down",17)
				return
			if p.a=="down":
				p.wake=4
				p.throw_safe=4
				p.roll=false
				p.hard_down=false
				p.juggle=0
			elif p.a in ["block","hurt"]: p.throw_safe=3
			elif p.a in ["dive","rise"] and p.y>0: p.jump_attack=true
			if p.y==0: p.dx=0
			if p.dizzy and p.y==0 and p.a in ["stun","hurt","down"]:
				p.dizzy=false
				p.burn=0
				p.drive=R.DRIVE
				_event("recover_drive",p.i,p.x,p.y+144)
				_notice(p,"斗气恢复")
			_act(p,"jump" if p.y>0 else "idle")
	if Styles.release(p,s.shots):
		C.forget(p)
		_notice(p,"禁言",24)
		_event("style",p.i,p.x,43,"trick")
	# A second button may complete a chord just after the first has started
	# a normal. Upgrade without adding input latency to single-button attacks.
	if p.chord and p.t<=2 and p.contact=="" and p.a in R.NORMALS and p.y==0 and p.cmd in ["throw","impact","parry","drive"] and _can_start(p,p.cmd):
		_free(p)
	elif p.chord and p.cmd_od and p.cmd==p.a and p.t<=2 and p.a in R.SPECIALS and p.contact=="" and not p.od and p.burn==0:
		var elapsed:int=p.t
		Talents.before_upgrade(p)
		_attack(p,p.cmd)
		p.t=elapsed
		p.left-=elapsed
	elif p.a in FREE:
		if p.y==0 and p.x!=q.x: p.face=signi(q.x-p.x)
		_free(p)
	elif ((p.a=="block" and p.contact!="stagger") or (p.a=="parry" and p.guard_hold>0)) and p.cmd=="reversal" and p.burn==0:
		_attack(p,"reversal")
	elif p.a in R.ATTACK: _cancel(p)
	elif p.a=="parry":
		if p.guard_hold>0: pass
		elif p.cmd=="drive" and p.burn==0:
			_drive(p,false)
		elif p.contact=="blue" and not p.hold_guard:
			_act(p,"idle")
			_free(p)
		elif p.t>=8 and (not p.hold_guard or p.burn>0):
			_act(p,"parry_end",17)
		elif p.t>8: _spend(p,2,42)
	elif p.a=="dash" and p.t<=3 and p.cmd=="drive":
		_drive(p,false)
	elif p.a=="dash" and p.t>=4 and p.cmd!="" and p.cmd not in ["dash","back"]:
		_free(p)
	elif p.a=="drive":
		if p.t>=(2 if p.dr_cancel else 4) and p.cmd!="" and p.cmd not in ["dash","drive","parry","back"]:
			_free(p)
		else: p.dx=p.face*maxi(9,Drive.RUSH_SPEED[p.c]-p.t*2)
	if p.a in R.ATTACK:
		_attack_step(p)
	elif p.a in ["hurt","block","break","wall","crumple"]:
		p.dx=int(move_toward(p.dx,0,1))
	elif p.a in ["dash","back"] and p.left<=4:
		p.dx=int(move_toward(p.dx,0,5))
	elif p.a=="down":
		p.dx=-p.face*14 if p.roll and not p.hard_down else int(move_toward(p.dx,0,3))

func _move(p:Dictionary):
	p.x=clampi(p.x+p.dx,R.LEFT_WALL,R.RIGHT_WALL)
	if p.y>0 or p.dy>0 or p.a=="launched":
		p.y+=p.dy
		p.dy-=2
		if p.y<=0:
			p.y=0
			p.dy=0
			p.dx=0
			p.jump_attack=false
			if p.a=="launched":
				_act(p,"down",29 if p.hard_down else 21)
				_event("slam",p.i,p.x,0)
			elif p.a in ["rise","dive"]:
				_act(p,"recover",17 if p.contact!="hit" else 7)
			elif p.a=="jump": _act(p,"idle")
			elif R.airborne(p.c,p.a): _act(p,"recover",3)
			_event("land",p.i,p.x,0)

func _separate(a:Dictionary,b:Dictionary):
	var gap:=clampi(226-absi(a.y-b.y)*2,0,R.GAP)
	if gap==0 or a.a=="down" or b.a=="down": return
	for p in [a,b]:
		if p.c==1 and p.a=="trick" and p.t<13: return
	var left:Dictionary=a if a.x<b.x or (a.x==b.x and a.face>0) else b
	var right:Dictionary=b if left.i==a.i else a
	var overlap:int=gap-(right.x-left.x)
	if overlap>0:
		var split:int=overlap>>1
		if right.a in ["dash","walk","drive","rush"] and left.dx==0: split=mini(split,3)
		elif left.a in ["dash","walk","drive","rush"] and right.dx==0: split=maxi(split,overlap-3)
		left.x=clampi(left.x-split,R.LEFT_WALL,R.RIGHT_WALL-gap)
		right.x=left.x+gap

func _guard(q:Dictionary,level:String,shot:bool=false) -> String:
	if level=="grab" or q.y>0: return ""
	if q.a=="parry":
		return Drive.guard(q,level,shot)
	if q.a=="trick" and q.c==0 and R.active_window(q.m,q.t)>=0: return "reply"
	if q.a not in ["idle","walk","crouch","block"]: return ""
	if R.direction(q.held)!=-q.face and q.a!="block": return ""
	if level=="low" and not q.held&R.DOWN: return ""
	if level=="high" and q.held&R.DOWN: return ""
	return "block"

static func punishable(q:Dictionary) -> bool:
	return q.a in ["recover","parry_end","break"] or (q.a in R.ATTACK and q.t>=R.end_active(q.m))

func _range(q:Dictionary,x:int,y:int,face:int,m:Array,shot:bool,air:bool) -> bool:
	if q.safe>0 or q.a in ["down","caught"]: return false
	if q.a=="launched" and (q.juggle<=0 or q.y<18): return false
	if air and q.inv_air: return false
	if m[10]=="grab":
		if q.throw_safe>0 or q.y>0 or q.a in ["hurt","block","jump","back","wall","crumple","stun"]: return false
	if m[10] in ["stance","slip"]: return false
	var dx:int=(q.x-x)*face
	var extra:int=0
	if q.a in R.ATTACK and q.t>=q.m[0]-1 and q.t<=R.end_active(q.m)+6 and m[10]!="grab":
		extra=clampi(q.m[4]-143,0,49)
	if dx<(-105 if shot else (-64 if air else -20)) or dx>m[4]+R.HURT_W+extra+(30 if shot else 0): return false
	return y+m[6]>=q.y and y+m[5]<=q.y+R.hurt_height(q)

func _contact(p:Dictionary,q:Dictionary,a:String,m:Array,face:int,k:int,shot:Dictionary={}) -> Dictionary:
	var projectile:bool=not shot.is_empty()
	var response:=_guard(q,m[10],projectile)
	var grade:=""
	var pc:bool=punishable(q)
	var attack:bool=q.a in R.ATTACK
	if m[10]=="grab" and q.a in ["parry","parry_end"]: pc=true
	if a=="throw" and not p.air_throw and q.grab_cd>0 and q.a=="throw" and not pc: response="tech"
	if response=="" and q.armor>0 and m[10]!="grab" and a not in R.ULTIMATES and a not in ["reply","reversal"]:
		if not (a=="impact" and (p.counter_di or q.contact=="armor")): response="armor"
	if a=="impact" and p.counter_di:
		grade="return"
	elif pc: grade="punish"
	elif (attack and q.contact=="") or q.a in ["drive","dash","back"]:
		grade="counter"
	if a=="impact" and p.absorbed>0 and grade=="": grade="crush"
	var combo:bool=q.a in ["hurt","wall","stun","crumple","block"]
	return {"i":p.i,"a":a,"m":m,"k":k,"response":response,"face":face,"shot":projectile,
		"final":k==m[12]-1,"grade":grade,"combo":combo,"ca":p.ca,"air_toss":p.air_throw,"od":shot.od if projectile else p.od,"easy":shot.easy if projectile else p.easy,
		"boost":p.boost if not projectile else false,"wall":(q.x>=R.RIGHT_WALL-104 if face>0 else q.x<=R.LEFT_WALL+104),
		"x":q.x-56*face,"y":q.y+clampi(int((m[5]+m[6])*0.5),36,R.hurt_height(q)-15)}

func _collect() -> Array:
	var hits:Array=[]
	for i in 2:
		var p:Dictionary=s.p[i]
		var q:Dictionary=s.p[1-i]
		if p.a not in R.ATTACK or R.ranged(p.c,p.a): continue
		var m:Array=p.m
		var k:=R.active_window(m,p.t)
		if k<=p.hit: continue
		if p.air_throw:
			if q.y<=12 or q.throw_safe>0 or q.safe>0 or q.a in STUN or absi(q.y-p.y)>136 or (q.x-p.x)*p.face< -22 or (q.x-p.x)*p.face>237: continue
		elif not _range(q,p.x,p.y,p.face,m,false,p.y>0): continue
		if p.c==7 and p.a=="trick" and p.str>0 and absi(q.x-p.marked_x)>96: continue
		p.hit=k
		hits.append(_contact(p,q,p.a,m,p.face,k))
	if hits.size()==2:
		var g0:bool=hits[0].m[10]=="grab"
		var g1:bool=hits[1].m[10]=="grab"
		if g0 and g1:
			# A command grab cannot be teched. Equal throws break on a tie.
			if (hits[0].a=="throw")!=(hits[1].a=="throw"):
				hits.remove_at(0 if hits[0].a=="throw" else 1)
			else:
				hits.resize(1)
				hits[0].response="tech" if hits[0].a=="throw" else "clash"
		elif g0 or g1:
			hits.remove_at(0 if g0 else 1)
		elif hits[0].a=="impact" and hits[1].a=="impact":
			hits.resize(1)
			hits[0].response="clash"
		elif hits[0].response=="armor" or hits[1].response=="armor":
			hits.sort_custom(func(a,b): return a.response=="armor" and b.response!="armor")
	for shot in s.shots: Shots.advance(shot,s.p[1-shot.owner])
	for j in s.shots.size():
		var a:Dictionary=s.shots[j]
		if a.cancel or a.wait>0: continue
		for l in range(j+1,s.shots.size()):
			var b:Dictionary=s.shots[l]
			if a.owner==b.owner or b.cancel or b.wait>0: continue
			if absi(a.x-b.x)<67 and absi(a.y-b.y)<97:
				a.charges-=1
				b.charges-=1
				a.cancel=a.charges<=0
				b.cancel=b.charges<=0
				_event("clash",a.owner,a.x,a.y)
				if a.cancel: break
	for j in range(s.shots.size()-1,-1,-1):
		var shot:Dictionary=s.shots[j]
		if shot.cancel:
			s.shots.remove_at(j)
			continue
		if shot.wait>0 or shot.cool>0: continue
		var p:Dictionary=s.p[shot.owner]
		var q:Dictionary=s.p[1-shot.owner]
		var y:int=shot.y
		if _range(q,shot.x,y,shot.face,shot.m,true,false):
			var h:=_contact(p,q,shot.a,shot.m,shot.face,0,shot)
			h.y=clampi(shot.y,q.y+35,q.y+R.hurt_height(q)-12)
			Shots.hit(shot,h,q.x)
			hits.append(h)
			if shot.charges<=0: s.shots.remove_at(j)
	return hits

func _tech(kind:String):
	s.grab={}
	for p in s.p:
		_act(p,"break",14)
		p.dx=-p.face*16
		C.forget(p)
		p.throw_safe=24
		if kind=="clash":
			_restore(p,100)
			_notice(p,"相消")
		else: _notice(p,"拆投")
	_stop(13 if kind=="tech" else 15,kind,0)
	_event(kind,0,(s.p[0].x+s.p[1].x)>>1,125)

func _grabbing():
	var h:Dictionary=s.grab
	var p:Dictionary=s.p[h.i]
	var q:Dictionary=s.p[1-h.i]
	if h.window>0:
		if q.throw_key:
			_tech("tech")
			return
		h.window-=1
		q.t+=1
		var grip:int=p.x+h.dir*132
		q.x=clampi(int(move_toward(q.x,grip,8)),R.LEFT_WALL,R.RIGHT_WALL)
		if h.window==0: h.qx=q.x
		return
	if Throws.pose(h,p,q):
		var side:="air" if h.air_toss else ("back" if h.back else "")
		_event("slam",p.i,q.x,6,h.a,1 if h.wait==0 else 0,side)
	if h.wait>0: return
	Throws.finish(h,p,q)
	s.grab={}
	C.forget(q)
	_damage(h)

func _stop(duration:int,grade:String="",who:int=-1):
	if duration>=s.freeze:
		s.freeze=duration
		s.pause_fx=grade
		s.focus=who

func _review(h:Dictionary):
	if s.practice and h.i==0:
		s.review={"a":h.a,"od":h.od,"status":h.response if h.response!="" else h.grade,
			"t":s.time,"free":[-1,-1],"adv":999,"damage":0,"type":h.m[10]}
		if h.a=="throw": s.review.toss=Throws.slot(s.p[h.i])

func _wall(p:Dictionary,q:Dictionary,h:Dictionary):
	var dizzy:bool=q.burn>0
	_act(q,"stun" if dizzy else "wall",70 if dizzy else 39)
	q.x=R.RIGHT_WALL if h.face>0 else R.LEFT_WALL
	q.dx=0
	q.dy=0
	q.y=0
	q.hard_down=true
	q.safe=2
	if dizzy:
		q.dizzy=true
		q.drive=0
		q.burn=maxi(1,q.burn)
	_notice(p,"晕了" if dizzy else "撞墙",59)
	_event("wall",p.i,q.x,164,h.a,1 if dizzy else 0)
	_stop(22 if dizzy else 16,"dizzy" if dizzy else "wall",p.i)

func _resolve(h:Dictionary):
	var p:Dictionary=s.p[h.i]
	var q:Dictionary=s.p[1-h.i]
	var m:Array=h.m
	var special:bool=h.a in R.SPECIALS
	var ultimate:bool=h.a in R.ULTIMATES
	var hard:bool=m[3]>=80 or h.a in R.HEAVIES or (special and h.final)
	if not h.shot and p.a==h.a:
		p.contact="hit" if h.response=="" else h.response
		if p.y==0: p.dx=0
	_review(h)
	match h.response:
		"tech","clash":
			_tech(h.response)
			return
		"armor":
			q.armor-=1
			q.absorbed+=1
			q.flash=3
			_restore(p,Drive.contact_gain(h))
			_event("armor",q.i,h.x,h.y,h.a,m[3])
			_stop(6 if hard else 4,"armor",q.i)
			return
		"reply":
			_attack(q,"reply")
			_notice(q,"弹反成功")
			_event("parry",q.i,h.x,h.y,h.a,0,"perfect")
			_stop(11,"perfect",q.i)
			return
		"perfect","parry","deflect":
			var exact:bool=h.response=="perfect"
			var bullet:bool=h.response=="deflect"
			q.perfect=0
			if q.burn>=MAX_BURN-8: q.burn=0
			_restore(q,Drive.parry_refund(h))
			_restore(p,Drive.contact_gain(h))
			_meter(q,115 if exact else 43)
			_notice(q,"精防" if exact else ("精防飞行道具" if bullet else "蓝防"))
			if exact:
				_act(q,"block",3)
				q.safe=9
				q.throw_safe=10
				if p.a==h.a:
					_act(p,"break",23)
					p.dx=-h.face*2
					p.dy=0
					p.scale=50
					p.clear=38
				_stop(23,"perfect",q.i)
			elif bullet:
				_act(q,"block",2)
				q.safe=5
				_stop(6,"deflect",q.i)
			else:
				q.t=0
				q.contact="blue"
				q.guard_hold=R.BLOCK.get(h.a,11)
				q.dx=h.face*3
				_stop(6,"blue",q.i)
			_event("parry",q.i,h.x,h.y,h.a,0,h.response)
			return
		"block":
			q.face=-h.face
			q.walk=0
			var chip:int=0
			if q.burn>0 and special:
				chip=mini(q.hp,maxi(1,roundi(m[3]*0.25)))
				q.hp-=chip
			q.regen=81
			q.dx=h.face*(25 if h.a=="impact" else (9 if hard and h.final else (6 if h.final else 3)))
			var frames:int=R.BLOCK.get(h.a,clampi(m[7]-4,9,17)) if h.final else mini(12,m[13]+4)
			if h.boost: frames+=4
			if q.burn>0: frames+=4
			_act(q,"block",frames)
			q.low=bool(q.held&R.DOWN)
			if h.a=="impact": q.contact="stagger"
			_meter(q,31)
			if not ultimate: _meter(p,38)
			_spend(q,Drive.block_cost(h),49)
			_restore(p,Drive.contact_gain(h))
			if p.a==h.a and h.wall and not h.shot and h.final:
				p.x=clampi(p.x-h.face*(27 if hard else 17),R.LEFT_WALL,R.RIGHT_WALL)
			if h.a=="impact" and h.wall and not h.combo and q.hp>0: _wall(p,q,h)
			_stop(5 if hard else 3)
			_event("guard",q.i,h.x,h.y,h.a,chip)
			return
	if m[10]=="grab":
		s.grab=Throws.begin(p,q,h)
		q.dx=0
		q.dy=0
		p.dx=0
		p.dy=0
		_act(q,"caught",s.grab.length+s.grab.window)
		var name_:String=Throws.title(p) if h.a=="throw" else R.move_label(p.c,h.a)
		_notice(p,name_,38)
		_event("grab",p.i,h.x,h.y,h.a,0,"air" if h.air_toss else ("back" if p.back_throw else ("command" if h.a!="throw" else "normal")))
		return
	_damage(h)

func _damage(h:Dictionary):
	var p:Dictionary=s.p[h.i]
	var q:Dictionary=s.p[1-h.i]
	var m:Array=h.m
	var ultimate:bool=h.a in R.ULTIMATES
	var heavy:bool=m[3]>=80 or h.a in R.HEAVIES or (h.a in R.SPECIALS and h.final)
	var strike:bool=h.grade in ["counter","punish","return","crush"]
	var punish:bool=h.grade in ["punish","return"]
	var impact:bool=h.a=="impact"
	if not h.shot and p.a==h.a:
		Styles.confirm(p,q)
		Talents.on_hit(p,h)
	var aerial:bool=q.y>0 or q.a=="launched"
	var linked:bool=q.a in ["hurt","launched","crumple","wall","stun"] and q.clear>0
	if not linked:
		q.combo=0
		q.sum=0
		q.juggle=0
	q.combo+=1
	var scale:int=maxi(46 if ultimate else 35,100-(q.combo-1)*8)
	if h.easy: scale=roundi(scale*0.80)
	if h.boost: scale=roundi(scale*0.92)
	if strike: scale+=20 if punish else 11
	scale=roundi(scale*0.01*q.scale)
	if h.a=="impact" and not linked: q.scale=mini(q.scale,80)
	var damage:int=maxi(1,roundi(m[3]*scale/100.0))
	q.face=-h.face
	q.walk=0
	if h.a=="reversal":
		damage=mini(q.hp-1,50)
		q.gray+=damage
		q.grey_wait=70
	else: q.gray=0
	q.last_dmg=damage
	q.hp=maxi(1 if s.practice else 0,q.hp-damage)
	q.regen=110
	q.sum+=damage
	q.counter=strike
	q.punished=punish
	q.clear=65
	q.flash=5 if heavy else 3
	p.best=maxi(p.best,q.combo)
	if not ultimate: _meter(p,mini(326,damage*2+46))
	_meter(q,mini(265,damage+52))
	_restore(p,Drive.contact_gain(h))
	_spend(q,Drive.counter_cost(h),39)
	if s.practice and h.i==0 and not s.review.is_empty():
		s.review.damage=damage
	if p.c==7 and h.a=="sa2" and p.hits==2 and p.burn==0:
		_restore(p,100)
		_event("style",p.i,p.x,p.y+97,"sa2")
	if h.grade=="return": _notice(p,"反迸",63)
	elif punish: _notice(p,"确反",57)
	elif h.grade=="counter": _notice(p,"打康",49)
	elif h.grade=="crush": _notice(p,"破势",48)
	elif s.first: _notice(p,"先手",41)
	if p.route and p.c==4: _notice(p,"三连",26)
	if p.route and p.c==7: _notice(p,"尾流",26)
	s.first=false
	var impulse:int=m[8] if h.final else 2
	if h.boost: impulse=mini(impulse,4)
	elif h.a in R.LIGHTS: impulse=6+mini(3,q.combo-1)*3
	if q.combo>4 and h.a in R.NORMALS: impulse+=4
	q.dx=h.face*impulse
	if h.wall and p.y==0 and not h.shot and h.final:
		p.dx=-h.face*mini(12,impulse)
		p.x=clampi(p.x-h.face*mini(27,impulse*2),R.LEFT_WALL,R.RIGHT_WALL)
	if impact and h.wall and not h.combo and q.hp>0:
		_wall(p,q,h)
	elif impact and strike and not aerial and q.hp>0:
		_act(q,"crumple",63)
		q.dx=h.face*4
		q.dy=0
		q.hard_down=true
	elif (m[9]>0 and h.final) or (aerial and h.final) or q.hp==0 or (q.combo>=12 and h.final):
		var keep:bool=h.od or h.a in ["anti","sa2","round","reply"] or (h.a=="rise" and punish) or (aerial and not linked)
		q.juggle=1 if keep and not linked else (1 if h.od and not aerial else 0)
		q.hard_down=m[10]=="grab" or h.a in ["sweep","super","reversal"] or impact
		_act(q,"launched")
		q.dy=maxi(12 if aerial else 9,m[9])
		if q.hp==0:
			q.dy=maxi(q.dy,18)
			q.dx=h.face*maxi(19,impulse)
	else:
		var hitstun:int=m[7]+(6 if punish else (3 if strike else 0))+(4 if h.boost else 0)
		if q.combo>=6 and h.a in R.NORMALS: hitstun=mini(12,hitstun)
		_act(q,"hurt",hitstun)
		q.dy=0
	var freeze:int=3 if not h.final else (11 if ultimate else (8 if heavy else 4))
	if strike: freeze+=4 if punish else 2
	if impact: freeze=23 if h.grade=="return" else (18 if strike else 12)
	if m[10]=="grab":
		freeze=14 if h.a=="throw" else 18
	var finisher:bool=h.a=="super" and h.final
	if finisher: freeze=27 if h.ca else 19
	_stop(freeze,"finisher" if finisher else ("slam" if m[10]=="grab" else h.grade),p.i)
	if finisher: _event("finish",p.i,h.x,h.y,h.a,1 if h.ca else 0)
	_event("hit",p.i,h.x,h.y,h.a,damage,h.grade)
	s.last=h.a

func _record_advantage():
	if not s.practice or s.review.is_empty() or s.review.adv!=999: return
	for p in s.p:
		if s.review.free[p.i]<0 and (p.a in FREE or (p.t==0 and p.a in R.ATTACK and s.review.t<s.time)):
			s.review.free[p.i]=s.time
	if not s.review.free.has(-1):
		s.review.adv=s.review.free[1]-s.review.free[0]

func _finish(timeout:bool):
	var a:Dictionary=s.p[0]
	var b:Dictionary=s.p[1]
	var lead:int=a.hp*b.max_hp-b.hp*a.max_hp
	var winner:int=-1 if lead==0 else (0 if lead>0 else 1)
	s.winner=winner
	if winner>=0: s.wins[winner]+=1
	s.finish="平局" if winner<0 else ("时间到" if timeout else "K.O.")
	s.history.append({"winner":winner,"why":s.finish,"move":s.last})
	s.phase="outro"
	s.phase_t=0
	s.cut=-1
	s.grab={}
	s.shots.clear()
	s.freeze=8 if timeout else maxi(15,s.freeze)
	for p in s.p:
		if p.hp==0:
			if p.a!="launched":
				_act(p,"launched")
				p.dy=16
				p.dx=-p.face*14
		elif p.y==0 and s.pause_fx!="finisher":
			_act(p,"win" if winner==p.i else "loss")
			p.dx=0
	_event("ko",maxi(0,winner),800,420,s.finish)

func step(i0:int,i1:int):
	events.clear()
	if s.phase=="result": return
	s.n+=1
	var a:Dictionary=s.p[0]
	var b:Dictionary=s.p[1]
	if s.phase=="intro":
		s.phase_t+=1
		if s.phase_t in [1,56]:
			_event("round" if s.phase_t==1 else "go",0,800,440)
		if s.phase_t>R.INTRO-32:
			C.feed(a,i0 if s.phase_t>R.INTRO-6 else i0&15,s.n)
			C.feed(b,i1 if s.phase_t>R.INTRO-6 else i1&15,s.n)
			if s.phase_t<=R.INTRO-6:
				C.forget(a)
				C.forget(b)
		if s.phase_t>=R.INTRO:
			s.phase_t=0
			s.phase="fight"
		return
	if s.phase=="outro":
		if s.freeze>0:
			s.freeze-=1
			return
		s.phase_t+=1
		for p in s.p:
			p.t+=1
			if p.flash>0: p.flash-=1
			if p.a=="launched" or p.y>0: _move(p)
			elif p.hp>0 and p.a not in ["win","loss"]: _act(p,"win" if p.i==s.winner else "loss")
			elif p.a=="down":
				p.dx=int(move_toward(p.dx,0,3))
				_move(p)
		if s.phase_t>=R.OUTRO:
			if maxi(s.wins[0],s.wins[1])>=2:
				s.victor=s.wins.find(2)
				s.phase="result"
				s.phase_t=0
				_event("result",s.victor,800,450)
			else:
				s.round+=1
				start_round()
		return
	C.feed(a,i0,s.n)
	C.feed(b,i1,s.n)
	if not s.grab.is_empty():
		_grabbing()
		if not s.practice and (a.hp<=0 or b.hp<=0): _finish(false)
		return
	if s.freeze>0:
		s.freeze-=1
		if s.freeze==0:
			s.cut=-1
			s.pause_fx=""
			s.focus=-1
		return
	s.phase_t+=1
	s.time+=1
	if not s.practice: s.clock=maxi(s.clock-1,0)
	_update_action(a,b)
	_update_action(b,a)
	if s.cut!=-1: return
	_move(a)
	_move(b)
	_separate(a,b)
	var hits:=_collect()
	for h in hits:
		# During a joint throw both bodies leave the field together.
		if not s.grab.is_empty(): break
		_resolve(h)
	_record_advantage()
	if not s.practice and (a.hp<=0 or b.hp<=0 or s.clock==0): _finish(s.clock==0)
