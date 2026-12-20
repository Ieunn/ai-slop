extends "res://scripts/cast.gd"
## Control masks, move catalogue and timing. Used by the simulator, animation,
## training log and command reference. No local device state in this class.
const LEFT:=1
const RIGHT:=2
const UP:=4
const DOWN:=8
const LP:=16
const MP:=32
const HP:=64
const LK:=128
const MK:=256
const HK:=512
const GRAB:=1024
const PARRY:=2048
const IMPACT:=4096
const DASH:=8192
const SPECIAL:=16384
const ASSIST:=32768
const SUPER:=65536
const MODERN:=131072
const BASE_MASK:=262143
const MASK:=1073741823
const SUBSHIFT:=18
const PUNCH:=LP|MP|HP
const KICK:=LK|MK|HK
const SIX:=PUNCH|KICK
const HEALTH:=[1000,1000,960,1120,1000,1040,930,1060]
const MAX_BAR:=3000
const DRIVE:=600
const FLOOR:=753
const LEFT_WALL:=111
const RIGHT_WALL:=1489
const GAP:=159
const HURT_W:=75
const TIME:=99
const INTRO:=85
const OUTRO:=120
const STAGES:=["我在我在","大老爹拿球","初代猛男寨"]
const STAGE_IDS:=["OPEN CHANNEL","POWER 88","FIRST CAMP"]
const SHOT_IDS:=[2,5,6]
const ARC_SUPERS:=[0,2,3,5]
const DIR_NAMES:=["","↙","↓","↘","←","·","→","↖","↑","↗"]
const ULTIMATES:=["sa1","sa2","super"]
const COST:={"sa1":1000,"sa2":2000,"super":3000}
const SSP:={"skill":"必杀","rush":"前 + 必杀","rise":"下 + 必杀","dive":"空中 + 必杀","trick":"后 + 必杀","sa1":"超杀","sa2":"后 + 超杀","super":"下 + 超杀"}
const LIGHTS:=["jab","check","dip","low"]
const MEDIUMS:=["palm","kick","lift","midlow"]
const HEAVIES:=["heavy","round","anti","sweep"]
const JUMP:=["air","air_m","jump_h","j_lk","j_mk","j_hk","dive"]
const GROUND:=["jab","palm","heavy","check","kick","round"]
const CROUCH:=["dip","lift","anti","low","midlow","sweep"]
const NORMALS:=["jab","palm","heavy","check","kick","round","dip","lift","anti","low","midlow","sweep","air","air_m","jump_h","j_lk","j_mk","j_hk","over"]
const ATTACK:=["jab","palm","heavy","check","kick","round","dip","lift","anti","low","midlow","sweep","air","air_m","jump_h","j_lk","j_mk","j_hk","over","throw","skill","rush","rise","dive","super","trick","sa1","sa2","impact","reversal","reply"]
const CANCEL:=["jab","check","dip","low","palm","heavy","lift","midlow"]
const LABEL:={"jab":"轻拳","palm":"中拳","heavy":"重拳","check":"轻脚","kick":"中脚","round":"重脚","dip":"蹲轻拳","lift":"蹲中拳","anti":"蹲重拳","low":"蹲轻脚","midlow":"蹲中脚","sweep":"扫腿","air":"跳轻拳","air_m":"跳中拳","jump_h":"跳重拳","j_lk":"跳轻脚","j_mk":"跳中脚","j_hk":"跳重脚","over":"前中拳","throw":"投技","impact":"迸发","reversal":"斗反","reply":"弹反还击","drive":"绿冲","parry":"蓝防","dash":"前冲","back":"后撤"}
# [startup, active, recovery, damage, range, bottom, top, hitstun,
# pushback, launch velocity, block level, advance, hits, hit interval]
const BASE:={
	"jab":    [4,3,7, 33,144,75,184,13,4,0,"mid",1,1,0],
	"palm":   [6,3,11,57,168,45,188,20,5,0,"mid",2,1,0],
	"heavy":  [10,4,17,93,209,43,226,25,9,0,"mid",3,1,0],
	"check":  [5,3,9,40,177,41,126,14,4,0,"mid",1,1,0],
	"kick":   [8,4,14,65,222,72,168,20,8,0,"mid",2,1,0],
	"round":  [12,5,20,106,241,96,222,27,13,10,"mid",4,1,0],
	"dip":    [4,3,8,31,141,27,109,14,3,0,"mid",0,1,0],
	"lift":   [6,4,11,54,173,21,135,20,6,0,"mid",0,1,0],
	"anti":   [8,6,20,88,122,20,289,23,11,15,"mid",2,1,0],
	"low":    [5,3,9,29,145,0,67,14,3,0,"low",1,1,0],
	"midlow": [7,4,15,57,202,0,75,21,7,0,"low",1,1,0],
	"sweep":  [10,5,23,94,229,0,80,20,14,10,"low",3,1,0],
	"air":    [4,8,9,42,143,-56,122,15,5,0,"high",0,1,0],
	"air_m":  [6,7,10,65,175,-60,150,19,6,0,"high",0,1,0],
	"jump_h": [8,9,12,90,188,-76,140,23,7,0,"high",0,1,0],
	"j_lk":   [4,9,9,40,153,-68,126,16,5,0,"high",0,1,0],
	"j_mk":   [6,10,10,61,169,-79,119,20,6,0,"high",0,1,0],
	"j_hk":   [9,9,11,95,204,-81,141,23,8,0,"high",0,1,0],
	"over":   [19,4,15,74,189,52,216,22,6,0,"high",4,1,0],
	"throw":  [5,3,22,134,149,0,153,21,18,17,"grab",2,1,0],
	"impact": [26,3,27,108,179,0,224,33,21,11,"mid",9,1,0],
	"reversal":[20,3,23,50,200,0,240,19,20,11,"mid",5,1,0],
	"reply":  [3,7,16,117,265,0,248,25,7,22,"mid",7,1,0]
}
const BLOCK:= {"jab":9,"palm":15,"heavy":15,"check":10,"kick":13,"round":16,"dip":10,"lift":13,"anti":13,"low":9,"midlow":13,"sweep":13,"air":10,"air_m":12,"jump_h":14,"j_lk":11,"j_mk":13,"j_hk":15,"over":16,"impact":21,"reversal":15,"reply":15}
# Fighters use different limb lengths, momentum, recovery and combo options.
# punch reach / kick reach / heavy windup / damage % / dash speed
const BODY:=[[0,1,0,100,29],[-7,-1,-1,93,33],[14,-5,1,96,26],[6,-11,2,110,27],[-8,-4,-1,96,31],[0,9,0,99,27],[1,13,0,99,32],[24,11,1,96,26]]

const UNIQUE:=[
	{
		"skill":[9,5,22,119,271, 76,184,19,14,12,"mid", 4,1,0],
		"rush": [12,7,24,121,174, 10,190,21,17, 9,"mid",20,1,0],
		"rise": [6,8,27,125,155,-27,269,23,10,21,"mid", 6,1,0],
		"dive": [8,14,15,115,137,-72,106,20,13, 9,"high",14,1,0],
		"super":[7,5,26,112,219,-17,285,25,20,24,"mid",16,3,8]
	},
	{
		"skill":[7,4,19, 67,178,  7,188,17,11, 7,"mid", 9,2,7],
		"rush": [11,8,25,104,184,  0, 74,17,13,10,"low",22,1,0],
		"rise": [5,6,26,106,143,-25,249,22,10,19,"mid", 5,1,0],
		"dive": [6,15,15, 96,125,-65,116,18, 9, 6,"high",17,1,0],
		"super":[6,4,22, 77,185,-12,257,25,21,19,"mid",21,5,6]
	},
	{
		"skill":[13,1,20, 89,  0, 28,155,18,11, 0,"mid", 0,1,0],
		"rush": [12,6,22,113,204, 12,176,24,13, 8,"mid",14,1,0],
		"rise": [7,7,26,115,177,-37,280,23, 9,21,"mid", 3,1,0],
		"dive": [9,1,21,105,0,-65,77,19,11,8,"mid",0,1,0],
		"super":[10,6,28, 88,890,  0,295,24,16,18,"mid", 1,4,8]
	},
	{
		"skill":[6,3,32,212,155,  0,175,25,14,22,"grab",1,1,0],
		"rush": [18,4,32,160,133,0,174,26,20,20,"grab",23,1,0],
		"rise": [8,8,29,146,166,-19,291,27,13,23,"mid", 4,1,0],
		"dive": [9,16,19,142,167,-89,134,23,15,12,"high",11,1,0],
		"super":[5,3,42,385,161,  0,179,31,20,29,"grab",2,1,0]
	},
	{
		"skill":[6,3,17, 37,193, 77,172,20, 5, 0,"mid", 7,3,6],
		"rush": [11,6,22,108,166, 17,199,21,14,11,"mid",22,1,0],
		"rise": [7,7,26,124,158,-31,259,21, 9,18,"mid", 6,1,0],
		"dive": [5,14,17, 93,125,-69,122,18,11, 8,"high",17,1,0],
		"super":[8,4,26, 86,306,  0,240,23,20,21,"mid",11,5,7]
	},
	{
		"skill":[17,1,23, 84,  0,  0, 85,17, 9, 0,"low", 0,1,0],
		"rush": [11,5,20, 71,169, 31,198,22,14,13,"mid",14,2,8],
		"rise": [7,9,26,121,187,-25,239,24,11,19,"mid", 3,1,0],
		"dive": [7,15,16,115,136,-77,143,23,10, 9,"high",11,1,0],
		"super":[9,5,28, 90,401,  0,268,28,19,16,"mid", 6,4,8]
	},
	{
		"skill":[13,1,30, 93,  0, 81,193,16,11, 0,"mid", 0,1,0],
		"rush": [13,6,20,122,231, 42,202,22,15,10,"mid",13,1,0],
		"rise": [6,9,28,119,158,-29,291,24,12,22,"mid", 7,1,0],
		"dive": [4,17,15,129,165,-90,105,23,14,11,"high",18,1,0],
		"super":[7,4,27,115,322, 12,260,23,22,23,"mid", 9,3,8]
	},
	{
		"skill":[9,4,17,112,344, 77,175,23,16, 0,"mid", 0,1,0],
		"rush": [13,5,26,111,278,  0, 76,20,15,10,"low", 6,1,0],
		"rise": [8,8,30,125,190,-23,328,24,11,21,"mid", 3,1,0],
		"dive": [6,15,18,101,164,-81,125,20,13,10,"high",11,1,0],
		"super":[10,7,28,112,472,  0,265,24,21,19,"mid", 4,3,9]
	}
]
const TRICKS:=[
	[2,13,23,0,0,0,225,1,0,0,"stance",0,1,0],
	[4,8,8,0,0,0,120,1,0,0,"slip",24,1,0],
	[12,1,17,86,0,0,205,23,5,0,"mid",0,1,0],
	[17,6,21,147,196,10,201,27,17,9,"mid",12,1,0],
	[23,4,18,89,182,66,215,24,9,0,"high",6,1,0],
	[13,1,17,81,0,0,94,23,7,0,"low",0,1,0],
	[7,1,16,83,0,-46,50,18,11,3,"high",0,1,0],
	[20,4,20,106,291,31,215,27,9,0,"high",1,1,0]
]
const LEVEL1:=[
	[6,5,25,157,220,0,241,25,17,12,"mid",19,1,0],
	[5,4,27,64,174,-32,324,23,13,23,"mid",5,3,4],
	[9,6,23,145,538,0,198,24,12,11,"mid",2,1,0],
	[8,4,22,176,248,0,208,25,15,16,"mid",15,1,0],
	[5,3,21,43,200,18,177,23,13,10,"mid",16,4,5],
	[7,5,24,143,383,0,90,23,11,10,"low",5,1,0],
	[6,6,23,162,246,8,223,23,15,13,"mid",17,1,0],
	[7,4,23,83,335,0,230,23,12,10,"mid",6,2,7]
]
const LEVEL2:=[
	[9,5,26,132,262,0,274,27,22,17,"mid",22,2,7],
	[9,3,23,135,0,0,257,25,23,14,"mid",0,2,13],
	[8,3,20,83,0,0,336,23,12,19,"mid",0,3,12],
	[7,1,14,0,0,0,0,0,0,0,"stance",0,1,0],
	[8,3,27,52,214,0,295,23,16,24,"mid",8,5,5],
	[8,4,23,89,355,0,287,25,21,15,"mid",6,3,8],
	[6,6,25,130,230,-10,346,24,13,22,"mid",12,2,8],
	[10,6,24,125,390,0,124,25,12,16,"low",6,2,8]
]

static func move(c:int,a:String,strength:int=1,od:bool=false) -> Array:
	if a in BASE:
		if a not in NORMALS: return BASE[a]
		var n:Array=BASE[a].duplicate()
		var legs:bool=a in ["check","kick","round","low","midlow","sweep","j_lk","j_mk","j_hk"]
		n[4]+=BODY[c][1 if legs else 0]
		n[3]=roundi(n[3]*BODY[c][3]*0.01)
		if a in HEAVIES: n[0]+=BODY[c][2]
		if c==1 and a=="midlow": n[11]=4
		if c==0 and a=="heavy": n[4]+=15
		if c==1 and a=="round":
			n[11]=8
			n[2]=17
		if c==2 and a=="heavy":
			n[4]+=38
			n[2]+=4
			n[5]=88
		if c==3 and a=="heavy":
			n[0]+=2
			n[7]+=4
			n[11]=5
			n[3]+=13
		if c==4 and a=="round":
			n[0]=10
			n[4]-=16
			n[3]=51
			n[12]=2
			n[13]=6
		if c==5 and a=="round":
			n[4]+=20
			n[6]+=51
			n[2]+=3
		if c==6 and a=="over":
			n[0]=16
			n[11]=7
			n[2]+=4
		if c==7 and a=="heavy":
			n[4]+=48
			n[0]+=3
			n[2]+=5
		if c==3 and a=="palm": n[7]+=2
		if c==4 and a=="jab": n[2]-=1
		if c==5 and a=="check": n[7]+=3
		if c==6 and a=="j_mk": n[1]+=3
		if c==7 and a=="palm": n[4]+=22
		return n
	if a=="sa1": return LEVEL1[c]
	if a=="sa2": return LEVEL2[c]
	if a=="super": return UNIQUE[c][a]
	var m:Array=(TRICKS[c] if a=="trick" else UNIQUE[c][a]).duplicate()
	var level:=strength-1
	if not od:
		m[0]=maxi(4,m[0]+level*(1 if m[0]<10 else 2))
		m[2]=maxi(5,m[2]+level*3)
		m[3]=roundi(m[3]*(1.0+0.115*level))
		if m[4]>0: m[4]+=level*(9 if m[10]=="grab" else 17)
		if m[11]>6: m[11]+=level*3
		if a=="trick" and c==0: m[0]=2
		if a=="skill" and c==3: m[4]=[178,155,135][strength]
		if a=="skill" and c==0 and strength==0: m[9]=0
		if a=="trick" and c==1: m[11]=[15,24,29][strength]
	else:
		m[0]=maxi(3,m[0]-2)
		m[2]=maxi(5,m[2]-5)
		# Ranged OD moves launch a two-hit projectile. Split their base
		# damage so that spending a page always beats firing without one.
		m[3]=roundi(m[3]*(0.79 if ranged(c,a) else 1.23))
		if m[4]>0: m[4]+=24
		m[7]+=5
		if m[11]>0: m[11]+=3
		if a=="rise": m[2]+=8
		elif not ranged(c,a) and m[10] not in ["grab","stance","slip"]:
			m[9]=maxi(m[9],15)
	if c==7 and a=="skill" and (strength==2 or od):
		# JK strikes on the way out and again on the return.
		m[12]=2
		m[13]=6
		m[3]=82 if od else 69
		m[4]+=14
	return m

static func total(m:Array) -> int:
	return m[0]+m[1]+m[2]+(m[12]-1)*m[13]

static func end_active(m:Array) -> int:
	return m[0]+m[1]+(m[12]-1)*m[13]

static func active_window(m:Array,t:int) -> int:
	var age:int=t-m[0]
	if age<0: return -1
	if m[12]==1: return 0 if age<m[1] else -1
	@warning_ignore("integer_division")
	var k:int=age/m[13]
	return k if k<m[12] and age%m[13]<m[1] else -1

static func move_label(c:int,a:String) -> String:
	if a in SPECIALS: return ROSTER[c].moves[SPECIALS.find(a)]
	return LABEL.get(a,"")

static func ranged(c:int,a:String) -> bool:
	return (a=="skill" and c in SHOT_IDS) or (a=="trick" and c in [2,5,6]) or (a=="dive" and c==2) or (a=="sa1" and c in ARC_SUPERS) or (a=="sa2" and c in [1,2])

static func airborne(c:int,a:String) -> bool:
	return a in JUMP or (c==6 and a=="trick")

static func cancellable(c:int,a:String) -> bool:
	return a in CANCEL or (a=="kick" and c in [1,5,6]) or (a=="anti" and c in [0,2,4])

static func direction(bits:int) -> int:
	return int(bool(bits&RIGHT))-int(bool(bits&LEFT))

static func facing_bit(face:int) -> int:
	return RIGHT if face>0 else LEFT

static func clean(bits:int) -> int:
	if (bits&(LEFT|RIGHT))==(LEFT|RIGHT): bits&=~(LEFT|RIGHT)
	if (bits&(UP|DOWN))==(UP|DOWN): bits&=~(UP|DOWN)
	return bits

static func dir_num(bits:int,face:int=1) -> int:
	return 5+direction(bits)*face+3*(int(bool(bits&UP))-int(bool(bits&DOWN)))

static func hurt_height(p:Dictionary) -> int:
	if p.a=="down": return 62
	if p.low: return 123
	return ROSTER[p.c].body

static func command_text(c:int,a:String,modern:bool=false,face:int=1) -> String:
	if modern:
		if c==5:
			if a=="skill": return "后蓄松开 + 必杀"
			if a=="rush": return "后蓄前 + 必杀"
			if a=="rise": return "下蓄 + 必杀"
		if c==6 and a=="trick": return "空中后 + 必杀"
		return SSP[a]
	var code:String=COMMANDS[c][SPECIALS.find(a)]
	var text:="空中 " if code.begins_with("j") else ""
	for ch in code:
		match ch:
			"j": pass
			"P": text+=" + 拳"
			"K": text+=" + 脚"
			"B": text+=("←" if face==1 else "→")+"蓄"
			"D": text+="↓蓄"
			_:
				var d:int=int(ch)
				if face<0: d+=2*(1-(d-1)%3)
				text+=DIR_NAMES[d]
	return text

static func anim(c:int,a:String) -> String:
	if a=="sa1": return ["serve","spiral","beam","wave","flurry","rail","whirl","crosscut"][c]
	if a=="sa2": return ["farewell","scope","lights_out","browse","burst","bind","twin","drift"][c]
	if a=="super": return ["dunk","heartbeat","palette","collector","pardon","marionette","cook","finishline"][c]
	match a:
		"check","kick","round","j_lk","j_mk","j_hk": return "foot"
		"dip","midlow": return "low"
		"lift","palm": return "jab"
		"anti": return "rise"
		"air_m": return "air"
		"reversal": return "rush"
		"reply": return "heavy"
		"drive": return "dash"
		"parry": return "guard"
		"crumple","wall","stun","caught": return "hurt"
		"trick": return ["guard","dash","skill","heavy","over","skill","air","over"][c]
	return a
