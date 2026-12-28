extends "res://code/mind.gd"

var new_lesson=""
var new_habits=[]
var hover_mood=""
var main_items=[]
var modal_items=[]
var options_parent=""
var last_modal=""
var file_mode="read"
var pick_slot=-1
var alert_data=""
var decision_next=""
var options_t=0.0
var hover_bead=-1
var intro_t=0.0
var new_starting=false
var show_past=false
var seal_phase=0
var closing_time=0.0
var mouse_setting=""
var time_card=0.0

func title_ink():
	var d=tick
	box(0,0,1600,900,MILK)
	quad(Vector2(428,-20),Vector2(1635,-30),Vector2(1629,943),Vector2(102,920),RED)
	# Cut the horizon out of the same deck that opens the game.
	var sky=pic("deck")
	sprite("deck",Rect2(0,0,1600,900),Rect2(Vector2.ZERO,sky.get_size()))
	quad(Vector2(0,0),Vector2(788,0),Vector2(482,900),Vector2(0,900),MILK)
	quad(Vector2(494,900),Vector2(800,0),Vector2(820,0),Vector2(501,900),TAR)
	quad(Vector2(0,415),Vector2(669,364),Vector2(478,900),Vector2(0,900),INK)
	var pos=Vector2(1143,349)
	blob(pos,331,TAR)
	blob(pos,318,MILK)
	draw_arc(pos,279,-PI*0.89,-PI*0.20,60,RED,3,true)
	ribbon(Vector2(462,716),Vector2(1650,193),Vector2(895,-194),Vector2(1274,316),31,0.8)
	var py=8+sin(d*1.35)*4
	portrait("hero",1107,py,1288,false)
	waves(Vector2(441,919),Vector2(1700,622),Vector2(896,586),Vector2(1398,1068),RED,36,26)
	hair(Vector2(572,903),Vector2(1650,632),Vector2(938,590),Vector2(1477,1028),MILK,2.2)
	for i in range(7):
		star(Vector2(625+i*48,764+sin(d*1.38+i*1.34)*34),4.0+(i%3)*3.4,MILK)
	var a=book_ui.title
	draw_set_transform(Vector2(65,34),-0.075,Vector2.ONE)
	for i in range(mini(a.length(),4)):
		var layout_v=[Vector2(2,7),Vector2(189,75),Vector2(324,48),Vector2(470,74)][i]
		var s=[205,168,186,196][i]
		text_at(a[i],layout_v.x+4,layout_v.y+4,s,RED,BRUSH)
		text_at(a[i],layout_v.x,layout_v.y,s,TAR,BRUSH)
	draw_set_transform(Vector2.ZERO)
	draw_set_transform(Vector2(86,303),-0.06,Vector2.ONE)
	box(-5,-4,105,50,Color(color_sheet.wedding))
	text_at(book_ui.folio,6,-5,41,MILK,BRUSH)
	text_at(book_ui.more.title,122,1,26,TAR,serif)
	draw_set_transform(Vector2.ZERO)
	pen(Vector2(67,391),Vector2(627,346),TAR,5)
	main_items=[]
	if seen_slots.has(0):
		main_items.append(["continue",book_ui.resume])
	main_items.append(["new",book_ui.again if seen_slots.has(0) else book_ui.start])
	if seen_slots.size()>0:
		main_items.append(["load",book_ui.select])
	main_items.append(["settings",book_ui.options])
	main_items.append(["quit",book_ui.stop])
	var iy=475.0
	for i in range(main_items.size()):
		var row=main_items[i]
		var size=44 if i==0 else 29
		var on=hot("main."+row[0],Rect2(90,iy-3,286,72 if i==0 else 56))
		on=on or (pad_help and focus_item==i)
		var ty=iy+35 if i==0 else iy+24
		if on or (i==0 and over_id=="" and not pad_help):
			var dx=(3*sin(tick*3) if on else 0)
			star(Vector2(89+dx,ty),11 if i==0 else 8,RED)
		if on:
			skew(125,ty+1,tw(row[1],size,heavy)+34,size*0.5,RED,6,-5)
		text_at(row[1],125+(8 if on else 0),iy,size,RICE if on or i==0 else Color("#dfd7c9"),heavy)
		iy+=86 if i==0 else 66

func begin_cast():
	swap("casting")
	new_lesson=""
	new_habits=[]
	hover_mood=""
	modal=""
	track=""
	fx("page",0.53)
	pressed_id=""

func start_story():
	if new_lesson=="" or new_habits.size()!=2:
		return
	init_state()
	live_time=0.0
	g.lesson=new_lesson
	g.habits=new_habits.duplicate()
	modal=""
	track="below"
	fx("thud",0.81,0.86)
	g.act=1
	g.room="hall"
	g.flags.in_hall=true
	g.x=722.0
	g.dir=1
	reset_motion()
	talk("house","prologue")

func cast_keys():
	var keys=[]
	for id in traits.lesson:keys.append("lesson."+id)
	for id in traits.habits:keys.append("habit."+id)
	keys.append("aboard")
	return keys

func casting():
	var p=book_ui
	box(0,0,1600,900,TAR)
	quad(Vector2(0,-10),Vector2(674,-10),Vector2(508,910),Vector2(0,910),RED)
	blob(Vector2(281,267),236,MILK)
	ring(Vector2(281,267),217,RED,3)
	pen(Vector2(42,10),Vector2(655,778),TAR,4)
	portrait("you",268,64+sin(tick*1.55)*3,981,false)
	waves(Vector2(-72,725),Vector2(623,623),Vector2(295,625),Vector2(218,814),AQUA,20,11)
	quad(Vector2(0,745),Vector2(613,657),Vector2(580,900),Vector2(0,900),INK)
	pen(Vector2(0,749),Vector2(611,663),MILK,2.5)
	if has_plate("37"):
		lay("37",Rect2(26,726,416,153),MILK,true)
		text_at(p.more.runner,59,744,63,TAR,BRUSH)
	else:text_at(p.more.runner,59,744,63,MILK,BRUSH)
	text_at(p.more.job,225,777,23,RED,heavy)
	pen(Vector2(204,784),Vector2(205,818),RED,2)
	quad(Vector2(676,0),Vector2(1610,0),Vector2(1614,914),Vector2(517,912),MILK)
	pen(Vector2(690,-10),Vector2(531,909),TAR,3)
	var skill_x=713
	text_at(p.lessons,skill_x,56,33,TAR,heavy)
	var tag=hover_mood if hover_mood in traits.lesson else new_lesson
	var i=0
	for k in traits.lesson:
		var row=traits.lesson[k]
		var x=690+i*276
		var y=142
		var h=hot("lesson."+k,Rect2(x,y,264,161))
		if pad_help:
			h=focus_item==i
		var on=new_lesson==k
		var color=ink(k)
		skew(x,y,264,162,TAR if on else (Color("#ead8b7") if h else Color("#f4e6ca")),10,-4)
		pen(Vector2(x+6,y),Vector2(x+256,y-4),color if on else TAR,6 if on else 3)
		text_at(row[0],x+23,y+13,28,color if on else TAR,heavy)
		para(row[1].replace("\n",""),x+21,y+61,220,20,RICE if on else INK,SANS,28)
		if on:
			star(Vector2(x+220,y+32),12,MILK)
		i+=1
	if tag!="":
		para(traits.lesson[tag][2],699,320,779,20,Color("#743421"),serif,28)
	text_at(p.traits,668,403,33,TAR,heavy)
	var nx=0
	for k in traits.habits:
		var row=traits.habits[k]
		var x=659+int(nx/3)*428
		var y=486+(nx%3)*82
		var on=k in new_habits
		var h=hot("habit."+k,Rect2(x-10,y-8,397,81))
		if pad_help:
			h=focus_item==traits.lesson.size()+nx
		if h or on:
			skew(x-12,y-5,410,73,TAR if on else Color("#eddabc"),10,-3)
		else:
			pen(Vector2(x,y+66),Vector2(x+388,y+60),Color(INK,0.26),1)
		# Punch mark.
		if on:
			blob(Vector2(x+25,y+30),15,ink(k))
			center(str(new_habits.find(k)+1),Vector2(x+25,y+29),17,TAR,heavy)
		else:
			ring(Vector2(x+25,y+30),12,TAR,2.5)
		text_at(row[0],x+56,y-1,24,ink(k) if on else INK,heavy)
		text_at(row[1],x+56,y+32,19,MILK if on else INK,SANS)
		nx+=1
	var hover_t=hover_mood if hover_mood in traits.habits else (new_habits.back() if new_habits.size()>0 else "")
	if hover_t!="":
		para(traits.habits[hover_t][2],666,768,460,21,Color("#632629"),serif,32)
	btn("aboard",p.step,1227,765,289,77,new_habits.size()==2 and new_lesson!="",RED,MILK,31)
	close_x("castback",Vector2(60,54))

func cast_pick(id):
	var k=id.get_slice(".",1)
	if id.begins_with("lesson."):
		new_lesson=k
		fx("pick",0.47,0.92)
	if id.begins_with("habit."):
		if k in new_habits:
			new_habits.erase(k)
		else:
			if new_habits.size()==2:
				new_habits.pop_front()
			new_habits.append(k)
		fx("pick",0.6,1.15)
	if id=="aboard":
		start_story()
	if id=="castback":
		swap("title")

func open_modal(id,parent=""):
	options_parent=parent
	modal=id
	options_t=0
	pick_slot=-1
	focus_item=0
	held=false
	pressed_id=""
	fx("page",0.27,0.96)

func main_pick(k):
	match k:
		"continue":
			restore(0)
		"new":
			if seen_slots.has(0):
				decision_next="new"
				open_modal("prompt")
			else:
				begin_cast()
		"load":
			file_mode="read"
			open_modal("files")
		"settings":
			open_modal("settings")
		"quit":
			quit_game()

func modal_bg(title):
	box(0,0,1600,900,Color(TAR,0.74))
	skew(310,67,1030,780,RED,70,-24)
	skew(310,51,996,791,MILK,49,-14)
	pen(Vector2(381,197),Vector2(1226,184),TAR,4)
	text_at(title,423,88,61,TAR,BRUSH)
	close_x("back",Vector2(1226,119))

func pause_draw():
	var p=book_ui
	box(0,0,1600,900,Color(TAR,0.75))
	quad(Vector2(0,0),Vector2(594,0),Vector2(397,900),Vector2(0,900),MILK)
	quad(Vector2(605,0),Vector2(611,0),Vector2(414,900),Vector2(401,900),RED)
	text_at(p.more.pause,93,137,53,TAR,BRUSH)
	modal_items=["resume","write","read","help","settings","home"]
	for i in range(modal_items.size()):
		var on=hot("pause."+modal_items[i],Rect2(93,291+i*73,275,63))
		if on or (pad_help and focus_item==i):
			skew(100,317+i*73,tw(p.pause[i],30,heavy)+26,22,RED,5,-7)
		text_at(p.pause[i],113,294+i*73,30,TAR,heavy)
	close_x()

func pause_pick(k):
	match k:
		"resume":modal=""
		"home":
			save_to()
			modal=""
			swap("title")
			track=""
			reset_motion()
		"write","read":
			file_mode=k
			open_modal("files","pause")
		"settings","help":
			open_modal(k,"pause")

func files_draw():
	var edit=file_mode=="write"
	modal_bg(book_ui.pause[1 if edit else 2])
	var p=book_ui
	for i in range(4):
		var enabled= (i!=0 if edit else seen_slots.has(i))
		var yy=230+i*134
		var on=enabled and hot("slot."+str(i),Rect2(409,yy-6,813,116))
		if on:
			skew(389,yy-4,814,114,TAR,12,-5)
		if not on:lay("37",Rect2(330,yy+21,57,79))
		var fg= (MILK if on else (TAR if enabled else Color("#977e6d")))
		var label=p.save[0] if i==0 else p.more.slot+" "+str(i)
		text_at(label,425,yy+7,22,fg,heavy)
		if seen_slots.has(i):
			var q=seen_slots[i]
			text_at(q.date,424,yy+48,19,fg)
			text_at(p.acts[int(q.act)],717,yy+3,25,fg,heavy)
			var pose=traits.lesson[q.lesson][0]
			for h in q.habits:
				pose+="　"+traits.habits[h][0]
			text_at(pose,717,yy+45,20,fg)
			if on:
				chevron(Vector2(1143,yy+49),false,RED)
		else:
			text_at(p.save[1],717,yy+21,23,fg)
		if not on:
			pen(Vector2(409,yy+108),Vector2(1175,yy+103),Color(TAR,0.3),1.2)

func slot_pick(i):
	pick_slot=i
	if file_mode=="write" and not seen_slots.has(i):
		do_slot()
	else:
		modal="askfile"

func do_slot():
	if file_mode=="write":
		if save_to(pick_slot):
			toast(book_ui.more.written)
		modal="pause"
	else:
		restore(pick_slot)
		modal=""
	fx("pick",0.42)

func question_draw():
	var p=book_ui
	box(0,0,1600,900,Color(TAR,0.80))
	skew(377,277,884,367,RED,25,-17)
	skew(349,257,890,350,MILK,33,-14)
	var body=p.more.again_title
	var small=p.more.again_body
	if modal=="askfile":
		body=p.save[4 if file_mode=="write" else 3]
		small=seen_slots.get(pick_slot,{}).get("date","")
	text_at(body,463,330,33,TAR,heavy)
	text_at(small,463,402,23,TAR)
	btn("confirm",p.save[5],475,494,245,62,true,RED,MILK)
	btn("cancel",p.save[6],795,494,245,62,true,INK,MILK)

func draw_help():
	modal_bg(book_ui.more.help)
	var y=226
	for row in book_ui.help:
		text_at(row[0],431,y,24,TAR,heavy)
		para(row[1],553,y,624,21,TAR,SANS,31)
		y+=114

func draw_settings():
	modal_bg(book_ui.options)
	var cfg=book_ui.config
	var keys=["score","sound","font","motion","full","hints","pace"]
	for j in range(keys.size()):
		var y=250+j*77
		var id=keys[j]
		var val=quality[id]
		text_at(cfg[j],436,y-19,25,TAR,heavy)
		if j<2:
			var p=Vector2(669+val*477,y)
			pen(Vector2(669,y),Vector2(1146,y),Color(TAR,0.3),5)
			pen(Vector2(669,y),p,TAR,6)
			blob(p,14,RED)
			hot("slider."+id,Rect2(645,y-27,527,54))
		else:
			var labels=cfg.slice(7,10) if j==2 else [cfg[11],cfg[10]]
			for i in range(labels.size()):
				var count=labels.size()
				var width=493.0/count
				var x=652+i*width
				var hh=hot("set."+id+"."+str(i),Rect2(x,y-27,width,54))
				var yes=int(val)==i
				if hh or yes:
					skew(x,y-23,width-7,46,RED if hh else INK,8,-2)
				center(labels[i],Vector2(x+width/2-3,y-3),23,MILK if hh or yes else TAR,heavy)

func settings_hit(id):
	var key=id.get_slice(".",1)
	var val=int(id.get_slice(".",2))
	quality[key]=val if key=="font" else bool(val)
	option_changed()
	fx("pick",0.38)

func slide_setting(x):
	if mouse_setting!="":
		quality[mouse_setting]=clampf((x-669.0)/477.0,0,1)

func overlay_draw():
	match modal:
		"pause":pause_draw()
		"settings":draw_settings()
		"help":draw_help()
		"files":files_draw()
		"prompt","askfile":question_draw()
		"mind":mind_skin()
		"log":draw_log()

func back_menu():
	match modal:
		"settings","files","help":modal=options_parent
		"askfile":modal="files"
		"log":
			modal="mind" if excerpt!="" else ""
			excerpt=""
		"mind":
			if past_ideas:
				past_ideas=false
				return
			held_card=""
			modal=""
			save_to()
		_:modal=""
	pick_slot=-1
	pressed_id=""
	focus_item=0
	held=false

func overlay_pick(id):
	if id in ["back","cancel","back_quote"]:
		back_menu()
	elif id.begins_with("pause."):
		pause_pick(id.get_slice(".",1))
	elif id.begins_with("slot."):
		slot_pick(int(id.get_slice(".",1)))
	elif id.begins_with("set."):
		settings_hit(id)
	elif id=="confirm":
		if modal=="askfile":
			do_slot()
		else:
			begin_cast()
	elif modal=="mind":
		mind_hit(id)
	elif modal=="log":
		if id=="older" or id=="newer":
			move_log(id=="older")

func draw_finish():
	blit("deep",PAGE)
	box(0,0,1600,900,Color(TAR,0.43))
	quad(Vector2(0,0),Vector2(951,0),Vector2(670,900),Vector2(0,900),TAR)
	pen(Vector2(972,0),Vector2(698,902),RED,9)
	portrait("he",1224,64+sin(tick)*3,969)
	ribbon(Vector2(554,959),Vector2(1654,670),Vector2(801,493),Vector2(1298,967),17,3)
	text_at(book_ui.part,100,113,27,GOLD,heavy)
	text_at(book_ui.folio,95,185,106,MILK,BRUSH)
	text_at(book_ui.ends.get(g.ending,""),106,358,38,RICE,heavy)
	para(g.note,105,454,567,26,MILK)
	link("epilogue",book_ui.recall[0],110,627,25,MILK)
	if not g.get("reserve",{}).is_empty():
		link("rewind",book_ui.recall[1],332,627,25,MILK)
	link("credits",book_ui.more.end,110,747,31,GOLD)
