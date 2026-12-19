extends RefCounted
## All clips are original synthesis. Effects are pooled, with no per-hit disk I/O.
const R=preload("res://scripts/rules.gd")
const SAMPLES=["tick","ok","back","lock","ready","go","round","hit","punch","guard","parry","jump","dash","land","ko","super","swing","shot","win","slam","radio",
	"kick","counter","punish","impact","return","armor","rush","boost","burn","wall","tech","grab","swipe",
	"bounce","pulse","diesel","tenor","cards","link","grill","shift",
	"cast0","cast1","cast2","cast3","cast4","cast5","cast6","cast7"]
const PROP:=[
	{"sa1":"bounce","super":"bounce"}, {"skill":"radio","super":"pulse"},
	{"rush":"diesel"}, {"rise":"tenor"}, {"skill":"cards","sa1":"cards"},
	{"trick":"link","super":"link"}, {"rush":"grill","super":"grill"}, {"rush":"shift","sa1":"shift","sa2":"shift","super":"shift"}]
var clips:Dictionary={}
var songs:Dictionary={}
var pool:Array=[]
var next:=0
var player:AudioStreamPlayer
var music_db:float
var sound_db:float
var track:=""
var duck:=0.0
var hold:=0.0

func _duck(amount:float,seconds:float):
	duck=maxf(duck,amount)
	hold=maxf(hold,seconds)
	if player: player.volume_db=music_db-duck

func update(delta:float):
	if not player or duck<=0: return
	if hold>0:
		hold-=delta
	else:
		duck=move_toward(duck,0,delta*23)
		player.volume_db=music_db-duck

func boot(root:Node):
	if DisplayServer.get_name()=="headless": return
	# Keep layered impact, bass and super cut-ins below digital full scale.
	var limiter:=AudioEffectHardLimiter.new()
	limiter.ceiling_db=-1.9
	limiter.release=0.067
	AudioServer.add_bus_effect(0,limiter)
	player=AudioStreamPlayer.new()
	root.add_child(player)
	for i in 16:
		var p:=AudioStreamPlayer.new()
		root.add_child(p)
		pool.append(p)
	for key in SAMPLES:
		var path:String="res://audio/"+key+".wav"
		if ResourceLoader.exists(path): clips[key]=load(path)
	for key in ["menu","fight0","fight1","fight2"]:
		var path:String="res://audio/"+key+".ogg"
		if ResourceLoader.exists(path):
			var clip:AudioStreamOggVorbis=load(path)
			clip.loop=true
			songs[key]=clip

func volumes(mus:int,sfx:int):
	music_db=linear_to_db(maxf(0.00001,mus*0.079))
	sound_db=linear_to_db(maxf(0.00001,sfx*0.1))
	if player:
		player.volume_db=music_db
		for p in pool:
			if p.playing: p.volume_db=sound_db

func play_music(key:String):
	if not player or key==track or not songs.has(key): return
	track=key
	duck=0
	hold=0
	player.stream=songs[key]
	player.volume_db=music_db
	player.play()

func stop_all():
	if player:
		player.stop()
		player.stream=null
		player.queue_free()
	for p in pool:
		p.stop()
		p.stream=null
		p.queue_free()
	player=null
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
				"punish","crush","return":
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
		"tech": play("tech",-1)
		"grab": play("grab",0,change)
		"impact":
			play("impact" if ev.grade!="return" else "return",-1.1,change)
			_duck(3.5,0.07)
		"parry":
			var perfect:bool=ev.grade=="perfect"
			play("parry",0 if perfect else -4,1.09 if perfect else 0.91)
			if perfect: _duck(6.0,0.105)
		"drive": play("rush",-2.4,1.16 if ev.grade=="cancel" else 1.0)
		"wall": play("wall",-1.0,0.93 if ev.value else 1.0)
		"burn": play("burn",-3.0)
		"reversal","od","recover_drive": play("boost",-3.5,1.0 if ev.kind=="od" else 0.89)
		"dash","jump": play(ev.kind,-5,change)
		"slam","land": play(ev.kind,-7,change)
		"start":
			var part:String=PROP[ev.c].get(ev.a,"")
			if part!="":
				play(part,-4.2 if ev.a not in R.ULTIMATES else -6.3,change)
			elif ev.a in R.HEAVIES or ev.a in ["dive","over","reversal"]: play("swipe",-8,change)
			elif ev.a in R.SPECIALS and ev.a not in R.ULTIMATES:
				play("cast"+str(ev.get("c",0)),-4,change*(1.12 if ev.a=="rise" else 1.0))
		"swing":
			if R.ranged(ev.get("c",0),ev.a): play("shot",-5,change)
			elif ev.a not in R.HEAVIES:
				play("swing",-8,change)
		"super":
			play("super",-2.5,1.12 if ev.a=="sa1" else 1.0)
			_duck(5.0,0.23)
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
