extends RefCounted

var game
var destination
var audit
var failed=0

func ready_state():
	game.init_state()
	game.g.lesson="audio"
	game.g.habits=["nose","drift"]
	game.g.act=2
	game.g.room="deck"
	game.g.x=831
	game.g.dir=-1
	game.g.flags={"in_hall":true,"in_deck":true,"dinner_call":true,"in_galley":true,"in_sound":true,"after_deck":true}
	game.g.table="groom"
	game.g.lost="groom"
	game.g.note="桥那头有人喊新娘已经上船了。那我刚才拽出来的是谁？"
	game.g.clues=["line","spoon","yellow","double","fish","script","pot","order","knife","phone"]
	game.g.log=[["n","满叔伸手到后脖子，掏出一个调羹。"],["cook","我能不能先去厨房里说。"],["you","怎么，厨房没鱼？"],["cook","我那儿有刀，整整一排。"],["dir","你今天手怎么这么凉？"],["you","别紧张，贺导。咱们只拍一条。"]]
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

func test_frame(id):
	ready_state()
	var a=game
	match id:
		"title","resume":
			a.mode="title"
			if id=="title":
				a.seen_slots.clear()
			else:
				a.seen_slots[0]=a.g
		"casting","blank":
			a.begin_cast()
			if id=="casting":
				a.new_lesson="dine"
				a.new_habits=["nose","drift"]
		"deck","hall","sound","galley":
			a.g.room=id
			if id=="deck":
				a.g.act=1
			if id=="sound":
				a.g.x=618
			if id=="galley":
				a.g.x=786
		"hover":
			a.g.room="hall"
			a.g.act=1
			a.g.x=721
			a.cursor=Vector2(760,522)
		"walk":
			a.anim_hold=1.0
			a.walk_beat=0.1
			a.g.x=656
			a.g.dir=1
		"chat","chat2","chat3","chat4","chat5","chat6","chat7":
			var my_shot=["chat","chat2","chat3","chat4","chat5","chat6","chat7"].find(id)
			a.g.room=["hall","deck","sound","galley","deck","galley","hall"][my_shot]
			a.g.act=1 if my_shot==4 else 2
			a.g.x=[1300,1041,720,719,435,551,518][my_shot]
			var scene=["groom","dir","lu","cage","coat","cook","tea"][my_shot]
			a.desired=scene
			a.arrive()
			if my_shot==6:
				a.advance(-1,true)
			a.tick_talk(2.2)
			a.cursor=Vector2(-40,-111)
		"duty0","duty1","duty2","duty3":
			a.g.act=3
			a.g.room="hall"
			a.begin_leave()
			var which=int(id[-1])
			if which==1:a.move_carbon(false)
			if which>0:a.leave_pick("night" if which==2 else "day")
			a.shift_tick(1)
		"clip":
			a.g.room="hall"
			a.talk("obituary","stage")
			a.advance(-1,true)
			a.tick_talk(3.7)
		"cup0","cup1","cup2","cup3","cup4","cup5":
			a.g.room="hall"
			a.g.stance="kin" if id!="cup5" else "work"
			a.begin_cups()
			var step=int(id[-1])
			for i in range(mini(step,3)):
				a.cup_select(i)
			if step>=4:
				a.cup_reply()
			a.reading_at=1.55
			a.cursor=Vector2(1249,492)
		"knocks","fold","folded","flap":
			if id=="knocks":
				a.play("knocks")
				a.g.other.ring=3
				a.g.other.silent=2
			else:
				a.play("fold")
				if id!="fold":
					a.g.other.creased=[1.,1. if id=="folded" else 0.]
					a.crease_tick(1)
		"move":
			a.play("water")
			a.point_lens(Vector2(776,685))
			a.water_tick(1.0)
		"low","water","tape","turn","rope","lift","cross","splice","returning","bin","snip","ring":
			var s={"low":"lift","bin":"cross","snip":"splice","ring":"returning"}.get(id,id)
			a.g.route={"splice":"tape","cross":"lift","returning":"water"}.get(s,"tape")
			a.play(s)
			if id=="low":
				a.add_ware(1)
				a.stage_lift=a.lift_aim()
			if id=="rope":
				a.rope_t=4.4
			if id in ["bin","snip","ring"]:
				a.test_item(0)
		"mind","mind2":
			a.open_mind()
			a.mind_t=1.0
			if id=="mind2":
				a.focus_cards=["knife","phone"]
				a.update_link()
		"pause","settings","files","help","log":
			a.modal=id
			a.seen_slots[0]=a.g
		"finish":
			a.g.ending="water_c"
			a.mode="finish"
		_:
			var sp=id
			a.mode="talk"
			a.g.room="hall"
			if id=="he":
				a.g.room="galley"
			a.g.log.append([sp,""])
			a.enter_speech(["line","",sp,"小祝，别忙着往上拉。你低头看一眼，她那只手牵着谁？她为什么一直不肯松手？"],true)
			a.beat_age=1
			a.face_age=1
			a.reveal=200
			a.decisions=[["先把人拉上来。",""],["我抓着绳子，探出头去看看。",""],["「你先告诉我，你怎么会在这儿？」",""]]
	await snap(id)

func run(ctx,request,where):
	game=ctx
	destination=where
	if not where.is_empty():
		DirAccess.make_dir_recursive_absolute(where)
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
	print("CLOSED ",request," result=",failed)
	ctx.sim=null
	ctx.get_tree().quit(mini(failed,1))
