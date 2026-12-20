extends RefCounted
## Each projectile carries its own collision altitude, remaining hits and path.
## Gated fire and repositioning are deterministic, even while the owner is hit.
const R=preload("res://scripts/rules.gd")

static func create(p:Dictionary,q:Dictionary,shots:Array):
	var c:int=p.c
	var m:Array=p.m.duplicate()
	var a:String=p.a
	var kind:String="ink"
	var v:int=0
	var vy:int=0
	var wait:int=0
	var hold:int=0
	var fan:int=0
	var x:int=p.x+95*p.face
	var y:int=p.y+115
	var life:int=160
	var hits:int=2 if p.od else 1
	var gap:int=6
	var size:int=54
	var slot:int=p.str
	var sign_:int=p.face
	var set_dist:int=[196,365,556][slot]
	match c:
		0:
			kind="hoop"
			y=96
			v=27
			vy=14
			size=58
		1:
			kind="burst"
			v=68
			y=137 if p.fired==0 else 79
			size=45
			fan=p.fired
		2:
			match a:
				"skill":
					v=[10,15,23][slot]
					y=114
					hold=[15,22,6][slot]
					if slot==1 and not p.od: vy=8
					if p.invest>0:
						kind="folio"
						hits=2+p.invest if p.od else 2
						v=27
						size=69
						hold=4
					elif p.od: v=23
				"dive":
					kind="airink"
					v=[13,20,30][slot]
					vy=-17
					y=p.y+64
					if p.invest>0: hits=2+p.invest-1
				"trick":
					kind="drop"
					x=p.x+set_dist*sign_
					wait=24 if p.od else 44
					size=101
					y=104
					life=17
				"sa1":
					kind="line"
					y=103
					size=96
					v=65
				"sa2":
					kind="column"
					fan=p.fired
					x=p.marked_x+sign_*[-48,64,0][fan]
					wait=5
					y=211
					size=213
					life=8
					m[9]=19 if fan==2 else 0
					m[7]=24
					m[8]=13 if fan==2 else 2
		3:
			kind="boom"
			y=128
			v=25
			size=99
			life=25
		5:
			y=45
			size=44
			if a=="trick":
				kind="gate"
				x=p.x+set_dist*sign_
				wait=17 if p.od else 29
				v=10
			elif a=="sa1":
				kind="wire"
				v=42
				size=64
			else:
				kind="slicer"
				v=28 if p.od else [10,18,26][slot]
		6:
			kind="blade"
			v=[16,21,28][slot]+(4 if p.od else 0)
			y=p.y+128
			vy=-14 if a=="trick" else 0
			size=52
	m[4]=0
	# Dynamic height uses the projectile center as origin, including bounces.
	m[5]=-size
	m[6]=size
	var pos:int=clampi(x,52,1548)
	shots.append({"owner":p.i,"a":a,"kind":kind,"x":pos,"y":y,"m":m,"dy":vy,"origin":pos,
		"speed":v,"face":sign_,"age":0,"cancel":false,"wait":wait,"hold":hold,"ttl":life,
		"charges":hits,"total":hits,"cool":0,"od":p.od,"easy":p.easy,"fan":fan,"alt":slot,
		"cost":p.invest,"gap":gap,"dir":p.face,"marked":p.marked_x,"source":p.x})
	p.fired+=1

static func advance(shot:Dictionary,q:Dictionary):
	shot.age+=1
	if shot.wait>0:
		shot.wait-=1
		return
	shot.ttl-=1
	shot.cool=maxi(0,shot.cool-1)
	var idle:bool=false
	if shot.hold>0 and shot.age>=8:
		shot.hold-=1
		idle=true
		if shot.hold==0 and shot.dy>0:
			shot.dy=-4
	if not idle:
		shot.x+=shot.speed*shot.face
		shot.y+=shot.dy
		if shot.kind=="hoop":
			shot.dy-=2
			if shot.y<45:
				shot.y=45
				shot.dy=15
		if shot.kind=="ink" and shot.dy<0 and shot.y<=72: shot.dy=0
	if shot.x < -60 or shot.x>1660 or shot.y<0 or shot.ttl<=0: shot.cancel=true

static func hit(shot:Dictionary,h:Dictionary,target_x:int):
	h.k=shot.fan if shot.kind in ["burst","column"] else shot.total-shot.charges
	h.final=shot.charges==1
	if shot.kind=="burst": h.final=shot.fan==1
	if shot.kind=="column": h.final=shot.fan==2
	if shot.kind=="burst" and shot.fan==0:
		h.m=h.m.duplicate()
		h.m[9]=0
		h.m[7]=24
		h.m[8]=3
	shot.charges-=1
	if shot.charges>0:
		# Place the burst on the struck silhouette once. A tiny hit push at max
		# range must not drop the next page. Never chase an escaping defender.
		shot.x=clampi(shot.x,target_x-R.HURT_W,target_x+R.HURT_W)
		shot.ttl=mini(shot.ttl,shot.gap*shot.charges+5)
	shot.cool=shot.gap
	shot.speed=0
	shot.dy=0
	shot.hold=0
