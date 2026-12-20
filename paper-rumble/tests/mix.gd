extends SceneTree
## Check the real music, layered effects and limiter using Godot's Dummy driver.
## Only captures this scene's internal mix. Optional -- listen saves stereo f32le.
const Sound=preload("res://scripts/sound.gd")

func _initialize():
	listen.call_deferred()

func listen():
	var audio=Sound.new()
	audio.boot(root,true)
	if audio.clips.size()!=audio.SAMPLES.size() or audio.songs.size()!=Sound.SCORE.size():
		print("Missing audio")
		quit(1)
		return
	for song in audio.songs.values():
		if song.get_length()<90 or not song.loop:
			quit(1)
			return
	# Seek across the real imported Ogg boundary on all six streams. Check
	# an actual position wrap rather than relying on the inspector loop flag.
	var rate:=AudioServer.get_mix_rate()
	var cap:=AudioEffectCapture.new()
	cap.buffer_length=18
	AudioServer.add_bus_effect(0,cap)
	var probe:=AudioStreamPlayer.new()
	root.add_child(probe)
	for key in Sound.SCORE:
		probe.stream=audio.songs[key]
		cap.clear_buffer()
		probe.play(probe.stream.get_length()-0.35)
		var limit:=Time.get_ticks_msec()+2600
		var reached_end:=false
		var wrapped:=false
		# Scene time can run ahead of the audio thread while the loader
		# catches up. Follow mixed samples and the actual playback cursor.
		while Time.get_ticks_msec()<limit and probe.playing:
			await process_frame
			var pos:=probe.get_playback_position()
			if pos>=probe.stream.get_length()-0.5: reached_end=true
			if reached_end and pos>0.26 and pos<2:
				wrapped=true
				break
		probe.stop()
		var clip:=cap.get_buffer(cap.get_frames_available())
		var energy_after:=0.0
		for i in range(maxi(0,clip.size()-int(rate*0.125)),clip.size()):
			energy_after+=clip[i].length_squared()
		if not wrapped or clip.size()<rate*0.41 or energy_after<0.01:
			print("Loop error ",key," frames ",clip.size()," energy ",energy_after)
			quit(1)
			return
	probe.queue_free()
	print("Music loop playback ",Sound.SCORE.size()," OK")
	cap.clear_buffer()
	audio.volumes(6,8)
	var timeline:={
		0:["fight0"],45:["hit","jab"],60:["hit","heavy"],95:["guard","heavy"],
		132:["parry","heavy","perfect"],174:["grab","throw","back"],185:["tech"],
		197:["slam","throw","back"],212:["fight1"],227:["swing","sa2","",0,0],239:["swing","sa2","",0,1],249:["impact","impact"],267:["impact","impact","return"],
		283:["armor","impact"],311:["hit","impact","return"],351:["wall"],
		365:["fire","sa1","",3,1],383:["fight2"],398:["swing","rise","",2],416:["drive"],427:["od","skill"],434:["start","skill"],
		444:["hit","skill"],455:["hit","skill"],469:["fire","sa2","",2,1],481:["fire","sa2","",2,2],493:["fire","sa2","",2,3],507:["super","super"],
		550:["hit","super"],564:["hit","super"],583:["finish","super"],585:["hit","super"],
		612:["ko"]}
	var start:=Time.get_ticks_usec()
	var tick:=0
	while tick<680:
		var target:=int((Time.get_ticks_usec()-start)*0.00006)
		while tick<=target:
			if timeline.has(tick):
				var cue:Array=timeline[tick]
				if cue[0].begins_with("fight"):
					audio.play_music(cue[0])
					audio.player.seek(23.0)
				else:
					audio.cue({"frame":tick,"kind":cue[0],"c":cue[3] if cue.size()>3 else 1,"a":cue[1] if cue.size()>1 else "",
						"grade":cue[2] if cue.size()>2 else "","value":cue[4] if cue.size()>4 else (40 if tick==45 else 110)})
			audio.update(1.0/60)
			tick+=1
		await process_frame
	var samples:=cap.get_buffer(cap.get_frames_available())
	var peak:=0.0
	var energy:=0.0
	for v in samples:
		peak=maxf(peak,maxf(absf(v.x),absf(v.y)))
		energy+=v.length_squared()
	var rms:=sqrt(energy/(2*maxi(1,samples.size())))
	if "listen" in OS.get_cmdline_user_args():
		var f:=FileAccess.open(ProjectSettings.globalize_path("res://../.work/live_sound.bin"),FileAccess.WRITE)
		f.store_buffer(samples.to_byte_array())
		f.close()
	print("Godot mix @",rate," Hz, ",samples.size()," frames peak ",peak," RMS ",rms)
	var failed:bool=peak>0.99 or rms<0.035 or samples.size()<rate*9 or cap.get_discarded_frames()!=0
	audio.stop_all()
	AudioServer.remove_bus_effect(0,1)
	AudioServer.remove_bus_effect(0,0)
	await create_timer(0.13).timeout
	quit(int(failed))
