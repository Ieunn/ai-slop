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
		a.tick_talk(1.75)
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
			if opt<0:opt=0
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
	await click("pause.read")
	await click("slot.1")
	await click("confirm")
	var state=[a.mode,a.g.talk,a.g.index,a.says.get("body",""),a.g.log.size(),a.g.habits.duplicate()]
	check(old_state==state and a.modal=="","manual load changed current state")
	a.cut=0.0
	a.msg_time=0.0

func full_pointer():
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
	if not check(a.mode=="rope","cast"):return
	for i in range(4):
		await click_pos(Vector2(825,716))
		a.rope_update(.05)
	for i in range(18):
		if a.mode=="rope":a.rope_update(.05)
	a.tick_talk(.72)
	await frame()
	await observe("rescue")
	if not check(a.g.talk=="rescue","rope"):return
	await save_load()
	await fast_read("stage",["taste"],"","rescue")
	await observe("deck")
	await click("hud.log")
	if a.modal!="log":check(false,"where is log");return
	await click("back")
	await click("hud.mind")
	await observe("table1")
	await click("card.spoon")
	await click("origin")
	if not check(a.excerpt=="spoon" and a.log_text().size()>=3 and a.modal=="log","clue origin"):return
	await observe("quotation")
	await click("back_quote")
	if not check(a.modal=="mind" and a.focus_cards==["spoon"],"lost selected card"):return
	var p=locate("card.spoon")
	var q=locate("card.line")
	await drag(p,q)
	await observe("table2")
	await click("accept")
	await fast_read("stage")
	if not check(a.g.pin.size()==2,"memory not pinned"):return
	if variant==0:
		await click("hud.mind")
		await drag(locate("card.spoon"),locate("card.double"))
		await click("accept")
		await fast_read("stage")
		await travel("bride")
		await fast_read("stage",["pick_bone"])
		if not check("bone" in a.g.clues,"second encounter"):return
		await click("hud.mind")
		await click("history")
		await observe("ideas")
		await click("idea.1")
		if not check("line" in a.focus_cards and "double" in a.g.pin,"unintended commit"):return
		await click("accept")
		await fast_read("stage")
		if not check("line" in a.g.pin and a.g.ideas.size()==2,"lost idea"):return
		await save_load()
		if not check(a.g.quotes.has("bone") and a.g.ideas.size()==2,"lost citations"):return
	await travel("hall_gate")
	await fast_read("stage")
	await observe("hall")
	await travel("fish")
	if not check(a.mode=="turn","susan"):return
	await drag(Vector2(975,487),Vector2(517,418) if variant%2==0 else Vector2(768,676))
	await save_load()
	a.turn_update(0.7)
	await frame()
	await observe("fish")
	await click("serve")
	await fast_read("stage",["palm_script","take_holiday"])
	if not check(a.g.lost==("bride" if variant%2==0 else "you"),"wrong fish"):return
	await click("hud.pause")
	await click("pause.settings")
	await click("set.hints.1")
	await click("set.font.2")
	await click("back")
	await click("pause.resume")
	await observe("hall2")
	if variant==3:
		await travel("cups")
		await fast_read("cups",["bet_cups"])
		await observe("three")
		await click("cup.2")
		await click("cup.0")
		await save_load()
		await click("cup.1")
		await click("revise.1")
		await click("cup.0")
		await observe("arranged")
		await click("reveal_cup")
		a.reading_at=1.1
		await frame()
		await observe("replied")
		await click("reveal_cup")
		await fast_read("stage")
		if not check(a.flag("cup_witness"),"distinct claim"):return
	var plan=["arithmetic","switch","location","dive_2","hook","use_lift","look_water","use_tape"]
	if variant==0 or variant==3:
		await travel("deck_gate")
		await fast_read("stage")
		await travel("sound_gate")
		await fast_read("stage")
		await observe("on_set")
		await travel("spool")
		await fast_read("tape",plan)
		await drag(Vector2(633,580),Vector2(802,599))
		await click("preview")
		for i in range(157):a.play_tape(.019)
		await frame()
		await observe("reel")
		if not check(a.sample_no==1,"tape"):return
		await click("keep")
	elif variant==1:
		await travel("galley_gate")
		await fast_read("stage")
		await travel("cage")
		await fast_read("lift",plan)
		await click("dish.2")
		a.stage_lift=a.lift_aim()
		await observe("hoist")
		await click("release")
	else:
		await travel("deck_gate")
		await fast_read("stage")
		await travel("sea_line")
		await fast_read("water",plan)
		await drag(Vector2(423,491),Vector2(763,731))
		a.water_tick(.7)
		await frame()
		await observe("sea")
		await click("tug")
	await fast_read("knocks",plan,"","knife_table")
	if not good:return
	await click("mute")
	await click("noisy")
	await click("noisy")
	await save_load()
	await observe("knocks")
	await click("ask")
	await fast_read("stage")
	if not check(a.flag("readlips"),"ear and eye"):return
	if variant==3:
		await travel("monitor")
	else:
		await travel(["phone","bell","diving"][variant])
		await fast_read(["splice","cross","returning"][variant],["take_water","take_radio","take_lift"])
		await observe("commit_"+str(variant))
		if variant==1:
			await click("tip.0")
		else:
			await drag(locate("plug"),Vector2(1144,670) if variant==0 else Vector2(777,626))
		await click("do_test")
	await fast_read("fold",["mute_room","old_shoes"])
	if not good:return
	await drag(Vector2(360,438),Vector2(758,438))
	if variant!=1:await click("fold.1")
	a.crease_tick(.5)
	await frame()
	await observe("fold")
	await click("hold_light")
	if variant==1:
		await fast_read("leave",["day_off"],"","proofs")
		if not good:return
		await click("day")
		a.shift_tick(1)
		await frame()
		if not check(a.leave_mask()==3,"weak carbon"):return
		await observe("together")
		await drag(Vector2(703,412),Vector2(210,413))
		a.shift_tick(1)
		await frame()
		if not check(a.leave_mask()==1,"could not pull carbon"):return
		await save_load()
		await observe("apart")
		await click("night")
		if not check(a.leave_mask()==2,"second form"):return
		await click("clear_name")
		await click("day")
		await click("file_leave")
		await fast_read("",["read_he"],"news")
	else:
		await fast_read("",["tell_fold","four_stabs" if variant!=3 else "call_blind","read_he"],"news","proofs")
	await observe("clipping")
	move(locate("photo.red"))
	await frame()
	await observe("glass")
	await click("photo.red")
	if variant==1:
		await click("photo.ear")
		await click("photo.tape")
		check(a.flag("saw_ear") and a.flag("saw_tape") and a.g.talk=="news","inspect all details")
	await fast_read("finish")
	if not check(a.g.ending==["tape_c","lift_a","water_a","screen_b"][variant] and a.g.foil==("left" if variant==1 else "both") and a.flag(["paper_witness","he_rest","paper_witness","collected"][variant]) and a.flag("saw_red"),"unexpected ending"):return
	await observe("news")
	await click("epilogue")
	if not check(a.modal=="log","post credits log"):return
	await click("back")
	await click("credits")
	if not check(a.mode=="title","credits"):return
	await click("main.continue")
	check(a.mode=="finish","restore epilogue")

func run(ctx,name):
	tr=ctx
	a=ctx.game
	a.quality.motion=true
	variant=int(name.get_slice("-",1))
	capture=("-shot" in name)
	await full_pointer()
	print("POINTER ",variant," passed=",good," frames=",total," events=",click_no," motion=",motion," screens=",scene_count," trial=",a.g.route," end=",a.g.ending," fold=",a.g.foil)
	if good:
		await click("rewind")
		check(a.mode=="talk" and a.g.act==2 and a.decisions.size()>1,"revisit after ending")
		print("REVISIT ",a.g.talk," retained ",a.g.clues.size()," items")
