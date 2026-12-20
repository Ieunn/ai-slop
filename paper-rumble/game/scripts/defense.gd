extends RefCounted
## The partner plays real inputs. Empty or mistimed responses are never
## converted to success. Each trial returns to a known position.
const R=preload("res://scripts/rules.gd")
const TITLES:=["自由训练","中段精防","下段精防","反迸","拆投","斗反","力竭守角"]
const HINTS:=["","快被打中时，按后和蓝防","扫腿碰到前，按斜下后和蓝防","看到红光，按重拳和重脚","被抓住时，按轻拳和轻脚","先挡重拳，马上按前和迸发","没有斗气，跳过迸发或用超杀"]
const ATTACK:=[0,R.MP,R.DOWN|R.HK,R.IMPACT,R.GRAB,R.HP,R.IMPACT]
const GO:=45
var index:=0
var answer:=""
var passed:=false

func next():
	index=posmod(index+1,TITLES.size())

func setup(sim):
	var s:Dictionary=sim.s
	answer=""
	passed=false
	s.infinite=false
	var p:Dictionary=s.p[0]
	var q:Dictionary=s.p[1]
	p.x=R.LEFT_WALL
	q.x=p.x+[0,187,201,316,179,195,323][index]
	if index==6:
		p.burn=477
		p.drive=0
	q.planted=true

func partner(s:Dictionary) -> int:
	if s.time!=GO or s.freeze>0: return 0
	return (R.facing_bit(s.p[1].face)|R.MP) if index==1 else ATTACK[index]

func complete(label:String):
	passed=true
	answer=label

func observe(events:Array,s:Dictionary):
	if passed: return
	for ev in events:
		if ev.kind=="parry" and ev.i==0 and index in [1,2]:
			if ev.grade=="perfect": complete("精防成功，轮到你反击了")
			else: answer="蓝防成功，试试再晚一点按"
		elif ev.kind=="tech" and index==4: complete("拆开了")
		elif ev.kind=="reversal" and ev.i==0 and index==5: complete("斗反成功")
		elif ev.kind=="hit":
			if ev.i==0 and index==3 and ev.grade=="return": complete("反迸成功，追一套")
			elif ev.i==0 and index==6 and ev.a in R.ULTIMATES: complete("超杀打断了迸发")
			elif ev.i==1: answer="再来一次"
		elif ev.kind=="guard" and ev.i==0 and index in [1,2]: answer="挡住了，再试精防"
		elif ev.kind=="wall" and index==6: answer="撞墙了。下次试试跳过去"
		if passed: return
	var q:Dictionary=s.p[1]
	if index==6 and q.a=="impact" and q.t==R.end_active(q.m) and q.contact=="" and s.p[0].y>0:
		complete("躲开了，落地能反击")
