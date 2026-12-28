extends "res://src/pages.gd"
var test_runner
var font_ready=false
var code_names={}
var main_keys={}
var ready_draw=false
var last_cursor=false
var faulted=false
var order=[]
var show_hint=.0
var pressed_time=.0
var editor_layer
var overlay_block=false

func _ready():
	get_tree().auto_accept_quit=false
	var args=OS.get_cmdline_user_args()
	dev_mode=OS.has_feature("editor") and args.size()>=3 and args[0]=="--test"
	if args.size()==1 and args[0]=="--check-book":
		release_test=true
		dev_mode=true
		args=PackedStringArray(["--test","packaged","user://rep-packaged"])
	if dev_mode:
		store_path="user://rep-"+args[1]
		if not DirAccess.dir_exists_absolute(store_path):DirAccess.make_dir_recursive_absolute(store_path)
	if not dev_mode:fit_desktop()
	prepare_pen()
	font_ready=true
	base=OS.get_executable_path().get_base_dir().path_join("Book") if OS.has_feature("template") else ProjectSettings.globalize_path("res://Book")
	if dev_mode and args[1]=="edit":
		var sandbox=args[2].path_join("Book").simplify_path()
		if not DirAccess.dir_exists_absolute(sandbox) or base.to_lower().simplify_path()==sandbox.to_lower() or not sandbox.replace("\\","/").ends_with("dev/edit/Book"):
			printerr("ERROR: TEST requires dev/edit/Book")
			get_tree().quit(1)
			return
		base=sandbox
	add_child(mixer)
	if not read_edition(false):
		push_warning(str(fault_list))
		faulted=true
		if dev_mode:
			printerr("ERROR: TEST failed to open Book")
			get_tree().quit(3)
	else:
		if dev_mode:
			var runner=load("res://tests/tour.gd")
			test_runner=runner.new()
			add_child(test_runner)
			test_runner.run(self,args)
	set_process(true)
	queue_redraw()

func read_edition(replace=true):
	var b=Edition.new()
	if not b.load_issue(base,book if replace else null):
		fault_list=b.faults
		return false
	if replace and not can_bind(b):
		fault_list=[ui("我现在走到的场景或对白不见了。请换到别处再试一次。")]
		return false
	return install_book(b)

func can_bind(b):
	if mode!="play":return true
	if not b.data.rooms.has(room):return false
	if segment!="" and not b.text.has(segment):return false
	if segment!="" and book!=null:
		var old=book.text[segment]
		var new_rows=b.text[segment]
		if new_rows.size()!=old.size():return false
		for i in old.size():
			if old[i].part[0]!=new_rows[i].part[0] or old[i].test!=new_rows[i].test:return false
	return true

func install_book(b):
	var first=book==null
	bind_issue(b)
	if first:
		read_options()
		refresh_step()
		get_save_names()
		if dev_mode:snaps={}
		if opt.full==1 and not dev_mode:apply_display()
	else:
		refresh_step()
		if table_mode:list_talk()
		if act=="foley":count_tapes()
	build_dolls()
	if not b.faults.is_empty():
		fault_list=b.faults
		return false
	mixer.setup(score,opt,base)
	key_index()
	mix_room()
	fault_list=[]
	faulted=false
	return true

func reload_book():
	var ok=read_edition(true)
	if ok:
		if pane=="error":panel_close()
		sync_talk()
		toast(ui("图片和文字已更新。"),3.)
	elif book!=null and pane!="error":panel_open("error")
	empty_input()

func sync_talk():
	# Only the current bubble is live. Older lines keep what the player saw,
	# including whichever job and destination were true when it was spoken.
	if not say.is_empty() and book.text.has(say.block):
		var k=int(say.index)
		if k>=0 and k<book.text[say.block].size():
			var u=book.text[say.block][k]
			if u.part[0].trim_suffix("2").trim_suffix("3")==say.who:
				say.text=text_format(u.part[1])
				if not logbook.is_empty():
					var last=logbook.back()
					if last.block==say.block and int(last.index)==k and last.who==say.who:
						last.text=say.text
	if not picks.is_empty() and book.text.has(segment):
		for row in picks:
			var i=int(row.at)
			if i>=0 and i<book.text[segment].size() and book.text[segment][i].part[0]==">":
				var p=book.text[segment][i].part
				row.text=text_format(p[1])
				row.to=p[2]
				row.style=p[3] if p.size()>3 else ""
	cache_id=""

func cancel_gesture():
	# A released button can be delivered to another window. Never keep
	# a prop attached to the pointer, or stale keyboard input, on focus loss.
	press_id=""
	finger=false
	dragged=false
	pickup=-1
	over_box=-1
	pull_id=""
	pointer_member=-1
	calls_drag=-1
	calls_to=-1
	drawer_start=-1
	if editor_on and editor_layer:editor_layer.capture=""

func restore(d):
	super.restore(d)
	cancel_gesture()
	booth_light=.0
	calls_sync=-1
	scuff_t=-1.
	heel_time=.0
	nav_buffer=.0
	gazing=""
	fade_time=.0
	last_space={}
	trace_space={}
	prior_face=face
	idle_for=.0
	cache_id=""
	selected_leaf={}
	if table_mode:list_talk()
	if act=="foley":
		count_tapes()
		watch_c=int(task.event)
	if dialog() and d.has("layout") and d.layout!=story_layout():
		finish_chat()
		toast(ui("changed"),5.)
	else:sync_talk()

func key_index():
	code_names={}
	main_keys={}
	for fn in cfg.keys:
		main_keys[fn]=cfg.keys[fn][0]
		for k in cfg.keys[fn]:
			var code=OS.find_keycode_from_string(k)
			if code!=KEY_NONE:code_names[code]=fn
	code_names[KEY_SPACE]="accept"
	code_names[KEY_KP_ENTER]="interact"
	code_names[KEY_ESCAPE]="back"

# Never rescale the virtual page. Leave room for the taskbar and the title bar.
func size_for_work_area(preferred:Vector2i,usable:Vector2i)->Vector2i:
	var fit=mini((usable.x-32)/16,(usable.y-68)/9)
	if fit<1 or (preferred.x<=usable.x-32 and preferred.y<=usable.y-68):return preferred
	return Vector2i(16,9)*fit

func fit_desktop():
	if DisplayServer.get_name()=="headless" or DisplayServer.window_get_mode()!=DisplayServer.WINDOW_MODE_WINDOWED:return
	if get_window().is_embedded():return
	var usable=DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var before=DisplayServer.window_get_size()
	var after=size_for_work_area(before,usable.size)
	if after==before:return
	DisplayServer.window_set_size(after)
	DisplayServer.window_set_position(usable.position+(usable.size-after)/2+Vector2i(0,15))

func apply_display():
	if dev_mode:return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if opt.full else DisplayServer.WINDOW_MODE_WINDOWED)
	if not opt.full:fit_desktop.call_deferred()

func _notification(n):
	if n==NOTIFICATION_WM_CLOSE_REQUEST:
		exit_game()
		return
	if n==NOTIFICATION_APPLICATION_FOCUS_OUT:
		arrow_keys.clear()
		cancel_gesture()
		hold_list=.0
		if dev_mode:return
		if mode=="play" and not editor_on and pane=="":panel_open("pause")

func exit_game():
	if closed:return
	if editor_on and editor_layer:
		if editor_layer.dirty():
			editor_layer.quit_requested=true
			editor_layer.close()
			queue_redraw()
			return
		editor_layer.close(true)
	closed=true
	mixer.shutdown()
	if not dev_mode:
		if mode=="play":save("now",true)
		if book!=null:write_file(save_name("options"),JSON.stringify(opt))
	# Let the audio server finish detaching native voices before the scene tree ends.
	if not dev_mode:
		await get_tree().create_timer(.23,true,false,true).timeout
	get_tree().quit()

func _process(dt):
	frame_nr+=1
	if not font_ready or faulted:return
	var elapsed=minf(dt,.10)
	tick+=elapsed
	pressed_time+=elapsed
	if not editor_on:
		alert_time=maxf(.0,alert_time-elapsed)
		wait_tick(elapsed)
		if pane=="":fade_time=maxf(.0,fade_time-elapsed)
		if mode=="play" and pane=="":
			var steps=maxi(1,ceili(elapsed*120.-.000001))
			for j in steps:motor(elapsed/steps)
			if not dialog():
				if act=="walktest":
					for j in steps:tick_bench(elapsed/steps)
				else:tick_bench(elapsed)
	mixer.mix(elapsed,pane!="" or editor_on,dialog() or act=="foley")
	queue_redraw()

func base_page():
	record_space()
	match mode:
		"home":draw_home()
		"end":draw_final()
		"play":
			if not table_mode and act=="":scenery(room)
			else:draw_bench()
			if vignette!="" and book.data.art.has(vignette):art(vignette,FULL)
			soft_change()
			if dialog():draw_chat()
			elif not table_mode and act=="":street_hud()

func error_view():
	slab(FULL,INK)
	label("有一处内容没读进来",115,139,42,GOLD,1)
	block("\n".join(fault_list.slice(0,7)),Rect2(120,205,1360,415),27,PAPER)
	label("请检查游戏旁边的 Book 文件夹。改好按 F6。",120,693,24,PAPER)
	key_button("quit","退出游戏",Rect2(121,735,192,62))

func _draw():
	if not font_ready:return
	state()
	hot=[]
	meet_zone={}
	safe_ink=[]
	ui_touched=false
	if faulted:
		error_view()
		return
	drawer_active=pane!="" or editor_on
	base_page()
	state()
	drawer_active=editor_on
	if pane!="":draw_pane()
	drawer_active=false
	if alert_time>.0 and not editor_on:
		var w=minf(1300.,text_w(alert_text,23,2)+100.)
		var r=Rect2(800-w*.5,735,w,64)
		if pane!="":r.position.y=816
		elif mode=="play" and not dialog() and act=="":r.position.y=177
		slab(r,INK,PAPER,2.2,14.)
		label(alert_text,800,r.position.y+41,23,GOLD,2,.5,w-41)
	if editor_on and editor_layer:editor_layer.draw_layer()
	over=hit(mouse)
	var cursor=over!="" and not over in ["walk","forward","ignore"]
	if cursor!=last_cursor:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if cursor else Input.CURSOR_ARROW)
		last_cursor=cursor
	if dev_mode and test_runner:test_runner.draw_study()
	ready_draw=true

func choose_focus(dir):
	var list=[]
	for z in hot:
		if z[2] and not z[0] in list:list.append(z[0])
	if list.is_empty():return
	var i=list.find(focus)
	focus=list[wrapi(i+dir if i>=0 else 0 if dir>0 else -1,0,list.size())]

func keycode(k,press,echo=false,shift=false):
	var name=code_names.get(k,"")
	if not press:
		if name in arrow_keys:arrow_keys.erase(name)
		if name=="nearby":hold_list=.0
		return
	if echo and (pane=="" and act=="" or not name in ["up","down","previous","forward"]):return
	if name=="reload" or k==KEY_F6:
		if editor_on:editor_layer.note="请先退出编辑，然后按 F6 重新读取。"
		else:reload_book()
		return
	if faulted:
		if k==KEY_ESCAPE:exit_game()
		return
	if name=="fullscreen":
		opt.full=1-opt.full
		apply_display()
		return
	if name=="editor" or k==KEY_F10:
		author_mode()
		return
	if editor_on:
		if editor_layer:editor_layer.key(k,name)
		return
	if not ready_draw or ui_touched:return
	var num=-1
	if k>=KEY_1 and k<=KEY_9:num=k-KEY_1
	elif k>=KEY_KP_1 and k<=KEY_KP_9:num=k-KEY_KP_1
	if name=="back":back();return
	if name=="save" and mode=="play":save("now");return
	if name=="read" and pane=="" and mode!="end":panel_open("files");return
	if name=="review" and mode=="play" and pane in ["","review","notes"]:
		if pane=="review":panel_close()
		else:panel_open("review")
		return
	if pane=="" and mode=="play" and name=="tips":panel_open("tips");return
	var accept=name in ["interact","accept"]
	if pane!="":
		if name==pane or (name=="nearby" and pane=="map" and shift):panel_close();return
		if name in ["previous","forward"] and pane in ["review","notes","files","tips","credits"]:
			handle_pane("prev" if name=="previous" else "next")
			return
		if accept and focus!="":activate(focus);return
		if name in ["previous","up","forward","down","nearby"]:choose_focus(-1 if name in ["previous","up"] or shift else 1)
		if name=="travel" and pane in ["plan","map"]:activate("travel")
		if name=="tips" and pane=="plan":panel_open("tips")
		if name=="map" and pane=="plan" and has("case"):panel_open("map")
		return
	if mode=="play" and not is_busy():
		if name in ["previous","up","forward","down"]:
			arrow_keys[name]=true
			nav_buffer=.0
		elif accept:interact()
		elif name=="travel":follow_note()
		elif name=="nearby":hold_list=30.
		elif name in ["map","notes","meet"]:activate("sit" if name=="meet" else name)
		return
	if mode=="play" and dialog():
		if num>=0:pick_one(num);return
		if name in ["up","down","nearby","previous","forward"] and not picks.is_empty():
			var n=int(focus.get_slice(":",1)) if focus.begins_with("pick:") else -1
			var dir=-1 if name in ["up","previous"] or shift else 1
			focus="pick:"+str(wrapi(n+dir if n>=0 else 0 if dir>0 else -1,0,picks.size()))
			return
		if accept:forward_line()
		return
	if mode=="play" and handle_bench("key:"+name):return
	if name in ["up","previous","nearby","down","forward"]:choose_focus(-1 if name in ["up","previous"] or shift else 1)
	if accept:
		if focus!="":activate(focus)
		elif mode=="home":activate("start" if latest()=="" else "resume")
		elif mode=="end":activate("end:next")

func back():
	if editor_on:
		author_mode()
		return
	if pane!="":panel_close()
	elif mode=="play":
		if dialog():panel_open("pause")
		elif act!="":handle_bench("close")
		elif table_mode:leave_table()
		else:panel_open("pause")
	elif mode=="end":return_home()
	else:panel_open("quit")


func _input(event):
	if closed:return
	if event is InputEventKey:
		if editor_on and editor_layer:
			if event.pressed and not event.echo:
				if event.ctrl_pressed and event.keycode==KEY_S:
					editor_layer.command("save")
					get_viewport().set_input_as_handled()
					return
				if event.keycode in [KEY_ESCAPE,KEY_F10]:
					if editor_layer.confirm:editor_layer.cancel_leave()
					else:editor_layer.close()
					get_viewport().set_input_as_handled()
					return
			if editor_layer.writing():return
		keycode(event.keycode if event.keycode!=KEY_NONE else event.physical_keycode,event.pressed,event.echo,event.shift_pressed)
		return
	if event is InputEventMouseMotion:
		if (event.position-mouse).length()>1.0:focus=""
		mouse=event.position
		if finger:
			if editor_on and editor_layer:editor_layer.drag(mouse,1)
			elif mode=="play" and pane=="" and (act!="" or table_mode):drag_act(mouse,1)
	if not event is InputEventMouseButton:return
	if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		if editor_on or faulted:return
		back();return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
		if pane!="" and not editor_on:handle_pane("prev" if event.button_index==MOUSE_BUTTON_WHEEL_UP else "next")
		elif mode=="play" and not editor_on and event.button_index==MOUSE_BUTTON_WHEEL_UP and not logbook.is_empty():panel_open("review")
		return
	if event.button_index!=MOUSE_BUTTON_LEFT:return
	mouse=event.position
	finger=event.pressed
	focus=""
	if ui_touched and not editor_on:
		press_id=""
		return
	if finger:
		press_point=mouse
		press_id=hit(mouse)
		pressed_time=.0
		if editor_on and editor_layer:editor_layer.drag(mouse,0)
		elif pane=="" and mode=="play" and (act!="" or table_mode):drag_act(mouse,0)
	else:
		var was=press_id
		if editor_on and editor_layer:
			editor_layer.drag(mouse,2)
			if was!="" and was==hit(mouse) and press_point.distance_to(mouse)<12.:editor_layer.activate(was)
		else:
			if pane=="" and mode=="play" and (act!="" or table_mode):drag_act(mouse,2)
			if was!="" and was==hit(mouse) and press_point.distance_to(mouse)<24.:activate(was)
		press_id=""

func activate(id):
	if id=="" or id=="ignore":return
	if faulted and id=="quit":exit_game();return
	focus=""
	if pane!="":
		handle_pane(id)
		return
	match id:
		"start":
			if latest()=="":new_game()
			else:panel_open("new")
		"resume":read_slot(latest())
		"quit","files","options","pause","review","map","credits","notes","tips","plan":
			if id=="map" and not has("case"):panel_open("plan")
			else:panel_open(id)
		"auto":
			opt.auto=1-opt.auto
			readgo=maxf(readgo,2.6)
		"forward":forward_line()
		"sit":
			if has("case"):launch("table")
			else:toast(ui("seatLater"))
		"travel":follow_note()
		"walk":go_point(mouse)
		"back":back()
		_:
			var a=id.get_slice(":",0)
			var b=id.get_slice(":",1)
			match a:
				"pick":pick_one(int(b))
				"touch":go_to(spot_at(room,b))
				"door":exit_door(int(b))
				"end":handle_pane(id)
				_:handle_bench(id)
	ui_touched=true

func author_mode():
	cancel_gesture()
	if faulted or (pane=="error" and not editor_on):return
	if editor_on:
		editor_layer.close()
		return
	if not editor_layer:editor_layer=preload("res://src/author.gd").new(self)
	editor_layer.open()
