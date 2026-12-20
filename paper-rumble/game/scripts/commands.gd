extends RefCounted
## A direction changes list is stored in each rollback snapshot. Up to three
## extra edges can ride in one 60 Hz packet, preserving fast leverless rolls.
const R=preload("res://scripts/rules.gd")
const CHARGE:=36
const GRACE:=7
const PRIORITY:=["super","sa2","sa1","skill","rush","rise","dive","trick"]

static func seed() -> Dictionary:
	return {"seq":[],"dir":5,"since":-500,"tap":0,"tap_at":-100,"charge_x":0,"charge_y":0,
		"charged_x":-250,"charged_y":-250,"last_face":1,"last_move":-500,"last_press":-500,"chord":false,"from_jump":false,
		"cmd":"","buffer":0,"cmd_od":false,"cmd_str":1,"cmd_easy":false,"cmd_dir":0,"cmd_auto":false,
		"held":0,"pressed":0,"hold_guard":false,"just_guard":false,"throw_key":false,"double":0}

static func _change(p:Dictionary,d:int,n:int):
	if d==p.dir or d<1 or d>9: return
	if d==6 or d==4:
		var side:int=1 if d==6 else -1
		if p.tap==side and n-p.tap_at<=12 and p.dir==5:
			p.double=side
			p.tap=0
		else:
			p.tap=side
			p.tap_at=n
	elif d!=5: p.tap=0
	p.dir=d
	p.since=n
	p.seq.append([d,n])
	if p.seq.size()>24: p.seq.pop_front()

static func _mirror(d:int) -> int:
	return d+2*(1-(d-1)%3)

static func _track(p:Dictionary,bits:int,n:int):
	p.double=0
	if p.last_face!=p.face:
		p.seq.clear()
		p.dir=5
		p.last_face=p.face
		p.tap=0
		p.charge_x=0
		p.charged_x=-250
	for j in 3:
		var edge:=(bits>>(R.SUBSHIFT+j*4))&15
		if edge: _change(p,edge if p.face==1 else _mirror(edge),n)
	var d:=R.dir_num(bits,p.face)
	_change(p,d,n)
	p.charge_x=p.charge_x+1 if d in [1,4,7] else 0
	p.charge_y=p.charge_y+1 if d in [1,2,3] else 0
	if p.charge_x>=CHARGE: p.charged_x=n
	if p.charge_y>=CHARGE: p.charged_y=n

# Match the newest direction backwards. Neutral transitions never force a
# diagonal. Tight cardinal transitions are accepted when a switch skips one.
static func motion(p:Dictionary,code:String,n:int) -> bool:
	if code=="B6": return n-p.charged_x<=9 and p.dir in [3,6,9]
	if code=="D8": return n-p.charged_y<=9 and p.dir in [7,8,9]
	if code=="2": return p.dir in [1,2,3]
	var seq:Array=p.seq
	var size:int=seq.size()
	if not size: return false
	var at:int=size-1
	if seq[at][0]==5: at-=1
	if at<0 or n-seq[at][1]>GRACE: return false
	var last:int=seq[at][0]
	if code=="22":
		return last==2 and at>=2 and seq[at-1][0]==5 and seq[at-2][0]==2 and n-seq[at-2][1]<=17
	if code=="623":
		if last==6 and at>0 and seq[at-1][0]==3: at-=1
		if seq[at][0]!=3: return false
		at-=1
		while at>=0 and seq[at][0]==5: at-=1
		if at<0 or seq[at][0]!=2: return false
		var down_at:int=seq[at][1]
		at-=1
		while at>=0 and seq[at][0] in [5,3]:
			if seq[at][0]==3 and (at==0 or seq[at-1][0] not in [6,5]):
				return n-seq[at][1]<=17
			at-=1
		return at>=0 and seq[at][0]==6 and n-down_at<=13 and down_at-seq[at+1][1]<=15
	if code=="63214" and last in [7,8,9] and at>0: at-=1
	var limit:int=35 if code.length()>=6 else (27 if code.length()>=5 else 20)
	var need:int=code.length()-1
	var age:int=n
	var consumed:=0
	while at>=0 and need>=0:
		var dir:int=seq[at][0]
		var t:int=seq[at][1]
		# A crouch or walk already held when the roll begins is its first step.
		if need==0 and at+1<size and dir!=5: t=seq[at+1][1]
		at-=1
		if dir==5: continue
		if n-t>limit or (consumed>0 and age-t>14): return false
		var goal:=int(code[need])
		if dir!=goal:
			if consumed==0: return false
			if goal in [1,3] and need>0 and dir==int(code[need-1]) and age-t<=5:
				need-=1
			elif need>0 and dir==int(code[need+1]):
				continue
			elif code.length()>=5 and need>0 and dir in [1,2,3,4,6] and int(code[need+1]) in [4,6] and goal in [2,4] and dir!=goal:
				continue
			elif goal==2 and need==0 and dir in [1,3] and consumed>=2:
				pass
			else: return false
		consumed+=1
		need-=1
		age=t
	return need<0 and (n-p.last_move>=1)

static func queue(p:Dictionary,a:String,ttl:int=8,level:int=1,od:bool=false,easy:bool=false,auto:bool=false):
	p.from_jump=false
	p.cmd=a
	p.buffer=ttl
	p.cmd_str=level
	p.cmd_od=od
	p.cmd_easy=easy
	p.cmd_dir=R.direction(p.held)*p.face
	p.cmd_auto=auto

static func forget(p:Dictionary):
	p.cmd=""
	p.buffer=0
	p.cmd_od=false
	p.cmd_auto=false
	p.cmd_easy=false

static func _chord(mask:int,held:int,pressed:int) -> bool:
	return (held&mask)==mask and (pressed&mask)!=0

static func _circle(p:Dictionary,n:int) -> int:
	# A rolling stick can end on an upward diagonal. Count consecutive
	# quarter turns, allowing neutral SOCD transitions between cardinals.
	var at:int=p.seq.size()-1
	var prev:=-1
	var direction:=0
	var turns:=0
	var last:int=n
	while at>=0:
		var d:int=p.seq[at][0]
		var t:int=p.seq[at][1]
		if at<p.seq.size()-1: t=p.seq[at+1][1]
		at-=1
		if n-t>50 or last-t>11: break
		if d==5: continue
		var k:int=[6,2,4,8].find(d)
		if k<0 and prev<0 and d in [7,9]: k=3
		if k<0 or k==prev: continue
		if prev>=0:
			var delta:=posmod(k-prev,4)
			if delta==2 or (direction!=0 and direction!=delta): break
			direction=delta
			turns+=1
		last=t
		prev=k
	return 2 if turns>=7 else (1 if turns>=3 else 0)

static func _pick_motion(p:Dictionary,n:int,modern:bool) -> bool:
	var fresh:int=p.pressed&R.SIX
	if not fresh: return false
	var air:bool=p.y>0
	if p.c==3 and fresh&R.PUNCH and (not air or (p.a=="jump" and p.t<=2)):
		var times:=_circle(p,n)
		if times>0:
			var ult:bool=times==2 and p.meter>=3000
			var mask:int=p.held&R.PUNCH
			var od:bool=not ult and (mask&(mask-1))!=0
			var power:=1 if od or fresh&R.MP else (2 if fresh&R.HP else 0)
			queue(p,"super" if ult else "skill",10,power,od)
			p.from_jump=air
			p.last_move=n
			p.seq.clear()
			return true
	var charged_jump:bool=air and p.a=="jump" and p.t<=1 and n-p.charged_y<=4 and p.c==5 and p.dir in [7,8,9] and (modern or bool(fresh&R.KICK))
	if charged_jump: air=false
	var longest:=0
	var choice:=""
	var is_od:=false
	var level:=1
	for a in PRIORITY:
		if air!=R.airborne(p.c,a): continue
		if a in R.ULTIMATES and p.meter<R.COST[a]: continue
		if charged_jump and a!="rise": continue
		var cmd:String=R.COMMANDS[p.c][R.SPECIALS.find(a)]
		var buttons:int=R.SIX if modern else (R.PUNCH if cmd.ends_with("P") else R.KICK)
		if not fresh&buttons: continue
		var code:=cmd.trim_prefix("j").left(-1)
		if code.length()<=longest or not motion(p,code,n): continue
		var mask:int=p.held&buttons
		choice=a
		longest=code.length()
		is_od=(mask&(mask-1))!=0 and a not in R.ULTIMATES
		level=2 if fresh&buttons&(R.HP|R.HK) else (1 if fresh&buttons&(R.MP|R.MK) else 0)
	if choice=="": return false
	queue(p,choice,11,1 if is_od else level,is_od)
	p.from_jump=charged_jump
	p.last_move=n
	p.tap=0
	# Keep one quarter circle for a super cancel but don't reuse a whole
	# dragon punch or half circle when the next normal is pressed.
	# 獭耳 236P > 236K changes the second beat. Reusing that first roll
	# would instead spend three bars on 236236K every time.
	if choice in R.ULTIMATES or (p.c==1 and choice=="skill"): p.seq.clear()
	elif longest>=3 and p.seq.size()>3:
		p.seq=p.seq.slice(-3)
	if R.COMMANDS[p.c][R.SPECIALS.find(choice)].begins_with("B"): p.charged_x=-250
	if R.COMMANDS[p.c][R.SPECIALS.find(choice)].begins_with("D"): p.charged_y=-250
	return true

static func feed(p:Dictionary,bits:int,n:int):
	bits=R.clean(bits)
	_track(p,bits,n)
	bits&=R.BASE_MASK
	var just:int=bits&~int(p.held)
	var old:int=p.held
	p.chord=false
	p.held=bits
	p.pressed=just
	var modern:=bool(bits&R.MODERN)
	var d:=R.direction(bits)*int(p.face)
	var low:=bool(bits&R.DOWN)
	var sky:bool=p.y>0
	var pair_hit:=not modern and _chord(R.HP|R.HK,bits,just)
	var pair_grab:=not modern and _chord(R.LP|R.LK,bits,just)
	var pair_parry:=not modern and _chord(R.MP|R.MK,bits,just)
	p.hold_guard=bool(bits&R.PARRY) or (not modern and (bits&(R.MP|R.MK))==(R.MP|R.MK))
	p.just_guard=bool(just&R.PARRY) or pair_parry
	p.throw_key=bool(just&R.GRAB) or pair_grab
	p.chord=pair_grab or pair_parry or pair_hit
	if p.throw_key:
		p.grab_cd=4 if p.a in ["walk","crouch","idle","throw","caught","jump"] else 0
		queue(p,"throw")
	elif just&R.IMPACT or pair_hit:
		queue(p,"reversal" if d>0 and ((p.a=="block" and p.contact!="stagger") or (p.a=="parry" and p.guard_hold>0) or p.a=="down" or p.wake>0) else "impact",10)
	elif just&R.SUPER:
		queue(p,"super" if low else ("sa2" if d<0 else "sa1"),10,1,false,true)
	elif just&R.SPECIAL:
		var a:String="skill"
		if sky: a="trick" if p.c==6 and d<0 else "dive"
		elif low: a="rise"
		elif d>0: a="rush"
		elif d<0: a="trick" if p.c!=6 else "skill"
		if p.c==5 and a in ["skill","rush","rise"]:
			if a=="rise":
				if n-p.charged_y>9: return
				p.charged_y=-250
				p.charge_y=0
			else:
				if n-p.charged_x>9: return
				p.charged_x=-250
				p.charge_x=0
		queue(p,a,10,1,bool(bits&R.ASSIST),true)
	elif p.just_guard:
		var can_cancel:bool=p.a in R.ATTACK and not (pair_parry and p.t<=1 and p.contact=="") and d>=0 and not (bits&(R.DOWN|R.UP))
		queue(p,"drive" if can_cancel or (d>0 and (p.double>0 or just&R.DASH)) or (p.a=="dash" and p.t<=2) else "parry",8)
	elif just&R.SIX:
		var recent:String=p.cmd if p.cmd in R.SPECIALS else p.a
		var upgrade:bool=false
		if recent in R.SPECIALS and recent not in R.ULTIMATES and n-p.last_move<=2:
			var family:int=R.PUNCH if R.COMMANDS[p.c][R.SPECIALS.find(recent)].ends_with("P") else R.KICK
			if modern: family=R.PUNCH
			var chord:int=bits&family
			upgrade=(chord&(chord-1))!=0 and (just&family)!=0 and not p.od
		p.last_press=n
		if upgrade:
			p.chord=true
			queue(p,recent,11,1,true)
		elif modern and bits&R.ASSIST and not sky:
			var index:=0 if just&R.LP else (1 if just&R.MP else 2)
			var starter:String=["jab","palm","heavy"][index]
			if p.a in R.NORMALS and p.contact=="hit":
				if p.a in R.LIGHTS: starter="palm"
				elif p.a in ["palm","lift"]: starter="heavy"
				else: starter="trick" if p.c==5 else ("rush" if p.c==3 else "skill")
			elif p.a in R.SPECIALS and p.contact=="hit" and p.meter>=1000:
				starter="super" if p.meter>=3000 else "sa1"
			queue(p,starter,10,index,false,true,true)
		elif not _pick_motion(p,n,modern):
			var index:int=0
			for i in 6:
				if just&(R.LP<<i): index=i
			if modern:
				if low: index=[3,4,5][mini(index,2)]
				elif d<0: index=[3,4,5][mini(index,2)]
			var a:String=R.JUMP[index] if sky else (R.CROUCH[index] if low else R.GROUND[index])
			if not sky and not low and d>0 and index==1: a="over"
			queue(p,a,8)
	elif p.double!=0 or just&R.DASH:
		var forward:bool=p.double>0 or (bool(just&R.DASH) and d>=0)
		var rush:bool=forward and (p.hold_guard or p.a=="parry" or p.a in R.ATTACK)
		if p.cmd=="" or p.cmd in ["jump","parry","back","dash"]:
			queue(p,"drive" if rush else ("dash" if forward else "back"),7)
	elif just&R.UP and not old&R.UP:
		if p.cmd=="" or p.cmd in ["dash","back","parry"]: queue(p,"jump",6)
