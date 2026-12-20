extends RefCounted
## Invoked with the unpacked Windows binary and its own PCK only.
var g
var tree:SceneTree
var root:Window
var dest:String
var seen:Array=[]
var failed:=false

func check(ok:bool,reason:String):
	if not ok:
		print("FAIL ",reason)
		failed=true

func snap(name_:String):
	g.queue_redraw()
	await tree.process_frame
	await RenderingServer.frame_post_draw
	var image_=root.get_texture().get_image()
	if not image_:
		check(false,"missing viewport")
		return
	check(image_.get_size()==Vector2i(1280,720),"wrong viewport size")
	var unique:Dictionary={}
	var signature:PackedByteArray=[]
	for y in range(0,720,23):
		for x in range(0,1280,19):
			var col:Color=image_.get_pixel(x,y)
			unique[col.to_rgba32()]=true
			signature.append(col.r8)
			signature.append(col.g8)
			signature.append(col.b8)
	var digest:=hash(signature)
	check(not seen.has(digest),"stale frame")
	check(unique.size()>40,"blank screen")
	seen.push_back(digest)
	check(image_.save_png(dest.path_join(name_+".png"))==OK,"failed to save frame")
	print("RELEASE_VIEW ",name_," ",unique.size()," colors, sampled hash ",digest)

func run(scene:Node2D) -> bool:
	g=scene
	tree=g.get_tree()
	root=tree.root
	dest=ProjectSettings.globalize_path("user://release-screens")
	DirAccess.make_dir_recursive_absolute(dest)
	print("RELEASE_IMAGES ",dest)
	g.set_physics_process(false)
	g.set_process(false)
	g.set_process_input(false)
	g.rumble=false
	g.clock=1.0
	g.motion=true
	g.playlist=0
	g.input.modern=[false,false]
	g.muted=false
	g._volumes()
	check(g.sound.clips.size()==g.sound.SAMPLES.size() and g.sound.songs.size()==g.Sound.SCORE.size(),"audio assets")
	for clip in g.sound.clips.values(): check(clip.get_length()>.1,"invalid sound")
	for track in g.sound.songs.values(): check(track.get_length()>90 and track.loop,"invalid music")
	check(g.ui.rig.parts.atlas.size()>48,"paper cutout SVG parts")
	await snap("home")
	g.nav("bindings")
	await snap("controls")
	g.nav("esc")
	g.nav("accept")
	g.nav("stage+")
	await snap("select")
	g.nav("accept")
	g.nav("accept")
	for i in 105:
		g._physics_process(1.0/60)
		g._process(1.0/60)
	await snap("snow")
	check(g.screen=="fight","fight flow")
	check(g.sound.track=="fight"+str(g.arena),"stage music")
	g.sim.s.wins=[1,1]
	g.sim.start_round()
	g._physics_process(1.0/60)
	check(g.sound.track=="tie","automatic decider music")
	g.nav("guide")
	await snap("guide")
	g.nav("accept")
	for t in 39: g._physics_process(1.0/60)
	check(g.showcase!=null and g.showcase.max_damage>0,"command viewer")
	await snap("viewer")
	g.nav("esc")
	g.nav("option")
	await snap("tactics")
	g.nav("esc")
	g._pause_action(3)
	g.nav("stage+")
	g._click("choose",2)
	g._click("choose",3)
	for i in 110:
		g._physics_process(1.0/60)
		g._process(1.0/60)
	await snap("court")
	g._select("local")
	g.nav("stage+")
	g._click("choose",7)
	g._click("choose",6)
	for i in 110:
		g._physics_process(1.0/60)
		g._process(1.0/60)
	await snap("fort")
	check(g.sim.s.p[0].c==7 and g.sim.s.p[1].c==6,"cast")
	g.sim.s.phase="outro"
	g.sim.s.winner=0
	g.sim.s.phase_t=g.R.OUTRO-1
	g.sim.s.wins=[2,1]
	g._physics_process(1.0/60)
	check(g.screen=="result" and g.sound.track=="last" and g.sound.player.playing,"results song")
	g._select("training")
	g._click("choose",0)
	g._click("choose",5)
	g.nav("trial")
	g.nav("trial")
	g.nav("reset_bind")
	for t in 172:
		g._physics_process(1.0/60)
		g._process(1.0/60)
		if t==33: await snap("rush")
		if t==84: await snap("super")
	check(g.school.finished,"actual training playback")
	await snap("lesson")
	g.nav("guide_flip")
	check(g.defense_drill.index==1 and not g.sim.s.infinite,"real drive for drills")
	for t in 39: g._physics_process(1.0/60)
	await snap("defense")
	g.nav("guide")
	g.nav("right")
	g.nav("right")
	g.nav("accept")
	g.nav("up")
	g.nav("up")
	g.nav("infinite")
	for t in 101:
		g._physics_process(1.0/60)
		if t==46: await snap("pages")
	check(g.showcase.powered and g.showcase.hits==4,"stocked OD from guide")
	g.nav("infinite")
	for t in 101: g._physics_process(1.0/60)
	check(g.showcase.hits==3 and g.showcase.sim.s.p[0].stock==0,"one page from guide")
	g.nav("esc")
	g.nav("esc")
	g._menu()
	g._home_action(2)
	check(g.fields[0].visible and g.net_mode==0,"lobby as default")
	await snap("connect")
	print("RELEASE_ASSETS ",g.sound.clips.size()," fx ",g.sound.songs.size()," songs ",g.ui.rig.parts.atlas.size()," pieces")
	print("RELEASE_GRAPHICS ", "FAIL" if failed else "PASS")
	return not failed

# Run two copies against the isolated loopback test port. This route has no
# configurable destination. The runner supplies separate test profiles.
func lobby(scene:Node2D) -> bool:
	g=scene
	tree=g.get_tree()
	g.set_process_input(false)
	g.rumble=false
	g.input.modern[0]=false
	g._home_action(2)
	if "--verify-preset" in OS.get_cmdline_user_args():
		if g.fields[0].text!="127.0.0.1:38187":
			print("PEER PRESET FAIL")
			return false
		print("PEER PRESET PASS")
	else: g.fields[0].text="127.0.0.1:38187"
	g._join_action()
	var ai
	var requested:=false
	var locked:=false
	var completed:=false
	var live:=0
	var seat:=-1
	for tick in 11500:
		await tree.physics_frame
		if g.screen=="menu" or g.net.state=="error" or g.net_note!="":
			print("PEER ERROR ",g.screen," ",g.status," ",g.net_note," ",g.net.why)
			return false
		if g.net.state=="lobby":
			if completed:
				print("PEER LOBBY PASS seat=",seat)
				return true
			if not requested:
				g._lobby_action(0)
				requested=true
		if g.screen=="select":
			if completed:
				if seat==0: g._leave_match()
				continue
			if not locked:
				seat=g.net.seat
				ai=g.Brain.new(2,563 if seat==0 else 343)
				if seat==0: g.nav("stage+")
				g._click("choose",seat)
				locked=true
		elif g.screen=="fight":
			if live==0: print("PEER START seat=",seat," cast=",g.chosen," arena=",g.arena)
			live+=1
			g.input.pulse[0]=ai.think(g.sim,seat)
			if live%900==0: print("PEER FIGHT ",g.sim.s.n," round=",g.sim.s.round," ping=",g.net.ping)
		elif g.screen=="result" and not completed:
			print("PEER END ",g.sim.s.n," ",hash(g.sim.s)," ",g.sim.s.wins)
			print("PEER ROLLBACK ",g.sync.rollbacks," mismatched=",g.sync.mismatch)
			if g.sync.mismatch: return false
			completed=true
			g._after(1)
	print("PEER TIMEOUT ",g.screen," ",g.net.state)
	return false
