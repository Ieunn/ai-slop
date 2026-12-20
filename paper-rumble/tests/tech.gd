extends SceneTree
const R=preload("res://scripts/rules.gd")
const Duel=preload("res://scripts/duel.gd")
const C=preload("res://scripts/commands.gd")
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

func moves():
	for c in 8:
		for j in R.SPECIALS.size():
			var expected:String=R.SPECIALS[j]
			var cmd:String=R.COMMANDS[c][j]
			for side in [-1,1]:
				for level in [0,1,2,3]:
					var od:bool=level==3
					if od and expected in R.ULTIMATES: continue
					var g=fight(c,0,side*225)
					g.s.p[0].face=side
					g.s.p[1].face=-side
					g.s.p[0].meter=3000
					roll(g,cmd,side,level%3,od)
					var p=g.s.p[0]
					test(p.a==expected and p.str==(1 if od else level) and p.od==od,"cast %s %s side%s str%s -> %s / %s seq=%s"%[c,cmd,side,level,p.a,p.str,p.seq])
					if p.a==expected:
						test(p.drive==(400 if od else 600) and p.meter==3000-R.COST.get(expected,0),"move costs")
					run(g,165)
					test(p.a not in R.ATTACK and p.y==0,"settle %s %s %s %s"%[c,cmd,p.a,p.y])
		for j in 6:
			for group in 3:
				var g=fight(c)
				if group==2: run(g,6,R.UP)
				g.step((R.LP<<j)|(R.DOWN if group==1 else 0),0)
				test(g.s.p[0].a==[R.GROUND,R.CROUCH,R.JUMP][group][j],"normal %d %d %d"%[c,j,group])
				run(g,47)
	print("Commands, costs, normals ",checks," checks with ",issues," issues")

func strategies():
	var g=fight()
	g.step(R.HP|R.HK,0)
	run(g,8)
	g.step(0,R.IMPACT)
	run(g,55)
	test(g.s.p[0].a=="crumple" and g.s.p[0].hp<g.s.p[0].max_hp and g.s.p[1].hp==g.s.p[1].max_hp,"late return impact wins")
	g=fight()
	g.step(R.IMPACT,R.IMPACT)
	run(g,35)
	test(g.s.p[0].drive==600 and g.s.p[1].hp==g.s.p[1].max_hp,"impact trade refunds")
	g=fight()
	g.step(R.IMPACT,R.GRAB)
	run(g,44)
	test(g.s.p[0].hp<g.s.p[0].max_hp and g.s.p[1].hp==g.s.p[1].max_hp,"grab beats armor")
	g=fight(0,4)
	g.step(R.IMPACT,R.SPECIAL)
	run(g,65)
	test(g.s.p[0].hp<g.s.p[0].max_hp and g.s.p[1].hp==g.s.p[1].max_hp,"third strike beats armor")
	g=fight()
	g.step(R.LP,R.IMPACT)
	run(g,5)
	g.step(R.IMPACT,0)
	run(g,72)
	test(g.s.p[1].hp<g.s.p[1].max_hp and g.s.p[0].hp==g.s.p[0].max_hp,"counter impact out of a light")
	g=fight()
	g.step(R.GRAB,0)
	run(g,8)
	g.step(0,R.LP|R.LK)
	run(g,20)
	test(g.s.p[1].hp==g.s.p[1].max_hp and g.s.p[0].x<670,"late throw tech")
	g=fight()
	g.step(R.LEFT|R.GRAB,0)
	run(g,43)
	test(g.s.p[1].hp<g.s.p[1].max_hp and g.s.p[1].x<g.s.p[0].x,"back throw switches sides")
	g=fight()
	g.step(R.MP|R.MK,0)
	run(g,1,R.PARRY)
	g.step(R.RIGHT|R.PARRY,0)
	g.step(R.PARRY,0)
	g.step(R.PARRY|R.RIGHT,0)
	test(g.s.p[0].a=="drive" and g.s.p[0].drive==500,"parry 66 raw rush")
	g=fight()
	g.step(R.MP,0)
	run(g,6)
	g.step(R.PARRY,0)
	run(g,5)
	test(g.s.p[0].a=="drive" and g.s.p[0].drive==300,"green cancel on hit")
	g=fight(0,1,530)
	g.step(R.MP,0)
	run(g,6)
	g.step(R.PARRY,0)
	run(g,4)
	test(g.s.p[0].a=="palm" and g.s.p[0].drive==600,"cannot cancel whiff")
	g=fight()
	g.step(R.IMPACT,R.RIGHT)
	g.s.p[1].x=R.RIGHT_WALL
	g.s.p[0].x=R.RIGHT_WALL-200
	run(g,26,0,R.RIGHT)
	test(g.s.p[1].a=="wall","corner impact wall")
	g=fight()
	g.s.p[1].drive=10
	g.s.p[1].x=R.RIGHT_WALL
	g.s.p[0].x=R.RIGHT_WALL-200
	run(g,27,R.IMPACT,R.RIGHT)
	test(g.s.p[1].a=="stun","burnout wall")
	g=fight()
	g.s.p[0].drive=50
	g.step(R.IMPACT,0)
	run(g,92)
	g.step(R.PARRY,0)
	test(g.s.p[0].a!="parry" and g.s.p[0].burn>0,"burnout lock")
	run(g,g.s.p[0].burn+1)
	test(g.s.p[0].drive==600 and g.s.p[0].burn==0,"recover from burnout")
	g=fight()
	g.step(R.HP,0)
	run(g,8)
	g.step(0,R.PARRY|R.RIGHT)
	g.step(0,R.PARRY|R.RIGHT)
	test(g.s.p[1].hp==g.s.p[1].max_hp and g.s.p[0].a=="break","perfect parry")
	g=fight()
	g.step(R.HP,R.PARRY)
	run(g,18,0,R.PARRY)
	test(g.s.p[1].hp==g.s.p[1].max_hp and g.s.p[0].a=="heavy","hold parry")
	g=fight(3,1)
	roll(g,"63214P",1,1)
	run(g,4)
	g.step(0,R.GRAB)
	run(g,32)
	test(g.s.p[1].hp<g.s.p[1].max_hp and g.s.p[0].hp==g.s.p[0].max_hp,"command throw cannot tech")
	g=fight()
	g.step(R.DOWN|R.HK,R.RIGHT|R.DOWN)
	run(g,25,0,R.DOWN|R.RIGHT)
	g.step(0,R.HP)
	run(g,12)
	test(g.s.p[0].punished and g.s.p[0].hp<900,"punish blocked sweep")
	g=fight()
	g.step(R.HP,R.LP)
	run(g,7)
	test(g.s.p[0].counter and g.s.p[0].hp<967,"counter hit")
	g=fight(0,1)
	g.step(R.LP,0)
	run(g,5)
	roll(g,"236P",1,1)
	run(g,26)
	test(g.s.p[0].best>=2,"confirm light into special")
	g=fight()
	g.step(R.DOWN|R.MK,R.DOWN|R.RIGHT)
	run(g,8,0,R.DOWN|R.RIGHT)
	g.step(0,R.IMPACT|R.LEFT)
	run(g,40)
	test(g.s.p[0].hp<g.s.p[0].max_hp and g.s.p[1].drive<450,"drive reversal after guard")
	g=fight()
	g.step(R.LP|(2<<18)|(3<<22)|R.RIGHT,0)
	test(g.s.p[0].a=="skill","sub-tick 236")
	g=fight()
	run(g,20,R.LEFT|R.RIGHT|R.UP|R.DOWN)
	test(g.s.p[0].a=="idle" and g.s.p[0].x==700,"SOCD clean")
	g=fight()
	run(g,13,R.LEFT)
	g.step(R.RIGHT|R.LP,0)
	test(g.s.p[0].a=="jab","no false quarter")
	g=fight()
	g.step(R.RIGHT,0)
	g.step(0,0)
	g.step(R.RIGHT,0)
	test(g.s.p[0].a=="dash","dash")
	run(g,3)
	g.step(R.LP,0)
	test(g.s.p[0].a=="jab","dash brake on fourth tick")

func input_timing():
	for face in [-1,1]:
		for gap in [1,2]:
			for chord in [[R.LP,R.LK,"throw"],[R.LK,R.LP,"throw"],[R.MP,R.MK,"parry"],[R.MK,R.MP,"parry"],[R.HP,R.HK,"impact"],[R.HK,R.HP,"impact"]]:
				var duel=fight(0,1,face*186)
				duel.s.p[0].face=face
				run(duel,gap,chord[0])
				duel.step(chord[0]|chord[1],0)
				test(duel.s.p[0].a==chord[2],"forgiving chord "+str(chord))
			for c in 8:
				var cast=fight(c,1,face*280)
				cast.s.p[0].face=face
				cast.s.p[1].face=-face
				var motion:String=R.COMMANDS[c][0]
				var first:int=R.LP if motion.ends_with("P") else R.LK
				roll(cast,motion,face,0)
				if gap==2: cast.step(first,0)
				cast.step(first|(first<<1),0)
				var p:Dictionary=cast.s.p[0]
				test(p.a=="skill" and p.od and p.drive==400,"OD chord %s %s %s %s"%[c,face,gap,p.a])
			var charge=fight(5,2,face*300)
			charge.s.p[0].face=face
			run(charge,41,digit(1,face))
			run(charge,gap,R.UP)
			charge.step(R.UP|R.MK,0)
			test(charge.s.p[0].a=="rise","charge up a frame before kick")
		var g=fight(0,1,face*186)
		g.s.p[0].face=face
		run(g,48,R.DOWN)
		g.step(digit(3,face),0)
		g.step(digit(6,face)|R.HP,0)
		test(g.s.p[0].a=="skill","quarter from sustained crouch")
		g=fight(0,1,face*195)
		g.s.p[0].face=face
		g.s.p[0].meter=0
		roll(g,"236236P",face,1)
		test(g.s.p[0].a=="skill","insufficient super falls back to motion")
	for c in 8:
		var g=fight(c,0,166)
		for t in 112: g.step(R.LP if t%4==0 else 0,0)
		test(g.s.p[0].best<=3,"mash cannot force light string on "+str(c)+" best "+str(g.s.p[0].best))
		g=fight(c,0,173)
		for t in 120: g.step(R.LP if t%4==0 else 0,R.RIGHT|R.DOWN)
		test(g.s.p[1].hp==g.s.p[1].max_hp and g.s.p[1].x-g.s.p[0].x>191,"blocked jab spacing "+str(c))

func safety_windows():
	# Exercising a shortcut with meter available must never skip a condition.
	var g=fight(1,2,620)
	g.step(R.SPECIAL,0)
	run(g,7)
	g.step(R.RIGHT|R.SPECIAL,0)
	test(g.s.p[0].a=="skill","no otter follow on whiff")
	g=fight(1,2,181)
	g.step(R.SPECIAL,R.RIGHT)
	run(g,7,0,R.RIGHT)
	g.step(R.LEFT|R.SPECIAL,R.RIGHT)
	run(g,3,0,R.RIGHT)
	test(g.s.p[0].a=="trick","otter can switch on a guarded first beat")
	g=fight(3,2,187)
	g.step(R.LEFT|R.SPECIAL,0)
	run(g,8)
	g.step(R.GRAB,0)
	test(g.s.p[0].a=="trick","no armored shortcut without absorbing")
	g=fight(4,2,183)
	g.step(R.SPECIAL,R.RIGHT)
	run(g,32,0,R.RIGHT)
	g.step(R.RIGHT|R.SPECIAL,0)
	test(not g.s.p[0].route and g.s.p[0].hits==0,"blocked cards do not earn triple")
	g=fight(4,2,183)
	g.step(R.SPECIAL,0)
	run(g,7)
	g.step(R.RIGHT|R.SPECIAL,0)
	run(g,3)
	test(g.s.p[0].a=="skill" and not g.s.p[0].route,"one card is not a triple")
	g=fight(7,2,204)
	g.step(R.SPECIAL,0)
	run(g,10)
	g.step(R.DASH,0)
	run(g,9)
	test(g.s.p[0].a=="skill" and not g.s.p[0].route,"no slipstream at close range")
	g=fight(7,2,355)
	g.step(R.SPECIAL,R.RIGHT)
	run(g,10,0,R.RIGHT)
	g.step(R.DASH,R.RIGHT)
	run(g,7,0,R.RIGHT)
	test(not g.s.p[0].route and g.s.p[0].a=="skill","no slipstream on block")
	g=fight(5,2,682)
	g.step(R.LEFT|R.SPECIAL,0)
	run(g,13)
	var before:int=g.s.p[0].drive
	g.step(R.LEFT|R.ASSIST|R.SPECIAL,0)
	test(g.s.shots.size()==1 and g.s.shots[0].wait==0 and g.s.p[0].drive==before,"manual launch consumes the existing piece only")
	g=fight(2,1,551)
	g.step(R.LEFT|R.SPECIAL,0)
	run(g,16)
	g.step(0,R.LEFT|R.SPECIAL)
	run(g,13)
	test(g.s.shots[0].wait>0,"enemy cannot ignite an ink star")
	g=fight(1,2,185)
	g.s.p[0].meter=3000
	roll(g,"236236K",1,1)
	test(g.s.p[0].a=="super","intentional double roll still works")
	for block in [false,true]:
		g=fight(7,0,274)
		g.s.p[0].meter=2000
		g.s.p[0].drive=230
		g.s.p[0].delay=120
		var guard:int=R.RIGHT|R.DOWN if block else 0
		g.step(R.SUPER|R.LEFT,guard)
		run(g,65,0,guard)
		test(g.s.p[0].drive==(230 if block else 330),"two hits needed for recovery")
	
func _initialize():
	moves()
	strategies()
	input_timing()
	safety_windows()
	print("Tech ",checks," checks, ",issues," failures")
	quit(int(issues>0))
