extends Node
## One score across cuts. The old loop stays up under the new room for a second.
var beds={}
var voices=[]
var samples={}
var cfg={}
var opt={}
var k=0
var hearing=false
var sfx_signals=0
var library=""
var dialog_gain=.0
var menu_gain=.0
var trims={}

func setup(settings,options,dir=""):
	library=dir.path_join("sound")
	samples.clear()
	cfg=settings
	opt=options
	trims=cfg.get("trim",{})
	# Keep the playhead on text-only revisions. A replaced external loop
	# belongs to the fresh edition too, so reload that stream on F6.
	for id in beds:
		var b=beds[id]
		var file=library.path_join(id+".ogg")
		var stamp=file_stamp(file)
		if stamp==b.revision:continue
		var old=b.node
		var next=sample(id,true)
		if not next:continue
		var was=old.playing
		var at=old.get_playback_position()
		old.stream=next
		b.revision=stamp
		if was:old.play(fposmod(at,maxf(.01,next.get_length())))
	if voices.is_empty():
		for n in 13:
			var a=AudioStreamPlayer.new()
			add_child(a)
			voices.append(a)
	hearing=true

func file_stamp(path):
	if not FileAccess.file_exists(path):return ""
	return FileAccess.get_md5(path)

func sample(id,loop=false):
	var slot=id+("/music" if loop else "/cue")
	if samples.has(slot):return samples[slot]
	if id.contains("/") or id.contains("."):return null
	var file=id+(".ogg" if loop else ".wav")
	var local_path=library.path_join(file)
	if FileAccess.file_exists(local_path):
		var fresh=AudioStreamOggVorbis.load_from_file(local_path) if loop else AudioStreamWAV.load_from_file(local_path)
		if fresh!=null:
			if loop:fresh.loop=true
			samples[slot]=fresh
			return fresh
	var path="res://audio/"+file
	if not ResourceLoader.exists(path):return null
	var s=load(path)
	if loop:s.loop=true
	samples[slot]=s
	return s

func fader(which):
	var t=clampf(float(opt.get(which,5))*.1,.0,1.)
	return linear_to_db(maxf(.00005,t))

func play(id,volume=null,pitch=1.):
	if not hearing or opt.sound==0:return
	var res=sample(id)
	if res==null:return
	k=wrapi(k+1,0,voices.size())
	var player=voices[k]
	player.stream=res
	player.volume_db=minf(-1.5,(float(volume) if volume!=null else float(cfg.sfx.get(id,-14)))+trims.get("sfx",.0)+fader("sound"))
	player.pitch_scale=pitch
	player.play()
	sfx_signals+=1

func channel(section,kind):
	var m=cfg[section].get(kind,[])
	for key in beds:
		if beds[key].section==section:beds[key].intended=.0
	if m.is_empty():return
	var track=m[0]
	if not beds.has(track):
		var res=sample(track,true)
		if res==null:return
		var p=AudioStreamPlayer.new()
		add_child(p)
		p.stream=res
		p.volume_db=-80.
		beds[track]={"node":p,"revision":file_stamp(library.path_join(track+".ogg")),"section":section,"intended":.0,"value":.0,"base":float(m[1])}
	var b=beds[track]
	b.intended=1.
	b.base=float(m[1])
	if not b.node.playing:b.node.play()

func scene(which,room):
	if not hearing:return
	channel("music",which)
	channel("loops",room)

func mix(dt,muted,soft):
	dialog_gain=move_toward(dialog_gain,float(trims.get("under_dialogue",-4.5)) if soft else .0,dt*8.)
	menu_gain=move_toward(menu_gain,float(trims.get("under_menu",-12.)) if muted else .0,dt*23.)
	for key in beds:
		var b=beds[key]
		var a=b.node
		if not a.playing:continue
		var end=b.intended
		b.value=move_toward(b.value,end,dt*(.6 if b.section=="music" else 1.2))
		var db=fader("music" if b.section=="music" else "sound")
		if b.section=="music":db+=dialog_gain
		db+=menu_gain+trims.get(b.section,.0)
		a.volume_db=minf(-3.5,b.base+db)+linear_to_db(maxf(.0001,b.value))
		if b.value<=.0001 and end<=.0:a.stop()

func shutdown():
	for a in get_children():
		if a is AudioStreamPlayer:
			a.stop()
			a.stream=null
	samples.clear()
	beds.clear()
	voices=[]
	hearing=false

func _exit_tree():
	# A host-initiated scene teardown may bypass the game's quit dialog.
	# Give the mixer two 33 ms buffers to retire any outstanding playback.
	# Normal shutdown has already stopped and drained the voices.
	var pending=hearing and not beds.is_empty()
	shutdown()
	if pending:OS.delay_msec(75)
