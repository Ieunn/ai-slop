extends RefCounted
## The attacker and victim share an authored path. All positions, including
## the swap and the landing, are derived from integer ticks for rollback.
const R=preload("res://scripts/rules.gd")
const TECH:=9
# Duration, top of arc, carry, rotation, release speed, launch, damage.
const FRONT:=[
	[18,152,56,245,17,15,124], [16,84,71,330,12,10,115],
	[21,176,33,148,20,18,117], [24,230,17,354,10,22,155],
	[20,111,46,106,15,12,128], [21,150,25,206,23,10,125],
	[23,242,34,313,15,22,120], [22,125,92,181,19,11,119]]
const BACK:=[
	[22,198,29,314,18,13,137], [18,98,41,320,17,16,126],
	[20,144,21,243,22,10,121], [26,206,13,390,19,25,163],
	[23,138,34,188,20,14,132], [20,106,31,280,20,11,130],
	[21,180,28,260,16,14,126], [21,178,26,278,16,19,127]]
const NAMES:=[
	["空接","先惊后丢"],["发病小作文","跳楼基"],["棉花糖","贴贴日常"],["包浆","温柔"],
	["把 P 拿走！","当斩！"],["口住","两边只能活一个"],
	["多吃烤肠","是是是，对对对","牛郎织女"],["辣条四件套","神 TM 两个只能活一个"]]

static func slot(p:Dictionary) -> int:
	return 2 if p.c==6 and p.air_throw else int(p.back_throw)

static func title(p:Dictionary) -> String:
	return NAMES[p.c][slot(p)]

static func begin(p:Dictionary,q:Dictionary,hit:Dictionary) -> Dictionary:
	var h:Dictionary=hit.duplicate(true)
	var back:bool=p.back_throw and h.a=="throw"
	var prof:Array=BACK[p.c] if back else FRONT[p.c]
	if h.air_toss: prof=[19,156,42,292,21,12,162]
	elif h.a=="skill": prof=[21,239,23,337,12,23,h.m[3]]
	elif h.a=="rush": prof=[24,147,132,244,19,15,h.m[3]]
	elif h.a=="super": prof=[48,308,19,362,17,29,h.m[3]]
	var tech:bool=h.a=="throw" and not h.air_toss and q.a in ["parry","idle","walk","crouch","throw"] and h.grade!="punish"
	h.m[3]=prof[6]
	h.m[8]=prof[4]
	h.m[9]=prof[5]
	var length:int=prof[0]
	h.merge({"length":length,"wait":length,"window":TECH if tech else 0,"back":back,
		"dir":p.face,"px":p.x,"qx":q.x,"py":p.y,"qy":q.y,"roll":0,"lean":0,"reach":0,
		"apex":prof[1],"carry":prof[2],"spin":prof[3],"tick":0,"slams":0,"bend":0})
	return h

static func _lerp(a:int,b:int,t:int,n:int)->int:
	return a+roundi(float(b-a)*t/n)

static func _arc(t:int,n:int,top:int)->int:
	return roundi(float(4*t*(n-t)*top)/(n*n))

static func pose(h:Dictionary,p:Dictionary,q:Dictionary) -> bool:
	var n:int=h.length
	h.wait-=1
	var t:int=n-h.wait
	h.tick=t
	var dir:int=h.dir
	var sign_:int=-1 if h.back else 1
	var top:int=h.apex
	var spin:int=h.spin
	var done:=false
	var swing:int=t
	var period:int=n
	var carry:int=_lerp(0,h.carry,t,n)
	var span:int=_lerp(111,153,t,n)
	if h.a=="super":
		period=16
		swing=(t-1)%period+1
		top=top if t>32 else (184 if t>16 else 122)
		done=swing==period
		if done: h.slams+=1
		span=112
	elif h.a=="rush":
		span=112+_arc(t,n,25)
	elif h.a=="skill":
		span=112-_arc(t,n,59)
	if h.a=="throw":
		match p.c:
			0: span=116-_arc(t,n,66)+_lerp(0,53,t,n)
			1: span=114+_arc(t,n,53)
			2: span=114+_lerp(0,57,t,n)
			3: span=115-_arc(t,n,91)
			4: span=122+_arc(t,n,27)
			5: span=110+_lerp(0,73,t,n)
			6: span=123-_arc(t,n,45)
			7: span=117+_arc(t,n,91)
	var height:int=_arc(swing,period,top)
	if p.c==4 and t<n/2 and h.a=="throw":
		height=_arc(t,n>>1,61)
	if h.a=="throw" and p.c==4 and t==(n>>1): done=true
	p.x=clampi(h.px+dir*carry,R.LEFT_WALL,R.RIGHT_WALL)
	var offset:int=span
	if h.back:
		# Cross over the shoulder, preserving enough floor when backed into a wall.
		var crossing:int=clampi(t*2-(n>>1),0,n)
		offset=_lerp(span,-span,crossing,n)
		p.x+=dir*_lerp(0,119,crossing,n)
		if crossing*2>=n:
			p.face=-dir
			q.face=dir
	if h.wait<5:
		offset=sign_*_lerp(absi(offset),R.GAP,5-h.wait,5)
	if t<4: offset=_lerp((h.qx-h.px)*dir,offset,t,4)
	p.x=clampi(p.x,R.LEFT_WALL+maxi(0,-offset*dir),R.RIGHT_WALL-maxi(0,offset*dir))
	q.x=p.x+dir*offset
	p.y=_lerp(h.py,0,t,n)
	if p.c==6 or (p.c==1 and h.back): p.y+=_arc(t,n,78 if p.c==6 else 36)
	q.y=_lerp(h.qy,0,t,n)+height
	h.roll=dir*_lerp(0,spin,swing,period)
	h.lean=dir*_lerp(-18,31,swing,period)
	h.bend=mini(100,_arc(swing,period,110))
	p.t=mini(p.m[0]+2,p.m[0]+t)
	q.t+=1
	return done or h.wait==0

static func finish(h:Dictionary,p:Dictionary,q:Dictionary):
	p.left=13 if h.a=="throw" else (18 if h.a!="super" else 26)
	p.t=R.end_active(p.m)
	p.dx=0
	p.dy=0
	p.y=0
	h.face=p.face
	h.x=q.x-p.face*32
	h.y=65
	h.wall=q.x>=R.RIGHT_WALL-94 if p.face>0 else q.x<=R.LEFT_WALL+94
	q.y=0
	q.dy=0
	q.face=-p.face
