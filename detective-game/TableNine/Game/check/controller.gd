extends RefCounted
# The viewport receives real Godot mouse and key events. Time for the
# long crossings is advanced in 1/90 s increments between rendered frames.
var tr
var a
var total=0
var motion=0
var scene_count=0
var cursor_frames=0
var click_no=0
var good=true
var variant=0
var capture=false
var last_scene=""
var trace=[]

func check(flag,why):
	if not flag and good:
		print("POINTER ERROR ",why," in ",a.mode,"/",a.modal,"/",a.g.talk,".",a.g.index," pos=",a.cursor," regions=",a.regions)
		print("RECENT ",trace.slice(maxi(0,trace.size()-14)))
		tr.failed+=1
		good=false
	return good

func frame():
	a.queue_redraw()
	await a.get_tree().process_frame
	await RenderingServer.frame_post_draw
	total+=1

func locate(id):
	for pair in a.regions:
		if pair[0]==id:
			var b=pair[1]
			if a.touched(b.get_center())==id:
				return b.get_center()
			for v in [Vector2(.24,.4),Vector2(.76,.7),Vector2(.34,.15),Vector2(.4,.79)]:
				var p=b.position+b.size*v
				if a.touched(p)==id:
					return p
	check(false,"can't find "+id)
	return Vector2(1,1)

func key(k,down=true):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	e.device=77
	a.get_viewport().push_input(e,true)

func mouse(p,down=true):
	var e=InputEventMouseButton.new()
	e.position=p
	e.global_position=p
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	e.device=77
	a.get_viewport().push_input(e,true)

func move(p):
	var e=InputEventMouseMotion.new()
	e.position=p
	e.relative=p-a.cursor
	e.device=77
	a.get_viewport().push_input(e,true)

func click_pos(p):
	if not good:return
	trace.append(str(a.mode)+" "+a.touched(p))
	move(p)
	mouse(p,true)
	mouse(p,false)
	click_no+=1
	await frame()

func click(id):
	if not good:return
	var p=locate(id)
	if not good:return
	await click_pos(p)

func drag(p,q):
	trace.append("drag "+str(p)+" "+str(q))
	move(p)
	mouse(p,true)
	for j in range(8):
		move(p.lerp(q,(j+1.0)/8))
		if a.mode in a.CASE_TOOLS:a.case_tick(.016)
		if a.mode=="fold":
			a.crease_tick(.016)
		await frame()
	mouse(q,false)
	await frame()

func observe(where):
	if capture and good:
		await tr.snap(where)
	scene_count+=1

func fast_read(dest,prefer=[],stop="",capture_id=""):
	if not good:return
	var turns=0
	while good and a.mode=="talk" and turns<128:
		turns+=1
		a.tick_talk(2.45)
		if stop!="" and a.g.talk==stop:
			await frame()
			return
		await frame()
		var opt=-1
		if not a.decisions.is_empty():
			for branch in prefer:
				for i in range(a.decisions.size()):
					if branch==a.decisions[i][1]:
						opt=i
						break
				if opt>=0:break
			if opt<0:
				check(false,"unexpected choice "+str(a.decisions))
				return
			if capture_id!="" and capture_id==a.g.talk:
				await observe("options_"+capture_id)
		if opt>=0:
			await click("choose."+str(opt))
		else:
			await click_pos(Vector2(1055,581))
		if not check(turns<128,"talk did not finish"):return
	if dest!="":
		check(a.mode==dest,"expected "+dest)

func travel(id):
	if not good:return
	await frame()
	var prev_room=a.g.room
	await click("at."+id)
	var k=0
	while a.mode=="stage" and a.target_x>=0:
		a.world_time(1.0/90)
		a.tick+=1./90
		k+=1
		if k>420:
			check(false,"walk stalled")
			return
		if k%13==0 and prev_room==a.g.room:
			motion+=1
			await frame()
	a.transition=0
	await frame()

func save_load():
	if not good:return
	var old_state=[a.mode,a.g.talk,a.g.index,a.says.get("body",""),a.g.log.size(),a.g.habits.duplicate()]
	key(KEY_ESCAPE)
	await frame()
	await click("pause.write")
	await click("slot.1")
	if a.modal=="askfile":await click("confirm")
	if not check(a.modal=="pause","save"):return
	a.read_slots()
	if not check(a.seen_slots.has(1),"missing disk save"):return
	await click("pause.read")
	await click("slot.1")
	await click("confirm")
	var state=[a.mode,a.g.talk,a.g.index,a.says.get("body",""),a.g.log.size(),a.g.habits.duplicate()]
	check(old_state==state and a.modal=="","manual load changed current state")
	a.cut=0.0
	a.msg_time=0.0

func full_pointer():
	a.simulation_saves=false
	a.end_instant=true
	a.quality.pace=true
	a.quality.font=2
	a.quality.hints=false
	a.seen_slots.clear()
	a.mode="title"
	a.modal=""
	a.cursor=Vector2(-100,-100)
	await frame()
	await observe("start")
	await click("main.new")
	await click("lesson.trick")
	await click("habit.drift")
	await click("habit.nose")
	await observe("cast")
	await click("aboard")
	if not check(a.mode=="talk" and a.g.talk=="house","cast"):return
	await save_load()
	await fast_read("mic")
	if not good:return
	await observe("microphone")
	if variant%2:
		await click("mic.3")
	else:
		await drag(locate("mic.hand"),locate("mic.0"))
	await fast_read("angle")
	if not good:return
	await observe("chair")
	if variant%2:await click("angle.2")
	else:await drag(Vector2(622,103),Vector2(294,83))
	await fast_read("ticket",["guest_yesterday"])
	if not good:return
	await click("roll")
	await click("field")
	if not check(a.alias_box.has_focus(),"ticket entry"):return
	a.alias_box.select_all()
	key(KEY_BACKSPACE)
	key(KEY_BACKSPACE,false)
	for ch in "松糕":
		var e=InputEventKey.new()
		e.unicode=ch.unicode_at(0)
		e.device=77
		e.pressed=true
		a.get_viewport().push_input(e,true)
		e.pressed=false
		a.get_viewport().push_input(e,true)
	print("CHINESE ",a.alias_box.text," focus ",a.alias_box.has_focus())
	await frame()
	key(KEY_ENTER)
	key(KEY_ENTER,false)
	await frame()
	if not check(a.mode=="ticket" and a.alias_box!=null and a.g.tear.is_empty(),"input entered story"):return
	await observe("new_name")
	await click("hush" if variant%2 else "name")
	if not check(a.g.nickname=="松糕","Chinese name"):return
	await drag(Vector2(890,220),Vector2(939,413))
	if not check(a.g.tear.size()>4 and not a.valid_half(),"partial tear"):return
	var edge=a.g.tear.duplicate()
	await save_load()
	if not check(PackedFloat64Array(a.g.tear)==PackedFloat64Array(edge),"partial from disk"):return
	await drag(Vector2(930,399),Vector2(863,650))
	if not check(a.valid_half(),"tear incomplete"):return
	edge=a.g.tear.duplicate()
	await observe("tears")
	await click("give")
	await fast_read("stage")
	if not good:return
	await observe("first_visit")
	await travel("guest")
	await fast_read("matchstub",["know_actor","veil_account","read_test"])
	if not good:return
	await drag(locate("stub"),locate("stub")-a.ticket_gap)
	if not check(a.took_ticket and PackedFloat64Array(a.g.tear)==PackedFloat64Array(edge),"ticket mismatch"):return
	await save_load()
	await click("join")
	await fast_read("stage",["see_me"])
	if not check(a.test("+request") and a.g.act==2 and a.g.nickname=="松糕","room"):return
	await click("hud.log")
	if not check(a.modal=="log","log"):return
	await click("back")
	await click("hud.mind")
	await observe("memory")
	await click("card.stub")
	await click("origin")
	if not check(a.excerpt=="stub" and a.log_text().size()>=3 and a.modal=="log","clue origin"):return
	await observe("quotation")
	await click("back_quote")
	if not check(a.modal=="mind","lost memory"):return
	await click("back")
	await travel("silver")
	await fast_read("film")
	if not good:return
	await drag(locate("view.0"),locate("view.1"))
	if not check(a.film_focus==1,"silver"):return
	await click("see_shot")
	await fast_read("stage",["back_hall","delete_print","almost_done"])
	if not check(a.flag("saw_reflection") and a.g.proof.size()==1,"reflection"):return
	await save_load()
	await travel("curtain")
	await fast_read("edit",["showtime","grab_bride","take_table" if variant%2 else "take_screen","resolve_film_a","gown_carry","where_were","ad_lib","last_play","she_stays"])
	if not good:return
	await click("claim.1")
	await drag(locate("aim.0"),locate("aim.2"))
	await drag(locate("clip"),Vector2(420,600))
	if not check(a.g.aim=="empty" and a.g.cutline=="late","drag edit"):return
	await click("audition")
	for j in 120:a.case_tick(.02)
	await observe("performance")
	await save_load()
	if not check(a.g.aim=="empty" and a.g.cutline=="late","load edit"):return
	await click("perform")
	await fast_read("cord")
	if not good:return
	await click("string")
	await click("string")
	await click("restart")
	if variant>=2:
		await click("take_seat")
		await fast_read("cord",["seat_start"])
		if not check(a.flag("sitting_in"),"seat switch"):return
		for t in 68:a.case_tick(.06)
		if variant==3:
			for i in 4:await click("string")
		var when=a.g.chair_seconds
		var how_many=a.g.pulls
		await save_load()
		if not check(absf(a.g.chair_seconds-when)<.001 and a.g.pulls==how_many,"seat saved"):return
		await observe("watch")
		if variant==2:await click("shutter")
		elif variant==3:
			for u in 19*30:a.case_tick(1./30.)
			await frame()
		await click("rise")
		var want={2:"seat_still",3:"seat_sworn",4:"seat_early"}[variant]
		if not check(a.g.talk==want,"own seat"):return
		await observe("our_photo")
		await fast_read("gesture",["return_print" if variant==3 else "seat_leave","ask_picture","nobody_knows","story_photo","behind_pay"])
	else:
		for i in 3:await click("string")
		if not check(a.g.pulls==3,"rope pulls"):return
		if variant==1:await click("string")
		await click("let_go")
		await fast_read("gesture",["fetch_her","own_shoe","ask_picture","nobody_knows","story_photo","behind_pay"])
	if not good:return
	await click("end.3")
	await fast_read("finish")
	if not check(a.g.verdict=="portrait" and a.test("+missing"),"verdict"):return
	await observe("finish")
	await click("epilogue")
	if not check(a.modal=="log","post credits log"):return
	await click("back")
	await click("credits")
	if not check(a.mode=="title","credits"):return
	a.read_slots()
	await frame()
	await click("main.continue")
	check(a.mode=="finish","restore epilogue")

func run(ctx,name):
	tr=ctx
	a=ctx.game
	a.quality.motion=true
	variant=int(name.get_slice("-",1))
	capture=("-shot" in name)
	await full_pointer()
	print("POINTER ",variant," passed=",good," frames=",total," clicks=",click_no," motion=",motion," screens=",scene_count," trial=",a.g.route," end=",a.g.ending)
	if good:
		await click("rewind")
		check(a.mode=="talk" and a.g.act==2 and a.decisions.size()>1,"revisit after ending")
		print("REVISIT ",a.g.talk," retained ",a.g.clues.size()," items")
