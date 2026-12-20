extends RefCounted
## Stream the locally generated soundtrack and layer short, synthesized cues.
const R=preload("res://scripts/rules.gd")
const SAMPLES=["tick","ok","back","lock","ready","go","round","hit","punch","guard","parry","jump","dash","land","ko","super","swing","shot","win","slam","radio",
	"kick","counter","punish","impact","return","armor","rush","boost","burn","wall","tech","grab","swipe",
	"bounce","pulse","diesel","tenor","cards","link","grill","shift",
	"cast0","cast1","cast2","cast3","cast4","cast5","cast6","cast7","perfect","snapout","shatter","crusher","mat","turn",
	"burst","page","od","one","two","critical","finish","steel","jet","inkpop","switch","unfold","tumble"]
const PROP:=[
	{"sa1":"bounce","super":"bounce"}, {"skill":"radio","super":"pulse"},
	{"rush":"diesel","trick":"page","sa2":"page"}, {"rise":"tenor"}, {"skill":"cards","sa1":"cards"},
	{"trick":"link","super":"link"}, {"rush":"grill","super":"grill"}, {"rush":"shift","sa1":"shift","sa2":"shift","super":"shift"}]
const SCORE:=["menu","fight0","fight1","fight2","tie","last"]
const OPTIONS:=["决胜换曲","跟随擂台","先出哪一手","雪地收讯","篮下三步","开寨大吉","再赢一局","续摊"]

static func song_for(choice:int,stage:int,decider:bool=false,result:bool=false) -> String:
	if choice>=2: return SCORE[choice-2]
	if result and choice==0: return "last"
	if decider and choice==0: return "tie"
	return "fight"+str(stage)

var clips:Dictionary={}
var songs:Dictionary={}
var pool:Array=[]
var next:=0
var player:AudioStreamPlayer
var previous:AudioStreamPlayer
var fade:=1.0
var music_db:float
var sound_db:float
var track:=""
var duck:=0.0
var hold:=0.0

func _duck(amount:float,seconds:float):
	duck=maxf(duck,amount)
	hold=maxf(hold,seconds)
	if player: _mix()

func _mix():
	# Equal-power crossfade, applied before the transient duck on both decks.
	var angle:=PI*0.5*fade
	player.volume_db=music_db-duck+linear_to_db(maxf(0.0001,sin(angle)))
	previous.volume_db=music_db-duck+linear_to_db(maxf(0.0001,cos(angle)))

func update(delta:float):
	if not player or (duck<=0 and fade>=1.0): return
	if hold>0: hold-=delta
	else: duck=move_toward(duck,0,delta*23)
	if fade<1.0:
		fade=move_toward(fade,1.0,delta*4.5)
		if fade>=1.0:
			previous.stop()
			previous.stream=null
	_mix()

func boot(root:Node,monitor:bool=false):
	if DisplayServer.get_name()=="headless" and not monitor: return
	# Keep layered impact, bass and super cut-ins below digital full scale.
	var limiter:=AudioEffectHardLimiter.new()
	limiter.ceiling_db=-1.9
	limiter.release=0.067
	AudioServer.add_bus_effect(0,limiter)
	player=AudioStreamPlayer.new()
	root.add_child(player)
	previous=AudioStreamPlayer.new()
	root.add_child(previous)
	for i in 16:
		var p:=AudioStreamPlayer.new()
		root.add_child(p)
		pool.append(p)
	for key in SAMPLES:
		var path:String="res://audio/"+key+".wav"
		if ResourceLoader.exists(path): clips[key]=load(path)
	for key in SCORE:
		var path:String="res://audio/"+key+".ogg"
		if ResourceLoader.exists(path):
			var clip:AudioStreamOggVorbis=load(path)
			clip.loop=true
			songs[key]=clip

func volumes(mus:int,sfx:int):
	music_db=linear_to_db(maxf(0.00001,mus*0.079))
	sound_db=linear_to_db(maxf(0.00001,sfx*0.1))
	if player:
		_mix()
		for p in pool:
			if p.playing: p.volume_db=sound_db

func play_music(key:String,preview:bool=false):
	if not player or not songs.has(key): return
	if key==track:
		if preview: player.seek(22.0)
		return
	var tmp:=previous
	previous=player
	player=tmp
	player.stop()
	fade=0.0 if previous.playing else 1.0
	track=key
	duck=0
	hold=0
	player.stream=songs[key]
	_mix()
	player.play(22.0 if preview else 0.0)

func stop_all():
	for voice in [player,previous]:
		if voice:
			voice.stop()
			voice.stream=null
			voice.queue_free()
	for p in pool:
		p.stop()
		p.stream=null
		p.queue_free()
	player=null
	previous=null
	pool.clear()
	clips.clear()
	songs.clear()

func play(key:String,gain:float=0, pitch:float=1):
	if not clips.has(key) or sound_db<-70: return
	var p:AudioStreamPlayer=pool[next]
	next=(next+1)%pool.size()
	p.stream=clips[key]
	p.volume_db=sound_db+gain
	p.pitch_scale=pitch
	p.play()

func cue(ev:Dictionary):
	var change:float=1.0+float((ev.frame*13)%9-4)*0.014
	match ev.kind:
		"hit":
			if ev.c==1 and ev.a=="super": play("pulse",-10.0,1.04)
			var big:bool=ev.value>=85 or ev.a in R.HEAVIES
			var foot:bool=ev.a in ["check","kick","round","low","midlow","sweep","j_lk","j_mk","j_hk","dive"]
			var pitch:float=change*(0.94 if big else 1.05)
			match ev.grade:
				"return":
					play("crusher",-1.4,pitch)
					_duck(7.8,0.22)
				"punish","crush":
					play("punish",-1.2,pitch)
					_duck(4.3,0.09)
				"counter":
					play("counter",-1.2,pitch)
					_duck(2.7,0.05)
				_:
					play("hit" if big else ("kick" if foot else "punch"),-2.4 if big else -3.3,pitch)
					if big: _duck(2,0.045)
		"clash","guard": play("guard",-3,change)
		"armor": play("armor",-1.0,change)
		"tech":
			play("tech",-5.2)
			play("snapout",-1.8)
			_duck(3.6,0.085)
		"grab":
			play("grab",0,change)
			if ev.grade=="back": play("turn",-1.4)
			if ev.grade=="command": play("armor",-4,0.78)
			if ev.grade=="air": play("swipe",-5,1.28)
		"impact":
			play("impact" if ev.grade!="return" else "return",-1.1,change)
			_duck(3.5,0.07)
		"parry":
			var perfect:bool=ev.grade=="perfect"
			play("parry",-4,1.13 if perfect else 0.91)
			if perfect:
				play("perfect",-1.4)
				_duck(9.0,0.24)
			elif ev.grade=="deflect":
				play("perfect",-4,1.32)
				_duck(4.7,0.066)
		"drive": play("rush",-2.4,1.16 if ev.grade=="cancel" else 1.0)
		"wall":
			play("wall",-3.4,0.93 if ev.value else 1.0)
			play("shatter",-2.2,0.87 if ev.value else 1.04)
			_duck(5.5,0.18)
		"burn": play("burn",-3.0)
		"reversal","recover_drive": play("boost",-3.5,0.89)
		"od": play("od",-2.7,change)
		"dash","jump": play(ev.kind,-5,change)
		"land": play("land",-7,change)
		"slam":
			if ev.a!="":
				if ev.a=="throw" and ev.value:
					match ev.c:
						0: play("turn" if ev.grade=="back" else "bounce",-6,1.12)
						1: play("tumble" if ev.grade=="back" else "unfold",-2)
						2: play("switch" if ev.grade=="back" else "unfold",-4,1.19)
						3: play("pulse" if ev.grade=="back" else "armor",-7,0.76)
						4: play("cards",-5,0.84)
						5: play("link",-4,0.89)
						6: play("swipe" if ev.grade=="air" else ("link" if ev.grade=="back" else "grill"),-5,1.28)
						7: play("link" if ev.grade=="back" else "shift",-6,1.09)
				play("mat",-1.2 if ev.value else -3.8,0.9 if ev.c==3 else change)
				if ev.value: _duck(3.0,0.09)
			else: play("slam",-7,change)
		"fire":
			if ev.c==1: play("burst",-0.7,1.0 if ev.value==1 else 0.86)
			elif ev.c==2 and ev.a=="sa2": play("switch",-1.4,1.36-0.17*ev.value)
			elif ev.c==3 and ev.a=="sa1": play("jet",-2.7,change)
			else: play("shot",-5,change)
		"stock":
			if ev.c in [2,4]: play("link",-5.3,1.25)
		"flap": play("swipe",-3.2,1.48)
		"finish":
			play("finish",-2.8,0.93 if ev.value else change)
			_duck(7.2,0.26)
		"start":
			var part:String=PROP[ev.c].get(ev.a,"")
			if part!="":
				play(part,-4.2 if ev.a not in R.ULTIMATES else -6.3,change)
			elif ev.a in R.HEAVIES or ev.a in ["dive","over","reversal"]: play("swipe",-8,change)
			elif ev.a in R.SPECIALS and ev.a not in R.ULTIMATES:
				play("cast"+str(ev.get("c",0)),-4,change*(1.12 if ev.a=="rise" else 1.0))
		"swing":
			if ev.c==0 and ev.a in ["rise","sa2"]:
				play("steel",-4,1.31 if ev.a=="rise" else (0.79 if ev.value else 1.01))
			elif ev.c==2 and ev.a=="rise": play("inkpop",-3.1,change)
			elif not R.ranged(ev.get("c",0),ev.a) and ev.a not in R.HEAVIES:
				play("swing",-8,change)
		"super":
			var cue_name:String="critical" if ev.value else {"sa1":"one","sa2":"two","super":"super"}[ev.a]
			play(cue_name,-2.5,1.0+0.014*ev.c)
			_duck(6.0,0.16 if ev.a=="sa1" else (0.32 if ev.a=="sa2" else 0.43))
		"ko":
			play("ko",-1)
			_duck(5.3,0.34)
		"style":
			# A brief musical response distinguishes a confirmed branch
			# from a regular cancel without hiding the following hit.
			var c:int=ev.c
			play(["dash","tick","shot","armor","ok","link","dash","shift"][c],-7.0,1.09)
		"round","go": play(ev.kind)
		"result": play("win")
