extends RefCounted
## Self-contained move viewer. Send timed inputs through the normal simulation,
## so the player can compare reach, startup, charges and powered variants.
const R=preload("res://scripts/rules.gd")
const Duel=preload("res://scripts/duel.gd")
const Effects=preload("res://scripts/effects.gd")
const Throws=preload("res://scripts/throws.gd")
const LIST:=["skill","rush","rise","dive","trick","sa1","sa2","super"]
const POWER:=["轻","中","重","OD 强化"]
var sim=Duel.new()
var fx=Effects.new()
var cast:int
var row:int
var action:String
var face:int
var modern:bool
var power:int
var tape:Array[int]=[]
var marks:Array=[]
var age:=0
var slow:=false
var skip:=false
var attack_tick:=0
var max_damage:=0
var hits:=0
var end_tick:=0
var boxes:=false
var began:=false
var setting:=0
var powered:bool:
	get: return setting!=0

func condition() -> String:
	if action=="super": return "体力 25%  CA" if powered else "体力 100%  SA3"
	if cast==2 and action in ["skill","dive"] and power>=2:
		return ["没有存稿","存稿 3 张","存稿 1 张"][setting]
	if cast==4 and action in ["skill","rush","rise"]:
		return "赎罪券 3 张" if powered else "没有赎罪券"
	if cast==7 and action in ["skill","rush"] and power>=2:
		return "满电" if powered else "电量不足"
	if cast==6 and action=="dive": return "剑已扔出" if powered else "手里有剑"
	if cast==3 and action in ["skill","rush"]: return "看色遨游中" if powered else "普通状态"
	return ""

func _load_condition(p:Dictionary):
	if condition()=="": return
	if action=="super":
		if powered:
			p.hp=p.max_hp>>2
			p.regen=900
		return
	match cast:
		2,4: p.stock=[0,3,1][setting]
		3: p.mode=Duel.Talents.FEVER if powered else 0
		6: p.mode=Duel.Talents.RETURN if powered else 0
		7: p.stock=Duel.Talents.ERS if powered else 0

func toggle_condition():
	if condition()=="": return
	var choices:=3 if cast==2 and action in ["skill","dive"] and power==3 else 2
	setting=(setting+1)%choices
	reset()


static func count(c:int) -> int:
	return 11 if c==6 else 10

func title() -> String:
	if row==10: return "空投"
	if row>=8: return Throws.NAMES[cast][row-8]
	return R.move_label(cast,action)

func note() -> String:
	if row==10: return "双方都在空中时抓住对手，不能拆"
	if row==9: return "把人摔到背后，靠墙时能换边"
	if row==8: return "抓站防、蹲防或蓝防。普通投能拆"
	if action=="super" and powered: return "体力不高于四分之一，三级超杀强化为 CA"
	if action in ["skill","dive"] and cast==2:
		if power>=2:
			if not powered:
				if power==3: return "没有存稿，OD 打两段"
				return "没有存稿，切换存稿再看强化版"
			if setting==2: return "花一张稿，三段穿弹" if action=="skill" else "花一张稿，斜射两段伤害提高"
			if action=="skill": return "花两张稿，四段穿弹" if power==3 else "花一张稿，重波变为两段"
			return "花两张稿，斜下打三段" if power==3 else "花一张稿，空中斜射变两段"
		if action=="skill": return "轻波在身前停一拍，跟着向前压" if power==0 else "中波先上浮再落下，封住起跳路线"
	if cast==4 and powered:
		if action=="rush": return "一张券解锁第二段，突进能连续命中"
		if action=="rise": return "两张券提升对空距离和挑飞高度"
		if action=="skill": return "三张券变金卡，伤害更高，收招更快"
	if cast==7 and powered:
		if action=="skill" and power>=2: return "花半管电，攻击伸得更远，收招更快"
		if action=="rush" and power>=2: return "花半管电，贴地滑行更快更远"
	if cast==6 and action=="dive" and powered: return "俯冲捞回剑，下次投剑不用等"
	if cast==3 and action in ["rush","skill"] and powered: return "看色遨游期间，投得更远也更疼"
	if action=="rise" and power==3:
		return "OD 只防空中打击，地面抢招能打断" if cast==2 else "OD 起手无敌，落空容易挨打"
	if row<5 and power==3:
		if cast==0 and action=="skill": return "连刺两枪，第二枪将对手挑起"
		if cast==0 and action=="trick": return "延长可以弹反的时间，成功后能追跳"
		if cast==1 and action=="trick": return "贴身穿过打击，绕到对手背后"
		if cast==2 and action=="trick": return "存两张稿，手绢提前炸开"
		if cast==3 and action=="rush": return "扛一次打击冲过去，抓到就不能拆"
		if cast==3 and action=="trick": return "扛两次打击，出拳前能按投改抱摔"
		if cast==4 and action=="trick": return "盖章时连领两张券，本回合保留"
		if cast==5 and action=="skill": return "低波加速，连续打两下，须蹲防"
		if cast==5 and action=="rush": return "蓄力突进变成三段，可以击破迸发"
		if cast==5 and action=="trick": return "机关更快启动，放出两段低波"
		if cast==6 and action in ["skill","trick"]: return "剑打两下，回到手里也更快"
	return R.NOTES[cast][R.SPECIALS.find(action)]

func command() -> String:
	if row<8: return R.command_text(cast,action,modern,face)
	var key:="投" if modern else "轻拳 + 轻脚"
	if row==10: return "空中 "+key
	if row==9: return ("←" if face>0 else "→")+" + "+key
	return key

func start(c:int,r:int,style:bool,direction:int,level:int=1):
	if c!=cast or r!=row: setting=0
	cast=c
	row=r
	face=direction
	modern=style
	action=LIST[row] if row<8 else "throw"
	power=1 if row>=5 or (style and level!=3) else level
	if power!=3 and setting==2: setting=1
	reset()

func _separation() -> int:
	var v:=1 if power==3 else power
	match action:
		"throw": return 176
		"skill":
			return [244,230,658,182,214,612,670,365][cast]
		"rush": return [335,330,320,335,328,307,338,333][cast]
		"rise": return 205
		"dive": return [280,269,273,283,260,272,294,269][cast]
		"trick": return [194,159,[196,365,556][v],268,244,[268,444,629][v],521,298][cast]
		"sa1": return [630,196,745,451,230,612,303,358][cast]
		"sa2": return [350,756,608,236,262,384,258,421][cast]
		"super": return [287,277,706,175,301,418,362,479][cast]
	return 198

func _push(bits:int,duration:int,mark:bool=true):
	if mark: marks.append({"input":bits,"start":tape.size(),"duration":duration})
	for t in duration: tape.append(bits|(R.MODERN if modern else 0))

func _digit(n:int) -> int:
	var h:=(n-1)%3-1
	return (R.facing_bit(h*face) if h!=0 else 0)|(R.DOWN if n<4 else (R.UP if n>=7 else 0))

func _record():
	_push(0,15,false)
	var forward:=R.facing_bit(face)
	var back:=R.facing_bit(-face)
	if row>=8:
		if row==10:
			_push(R.UP,2)
			_push(0,5,false)
		_push((R.GRAB if modern else (R.LP|R.LK))|(back if row==9 else 0),3)
		return
	if R.airborne(cast,action):
		_push(R.UP,2)
		_push(0,6 if modern else 3,false)
	if modern:
		if cast==5 and row<3: _push(R.DOWN|back,38)
		var button:=R.SUPER if row>=5 else R.SPECIAL
		var directions:=[0,forward,R.DOWN,0,back,0,back,R.DOWN]
		_push(button|directions[row]|(R.ASSIST if power==3 else 0),3)
		return
	var code:String=R.COMMANDS[cast][R.SPECIALS.find(action)].trim_prefix("j")
	var key:=R.LP if code.ends_with("P") else R.LK
	var button:=(key|(key<<1)) if power==3 else key<<power
	for j in code.length()-1:
		var ch:String=code[j]
		if ch in ["D","B"]:
			_push(R.DOWN|(back if ch=="B" else 0),38)
			continue
		if j>0 and code[j-1]==ch: _push(0,2)
		var last:bool=j==code.length()-2
		_push(_digit(int(ch))|(button if last else 0),3)

func reset():
	sim.new_match(cast,1 if cast==0 else 0,true)
	var distance:=_separation()
	var p:Dictionary=sim.s.p[0]
	var q:Dictionary=sim.s.p[1]
	p.x=800-face*(distance>>1)
	q.x=p.x+face*distance
	p.face=face
	q.face=-face
	_load_condition(p)
	fx.reset()
	tape.clear()
	marks.clear()
	age=0
	skip=false
	began=false
	max_damage=0
	hits=0
	_record()
	attack_tick=marks[-1].start
	end_tick=attack_tick+(196 if row>=5 else 126)
	if cast==3 and action=="sa2":
		# Prove the extra reach by following the install with an actual grab.
		_push(0,67,false)
		if modern: _push(R.SPECIAL,2)
		else:
			for d in [6,3,2,1,4]: _push(_digit(d)|(R.MP if d==4 else 0),2)

func advance() -> bool:
	if slow:
		skip=not skip
		if skip: return false
	if age>=end_tick: reset()
	var bits:int=tape[age] if age<tape.size() else 0
	var other:=R.UP if row==10 and age==15 else 0
	if action=="trick" and cast in [0,3] and age==attack_tick: other=R.MP
	sim.step(bits,other)
	if sim.s.p[0].a==action: began=true
	for e in sim.events:
		if e.kind=="hit" and e.i==0: hits+=1
	var q:Dictionary=sim.s.p[1]
	max_damage=maxi(max_damage,q.max_hp-q.hp)
	age+=1
	return true

func variant() -> String:
	if row>=8: return ["前投","后投","空投"][row-8]
	if row>=5: return "SA "+str(row-4)
	return "普通" if modern and power!=3 else POWER[power]
