extends "res://code/case.gd"

const PROBE = ["tape","lift","water"]
const FINAL_TEST = ["cross","splice","returning"]
const Catalog=preload("res://code/catalog.gd")
var check_job=""
var check_out=""
var sim=null
var initialized=false
var stale_hover=Vector2(-210,-110)
var initial_window=""
var paused_by_focus=false
var last_cursor=""

func _ready():
	randomize()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for arg in OS.get_cmdline_user_args():
		if OS.has_feature("editor") and arg.begins_with("--test="):
			check_job=arg.trim_prefix("--test=")
			debug_run=true
		if OS.has_feature("editor") and arg.begins_with("--out="):
			check_out=arg.trim_prefix("--out=")
	quiet=debug_run
	get_tree().auto_accept_quit=false
	Engine.max_fps=100 if not debug_run else 60
	load_core()
	if warnings.is_empty():
		load_script()
		make_mind()
	if warnings.is_empty():
		Catalog.inspect(self)
	if not warnings.is_empty():
		swap("error")
	initialized=true
	if "--check-book" in OS.get_cmdline_user_args():
		check_package.call_deferred()
		return
	if debug_run:
		while not loaded_ready:
			finish_ink()
		var script=load("res://check/play.gd")
		if script!=null:
			sim=script.new()
			sim.call_deferred("run",self,check_job,check_out)

func check_package():
	# Packaging smoke test. No user progress is changed.
	set_process_input(false)
	while not loaded_ready:
		await get_tree().process_frame
	print("BOOK CHECK ",nodes.size()," scenes / ",imgs.size()," images / ",tunes.size()+soundbank.size()," tracks / ",warnings.size()," issues")
	quit_game(0 if warnings.is_empty() else 1)

func play(id):
	held=false
	pressed_id=""
	match id:
		"mic","angle","ticket","matchstub","film","edit","cord","gesture":start_case(id)
		"fold":begin_fold()
		"cups":begin_cups()
		"leave":begin_leave()
		"knocks":
			swap("knocks")
			g.other.silent=0
			g.other.ring=0
			display_base="knocks"
			save_to()
		"tape","lift","water":setup_probe(id)
		"cross","splice","returning":begin_test(id)
		_:warn_data("无此动作 "+id)

func on_restore():
	drop_case()
	focus_time=0
	if mode=="talk":
		seek(true)
	elif mode=="fold":
		begin_fold(true)
	elif mode=="cups":
		begin_cups(true)
	elif mode=="leave":
		begin_leave(true)
	elif mode in CASE_TOOLS:
		start_case(mode,true)
	elif mode in PROBE:
		setup_probe(mode,true)
	elif mode in FINAL_TEST:
		begin_test(mode,true)

func flush_progress():
	if not initialized or debug_run:
		return
	save_to()
	write_cfg("options.json",quality)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and initialized and not debug_run:
		stop_drag()
		show_hot=false
		if mode not in ["title","error","casting"]:
			flush_progress()
	elif what==NOTIFICATION_WM_MOUSE_EXIT and not held:
		cursor=Vector2(-100,-100)

func _process(dt):
	if not initialized:
		return
	if not loaded_ready:
		finish_ink()
		if not warnings.is_empty() and mode!="error":
			swap("error")
	if not debug_run:
		cursor=get_global_mouse_position()
	if alias_box!=null:
		alias_box.visible=mode=="ticket" and modal==""
	var d=minf(0.048,dt)
	time+=d
	msg_time-=d
	boot+=d
	if modal=="" and mode not in ["title","casting","error","finish"]:
		live_time+=d
		if live_time-last_save>30:
			flush_progress()
			last_save=live_time
	if quality.motion:
		tick+=d
	mix(d)
	cut-=d
	transition-=d
	if modal!="":
		options_t+=d
		if modal=="settings":
			slide_setting(cursor.x)
		if modal=="mind":
			mind_t+=d
			slot_heat+=d
			if held_card!="":
				card_delta=cursor-press_at
				landed=card_under(cursor,held_card)
	elif not end_instant:
		page_time+=d
		match mode:
			"stage":world_time(d)
			"talk":tick_talk(d)
			"mic","angle","ticket","matchstub","film","edit","cord","gesture":case_tick(d)
			"tape":play_tape(d)
			"lift":
				stage_lift=lerpf(stage_lift,lift_aim(),1-exp(-d*10))
				if absf(stage_lift-lift_aim())<0.02:
					stage_lift=lift_aim()
			"water":water_tick(d)
			"cups":
				reading_at+=d
				var to_x=clampf((cursor.x-800)*0.18,-104,104) if quality.motion else 0.0
				offer_dx=lerpf(offer_dx,to_x,1-exp(-10.0*d))
			"fold":crease_tick(d)
			"leave":shift_tick(d)
			"splice","returning":
				if big_drag and held:
					plug_tip=cursor
			"casting":
				if pad_help:
					hover_mood=cast_keys()[focus_item].get_slice(".",1)
				else:
					hover_mood=over_id.get_slice(".",1) if over_id.begins_with("habit.") or over_id.begins_with("lesson.") else ""
	queue_redraw()

func scene_ink(id,active):
	match id:
		"stage","":world(active)
		"mic","angle","ticket","matchstub","film","edit","cord","gesture":draw_case(id,active)
		"knocks":draw_knocks(active)
		"fold":draw_fold(active)
		"cups":draw_cups(active)
		"leave":draw_leave(active)
		"prologue","borrowed_voice","old_trick","price","chairfall","ledger","torn","fit","selfie","glassbox","below_table","seats","aisle","projection","family","second_print","balcony","playbill":draw_tableau(id)
		"tape":draw_tape(active)
		"lift":draw_scale(active)
		"water":draw_water(active)
		"abyss":draw_abyss()
		"cross":draw_cross(active)
		"splice":draw_splice(active)
		"returning":draw_return(active)
		_:world(false)

func _draw():
	if not initialized:
		return
	if debug_run and mode=="poses" and sim!=null:
		sim.audit.paint()
		return
	regions.clear()
	var unobstructed=modal==""
	match mode:
		"error":
			box(0,0,1600,900,TAR)
			center("有些游戏文件没能读到。",Vector2(800,392),37,MILK,heavy)
			center("请完整解压游戏，把 book 文件夹和 TableNine.exe 放在一起。",Vector2(800,479),25,NOTE)
		"title":title_ink()
		"casting":casting()
		"finish":draw_finish()
		"talk":
			scene_ink(display_base,false)
			talk_skin()
			icons(false)
		_:
			scene_ink(mode,unobstructed)
			if mode=="stage":
				icons(true)
	if modal!="":
		regions.clear()
		overlay_draw()
	if msg_time>0:
		if mode=="stage" or mode=="talk":
			bubble(status_msg,Vector2(136,61),MILK,false)
		elif status_msg!=book_ui.more.written:
			bubble(status_msg,Vector2(800,760),MILK,false)
	if cut>0:
		box(0,0,1600,900,Color(TAR,clampf(cut*5,0,1)))
	over_id=touched(cursor)
	if not debug_run:
		var icon_type=Input.CURSOR_ARROW
		if over_id!="":
			icon_type=Input.CURSOR_POINTING_HAND
		if held_card!="" or reel_drag or case_held!="" or big_drag or mouse_setting!="" or move_lens or carbon_grab>=0:
			icon_type=Input.CURSOR_DRAG
		elif mode=="stage" and over_id=="" and modal=="":
			icon_type=Input.CURSOR_ARROW
		elif mode=="water" and over_id=="lens":
			icon_type=Input.CURSOR_CROSS
		Input.set_default_cursor_shape(icon_type)

func stop_drag():
	held=false
	carbon_grab=-1.0
	paper_hold=-1
	held_card=""
	big_drag=false
	move_lens=false
	cancel_case_drag()
	reel_drag=false
	mouse_setting=""
	pressed_id=""

func _input(ev):
	if not initialized or (debug_run and ev.device!=77):
		return
	if ev is InputEventKey:
		if alias_box!=null and mode=="ticket" and modal=="" and alias_box.has_focus():
			if ev.pressed and ev.keycode==KEY_ESCAPE:
				alias_box.release_focus()
				get_viewport().set_input_as_handled()
			return
		if ev.keycode==KEY_SPACE:
			show_hot=ev.pressed and modal==""
		if ev.pressed and not ev.echo:
			pad_help=true
			keyboard(ev.keycode)
		return
	if ev is InputEventMouseMotion:
		if debug_run:
			cursor=ev.position
		if ev.relative.length_squared()>0.02:
			pad_help=false
	elif ev is InputEventMouseButton:
		pad_help=false
		var p=ev.position
		cursor=p
		if ev.button_index==MOUSE_BUTTON_LEFT:
			if ev.pressed:
				pointer_down(p)
			else:
				pointer_up(p)
		elif ev.pressed and ev.button_index==MOUSE_BUTTON_RIGHT:
			escape()
		elif ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			wheel(ev.button_index==MOUSE_BUTTON_WHEEL_UP)

func pointer_down(p):
	if not PAGE.has_point(p):
		return
	cursor=p
	press_at=p
	pressed_id=touched(p)
	held=true
	match modal:
		"mind":
			if pressed_id.begins_with("card."):
				start_card(pressed_id.get_slice(".",1))
		"settings":
			if pressed_id.begins_with("slider."):
				mouse_setting=pressed_id.get_slice(".",1)
				slide_setting(p.x)
		"":
			if mode in CASE_TOOLS:
				case_down(pressed_id,p)
				return
			match pressed_id:
				"fold.0","fold.1":
					press_paper(int(pressed_id.get_slice(".",1)),p)
				"carbon":shift_down()
				"scrub":
					reel_drag=true
					tape_scrub(p.x)
				"lens":
					move_lens=true
					point_lens(p)
				"plug":
					big_drag=true
					plug_tip=p

func pointer_up(p):
	if not held:
		return
	cursor=p
	held=false
	var id=pressed_id
	pressed_id=""
	if carbon_grab>=0:
		shift_release()
		return
	if held_card!="":
		card_delta=cursor-press_at
		release_card()
		return
	if mouse_setting!="":
		slide_setting(cursor.x)
		mouse_setting=""
		option_changed()
		return
	if case_held!="" and modal=="":
		case_release(id,p)
		return
	if paper_hold>=0:
		release_paper(p)
		return
	if big_drag:
		release_test()
		return
	if reel_drag:
		tape_scrub(p.x)
		reel_drag=false
		return
	if move_lens:
		point_lens(p)
		move_lens=false
		return
	if not PAGE.has_point(p) or (touched(p)!=id and p.distance_to(press_at)>10):
		return
	dispatch(id,p)

func dispatch(id,p=Vector2(800,450)):
	if modal!="":
		overlay_pick(id)
		return
	if mode=="talk" and id=="" and not PAGE.has_point(p):
		return
	if id.begins_with("hud."):
		match id:
			"hud.log":open_log()
			"hud.mind":open_mind()
			"hud.pause":open_modal("pause")
		return
	match mode:
		"title":
			if id.begins_with("main."):
				main_pick(id.get_slice(".",1))
		"casting":cast_pick(id)
		"stage":start_walk(id,p)
		"talk":handle_talk(id)
		"mic","angle","ticket","matchstub","film","edit","cord","gesture":case_pick(id)
		"knocks":knock_press(id)
		"cups":offer_pick(id)
		"leave":leave_pick(id)
		"fold":
			if id=="hold_light":
				inspect_paper()
		"water","tape","lift":
			match id:
				"putback":leave_probe()
				"preview":preview_tape()
				"keep":commit_tape()
				"release":commit_lift()
				"tug":commit_water()
				_:
					if id.begins_with("dish."):
						add_ware(int(id.get_slice(".",1)))
		"cross","splice","returning":
			if id.begins_with("tip."):
				test_item(int(id.get_slice(".",1)))
			if id=="do_test":
				launch_test()
		"finish":
			if id=="credits":
				save_to()
				swap("title")
				track=""
			elif id=="epilogue":
				open_log()
			elif id=="rewind" and not g.get("reserve",{}).is_empty():
				seen_slots[4]=g.reserve
				restore(4)
				seen_slots.erase(4)

func escape():
	stop_drag()
	if modal!="":
		back_menu()
		return
	match mode:
		"title":pass
		"error":quit_game()
		"casting":swap("title")
		"tape","water","lift":leave_probe()
		"finish":
			swap("title")
			track=""
		_:open_modal("pause")

func keyboard(key):
	if key==KEY_F11:
		quality.full=not quality.full
		option_changed()
		return
	if key==KEY_ESCAPE:
		escape()
		return
	var up=key in [KEY_UP,KEY_W]
	var down=key in [KEY_DOWN,KEY_S]
	var yes=key in [KEY_ENTER,KEY_KP_ENTER]
	var dx=-1 if key==KEY_LEFT else (1 if key==KEY_RIGHT else 0)
	var dy=-1 if up else (1 if down else 0)
	if modal!="":
		if modal=="mind" and key==KEY_TAB or modal=="log" and key==KEY_J:
			back_menu()
		elif modal=="pause" and modal_items.size()>0:
			focus_item=wrapi(focus_item+dy,0,modal_items.size())
			if yes:
				pause_pick(modal_items[focus_item])
		elif modal=="log" and dy!=0:
			move_log(up)
		elif modal=="mind" and dx!=0:
			mind_hit("shelf.prev" if dx<0 else "shelf.next")
		elif modal in ["prompt","askfile"]:
			if yes and focus_item==1:overlay_pick("confirm")
			elif yes:back_menu()
			elif dx or dy:focus_item=1-focus_item
		return
	if key==KEY_J and mode in ["stage","talk","finish"]:
		open_log()
		return
	match mode:
		"title":
			if main_items.size()>0:
				focus_item=wrapi(focus_item+dy,0,main_items.size())
				if yes:
					main_pick(main_items[focus_item][0])
		"casting":
			if dx or dy:
				focus_item=wrapi(focus_item+dx+dy,0,cast_keys().size())
			if yes or key==KEY_SPACE:
				var k=cast_keys()[focus_item]
				cast_pick(k)
				if k.begins_with("lesson."):
					focus_item=traits.lesson.size()
				elif k.begins_with("habit.") and new_habits.size()==2 and new_lesson!="":
					focus_item=cast_keys().size()-1
		"mic","angle","ticket","matchstub","film","edit","cord","gesture":
			case_key(key,dx,dy,yes)
		"talk":
			if decisions.size()>0 and dy!=0:
				focus_item=wrapi(focus_item+dy,0,decisions.size())
				reveal=10000
			if yes or key==KEY_SPACE:
				if reveal<says.body.length():
					reveal=10000
				elif decisions.size()==0:
					advance()
				elif yes:
					advance(focus_item)
		"stage":
			if key==KEY_TAB:
				open_mind()
			elif key in [KEY_UP,KEY_DOWN] and not targets.is_empty():
				cycle_near(dy)
			elif yes or key==KEY_E:
				stage_focus()
		"knocks":
			if dx:
				knock_press("mute" if dx<0 else "noisy")
			if yes:
				knock_press("ask")
		"cups":
			cup_key(dx,yes)
		"leave":
			leave_key(dx,dy,key,yes)
		"fold":
			if dx:
				press_paper(0 if dx<0 else 1,cursor)
				release_paper(cursor)
			if yes:
				inspect_paper()
		"tape":
			if dx:
				tape_scrub(802+1932*(shift+dx*0.018))
			if key==KEY_SPACE:
				preview_tape()
			if yes:
				commit_tape()
		"water":
			if dx or dy:
				point_lens(lens_to+Vector2(dx,dy)*79)
			if yes:
				commit_water()
		"lift":
			if key>=KEY_1 and key<=KEY_3:
				add_ware(key-KEY_1)
			if yes:
				commit_lift()
		"splice","cross","returning":
			if dx or dy:
				test_item(wrapi(commit_item+dx+dy,0,3))
			if yes:
				launch_test()
		"finish":
			if yes:
				dispatch("credits")

func wheel(up):
	if modal=="log":
		move_log(up)
	elif modal=="mind":
		mind_hit("shelf.prev" if up else "shelf.next")
	elif modal=="":
		if mode=="talk" and up:
			open_log()
