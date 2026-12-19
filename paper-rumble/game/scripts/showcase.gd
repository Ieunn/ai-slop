extends RefCounted
## Self-contained move viewer. Send timed inputs through the normal simulation,
## so the player can compare reach, startup, charges and powered variants.
const R=preload("res://scripts/rules.gd")
const Duel=preload("res://scripts/duel.gd")
const Effects=preload("res://scripts/effects.gd")
const LIST:=["skill","rush","rise","dive","trick","sa1","sa2","super"]
const POWER:=["轻","中","重","强化"]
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

func start(c:int,r:int,style:bool,direction:int,level:int=1):
	cast=c
	row=r
	face=direction
	modern=style
	action=LIST[row]
	power=1 if row>=5 or (style and level!=3) else level
	reset()

func _separation() -> int:
	var v:=1 if power==3 else power
	match action:
		"skill":
			return [244,230,658,182,214,612,670,365][cast]
		"rush": return [335,330,320,335,328,307,338,333][cast]
		"rise": return 205
		"dive": return [280,269,273,283,260,272,294,269][cast]
		"trick": return [194,159,[196,365,556][v],268,244,[268,444,629][v],521,298][cast]
		"sa1": return [319,292,515,261,230,402,303,358][cast]
		"sa2": return [298,309,448,283,262,384,258,421][cast]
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
	if R.airborne(cast,action):
		_push(R.UP,2)
		_push(0,6 if modern else 3,false)
	if modern:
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
			_push(R.DOWN|(back if ch=="B" else 0),33)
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

func advance() -> bool:
	if slow:
		skip=not skip
		if skip: return false
	if age>=end_tick: reset()
	var bits:int=tape[age] if age<tape.size() else 0
	var other:=0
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
	if row>=5: return "SA "+str(row-4)
	return "普通" if modern and power!=3 else POWER[power]
