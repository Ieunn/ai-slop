extends RefCounted

var game
var destination
var audit
var failed=0

func ready_state():
	game.drop_case()
	game.init_state()
	game.g.lesson="audio"
	game.g.habits=["nose","drift"]
	game.g.act=2
	game.g.room="hall"
	game.g.x=662
	game.g.dir=-1
	game.g.nickname="郑午"
	game.g.tear=[0,3,5,1,-8,-11,-18,-26,-25,-17,-12,-18,-12,1,2,7,11,18,14,9,19,22,10,9,1,-6,-4,-14,-17,-2,-5,-2,0]
	game.g.flags={"met_he":true,"in_hall":true,"in_deck":true,"in_galley":true,"in_sound":true,"guest_written":true}
	game.g.note="唐俏想知道，何鹭在水里等他的时候，邵白在做什么。七年前的录像还在放。"
	game.g.clues=["request","four","return","pan","foot","sugar","wait","heel","receipt","stub","tub"]
	game.g.log=[["he","我从水里拉了三下绳子。那头是谁回了我四下？"],["n","邵白坐了下去。"]]
	game.g.roll=0
	game.mode="stage"
	game.display_base="stage"
	game.modal=""
	game.held=false
	game.reset_motion()
	game.cursor=Vector2(-40,-20)
	game.tick=0.7
	game.page_time=6
	game.quality.font=1
	game.quality.hints=false
	game.msg_time=0.0
	game.show_hot=false
	game.quality.motion=true
	game.pad_help=false
	game.boot=3.0
	game.end_instant=true
	game.simulation_saves=true

func snap(name):
	var g=game
	for i in range(3):
		g.queue_redraw()
		await g.get_tree().process_frame
		await RenderingServer.frame_post_draw
	var path=destination.path_join(name+".png")
	var target=g.get_viewport().get_texture().get_image()
	if target==null:
		print("NO FRAME ",name)
	else:
		var err=target.save_png(path)
		print("FRAME ",name," ",target.get_size()," ",err)


func frame_talk(id,step=0,base="stage"):
	var a=game
	a.talk(id,base)
	for i in step:
		if a.mode=="talk" and a.decisions.size()==0:a.advance(-1,true)
	a.tick_talk(10.)
	a.reveal=9999

func test_frame(id):
	ready_state()
	var a=game
	match id:
		"sneer","cold","doubt","figure","runner","newho","chef","director","actress","man","audition":
			var mask={"sneer":"grin","cold":"pale","doubt":"scared","figure":"hero","runner":"you","newho":"he","chef":"cook","director":"dir","actress":"bride","man":"groom","audition":"nose"}[id]
			a.g.act=2
			frame_talk("met_groom",1,"prologue" if id!="figure" else "stage")
			a.g.face=mask
			a.g.hue=mask
			a.says.id=mask
			a.last_face=mask
			a.previous_face=""
			a.g.view=[]
			if mask=="hero":a.display_base="stage"
			if mask=="nose":a.display_base="seats"
		"acceptname":
			a.g.tear=[]
			a.play("ticket")
			a.cursor=Vector2(512,763)
		"title","resume":
			a.mode="title"
			a.seen_slots.clear()
			if id=="resume":a.seen_slots[0]=a.g
		"casting","blank":
			a.begin_cast()
			if id=="casting":
				a.new_lesson="dine"
				a.new_habits=["nose","drift"]
		"deck","hall","sound","galley":
			a.g.room=id
			if id=="sound":a.g.x=573
			if id=="galley":a.g.x=786
		"walk","walk1","walk2","walk3","walk4","walk5","walk6","walk7","walk8":
			a.g.room="deck"
			a.anim_hold=1.0
			a.walk_beat=3.1 if id=="walk" else float(id.substr(4).to_int()-1)+.1
			a.g.x=656
			a.g.dir=1
		"mic","angle","reach","rewind":
			a.play("mic" if id in ["mic","reach"] else "angle")
			if id=="reach":a.cursor=Vector2(250,310)
			if id=="rewind":
				a.pointer_down(Vector2(531,100))
				a.case_held="reach"
				a.pressed_id="angle.1"
				a.drag_start=Vector2(531,100)
				a.cursor=Vector2(172,103)
		"firstroam":
			a.g.x=493
			a.g.clues=["woman","four","chair","wait"]
		"cover","intro","haunt","opening","lore","tank","fees","waits":
			a.g.act=1
			frame_talk("house",{"cover":0,"intro":2,"haunt":5,"opening":13,"lore":10,"tank":11,"fees":13,"waits":16}[id])
		"fall","fall2":frame_talk("chair_drop",2 if id=="fall" else 4)
		"ledger":frame_talk("open_guest",3,"ledger")
		"fit":frame_talk("stub_match",0,"fit")
		"selfie":frame_talk("second_call",2,"selfie")
		"glassbox":frame_talk("double_bride",1)
		"balcony":frame_talk("balcony",0)
		"floor":frame_talk("fetch_her",3,"below_table")
		"hundreds":frame_talk("end_ticket",4,"fit")
		"gown":frame_talk("gown_carry",1,"glassbox")
		"family":frame_talk("cord_final",14,"family")
		"filled":frame_talk("story_photo",2,"family")
		"tornpaper":frame_talk("torn",0,"torn")
		"oldpaper":frame_talk("fit_stub",0,"fit")
		"playbill":frame_talk("balcony",7,"playbill")
		"chat","portrait","thought":
			if id=="chat":
				a.look_here=Vector2(373,581)
				frame_talk("bride_speak",3)
			elif id=="portrait":frame_talk("met_groom",3)
			else:frame_talk("parliament",1)
		"ticket","tear","torn","matchstub","matched","film","view","cord","edit","done","gesture":
			if id in ["ticket","tear","torn"]:
				a.g.tear=[]
				a.play("ticket")
				if id!="ticket":a.commit_alias(true)
				if id=="tear":a.tear_to(Vector2(941,410))
				if id=="torn":a.tear_rest()
			else:
				a.play({"matched":"matchstub","view":"film","done":"edit"}.get(id,id))
				if id=="matched":a.dock_ticket()
				if id=="view":a.select_shot(1)
				if id=="cord":
					for i in 3:a.tug_once()
				if id=="done":
					a.set_claim(0)
					a.set_spot(1)
					a.set_time(1)
		"chair_choice","seat_zero","seat_live","seat_chime","seat_absent","seat_double","seat_seated","seat_mine":
			a.g.act=3
			if id=="chair_choice":a.play("cord")
			else:
				a.g.flags.sitting_in=true
				a.play("cord")
				if id in ["seat_zero","seat_live","seat_chime"]:
					a.case_tick({"seat_zero":0.,"seat_live":12.15,"seat_chime":19.}[id])
					if id=="seat_live":a.tug_once()
				else:
					a.case_tick(7.)
					if id=="seat_seated":
						for k in 4:a.tug_once()
					if id!="seat_absent":a.case_tick(19.)
					a.close_chair()
					for k in 12:
						if a.display_base=="second_print" or not a.decisions.is_empty():break
						a.advance(-1,true)
					a.reveal=10000
		"cups","cupend":
			a.g.opponent="kin"
			a.begin_cups()
			if id=="cupend":
				for i in 3:a.cup_select(i)
				a.cup_reply()
			a.reading_at=1.55
		"knocks","fold","leave","folded","move","water","tape","listen","lift","cross","splice","returning":
			var s={"move":"water","folded":"fold","listen":"tape"}.get(id,id)
			a.g.route={"splice":"tape","cross":"lift","returning":"water"}.get(s,"tape")
			a.play(s)
			if id=="move":
				a.point_lens(Vector2(776,685))
				a.water_tick(1.0)
			if id=="folded":
				a.g.other.creased=[1.,1.]
				a.crease_tick(1.)
			if id in ["splice","cross","returning"]:a.test_item(0)
			if id=="listen":
				a.tape_scrub(802.)
				a.preview_tape()
				for i in 260:a.play_tape(.01)
		"mind","link","archive":
			a.open_mind()
			a.mind_t=1
			if id=="link":
				a.focus_cards=["receipt","stub"]
				a.update_link()
			if id=="archive":
				a.g.ideas=[["pan","heel"],["receipt","stub"]]
				a.past_ideas=true
		"pause","settings","files","help","log":
			a.modal=id
			a.seen_slots[0]=a.g
		"finish":
			a.g.ending="mic"
			a.g.act=4
			a.mode="finish"
		_:
			a.warn_data("Unknown frame "+id)
	await snap(id)

func run(ctx,request,where):
	game=ctx
	destination=where
	if not where.is_empty():
		DirAccess.make_dir_recursive_absolute(where)
	ctx.simulation_saves=true
	print("READY ",game.nodes.size()," ",game.warnings)
	if request.begins_with("frames-"):
		for t in request.trim_prefix("frames-").split(","):
			await test_frame(t)
	elif request=="boot":
		ready_state()
		print("Loaded ",game.imgs.keys()," ",game.root_dir)
	else:
		var kind=request.get_slice("-",0)
		var job=load("res://check/"+kind+".gd")
		if job!=null:
			audit=job.new()
			await audit.run(self,request)
		else:
			failed+=1
	if not ctx.warnings.is_empty():
		print("CONTENT PROBLEMS ",ctx.warnings)
		failed+=ctx.warnings.size()
	if not game.plate_index.is_empty():
		var unused=[]
		for k in game.plate_index:
			if k not in game.plate_usage and game.plate_index[k].begins_with("private_"):unused.append(k)
		print("ALTERNATES ",game.plate_index.size()," walk=",game.private_walk," unused=",unused)
	print("CLOSED ",request," result=",failed)
	ctx.sim=null
	ctx.simulation_saves=true
	ctx.quit_game(mini(failed,1))
