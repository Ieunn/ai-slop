extends RefCounted
## No wall clock, random numbers or scene references. The extra state goes
## into the same snapshots as directions and hitstop. It resets each round.
const R=preload("res://scripts/rules.gd")
const FEVER:=600
const RETURN:=112
const ERS:=100
const MAX_STOCK:=[0,0,3,0,3,0,0,100]

static func seed(c:int) -> Dictionary:
	return {"stock":50 if c==7 else 0,"mode":0,"invest":0,"marked_x":0,"extra_jump":false,
		"air_throw":false,"scooped":false,"alert":"","alert_t":0,"fired":0,"spark":0}

static func show(p:Dictionary,msg:String):
	p.alert=msg
	p.alert_t=52
	p.spark=17

static func change(p:Dictionary,delta:int,msg:String):
	var before:int=p.stock
	p.stock=clampi(before+delta,0,MAX_STOCK[p.c])
	if p.stock!=before: show(p,msg)

static func tick(p:Dictionary):
	for key in ["spark","alert_t"]:
		if p[key]>0: p[key]-=1
	if p.mode>0:
		p.mode-=1
		if p.mode==0 and p.c==6: show(p,"剑回来了")
	if p.y==0 and p.a!="jump":
		p.extra_jump=false
		p.air_throw=false
	if p.c==7 and p.a in ["idle","crouch","walk"] and p.t%3==0:
		# Lifting off throttle charges the battery. Walking forward does not.
		if p.walk!=p.face: p.stock=mini(ERS,p.stock+1)

static func ready(p:Dictionary,a:String) -> bool:
	if p.c==6 and a in ["skill","trick"] and p.mode>0: return false
	if p.c==3 and a=="sa2" and p.mode>0: return false
	return true

static func before_upgrade(p:Dictionary):
	# A late OD chord restarts the same move at its current tick. Undo only
	# move-start investments, never a persistent unlock or an active-frame gain.
	if p.invest<=0: return
	match p.c:
		2: p.stock=mini(3,p.stock+p.invest)
		6:
			if p.a=="dive": p.mode=1
		7: p.stock=mini(ERS,p.stock+50)

static func prepare(p:Dictionary,q:Dictionary):
	var m:Array=p.m
	var a:String=p.a
	p.marked_x=q.x
	p.fired=0
	p.air_throw=p.y>0 and a=="throw"
	var hard:bool=p.str==2 or p.od
	match p.c:
		0:
			if a=="skill" and p.od:
				m[3]=78
				m[12]=2
				m[13]=7
				m[4]+=26
			if a=="trick" and p.od: m[1]+=7
		1:
			if a=="rush" and p.od:
				m[11]+=7
				m[9]=20
			if a=="trick" and p.od: p.safe=14
		2:
			# Light and medium never consume a drawing. A charged heavy tears
			# through opposing shots, or she can save the page for a second air shot.
			if a in ["skill","dive"] and p.stock>0 and hard:
				p.invest=mini(p.stock,2 if p.od else 1)
				change(p,-p.invest,"用掉 "+str(p.invest)+" 张")
				if a=="skill": m[3]=(59 if p.invest==1 else 55) if p.od else 64
				else: m[3]=(88 if p.invest==1 else 65) if p.od else 72
				m[7]=24
				m[9]=13
				m[2]=maxi(11,m[2]-6)
			if a=="sa2":
				change(p,3,"存稿满了")
			if a=="rise":
				p.inv_air=true
				p.safe=0
		3:
			if a=="sa2":
				p.mode=FEVER
				show(p,"看色遨游")
			elif p.mode>0 and m[10]=="grab":
				m[4]+=47
				m[3]=roundi(m[3]*1.12)
				p.invest=1
			if a=="rush" and p.od: p.armor=1
		4:
			if a=="rush" and p.stock>=1:
				m[12]=2
				m[13]=7
				m[3]=roundi(m[3]*0.63)
				p.invest=1
			if a=="rise" and p.stock>=2:
				m[4]+=42
				m[6]+=45
				m[9]+=8
				p.invest=2
			if a=="skill" and p.stock==3:
				m[3]+=14
				m[2]-=4
				m[7]+=5
				p.invest=3
			if a=="super": p.invest=p.stock
		5:
			if a=="rush" and p.od:
				m[12]=3
				m[3]=61
			if a=="rise" and p.str==2:
				m[6]+=50
				m[9]=26
		6:
			if a=="dive" and p.mode>0:
				p.scooped=true
				p.mode=0
				p.invest=1
				m[9]=19
				m[3]+=24
				m[2]=8
				show(p,"捞到了")
			if p.air_throw:
				m[4]=174
				m[5]=-110
				m[6]=145
				m[3]=162
		7:
			if a in ["skill","rush"] and hard and p.stock>=50:
				p.invest=1
				change(p,-50,"超车")
				m[4]+=82 if a=="skill" else 59
				m[2]=maxi(6,m[2]-6)
				m[3]+=12
				if a=="rush": m[11]+=11
			if a=="trick" and p.str>0:
				var d:int=clampi((q.x-p.x)*p.face,191,562 if p.od else 464)
				m[4]=d+15
				p.marked_x=p.x+p.face*d
			if a=="sa2": p.stock=100
	p.left=R.total(m)

static func active(p:Dictionary) -> bool:
	# Benefits that require a real action are never awarded for an interrupted startup.
	match p.c:
		2:
			if p.a=="trick":
				change(p,2 if p.od else 1,"存稿 +2" if p.od else "存稿 +1")
				return true
		4:
			if p.a=="trick" and p.stock<3:
				p.stock=mini(3,p.stock+(2 if p.od else 1))
				show(p,["","二段突进","对空强化","金卡"][p.stock])
				return true
		6:
			if p.a in ["skill","trick"]:
				p.mode=RETURN if not p.od else 67
				p.scooped=false
				return true
	return false

static func on_hit(p:Dictionary,h:Dictionary):
	if p.c==7 and p.route and p.invest==0: change(p,25,"尾流 +25")
	if p.c==4 and p.route: show(p,"三连")
	if p.c==0 and h.a=="reply": show(p,"跳起追击")

static func detail(p:Dictionary) -> String:
	match p.c:
		2: return "存稿"
		3: return "看色遨游" if p.mode>0 else ""
		4: return ["赎罪券","二段突进","对空强化","金卡"][p.stock]
		5: return "蓄力"
		6: return "捞剑" if p.mode>0 else ("已二段跳" if p.extra_jump else "有剑")
		7: return "电量"
	return ""
