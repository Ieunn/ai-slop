extends RefCounted
## Presentation state is intentionally absent from the rollback snapshots.
const R=preload("res://scripts/rules.gd")
var bursts:Array=[]
var ghosts:Array=[]
var strokes:=[[],[]]
var impact:=0.0
var white:=0.0
var zoom:=0.0
var shock:=0.0
var pivot:=Vector2(800,550)
var trail:=[1000.0,1000.0]
var paid:=[600.0,600.0]
var due:=[0.0,0.0]
var hang:=[0.0,0.0]
var last_ghost:=[-1,-1]
var timer:=0.0
var knock:=0.0
var tilt:=0.0
var accent:=Color("ffcd57")
var streak:=0.0

func reset():
	bursts.clear()
	ghosts.clear()
	strokes=[[],[]]
	impact=0
	white=0
	zoom=0
	shock=0
	knock=0
	tilt=0
	streak=0
	paid=[600.0,600.0]
	due=[0.0,0.0]
	trail=[1000.0,1000.0]
	hang=[0.0,0.0]
	last_ghost=[-1,-1]

func cue(ev:Dictionary,s:Dictionary,motion:bool):
	var pos:=Vector2(ev.x,753-ev.y)
	var strength:=0.0
	var kind:String=ev.kind
	var i:int=ev.i
	var grade:String=ev.get("grade","")
	var face:int=s.p[i].face
	match kind:
		"hit":
			strength=clampf(0.31+ev.value*0.0065,0.42,1.0)
			if ev.a in R.HEAVIES: strength=maxf(strength,0.96)
			if ev.a in R.ULTIMATES: strength=1.04 if ev.a!="super" else 1.18
			if grade in ["return","punish","counter","crush"]:
				strength+=0.36 if grade!="counter" else 0.17
				accent={"return":Color("ff4866"),"punish":Color("ff6737"),"counter":Color("ffce28"),"crush":Color("ff3168")}[grade]
				streak=maxf(streak,0.95 if grade!="counter" else 0.61)
			if s.p[1-i].hp==0: strength=1.54
			hang[1-i]=0.36
			white=maxf(white,strength*0.123 if motion else 0)
			shock=maxf(shock,strength)
			if motion: knock=face*strength*10
		"ko":
			strength=1.55
			shock=1.0
			streak=1.16
			accent=Color("ffcc5d")
		"parry":
			strength=1.12 if grade=="perfect" else 0.61
			if grade=="perfect":
				accent=Color("43cdff")
				streak=1.2
				shock=1
		"clash","tech": strength=0.88
		"grab": strength=0.29
		"guard": strength=0.29
		"armor": strength=0.59
		"wall":
			strength=1.29
			if motion: knock=face*15
		"slam": strength=1.03 if ev.value else 0.87
		"impact":
			strength=0.81 if grade=="return" else 0.25
			if grade=="return":
				accent=Color("ff386f")
				streak=1.13
		"round": reset()
		"drive","od","reversal": strength=0.39
		"super": strength=0.65
	if motion and strength>0:
		impact=maxf(impact,5.6*strength)
		zoom=maxf(zoom,0.046*strength)
		pivot=pos
	if kind in ["hit","parry","guard","tech","clash","dash","slam","jump","land","super","ko","armor","wall","drive","od","reversal","burn","recover_drive","grab","stock","flap","style"]:
		var life:float=0.44 if kind in ["parry","tech","super","wall","drive"] else (1.9 if kind=="ko" else 0.29)
		if kind=="hit" and grade in ["return","crush"]: life=0.52
		bursts.append({"kind":kind,"at":pos,"t":0.0,"life":life,"i":i,"c":s.p[i].c,"face":face,"value":ev.value,"power":strength,"seed":ev.frame+13*i,"a":ev.a,"grade":grade})

func update(dt:float,s:Dictionary):
	timer+=dt
	tilt+=dt*(-270*knock-24*tilt)
	knock+=dt*tilt
	if dt>0.048:
		tilt=0
		knock=0
	streak=move_toward(streak,0,dt*3.9)
	impact=move_toward(impact,0,dt*41)
	white=move_toward(white,0,dt*2.0)
	zoom=move_toward(zoom,0,dt*0.286)
	shock=move_toward(shock,0,dt*5.7)
	for item in bursts:
		item.t+=dt
		if item.t>item.life: item.done=true
	while bursts.size() and bursts[0].has("done"): bursts.pop_front()
	for p in s.p:
		var i:int=p.i
		if p.drive>=paid[i] or p.burn>0:
			paid[i]=float(p.drive)
			due[i]=0.0
		elif due[i]==0:
			due[i]=0.19
		elif due[i]>0: due[i]=maxf(-1.0,due[i]-dt-0.00001)
		else: paid[i]=move_toward(paid[i],p.drive,dt*710)
		hang[i]=maxf(0,hang[i]-dt)
		if p.hp>trail[i] or trail[i]>p.max_hp: trail[i]=float(p.hp)
		if hang[i]==0: trail[i]=move_toward(trail[i],p.hp,dt*570)
		if (p.od or p.a in ["dash","rush","dive","rise","super","back","drive","reversal","sa2","sa1","impact"]) and s.n-last_ghost[i]>=(2 if p.a=="drive" or p.od else 3) and s.freeze==0 and (p.y>0 or p.dx!=0):
			ghosts.append({"c":p.c,"x":p.x,"y":p.y,"face":p.face,"a":p.a,"low":p.low,"frame":p.t,"od":p.od,"t":0.0,"move":p.m})
			last_ghost[i]=s.n
	for ghost in ghosts: ghost.t+=dt
	while ghosts.size() and ghosts[0].t>0.125: ghosts.pop_front()
