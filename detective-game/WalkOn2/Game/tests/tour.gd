extends Node
var g
var folder=""
var mode=""
var args=[]
var clicks=0
var movies=false
var type_proof

func run(root,cmd):
	g=root
	folder=cmd[2]
	mode=cmd[1]
	args=cmd
	go.call_deferred()

func ok(cond,why=""):
	if not cond:
		printerr("ERROR: TEST ",why,"  ",g.mode," ",g.room," ",g.segment," ",g.pane," ",g.act," step ",g.step_nr)
		get_tree().quit(1)

func tick(n=1):
	for i in n:await get_tree().process_frame

func snap(id,full=false):
	await tick(2)
	if not id.begins_with("mix") and not g.editor_on and g.pane=="":
		for z in 65:
			if g.fade_time<=0:break
			await tick()
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var im=get_viewport().get_texture().get_image()
	im.save_png(folder.path_join(id+".png"))
	if not full:im.resize(1040,585,Image.INTERPOLATE_LANCZOS)
	im.save_jpg(folder.path_join(id+".jpg"),.94)

func click_id(id):
	await tick(2)
	var at=Vector2(-1,-1)
	for b in g.hot:
		if b[0]==id:
			at=b[1].get_center()
			if g.hit(at)==id:break
	ok(at.x>-1 and g.hit(at)==id,"cannot click "+id+" got "+g.hit(at))
	await click(at)

func click(p):
	var mo=InputEventMouseMotion.new()
	mo.position=p
	g._input(mo)
	await tick(2)
	for v in [true,false]:
		var event=InputEventMouseButton.new()
		event.position=p
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=v
		g._input(event)
		await tick(2)
	clicks+=1

func key(k,n=1):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	g._input(event)
	await tick(n)
	event.pressed=false
	g._input(event)
	await tick(2)
	clicks+=1

func arrive():
	var c=0
	for i in 680:
		if g.destination.is_empty() and g.cut_clock<=.0:break
		await tick()
		c+=1
	ok(c<680,"walking for too long")
	await tick(3)

func away():
	g.mouse=Vector2(-50.,-50.)
	await tick(2)

func finish(index=0):
	for i in 140:
		if not g.dialog():return
		if not g.picks.is_empty():await key(KEY_1+index)
		else:await key(KEY_SPACE)
	ok(false,"dialog loop")

func first():
	await snap("cover")
	await click_id("start")
	await away()
	await tick(20)
	await snap("first")
	await click(Vector2(814,445))
	await tick(31)
	await away()
	await snap("move")
	await arrive()
	ok(g.segment=="phone","phone")
	await snap("phone")
	await key(KEY_SPACE)
	await snap("answer")
	for i in 8:await key(KEY_SPACE)
	await snap("long")
	await key(KEY_SPACE)
	await snap("options")
	await key(KEY_3)
	await finish()
	ok(g.has("case"),"no case")
	await snap("next")
	await key(KEY_G)
	await arrive()
	await snap("lan")

func use_case():
	await first()
	await finish()
	ok(g.has("front"),"met Lan")
	await key(KEY_G)
	await arrive()
	await finish()
	ok(g.act=="film","no film")
	await snap("filmA")
	await click(Vector2(300,215))
	await snap("filmB")
	await click_id("pin")
	await click(Vector2(780,570))
	await click_id("pin")
	await snap("filmC")
	await click_id("filmYes")
	await finish()
	await key(KEY_G)
	await arrive()
	await finish()
	ok(g.has("dated"),"glass")
	await key(KEY_G)
	await arrive()
	await finish()
	await snap("money")
	ok(g.has("rule"),"rule")

func tray_test():
	await use_case()
	await key(KEY_G)
	await arrive()
	await finish()
	ok(g.has("money"),"pay")
	await key(KEY_G)
	await arrive()
	await finish()
	ok(g.act=="drawer","no tray")
	await snap("drawerA")
	await click_id("handle")
	await tick(50)
	await snap("drawerB")
	await click_id("handle")
	await tick(63)
	await snap("drawerC")
	await click_id("note")
	await finish()
	await key(KEY_G)
	await arrive()
	await finish()
	await snap("arrived")
	ok(g.has("asked"),"partner")

func until_action():
	await key(KEY_G)
	await arrive()
	await finish()

func complete():
	await tray_test()
	await until_action()
	ok(g.has("metLiu"),"met Liu")
	await until_action()
	ok(g.has("packed"),"food")
	await until_action()
	ok(g.act=="seats","seats")
	for i in 3:await click_id("plate:"+str(i))
	await click_id("eat")
	await snap("eating")
	await finish()
	ok(g.has("dinner"),"dinner")
	await key(KEY_G)
	await arrive()
	while not g.has("waveHotel") and g.dialog():
		await key(KEY_1 if not g.picks.is_empty() else KEY_SPACE)
	await key(KEY_SPACE)
	await snap("ship")
	await finish()
	await snap("last")
	ok(g.mode=="end","end")
	transcript("main")
	await click_id("end:next")
	await snap("lastOne")
	await click_id("end:next")
	await snap("lastTwo")

func transcript(name):
	var f=FileAccess.open(folder.path_join(name+".txt"),FileAccess.WRITE)
	var k=""
	for h in g.logbook:
		if h.block!=k:
			k=h.block
			f.store_line("")
			f.store_line("["+k+"]")
		f.store_line(h.who+"　"+h.text)
	f.close()

func chamber():
	g.new_game()
	g.mark("case front key costume bluff")
	await tick(6)
	await key(KEY_C)
	await snap("here203")
	await finish()
	await snap("two203")
	await click_id("what:0")
	await snap("sew203")
	await finish()
	ok(g.has("compared_key"),"reply")
	g.mark("man qu metLiu gam overtime_offer receipt drawer strip rule")
	await snap("full203")
	await key(KEY_C)
	ok(not g.table_mode,"get out")

func equipment():
	g.new_game()
	g.mark("case key front sound kind")
	g.move_scene("sound",0,true)
	g.launch("foley")
	await tick(106)
	await snap("listen1")
	await tick(235)
	await click_id("hear:1")
	await tick(242)
	await snap("listen2")
	await tick(92)
	await click_id("action")
	await finish(1)
	ok(g.has("step"),"steps")
	g.move_scene("rain",0,true)
	g.launch("walktest")
	await tick(4)
	await key(KEY_RIGHT)
	await tick(64)
	await snap("take1")
	await tick(127)
	await snap("take2")
	await key(KEY_LEFT)
	await tick(164)
	await snap("take3")
	await tick(51)
	await key(KEY_E)
	ok(g.has("tried"),"test walk")
	await snap("take4")

func sheets():
	await click_id("options")
	await snap("opt")
	await click_id("more:font")
	await click_id("back")
	await click_id("start")
	await away()
	await key(KEY_H)
	await snap("tips")
	await key(KEY_ESCAPE)
	await key(KEY_G)
	await arrive()
	await key(KEY_SPACE)
	await key(KEY_SPACE)
	await key(KEY_Q)
	await snap("log2")
	await key(KEY_ESCAPE)
	await finish()
	await click_id("plan")
	await snap("plan")
	await click_id("map")
	await snap("map")
	await click_id("place:lobby")
	await tick(25)
	await click_id("touch:lan")
	await arrive()
	await finish()
	await click_id("notes")
	await snap("notes1")
	await click_id("tab:3")
	await snap("notes2")
	await click_id("tab:4")
	await snap("notes3")
	await click_id("back")
	await key(KEY_ESCAPE)
	await snap("pause")
	await click_id("files")
	await click_id("save:a")
	await snap("files")
	await click_id("read:a")
	await snap("confirm")
	await click_id("yes")
	ok(g.room=="lobby" and g.pane=="","loading")
	g.mark("dinner threeEat invited extraSeats")
	g.mode="end"
	for i in 3:
		await snap("end"+str(i))
		await key(KEY_SPACE)
	g.return_home()
	await snap("resume")

func editor_test():
	await click_id("start")
	await key(KEY_G)
	await arrive()
	var orig=g.say.text
	await key(KEY_F5)
	await key(KEY_F10)
	ok(g.editor_on and g.editor_layer.old==orig,"current line")
	var e=g.editor_layer
	await snap("edit_line")
	e.field.text="喂，是小祝吗？我刚才打了两个电话，\n你是不是在忙？"
	await click_id("edit/save")
	ok(g.say.text.contains("刚才打"),"replace line")
	ok(g.logbook[-1].text==g.say.text,"update transcript")
	await key(KEY_F10)
	g.read_slot("now")
	await tick(4)
	ok(g.say.text.contains("刚才打") and g.logbook[-1].text==g.say.text,"read with amended lines")
	await key(KEY_F10)
	await click_id("edit/undo")
	await click_id("edit/undo")
	ok(g.say.text==orig,"undo")
	e.search.text="红裙子"
	await click_id("edit/find")
	ok(e.field.text.contains("红裙子"),"search")
	await click_id("edit/page:1")
	await snap("edit_pic")
	var saved=e.current()
	var picture_name=g.book.data.art[saved]
	e.field.text="nonexistent.png"
	await click_id("edit/save")
	ok(g.book.data.art[saved]==picture_name,"image guard")
	e.field.text="pier.png"
	await click_id("edit/preview")
	await click_id("edit/save")
	ok(g.book.data.art[saved]=="pier.png","image change")
	await click_id("edit/undo")
	await click_id("edit/undo")
	ok(g.book.data.art[saved]==picture_name,"image undo")
	print("EDITOR gallery ",e.items.size()," entries ",e.gallery.slots.size()," individual art slots")
	var art_original=g.book.data.art.duplicate(true)
	await click_id("edit/gallery:1")
	ok(e.gallery.slots.has(e.current()),"see single portrait")
	e.search.text="pic.祝好.0"
	await click_id("edit/find")
	ok(e.current()=="pic.祝好.0" and e.field.text=="","standalone face")
	await snap("edit_face")
	e.field.text="cover.jpg"
	await click_id("edit/save")
	ok(g.book.data.art.size()==art_original.size()+1 and g.book.data.art.get(e.current())=="cover.jpg","one new face")
	await snap("edit_newface")
	e.field.text=""
	await click_id("edit/save")
	ok(g.book.data.art==art_original and e.field.text=="","face uses sheet again")
	await click_id("edit/gallery:2")
	await key(KEY_RIGHT)
	await snap("edit_guest")
	await click_id("edit/gallery:3")
	ok(e.current()=="item.0","items")
	await snap("edit_object")
	await click_id("edit/gallery:0")
	await click_id("edit/page:2")
	await snap("edit_stage")
	var xy=e.pos_of(e.tray)
	var v=e.row
	var oldx=e.tray.x
	e.drag(xy,0)
	e.drag(xy+Vector2(85,48),1)
	e.drag(xy+Vector2(85,48),2)
	await click_id("edit/save")
	ok(g.sets.rain.spots[v].x>oldx+100,"move")
	await click_id("edit/undo")
	await click_id("edit/undo")
	ok(g.sets.rain.spots[v].x==oldx,"move undo")
	await click_id("edit/page:3")
	await snap("edit_plan")
	await click_id("edit/part:2")
	e.field.text="我先去接电话"
	g.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	await tick(3)
	ok(e.confirm and e.quit_requested and not g.closed,"close must ask about edits")
	await snap("edit_exit")
	await click_id("edit/cancel")
	ok(not e.confirm and not e.quit_requested and e.field.text=="我先去接电话","cancel close keeps draft")
	await key(KEY_F10)
	ok(e.confirm==true,"confirm dirty")
	await snap("edit_warn")
	await click_id("edit/persist")
	ok(g.guide.steps[0].short=="我先去接电话" and not g.editor_on,"confirm save")
	await key(KEY_F10)
	await click_id("edit/page:4")
	await snap("edit_words")
	await click_id("edit/next")
	e.field.text="还有一把椅子"
	await click_id("edit/save")
	ok(g.cfg.subtitle=="还有一把椅子","title")
	await key(KEY_F10)
	await key(KEY_F6)
	ok(g.pane=="" and g.cfg.subtitle=="还有一把椅子","refresh")
	var path=g.base.path_join("data/guide.json")
	var s=FileAccess.get_file_as_string(path)
	g.write_file(path,"{ ")
	await key(KEY_F6)
	ok(g.pane=="error","failed refresh")
	await snap("edit_error")
	g.write_file(path,s)
	await key(KEY_F6)
	ok(g.pane=="" and g.say.text==orig,"corrected refresh")
	await key(KEY_F10)
	await click_id("edit/page:5")
	ok(e.items.size()>200,"search extra text")
	print("EDITOR extra text ",e.items.size())
	await click_id("edit/nextgroup")
	ok(e.current().group=="people","jump category")
	await click_id("edit/prevgroup")
	ok(e.current().group=="notes","back a category")
	e.search.text="手上全是蛋黄"
	await click_id("edit/find")
	ok(e.current().group=="calls","slip entry")
	var old_line=e.field.text
	var addr=e.current().path
	var orig_calls=g.book.data.calls.duplicate(true)
	var copied=orig_calls.duplicate(true)
	var new_word="手上全是蛋黄。我用肩膀夹住听筒，说了声喂。"
	copied.voices[addr[1]].pieces[addr[3]][addr[4]]=new_word
	e.field.text=new_word
	await snap("edit_more")
	await click_id("edit/save")
	ok(g.book.data.calls==copied and e.field.text==new_word,"slip preserved conditions")
	await click_id("edit/undo")
	await click_id("edit/undo")
	ok(g.book.data.calls==orig_calls and e.field.text==old_line,"nested undo")
	await key(KEY_F10)
	g.new_game()
	g.mark("case metCouncil light bill front strip")
	g.launch("film")
	await tick(9)
	await key(KEY_F10)
	ok(e.page==5 and e.current().group=="film" and e.field.text==g.art_steps.film.title,"film editor opens in context")
	await key(KEY_F10)
	g.close_action()
	g.launch("table")
	await tick(18)
	await key(KEY_F10)
	ok(e.page==5 and e.current().group=="table","table editor")
	await key(KEY_F10)
	g.leave_table()

func drag(a,b,n=17):
	var pointer=InputEventMouseButton.new()
	pointer.position=a
	pointer.button_index=MOUSE_BUTTON_LEFT
	pointer.pressed=true
	g._input(pointer)
	await tick(3)
	for i in n:
		var move=InputEventMouseMotion.new()
		move.position=a.lerp(b,float(i+1)/n)
		g._input(move)
		await tick()
	pointer.position=b
	pointer.pressed=false
	g._input(pointer)
	await tick(3)
	clicks+=1

func phone_test():
	g.new_game()
	g.mark("case front money asked drawer metLiu light bluff key strip readTo rule dated metCouncil")
	await tick(4)
	await key(KEY_C)
	await snap("gate")
	await click_id("phonePuzzle")
	await finish()
	ok(g.act=="calls","start notes")
	await snap("slips")
	await click_id("startCall")
	await snap("flip1")
	for i in 3:await click_id("advance")
	await snap("compareSlip")
	await click_id("advance")
	var before=g.task.layout.duplicate()
	await drag(g.box_index(2).get_center(),g.box_index(0).get_center())
	ok(g.task.layout!=before,"move notes")
	var hold=g.task.layout.duplicate()
	await key(KEY_F5)
	await key(KEY_ESCAPE)
	ok(g.table_mode and g.act=="","leave slips")
	await key(KEY_R)
	ok(g.task.layout==hold,"slips stay on table")
	await key(KEY_ESCAPE)
	g.read_slot("now")
	await tick(7)
	ok(g.act=="calls" and int(g.task.layout[0])==hold[0],"load slips")
	for r in 3:
		for cell in 2:
			var j=3*r+cell
			if int(g.task.layout[j])!=cell:
				await click_id("cell:"+str(j))
				for a in range(3*r,3*r+3):
					if int(g.task.layout[a])==cell:
						await click_id("cell:"+str(a))
						break
	await snap("readyCall")
	await key(KEY_R)
	await key(KEY_SPACE)
	await key(KEY_SPACE)
	await tick(75)
	await snap("flip3")
	await key(KEY_SPACE)
	ok(g.has("groupCall") and g.segment=="bothPhones","return to women")
	var s=g.export_state()
	for n in 3:
		if n>0:g.restore(s.duplicate(true))
		for j in 22:
			await tick(2)
			if not g.picks.is_empty():break
			await key(KEY_SPACE)
			if g.vignette=="third" and n==0 and g.say.who=="小祝":await snap("line3")
		ok(g.picks.size()==3,"phone followup")
		await key(KEY_1+n)
		await finish()
		ok(g.has("paperReceiver") and g.has(["stayedLine","girlLine","setDown"][n]),"option after call")
	await key(KEY_C)
	ok(not g.is_busy(),"can return")
	transcript("phone")

var study=""
func draw_study():
	if type_proof and type_proof.running:
		type_proof.paint(g)
		return
	if movies:
		ink_pointer()
		return
	if mode=="pivot":
		g.slab(g.FULL,Color("eddcd6"))
		for j in 2:
			var who=["rig","coat"][j]
			var y=402+j*448
			g.rule(Vector2(0,y+1),Vector2(1600,y+1),g.INK,2.)
			for i in 5:
				var pos=Vector2(160.+i*320.,y)
				if i in [0,4]:g.actor(who,pos,1 if i==0 else -1,1.21,.415,.44)
				else:g.pivot_pose(who,pos,1,(i-.5)/3.,1.21)
		return
	if mode!="prints":return
	g.slab(g.FULL,Color("e0dae1"))
	for j in 2:
		var y=408+j*433
		g.rule(Vector2(0,y+1),Vector2(1600,y+1),g.INK,2.)
		for i in 8:
			var t=float(i)/8.0
			var feet=Vector2(99.+200*i,y)
			g.actor(["rig","coat"][j],feet,1,1.14,t,1.,t*.65,"",Color.WHITE,.26)
			g.label(str(i+1),feet.x-60,feet.y+27,20,g.INK)

func times_test():
	var profiles=[]
	for hz in [24,30,60,75,90,120,144,165,240]:
		g.new_game()
		g.mark("case")
		g.opt.sound=0
		g.feet=Vector2(156,795)
		g.heel_time=.0;g.nav_buffer=.0;g.gait=.0
		g.arrow_keys={"forward":true}
		for i in hz*2:g._process(1./float(hz))
		var middle=g.feet.x
		g.arrow_keys={}
		for i in hz:g._process(1./float(hz))
		var endpoint=g.feet.x
		var drift=g.feet
		var steps=g.scene_steps
		for i in hz:g._process(1./float(hz))
		ok(g.feet==drift and g.moving<.0001,"idle drift")
		g.go_point(Vector2(1146,742))
		var time=0
		while not g.destination.is_empty() and time<4*hz:
			g._process(1./float(hz))
			time+=1
		ok(g.feet.distance_to(Vector2(1146,742))<=.01,"missed target")
		g.walking_test()
		g.start_go(g.art_steps.rehearsal.end)
		for i in hz*3:g._process(1./float(hz))
		ok(int(g.task.state)==1,"rehearsal mark")
		g.start_go(g.art_steps.rehearsal.start)
		for i in hz*4:g._process(1./float(hz))
		ok(int(g.task.state)==3,"end marker")
		var back=g.played_path(2.5)
		var last=g.played_path(g.task.stamp+.1)
		ok(absf(last[1]-g.art_steps.rehearsal.end)<.01 and last[3]<.0001,"recording ends standing")
		print("MOTION ",hz,"Hz  ",middle,"  ",endpoint,"  ",steps,"  travel ",time/float(hz),"s  playhead ",back[1],"  last ",last[1])
		profiles.append([middle,endpoint,steps,back[1],last[1]])
	for v in profiles:
		ok(absf(v[0]-profiles[0][0])<1.5 and absf(v[1]-profiles[0][1])<1.5,"frame variance")
		ok(v[2]==profiles[0][2],"lost footsteps")
		ok(absf(v[4]-profiles[0][4])<10.,"playback dropped")
	await tick(2)

func scenes():
	g.new_game()
	g.move_scene("cut",0,true)
	g.mark("case front light kind strip")
	g.start("firstScreening")
	await snap("mixBefore")
	await key(KEY_SPACE)
	await tick(6)
	await snap("mixMid")
	await tick(13)
	await snap("mixAfter")
	await finish()
	await tick(30)

func chat_mouse(votes=[]):
	for j in 152:
		if not g.dialog():return
		if not g.picks.is_empty():
			var index=0
			for choice in votes:
				for i in g.picks.size():
					if g.picks[i].to==choice:index=i
			await click_id("pick:"+str(index))
		else:await click(Vector2(873,712))
	ok(false,"mouse loop")

func spot_click(id):
	await arrive()
	ok(not g.is_busy(),"left over at "+id)
	var target=g.spot_at(g.room,id)
	ok(not target.is_empty() and g.can(target.get("when","")),"missing "+id)
	var xy=g.spot_point(target)
	var m=InputEventMouseMotion.new()
	m.position=xy
	g._input(m)
	await tick(3)
	ok(g.hit(xy)=="touch:"+id,"spot "+id+" hit "+g.hit(xy))
	await click(xy)
	await arrive()

func room_mouse(room):
	if g.room==room:return
	await click_id("map")
	await click_id("place:"+room)
	await arrive()
	ok(g.room==room,"go to room "+room)

func day_out():
	await click_id("start")
	await spot_click("poster")
	await snap("poster")
	await click_id("close")
	await spot_click("phone")
	await chat_mouse(["askMovie","jobDress","howTrick"])
	ok(g.has("case") and g.has("costume") and g.has("bluff"),"person")
	await spot_click("chung")
	await chat_mouse(["askPay"])
	ok(g.has("ownpay"),"overtime")
	await click_id("door:1")
	await arrive()
	await spot_click("camera")
	ok(g.room=="cut","shortcut")
	await spot_click("viewer")
	await chat_mouse()
	for idx in [1,3,4]:
		var p=g.film_items()[idx].pos
		var r=g.film_panels[0]
		await click(r.position+g.point_array(p)*r.size/Vector2(1536,503))
		await click_id("pin")
	ok(g.film_done()&2,"film pins")
	await click_id("filmYes")
	await chat_mouse(["missingKey"])
	ok(g.has("strip") and g.has("filmKey"),"film key")
	await spot_click("gam")
	await chat_mouse(["ferryJob","extraJob"])
	ok(g.has("rule") and g.has("promised"),"job offered")
	await click_id("door:-1")
	await arrive()
	await spot_click("lan")
	await chat_mouse(["plant","roomKey"])
	ok(g.has("front"),"late checkin")
	await spot_click("glass")
	await chat_mouse()
	ok(g.has("dated"),"date")
	await spot_click("board")
	await spot_click("mirror")
	await snap("ward")
	await chat_mouse(["borrowCoat"])
	ok(g.has("wear"),"suit")
	await snap("borrow")
	await click_id("sit")
	await chat_mouse()
	await click_id("who:1")
	await click_id("what:1")
	await chat_mouse(["otherSpeaks"])
	await click_id("close")
	await room_mouse("meal")
	await spot_click("slot")
	await chat_mouse()
	await click_id("handle");await tick(54)
	await click_id("handle");await tick(65)
	await click_id("note")
	await chat_mouse()
	ok(g.has("drawer") and not g.has("money"),"drawer early")
	await click_id("door:1")
	await spot_click("phone")
	await chat_mouse(["byTrick","foundEgg"])
	ok(g.has("money"),"phone reply")
	await spot_click("liu")
	await chat_mouse()
	await room_mouse("lobby")
	await spot_click("lan")
	await chat_mouse(["lanAct"])
	ok(g.has("asked"),"Lan receipts")
	await room_mouse("pier")
	await spot_click("liu")
	await chat_mouse(["satWait","borrowTin"])
	ok(g.has("metLiu"),"Liu waiting")
	await click_id("door:-1")
	await spot_click("boxes")
	await chat_mouse()
	await spot_click("seats")
	await chat_mouse()
	for i in 3:await click_id("plate:"+str(i))
	await click_id("party:2")
	await click_id("eat")
	await chat_mouse(["groupAsk","menuMaybe"])
	ok(g.has("allEat"),"everyone")
	await click_id("door:1")
	await spot_click("sail")
	await chat_mouse(["boarded","waveWait","returnKey","roomTell"])
	ok(g.mode=="end" and g.has("fee") and g.has("maid"),"ferry and extra pay")
	transcript("mouse")
	await snap("allTogether")
	await click_id("end:next")
	await click_id("end:next")
	await click_id("end:again")
	ok(g.mode=="play" and not g.has("dinner") and g.has("packed"),"earlier bookmark")
	await spot_click("seats")
	await chat_mouse()
	for i in 3:await click_id("plate:"+str(i))
	await click_id("party:1")
	await click_id("eat")
	await chat_mouse(["timeOwn","menuMine"])
	ok(g.has("pairEat"),"two people")
	await click_id("door:1")
	await spot_click("sail")
	await chat_mouse(["boarded","waveOther"])
	ok(g.mode=="end","second ending")
	await snap("pairEnd")
	transcript("pair")

func go():
	await tick(7)
	match mode:
		"negative":
			movies=true
			await preview_cut()
		"dailies":
			movies=true
			await movie_papers()
		"reelprobe","opening":
			movies=true
			await preview_open()
		"first":await first()
		"pay":await use_case()
		"phonecase":await phone_test()
		"types":
			type_proof=preload("res://tests/typecheck.gd").new()
			preload("res://tests/routes.gd").new().run(g,self)
			type_proof.running=true
			while type_proof.running:await tick()
			ok(type_proof.finish(),"typesetting")
		"routes":preload("res://tests/routes.gd").new().run(g,self)
		"rules":preload("res://tests/consistency.gd").new().run(g,self)
		"motion":await times_test()
		"prints":await snap("walkprints",true)
		"pivot":await snap("pivot")
		"scenes":await scenes()
		"mouse":await day_out()
		"edit":await editor_test()
		"gear":await equipment()
		"sheets":await sheets()
		"council":await chamber()
		"tray":await tray_test()
		"complete":await complete()
		"packaged":
			await key(KEY_F10)
			ok(g.editor_on,"editor reachable")
			await click_id("edit/page:1")
			await snap("gallery")
			await key(KEY_F10)
			await key(KEY_F6)
			ok(g.book.faults.is_empty(),"reload")
			await complete()
			await click_id("end:before")
			ok(g.mode=="play" and g.has("dinner"),"return")
			await key(KEY_F5)
			g.return_home()
			await tick(5)
			await click_id("resume")
			ok(g.mode=="play" and g.has("dinner"),"read from title")
			await key(KEY_C)
			await finish()
			await snap("cast")
		"seating":
			g.new_game()
			g.launch("seats")
			await snap("seatA")
			for i in 3:await click_id("plate:"+str(i))
			await snap("seatB")
			await click_id("party:2")
			await tick(37)
			await snap("seatC")
		"home":await snap("home")
		"roomtest":
			g.new_game()
			g.mark("case front light kind money")
			for id in g.sets:
				g.move_scene(id,0,true)
				g.feet.x=653
				g.hold_list=9.
				await snap("all-"+id)
		_:ok(false,"unknown mode")
	g.mixer.shutdown()
	var t=Time.get_ticks_msec()
	while Time.get_ticks_msec()-t<320:
		await tick(3)
		OS.delay_msec(3)
	print("CHECK PASSED ",mode," clicks ",clicks,"  steps ",g.scene_steps,"  reports ",g.report,"  issues ",g.book.faults)
	get_tree().quit()

# The movie writer has no operating-system pointer. Draw exactly the pointer
# positions that the input script sends to the game. No scene overlays.
var pointer_alpha=.0
var pointer_spot=Vector2(1040,685)

func ink_pointer():
	if pointer_alpha<=.001:return
	var p=pointer_spot
	var a=pointer_alpha
	var path=PackedVector2Array([Vector2(0,0),Vector2(3,34),Vector2(11,27),Vector2(18,41),Vector2(25,37),Vector2(18,24),Vector2(30,23)])
	if g.finger:
		g.draw_arc(p,24.,.0,TAU,48,g.rgb(g.GOLD,a),3.,true)
		g.draw_arc(p,27.,.0,TAU,48,g.rgb(g.INK,a),1.25,true)
		a*=.93
	for n in path.size():path[n]=path[n]*(.87 if g.finger else 1.)+p
	g.draw_colored_polygon(path,g.rgb(g.GOLD if g.finger else Color.WHITE,a))
	path.append(p)
	g.draw_polyline(path,g.rgb(g.INK,a),3.,true)

func mo(p):
	var event=InputEventMouseMotion.new()
	event.position=p
	pointer_spot=p
	g._input(event)

func glide(p,t=28,curve=30.):
	var f=pointer_spot
	for j in t:
		var q=smoothstep(.0,1.,float(j+1)/t)
		pointer_alpha=minf(1.,pointer_alpha+.1)
		mo(f.lerp(p,q)+Vector2(0.,-sin(q*PI)*curve))
		await tick()

func mouse_down(down):
	var v=InputEventMouseButton.new()
	v.button_index=MOUSE_BUTTON_LEFT
	v.pressed=down
	v.position=pointer_spot
	g._input(v)
	if not down:clicks+=1
	await tick(7 if down else 1)

func move_to_id(id,t=33):
	var p=Vector2(-1,-1)
	for b in g.hot:
		if b[0]==id:
			p=b[1].get_center()
			if g.hit(p)==id:break
	ok(p.x>-1 and g.hit(p)==id,"movie button "+id+" got "+g.hit(p))
	await glide(p,t)
	await tick(10)

func movie_tap(id,t=33):
	await move_to_id(id,t)
	await mouse_down(true)
	await mouse_down(false)

func hide_pointer():
	for j in 11:
		pointer_alpha=maxf(.0,pointer_alpha-.1)
		await tick()
	mo(Vector2(-64,-64))
	pointer_spot=Vector2(1153,690)

func mark_shot(id):
	print("TAKE ",id," @ ",g.frame_nr," ",g.room," ",g.segment," ",g.act)

func read_movie(minimum=1.):
	ok(g.dialog(),"narration")
	var count=g.say.get("text","").length()
	await tick(ceili(60*maxf(minimum,.42+float(count)*.134)))
	await key(KEY_SPACE)

func preview_open():
	mark_shot("title")
	await tick(82)
	await movie_tap("start",40)
	await hide_pointer()
	mark_shot("rain")
	await tick(128)
	await movie_tap("touch:phone",46)
	await hide_pointer()
	await arrive()
	mark_shot("call")
	for j in 10:
		if mode=="reelprobe" and j==1:return
		if j==6 or j==9:mark_shot("voice"+str(j))
		await read_movie(1.75)
	mark_shot("options")
	ok(g.picks.size()==3,"first choice")
	await tick(148)
	await movie_tap("pick:2",27)
	await hide_pointer()
	await read_movie(1.65)
	mark_shot("ask")
	await read_movie(2.6)
	await tick(115)
	mark_shot("out")

func movie_set(pos,place,info):
	g.new_game()
	g.mark("case key sound kind "+info)
	g.move_scene(place,0,true)
	g.feet=pos
	g.alert_time=.0
	g.progress_flash=.0
	g.call_time=20.
	g.face=1
	g.focus=""
	g.using_phone=false
	pointer_alpha=0.
	mo(Vector2(-64,-64))
	pointer_spot=Vector2(967,670)
	await tick(4)


func preview_cut():
	await movie_set(Vector2(800,775),"rain","")
	mark_shot("street")
	await tick(107)
	await movie_tap("travel")
	await hide_pointer()
	await arrive()
	await tick(184)
	ok(g.segment=="lanFirst","find Lan")
	var known="front ledger window"
	await movie_set(Vector2(598,770),"cut",known)
	g.launch("film")
	await tick(3)
	mark_shot("magnify")
	await tick(90)
	await glide(Vector2(540,263),26)
	await mouse_down(true)
	await glide(Vector2(300,215),48,-35.)
	await mouse_down(false)
	await tick(89)
	await movie_tap("pin")
	await tick(30)
	await glide(Vector2(461,564),33)
	await mouse_down(true)
	await glide(Vector2(780,570),43)
	await mouse_down(false)
	await tick(92)
	await movie_tap("pin")
	await tick(40)
	await movie_tap("filmYes",19)
	mark_shot("cup")
	await hide_pointer()
	ok(g.segment=="firstScreening","cup")
	for j in 6:await read_movie(2.2)
	ok(not g.table_mode and g.dialog(),"glass")
	await tick(193)
	mark_shot("out")

func movie_papers():
	var known="front ledger window strip money dated rule asked drawer metLiu man gam qu overtime_offer metCouncil"
	await movie_set(Vector2(270,763),"wardrobe",known)
	mark_shot("walk")
	await tick(53)
	await key(KEY_D,148)
	await tick(17)
	await key(KEY_A,85)
	await tick(29)
	await movie_tap("touch:mirror",30)
	await hide_pointer()
	await arrive()
	ok(g.segment=="whoMirror","mirror")
	mark_shot("mirror")
	while g.picks.is_empty() and g.dialog():await read_movie(1.63)
	ok(g.picks.size()>=2,"clothes")
	await tick(91)
	await movie_tap("pick:0",30)
	await hide_pointer()
	while g.dialog():await read_movie(1.8)
	mark_shot("coat")
	await tick(24)
	await key(KEY_A,187)
	await tick(58)
	await movie_tap("sit",24)
	await hide_pointer()
	await tick(7)
	ok(g.table_mode and g.guest_list.size()==6,"busy meeting")
	mark_shot("room")
	await tick(118)
	await move_to_id("what:1",24)
	await mouse_down(true)
	await glide(g.talk_zone(g.guest_list.find("石榴")).get_center(),48,57.)
	await mouse_down(false)
	await hide_pointer()
	ok(g.segment=="dressMeet1","woman")
	await read_movie(2.)
	await tick(201)
	await movie_set(Vector2(770,769),"meal",known+" dressMeet1 heard_dress arrangeCall")
	g.launch("table")
	await tick(32)
	mark_shot("three")
	await movie_tap("phonePuzzle",21)
	await tick(109)
	await move_to_id("cell:2",25)
	await mouse_down(true)
	await glide(g.box_index(0).get_center(),38,21.)
	await mouse_down(false)
	await tick(56)
	await movie_tap("startCall")
	await hide_pointer()
	await tick(135)
	mark_shot("out")
