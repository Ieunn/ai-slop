extends RefCounted
## Optional training routes. A demonstration sends direction/button masks through
## the same command reader as a player. Only real hits can advance the tracker.
const R=preload("res://scripts/rules.gd")
const STARTERS:=[
	["jab","palm","skill"],["low","palm","rush"],["palm","heavy","rush"],["palm","heavy","trick"],
	["check","palm","skill"],["lift","rush"],["low","palm","rise"],["midlow","rush"]]
const ENDS:=["super","sa1","sa2","sa1","super","sa1","sa2","super"]
# A third lesson teaches a decision unique to this fighter. Progress comes
# from the simulation's successful branch event, never from key presses alone.
const ROUTE:=[["trick","jump","air_m"],["skill","rush"],["trick","rush"],["trick","grab"],
	["skill","rush"],["trick","trick"],["jump","trick","dive"],["skill","dash"]]
const ADVICE:=["接住对手的拳，按住上追击","只打一拍，马上接滑铲","手绢落地后开车撞过去","扛住一拳，马上按投",
	"三张全中，再接向前突进","埋好机关，再出一次定时禁言","跳起扔剑，再俯冲下去","用 JK 的末端打中，再按前冲"]
const DISTANCE:=[184,181,361,177,195,441,346,365]
const MODERN:={"jab":"轻","palm":"中","heavy":"重","low":"下 + 轻","midlow":"下 + 中","check":"后 + 轻"}
const MOTION:={"jab":R.LP,"palm":R.MP,"heavy":R.HP,"low":R.DOWN|R.LK,"midlow":R.DOWN|R.MK,"check":R.LK}
const SHORTCUTS:={"jab":R.LP,"palm":R.MP,"heavy":R.HP,"low":R.DOWN|R.LP,"midlow":R.DOWN|R.MP,"check":R.LEFT|R.LP,
	"skill":R.SPECIAL,"rush":R.RIGHT|R.SPECIAL,"rise":R.DOWN|R.SPECIAL,"trick":R.LEFT|R.SPECIAL,
	"sa1":R.SUPER,"sa2":R.LEFT|R.SUPER,"super":R.DOWN|R.SUPER}
var level:=0
var cast:=0
var modern:=false
var steps:Array=[]
var pos:=0
var demo:=false
var finished:=false
var issued:=-1
var tape:Array=[]
var elapsed:=0
var message:=""
var combo:=0
var idle:=0

func reset(c:int,style:bool,lesson:int,play:bool=false):
	level=lesson
	cast=c
	modern=style
	demo=play
	finished=false
	pos=0
	issued=-1
	elapsed=0
	tape.clear()
	message=""
	idle=0
	combo=0
	steps=[]
	if lesson==0: return
	if lesson==3:
		steps=ROUTE[c].duplicate()
		return
	steps=STARTERS[c].duplicate() if lesson==1 else ["midlow","drive","palm","heavy",ENDS[c]]
	if modern and lesson==1 and c==5: steps=["midlow","rush"]

func label(i:int,face:int) -> String:
	var a:String=steps[i]
	if a=="drive": return "蓝防"
	if a=="jump": return "↑ 跳"
	if a=="dash": return "前冲"
	if a=="grab": return "投"
	if a=="air_m": return "跳中" if modern else "跳中拳"
	if modern and cast==5 and level==1:
		if i==0: return ("↙" if face>0 else "↘")+"蓄  下 + 中"
		return ("→" if face>0 else "←")+" + 必杀"
	if not modern and cast==5 and level==1:
		if i==0: return ("↙" if face>0 else "↘")+"蓄  蹲中拳"
		return ("→" if face>0 else "←")+" + 脚"
	if a in R.SPECIALS: return R.command_text(cast,a,modern,face)
	return MODERN[a] if modern else R.move_label(cast,a)

func _normal(i:int,face:int) -> Array:
	var a:String=steps[i]
	if a=="drive": return [R.PARRY]
	if a=="jump": return [R.UP]
	if a=="dash": return [R.DASH]
	if a=="grab": return [R.GRAB]
	if a=="air_m": return [R.MP|(R.MODERN if modern else 0)]
	var back:=R.facing_bit(-face)
	if modern:
		if cast==5 and level==1 and i==0:
			var hold:Array=[]
			for t in 36: hold.append(R.MODERN|back|R.DOWN)
			hold.append(R.MODERN|back|R.DOWN|R.MP)
			return hold
		var bits:int=SHORTCUTS.get(a,R.SPECIAL)
		if face<0: bits=(bits&~3)|((bits&R.RIGHT)>>1)|((bits&R.LEFT)<<1)
		return [R.MODERN|bits]
	if cast==5 and level==1:
		if i==0:
			var charge:Array=[]
			for t in 36: charge.append(back|R.DOWN)
			charge.append(back|R.DOWN|R.MP)
			return charge
		return [R.facing_bit(face)|R.MK]
	if not a in R.SPECIALS: return [MOTION[a]]
	var command:String=R.COMMANDS[cast][R.SPECIALS.find(a)]
	var keys:Array=[]
	var prior:=""
	for ch in command.trim_prefix("j").left(-1):
		if ch==prior: keys.append(0)
		prior=ch
		var d:=int(ch)
		var horizontal:=(d-1)%3-1
		var mask:int=(R.facing_bit(horizontal*face) if horizontal!=0 else 0)|(R.DOWN if d<4 else 0)
		keys.append(mask)
		keys.append(mask)
	keys[-1]|=R.MP if command.ends_with("P") else R.MK
	return keys

func sample(face:int) -> int:
	elapsed+=1
	if not demo or elapsed<13 or finished: return 0
	if elapsed>220:
		demo=false
		message="按 R 再试"
		return 0
	if pos!=issued:
		issued=pos
		tape=[0,0,0] if pos>0 else []
		if level==3 and pos>0:
			tape=[]
			tape.resize([3,0,11,1,1,1,2,1][cast])
			tape.fill(0)
		tape.append_array(_normal(pos,face))
	if tape.is_empty() and cast==5 and level==1 and pos==0:
		return R.facing_bit(-face)|R.DOWN
	return 0 if tape.is_empty() else int(tape.pop_front())

func distance() -> int:
	return DISTANCE[cast] if level==3 else 178

func partner(p:Dictionary) -> int:
	# A single committed attack makes the two reactive routes reproducible.
	if level==3 and cast in [0,3] and p.a=="trick" and p.t==0: return R.MP
	return 0

func _style_step(ev:Dictionary,state:Dictionary)->bool:
	var a:String=steps[pos]
	if pos==0:
		match cast:
			0: return ev.kind=="hit" and ev.a=="reply"
			1: return ev.kind=="hit" and ev.a=="skill" and state.p[0].hits==1
			2,5: return ev.kind=="swing" and ev.a=="trick"
			3: return ev.kind=="armor" and state.p[0].a=="trick"
			4,7: return ev.kind=="hit" and state.p[0].route
			6: return ev.kind=="jump"
	if a=="air_m": return ev.kind=="hit" and ev.a==a
	if cast==6 and pos==1: return ev.kind=="swing" and ev.a=="trick"
	return ev.kind=="style" and ev.a==("skill" if a=="grab" else a)

func observe(events:Array,state:Dictionary):
	if level==0 or finished: return
	if pos>0: idle+=1
	if idle>85:
		pos=0
		idle=0
		message="连招断了，按 R 再来"
	for ev in events:
		if ev.i!=0: continue
		if level==3:
			if _style_step(ev,state):
				pos+=1
				idle=0
				message=""
				if pos==steps.size():
					finished=true
					message="按 R 自己试试" if demo else "成功了"
					return
			continue
		var rush:bool=ev.kind=="drive" and ev.grade=="cancel"
		if not rush and ev.kind!="hit": continue
		var a:String="drive" if rush else ev.a
		if not rush and state.p[1].combo==1:
			pos=0
			combo=0
		if a==steps[pos] and (rush or combo==state.p[1].combo-1):
			pos+=1
			if not rush: combo+=1
			message=""
			idle=0
			if pos==steps.size():
				finished=true
				message="按 R 自己试试" if demo else "连上了"
				return
		elif pos>0 and not rush:
			pos=0
			message="按 R 再试一次"
