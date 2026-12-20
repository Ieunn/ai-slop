extends SceneTree
const R=preload("res://scripts/rules.gd")
const Duel=preload("res://scripts/duel.gd")
const C=preload("res://scripts/commands.gd")
const Defense=preload("res://scripts/defense.gd")
const Drive=preload("res://scripts/drive.gd")
const Talents=preload("res://scripts/talents.gd")
const Throws=preload("res://scripts/throws.gd")
var checks:=0
var issues:=0

func test(cond:bool,msg:String):
	checks+=1
	if not cond:
		print("FAIL ",msg)
		issues+=1

func fight(c:int=0,v:int=1,distance:int=186):
	var game=Duel.new()
	game.new_match(c,v,false,true)
	game.s.p[0].x=700
	game.s.p[1].x=700+distance
	return game

func run(g,count:int,a:int=0,b:int=0):
	for i in count: g.step(a,b)

func digit(d:int,side:int=1) -> int:
	var h:int=(d-1)%3-1
	return (R.facing_bit(h*side) if h!=0 else 0)|(R.DOWN if d<4 else (R.UP if d>=7 else 0))

func roll(g,cmd:String,side:int,level:int,od:bool=false):
	var family:int=R.LP if cmd.ends_with("P") else R.LK
	var key:int=(family<<level)|((family<<((level+1)%3)) if od else 0)
	if cmd.begins_with("j"):
		g.step(R.UP,0)
		run(g,9)
	var motion:=cmd.trim_prefix("j").left(-1)
	for k in motion.length():
		var ch:String=motion[k]
		if ch=="B" or ch=="D":
			run(g,38,digit(4 if ch=="B" else 2,side))
			continue
		var dir:=digit(int(ch),side)
		if k>0 and motion[k-1]==ch: g.step(0,0)
		g.step(dir|(key if k==motion.length()-1 else 0),0)


func drills():
	for c in 8:
		for opponent in 8:
			for index in range(1,7):
				var g=fight(c,opponent)
				g.s.practice=true
				var coach=Defense.new()
				coach.index=index
				coach.setup(g)
				var p:Dictionary=g.s.p[0]
				var q:Dictionary=g.s.p[1]
				for n in 135:
					var response:=0
					var attack:int=coach.partner(g.s)
					match index:
						1,2:
							if q.a in R.ATTACK and q.t==q.m[0]-1:
								response=R.LEFT|R.MP|R.MK|(R.DOWN if index==2 else 0)
						3:
							if q.a=="impact" and q.t==12: response=R.HP|R.HK
						4:
							if not g.s.grab.is_empty() and g.s.grab.window==2: response=R.LP|R.LK
						5:
							response=(R.RIGHT|R.HP|R.HK) if p.a=="block" else R.LEFT
						6:
							if q.a=="impact" and q.t==14: response=R.UP|R.RIGHT
					g.step(response,attack)
					coach.observe(g.events,g.s)
					if coach.passed: break
				test(coach.passed,"practice %d / %d vs %d: %s"%[index,c,opponent,coach.answer])

func defense():
	var g
	for msg in ["high","mid","low"]:
		for d in [4,1,2,5,6]:
			for tick in [-2,-1,0,1]:
				g=fight(0,1,166)
				var cmd:int={"high":R.RIGHT|R.MP,"mid":R.MP,"low":R.DOWN|R.MK}[msg]
				g.step(cmd,0)
				var f:int=g.s.p[0].m[0]
				run(g,f-1+mini(0,tick))
				g.step(0,digit(d,-1)|R.PARRY if tick<=0 else 0)
				if tick<0: run(g,-tick,0,digit(d,-1)|R.PARRY)
				var t:bool=(d==4 and msg!="low") or (d==1 and msg!="high")
				var should:bool=t and tick in [-1,0]
				var result:String=g.s.pause_fx
				test((result=="perfect")==should,"PP %s %d f%d = %s"%[msg,d,tick,result])
				if not should and tick<=0: test(result=="blue","held parry "+msg+str(d)+str(tick))
				if should:
					var victim:Dictionary=g.s.p[0]
					test(victim.a=="break" and victim.scale==50 and g.s.freeze==23,"PP freeze and scaling")
					g.step(0,R.HP)
					run(g,50)
					test(victim.last_dmg in range(42,63),"PP follow-up "+str(victim.last_dmg))
	g=fight(2,7,503)
	g.step(R.SPECIAL,0)
	for t in 100:
		var now:bool=not g.s.shots.is_empty() and g.s.shots[0].x>=g.s.p[1].x-116
		g.step(0,R.PARRY if now else 0)
		if g.s.pause_fx=="deflect": break
	test(g.s.pause_fx=="deflect" and g.s.freeze==6,"projectile perfect parry has a short stop")
	for late in [0,1,8,9,10]:
		g=fight()
		g.step(R.LP|R.LK,0)
		run(g,5+late)
		g.step(0,R.LP|R.LK)
		test((g.s.pause_fx=="tech")==(late<Throws.TECH),"tech window %d"%late)
	g=fight()
	g.step(R.GRAB,R.PARRY)
	run(g,5)
	test(not g.s.grab.is_empty() and g.s.grab.window==0,"throw punishes a whiffed parry")
	for i in 2:
		g=fight(0,1,182)
		var q:Dictionary=g.s.p[1]
		q.hp=122 if i else 22
		g._attack(g.s.p[0],"reversal")
		run(g,34)
		test(q.gray==mini(50,(122 if i else 22)-1) and q.hp>0,"reversal is grey and nonlethal")
		run(g,185)
		test(q.gray==0 and q.hp==(122 if i else 22),"grey damage heals")
	g=fight(0,1,173)
	g.s.p[1].hp=1
	g.s.p[1].burn=340
	g.s.p[1].drive=0
	g.step(R.SPECIAL,R.RIGHT)
	run(g,30,0,R.RIGHT)
	test(g.s.p[1].hp==0 and g.s.phase=="outro","burnout chip kill")
	g=fight(0,1,174)
	g.s.p[1].drive=150
	g.step(R.IMPACT,0)
	run(g,9)
	g.step(0,R.IMPACT)
	for t in 90:
		g.step(0,0)
		if g.s.pause_fx=="return": break
	test(g.s.p[0].a=="crumple" and g.s.freeze==23,"counter DI collapse")
	test(g.s.p[0].drive==350,"DI + counter DI drive costs")
	for v in [1,2,3,4]:
		g=fight()
		var p:Dictionary=g.s.p[0]
		if v<3:
			if v==1:
				g.step(R.MP|R.MK,0)
				g.step(R.MP|R.MK|R.RIGHT,0)
				g.step(R.MP|R.MK,0)
				g.step(R.MP|R.MK|R.RIGHT,0)
			else:
				g.step(R.RIGHT,0)
				g.step(0,0)
				g.step(R.RIGHT|R.MP|R.MK,0)
			test(p.a=="drive" and p.drive==500,"raw rush %d"%v)
		else:
			g.step(R.MP,0)
			run(g,6)
			if v==3: g.step(R.MP|R.MK,0)
			else:
				g.step(R.RIGHT,0)
				g.step(0,0)
				g.step(R.RIGHT,0)
			for t in 9:
				g.step(0,0)
				if p.a=="drive": break
			test(p.a=="drive" and p.dr_cancel and p.drive==300,"rush cancel %d"%v)

func jobs():
	var g
	for face in [1,-1]:
		for kind in ["skill","rush","rise"]:
			for time in [0,34,35,36,46]:
				g=fight(5,0,421*face)
				var p:Dictionary=g.s.p[0]
				p.face=face
				run(g,time,R.MODERN|digit(1,face))
				var bits:int=R.SPECIAL|R.MODERN
				if kind=="rise": bits|=R.DOWN
				if kind=="rush": bits|=R.facing_bit(face)
				g.step(bits,0)
				test((p.a==kind)==(time>=36 or (kind=="rise" and time>=35)),"charge %d %d %s"%[face,time,kind])
		for n in [1,2]:
			g=fight(3,0,186*face)
			var p:Dictionary=g.s.p[0]
			p.meter=3000
			p.face=face
			if n==2: g._act(p,"recover",14)
			for j in range(8*n-1):
				var d:int=[6,3,2,1,4,7,8,9][j%8]
				g.step(digit(d,face)|(R.MP if j==8*n-2 else 0),0)
			test(p.a==("skill" if n==1 else "super"),"rotation %d %d %s"%[n,face,p.a])
		for c in 8:
			for back in [false,true]:
				g=fight(c,0,174*face)
				g.s.p[0].face=face
				g.s.p[1].face=-face
				g.step(R.GRAB|(R.facing_bit(-face) if back else 0),0)
				run(g,6)
				test(not g.s.grab.is_empty(),"grab begins")
				var clone=Duel.new()
				clone.s=g.s.duplicate(true)
				var apex:=0
				for t in 62:
					g.step(0,0)
					clone.step(0,0)
					apex=maxi(apex,g.s.p[1].y)
				test(clone.s==g.s,"throw paths survive rollback")
				test((g.s.p[0].x-g.s.p[1].x)*face*(1 if back else -1)>0,"directional throw %d"%c)
				test(apex>69,"throw lift %d"%c)
	for strength in 3:
		g=fight(2,1,672)
		g.s.p[0].stock=3
		roll(g,"236P",1,strength)
		run(g,g.s.p[0].m[0])
		var s:Dictionary=g.s.shots[0]
		test(g.s.p[0].stock==(2 if strength==2 else 3),"page costs")
		test(s.kind==("folio" if strength==2 else "ink") and s.speed==[10,15,27][strength],"wave speed")
		test(s.dy==(8 if strength==1 else 0),"wave altitude")
	g=fight(2,1,604)
	g.s.p[0].stock=3
	roll(g,"236P",1,1,true)
	run(g,g.s.p[0].m[0])
	test(g.s.shots[0].charges==4 and g.s.p[0].stock==1,"OD ink multihit")
	g=fight(2,1,604)
	roll(g,"22K",1,1,true)
	run(g,21)
	test(g.s.p[0].stock==2,"activate pages")
	g.s.p[0].meter=2000
	run(g,31)
	g.step(R.SUPER|R.LEFT,0)
	run(g,125)
	test(g.s.p[0].stock==3 and g.s.p[0].best==3,"SA2 restores and locks")
	g=fight(2,0,489)
	g.step(R.LEFT|R.SPECIAL,0)
	g._act(g.s.p[0],"hurt",16)
	run(g,34)
	test(g.s.p[0].stock==0,"interrupted set earns nothing")
	g=fight(4,2,613)
	g.step(R.LEFT|R.SPECIAL|R.ASSIST,0)
	run(g,56)
	var p:Dictionary=g.s.p[0]
	test(p.stock==2,"OD voucher")
	g.step(R.LEFT|R.SPECIAL,0)
	run(g,55)
	test(p.stock==3,"voucher maximum")
	for a in ["rush","rise","skill"]:
		g._attack(p,a)
		test(p.invest>0 and p.stock==3,"unlocked "+a)
	g.start_round(true)
	test(g.s.p[0].stock==0,"round reset")
	g=fight(3,4,236)
	p=g.s.p[0]
	p.meter=3000
	g.step(R.SUPER|R.LEFT,0)
	test(p.mode==Talents.FEVER and p.meter==1000,"install starts")
	run(g,g.s.cut_span)
	test(p.mode==Talents.FEVER,"no install time lost in cut")
	run(g,24)
	g.step(R.SPECIAL,0)
	run(g,40)
	test(g.s.p[1].hp<g.s.p[1].max_hp,"install gives throw reach")
	run(g,600)
	test(p.mode==0,"install expiry")
	g=fight(6,1,573)
	g.step(R.UP,0)
	run(g,9)
	g.step(R.UP|R.RIGHT,0)
	test(g.s.p[0].extra_jump and g.s.p[0].dy>16,"extra jump")
	run(g,6)
	var old:int=g.s.p[0].dy
	g.step(R.UP|R.RIGHT,0)
	test(g.s.p[0].dy<old,"no third jump")
	g=fight(6,1,518)
	g.step(R.SPECIAL,0)
	run(g,16)
	p=g.s.p[0]
	test(p.mode>0 and not Talents.ready(p,"skill"),"sword out")
	run(g,38)
	g.step(R.UP,0)
	run(g,3)
	g.step(R.SPECIAL,0)
	test(p.scooped and p.invest==1 and p.mode==0,"retrieve blade")
	g=fight(7,3,403)
	p=g.s.p[0]
	p.stock=84
	roll(g,"236K",1,2)
	test(p.invest==1 and p.stock<41 and p.m[4]>417,"battery spent")
	run(g,79)
	var energy:int=p.stock
	run(g,19,R.RIGHT)
	test(p.stock==energy,"no gain forward")
	run(g,21,R.DOWN)
	test(p.stock>=energy+6,"lift off to charge")
	g=fight(1,0,185)
	p=g.s.p[0]
	p.meter=3000
	g.step(R.SUPER,0)
	run(g,27)
	test(p.y>0 and p.fired==0,"SA1 rises")
	g=fight(1,0,664)
	p=g.s.p[0]
	p.meter=3000
	g.step(R.SUPER|R.LEFT,0)
	run(g,94)
	test(p.fired==2 and p.y==0 and p.best==2,"SA2 double shot")
	g=fight(0,1)
	p=g.s.p[0]
	p.hp=250
	p.meter=3000
	g.step(R.SUPER|R.DOWN,0)
	test(p.ca and g.s.cut_span==44 and p.m[3]>112,"CA only at low health")

func edges():
	var g
	for c in [2,7]:
		for gap in [0,1,2]:
			g=fight(c,0,602)
			var p:Dictionary=g.s.p[0]
			p.stock=3 if c==2 else 100
			var buttons:int=R.HP|R.MP if c==2 else R.HK|R.MK
			if gap==0: roll(g,R.COMMANDS[c][0],1,1,true)
			else:
				roll(g,R.COMMANDS[c][0],1,2)
				if gap==2: g.step(buttons&(R.HP|R.HK),0)
				g.step(buttons,0)
			test(p.a=="skill" and p.od and p.drive==400,"late OD %d/%d"%[c,gap])
			test(p.stock==(1 if c==2 else 50) and p.invest==(2 if c==2 else 1),"OD spends once %d/%d"%[c,gap])
	for side in 2:
		g=fight(3,3,182)
		# The medium command grab is one tick slower than an ordinary throw.
		g.step(R.SPECIAL if side==0 else 0,R.SPECIAL if side==1 else 0)
		g.step(R.GRAB if side==1 else 0,R.GRAB if side==0 else 0)
		run(g,5)
		test(not g.s.grab.is_empty() and g.s.grab.i==side and g.s.grab.window==0,"command beats throw")
		g=fight(5,5,320)
		var p:Dictionary=g.s.p[side]
		g._act(p,"down",44)
		var h:int=(R.LEFT if side==0 else R.RIGHT)|R.DOWN
		run(g,43,h if side==0 else 0,h if side==1 else 0)
		var kick:=R.UP|R.LK|R.MK
		g.step(kick if side==0 else 0,kick if side==1 else 0)
		test(p.a=="rise" and p.od and p.drive==400,"charge reversal on wake")
	for follow in [0,R.MP,R.DOWN|R.HK]:
		g=fight(0,2,188)
		var p:Dictionary=g.s.p[0]
		var q:Dictionary=g.s.p[1]
		p.x=R.RIGHT_WALL-214
		q.x=R.RIGHT_WALL
		q.burn=500
		q.drive=0
		g.step(R.IMPACT,R.RIGHT)
		run(g,28,0,R.RIGHT)
		test(q.dizzy and q.a=="stun","burnout stun")
		for i in 110:
			if p.a=="idle": break
			g.step(0,0)
		p.x=q.x-180
		g.step(follow,0)
		run(g,16)
		if follow: test(q.a!="stun" and q.dizzy and q.burn>0,"stun followup still exhausted")
		run(g,126)
		test(q.a=="idle" and not q.dizzy and q.drive==600 and q.burn==0,"recover drive on control")

func projectile_edges():
	# Sweep one full velocity step in both directions, with and without guard.
	for face in [-1,1]:
		for defend in [false,true]:
			for gap in range(638,665):
				var g=fight(2,0)
				g.s.p[0].stock=3
				g.s.p[0].x=800-face*(gap>>1)
				g.s.p[1].x=g.s.p[0].x+face*gap
				g.s.p[0].face=face
				g.s.p[1].face=-face
				roll(g,"236P",face,0,true)
				var count:=0
				for tick in 100:
					g.step(0,(R.DOWN|R.facing_bit(face)) if defend else 0)
					for e in g.events:
						if e.kind==("guard" if defend else "hit"): count+=1
				test(count==4 and g.s.shots.is_empty(),"OD pages %d direction %d defense %s hits %d"%[gap,face,defend,count])

func _initialize():
	projectile_edges()
	edges()
	drills()
	defense()
	jobs()
	print("Systems ",checks," checks, ",issues," failures")
	quit(int(issues>0))
