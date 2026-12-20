extends Node2D
## Scene coordinator. Drawing is handled in Screens/Arena and all combat in Duel.
const R=preload("res://scripts/rules.gd")
const Duel=preload("res://scripts/duel.gd")
const Defense=preload("res://scripts/defense.gd")
const School=preload("res://scripts/school.gd")
const Showcase=preload("res://scripts/showcase.gd")
const Brain=preload("res://scripts/bot.gd")
const Controls=preload("res://scripts/inputs.gd")
const Link=preload("res://scripts/link.gd")
const Roll=preload("res://scripts/rollback.gd")
const Sound=preload("res://scripts/sound.gd")
const Screens=preload("res://scripts/screens.gd")
const Effects=preload("res://scripts/effects.gd")

const MODES=["单人对战","同屏双人","好友联机","自由训练"]
const LEVELS=["轻松","标准","高手"]
const DUMMIES=["站立","站防","蹲防","中招后防御","跳跃","起身凹招","抢轻拳","反迸","拆投","实战","随机防御"]
const PAUSE=["继续对战","查看招式","重新开始","重选角色","按键设置","返回主菜单"]
const END=["再来一局","重选角色","返回主菜单"]
const NET_MODES=["联机大厅","创建直连","加入直连"]
const PREFS="user://settings.cfg"
var sim=Duel.new()
var school=School.new()
var input=Controls.new()
var net=Link.new()
var sound=Sound.new()
var fx=Effects.new()
var ui
var sync
var bot
var screen:="menu"
var previous:="menu"
var age:=0.0
var clock:=0.0
var mode:="cpu"
var focus:=0
var cursor:=0
var chosen:=[0,1]
var ready_flags:=[false,false]
var ready_time:=[0.0,0.0]
var difficulty:=1
var arena:=2
var guide_index:=0
var guide_tab:=0
var defense_drill=Defense.new()
var dummy:=0
var guard_start:=-1
var guard_coin:=false
var boxes:=false
var paused:=false
var pause_cursor:=0
var leave_armed:=0.0
var net_mode:=0
var net_note:=""
var fields:Array=[]
var local_ips:Array=[]
var invitation:=0
var votes:=[-1,-1]
var status:=""
var status_time:=0.0
var motion:=true
var rumble:=true
var muted:=false
var music:=6
var playlist:=0
var sfx:=8
var hover:Array=[]
var alt_select:int=-1
var physics_ticks:=0
var last_inputs:=[0,0]
var settings_return:="menu"
var leaving:=false
var styles:=[false,false]
var bind_side:=0
var bind_cursor:=0
var bind_pad:=false
var bind_wait:=false
var bind_return:="menu"
var guide_face:=1
var guide_move:=0
var showcase=null
var guide_modern:=false
var guide_side:=0
var history:Array=[]
var show_history:=true
var infinite:=true
var lobby_addr:=""
var lan_addr:=""

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit=false
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Engine.max_fps=120
	Input.use_accumulated_input=false
	_read_preferences()
	input.load_keys()
	for i in 2:
		var line=LineEdit.new()
		line.position=Vector2.ZERO
		line.size=Vector2(632,65)
		line.max_length=160
		line.placeholder_text=""
		line.add_theme_color_override("font_color",Color("171425"))
		line.add_theme_color_override("font_placeholder_color",Color("888598"))
		line.add_theme_color_override("caret_color",Color("fe4b30"))
		line.add_theme_color_override("selection_color",Color("316e8e"))
		line.add_theme_color_override("font_selected_color",Color.WHITE)
		line.add_theme_font_override("font",preload("res://fonts/Interface.ttf"))
		line.add_theme_font_size_override("font_size",26)
		for tag in ["normal","focus"]:
			var sty:=StyleBoxFlat.new()
			sty.bg_color=Color("fffaf0")
			sty.border_color=Color("ffd037") if tag=="focus" else Color("9391a6")
			sty.set_border_width_all(4)
			sty.content_margin_left=17
			sty.content_margin_right=17
			line.add_theme_stylebox_override(tag,sty)
		line.clear_button_enabled=true
		line.caret_blink=true
		line.hide()
		line.text_submitted.connect(_submitted.bind(i))
		add_child(line)
		fields.append(line)
	var cfg:=ConfigFile.new()
	if cfg.load(PREFS)==OK:
		lobby_addr=cfg.get_value("rooms","lobby","")
		lan_addr=cfg.get_value("rooms","direct","")
	var file:String=OS.get_executable_path().get_base_dir().path_join("server.txt")
	if OS.has_feature("editor"): file=ProjectSettings.globalize_path("res://").path_join("../server.txt").simplify_path()
	if FileAccess.file_exists(file):
		var preset:String=FileAccess.get_file_as_string(file).trim_prefix("\ufeff").strip_edges().get_slice("\n",0).strip_edges()
		if not preset.is_empty() and not preset.begins_with("#"): lobby_addr=preset
	fields[0].text=lobby_addr
	ui=Screens.new(self)
	sound.boot(self)
	_volumes()
	sound.play_music("menu")
	set_physics_process(true)
	if not OS.get_cmdline_user_args().is_empty():
		if "--smoke" in OS.get_cmdline_user_args():
			_smoke.call_deferred()
		elif "--verify-lobby" in OS.get_cmdline_user_args() and DisplayServer.get_name()=="headless":
			_verify_lobby.call_deferred()
		elif "--verify-graphics" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
			_verify_graphics.call_deferred()

func _read_preferences():
	var cfg:=ConfigFile.new()
	if cfg.load(PREFS)!=OK: return
	muted=cfg.get_value("options","mute",false)
	motion=cfg.get_value("options","motion",true)
	rumble=cfg.get_value("options","rumble",true)
	playlist=clampi(cfg.get_value("options","playlist",0),0,Sound.OPTIONS.size()-1)
	music=clampi(cfg.get_value("options","music",6),0,10)
	sfx=clampi(cfg.get_value("options","sfx",8),0,10)
	difficulty=clampi(cfg.get_value("options","difficulty",1),0,2)

func _save():
	var cfg:=ConfigFile.new()
	for pair in [["mute",muted],["motion",motion],["rumble",rumble],["music",music],["playlist",playlist],["sfx",sfx],["difficulty",difficulty]]:
		cfg.set_value("options",pair[0],pair[1])
	cfg.set_value("rooms","lobby",lobby_addr)
	cfg.set_value("rooms","direct",lan_addr)
	cfg.save(PREFS)

func _volumes():
	sound.volumes(0 if muted else music,0 if muted else sfx)

func toast(msg:String, duration:float=2.0):
	status=msg
	status_time=duration

func _screen(label:String):
	showcase=null
	screen=label
	age=0.0
	hover=[]
	input.clear()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if ui: ui.targets.clear()
	for field in fields:
		field.hide()
		field.release_focus()
	if screen=="join": _refresh_fields()
	queue_redraw()

func _menu():
	if screen=="join": cursor=2
	if net.state=="paired": net.send("LEAVE")
	net.close()
	net_note=""
	paused=false
	leave_armed=0
	alt_select=-1
	sync=null
	sound.play_music("menu")
	_screen("menu")

func _refresh_fields():
	var free:bool=net.state in ["off","error"]
	fields[0].visible=screen=="join" and free and net_mode!=1
	fields[1].visible=screen=="join" and net.state=="lobby"
	for field in fields:
		if not field.visible: field.release_focus()
	fields[0].placeholder_text="服务器地址或好友发来的邀请" if net_mode==0 else "房主的 IP 地址"
	fields[0].position=Vector2(666,358)
	fields[0].size=Vector2(650,67)
	fields[1].placeholder_text="房间号"
	fields[1].position=Vector2(178,572)
	fields[1].size=Vector2(303,67)

func _submitted(_text:String,i:int):
	if i==1: _lobby_action(3)
	else: _join_action()

func _join_menu():
	net.close()
	net_note=""
	invitation=0
	local_ips=Link.ips()
	net_mode=0
	cursor=0
	fields[0].text=lobby_addr
	fields[1].text=""
	_screen("join")

func _join_action():
	if net.state=="wait" and net.lobby_server:
		net.leave_pair()
		return
	if net.state not in ["off","error"]:
		net.close()
		net_note=""
		_refresh_fields()
		return
	net_note=""
	if net_mode==1:
		net.host()
	else:
		var addr:String=fields[0].text.strip_edges()
		if addr.is_empty():
			fields[0].grab_focus()
			net_note="请输入服务器地址" if net_mode==0 else "请输入房主的 IP 地址"
			return
		if net_mode==0:
			lobby_addr=addr.get_slice("/",0)
			net.enter_lobby(addr)
		else:
			lan_addr=addr.get_slice("/",0)
			net.join(lan_addr)
		_save()
	if net.state=="error": net_note=net.why
	_refresh_fields()
	sound.play("ok")

func _lobby_action(id:int):
	if net.state!="lobby" or net.pending: return
	cursor=id
	match id:
		0: net.quick()
		1: net.create_room(true)
		2: net.create_room(false)
		3:
			if fields[1].text.strip_edges()=="":
				fields[1].grab_focus()
				return
			var code:String=fields[1].text.strip_edges()
			if "/" in code:
				var invite_addr:String=code.get_slice("/",0)
				if invite_addr.to_lower()!=net.invite().to_lower() and invite_addr.to_lower()!=(net.addr+":"+str(net.port)).to_lower():
					net.notice="这是另一个大厅的邀请，请先断开"
					return
				code=code.get_slice("/",1)
			net.enter_room(code)
		_:
			if id>=4 and id-4<net.public_rooms.size(): net.enter_room(net.public_rooms[id-4])
	if net.notice=="":
		fields[1].release_focus()
		sound.play("ok")

func _leave_match():
	if net.lobby_server and net.state=="paired":
		net.leave_pair()
		_return_lobby()
	else: _menu()

func _return_lobby():
	net_note=""
	leave_armed=0
	paused=false
	sync=null
	cursor=0
	fields[0].text=lobby_addr
	fields[1].text=""
	sound.play_music("menu")
	_screen("join")

func _copy():
	var text_to_copy:String
	if net_mode==1:
		text_to_copy=local_ips[invitation]+":"+str(Link.PORT)
	else:
		text_to_copy=net.invite()
	DisplayServer.clipboard_set(text_to_copy)
	toast("已复制邀请")
	sound.play("ok")

func _style(which:int):
	var slot:int=0 if mode=="online" else which
	if screen=="bindings": slot=bind_side
	if screen=="select" and (ready_flags[which] or (mode=="online" and which!=net.seat) or (mode in ["cpu","training"] and which==1)): return
	input.modern[slot]=not input.modern[slot]
	input.save_keys()
	if screen=="bindings" and mode!="local" and slot==1:
		sound.play("tick")
		return
	if screen=="select" or (screen=="bindings" and bind_return=="select"):
		styles[net.seat if mode=="online" else slot]=input.modern[slot]
		_announce_pick()
	elif screen=="bindings" and bind_return=="fight":
		styles[slot]=input.modern[slot]
		if mode=="training": school.reset(chosen[0],input.modern[0],school.level)
	sound.play("tick")

func _bindings():
	if screen=="fight" and mode=="online": return
	if screen=="select" and mode=="online" and ready_flags[net.seat]: return
	bind_return=screen
	bind_side=focus if screen=="select" and mode=="local" else 0
	bind_pad=input.pad_last
	bind_wait=false
	bind_cursor=0
	_screen("bindings")

func _bind_nav(cmd:String):
	if cmd in ["cancel","esc","bindings"]:
		input.save_keys()
		_screen(bind_return)
		sound.play("back")
		return
	match cmd:
		"left","right": bind_cursor=(bind_cursor+7)%14
		"up","down": bind_cursor=posmod(bind_cursor+(-1 if cmd=="up" else 1),14)
		"option": bind_pad=not bind_pad
		"stage+","stage-": bind_side=1-bind_side
		"style":
			_style(bind_side)
			return
		"lock","accept": bind_wait=true
		"reset_bind":
			var error:String=input.restore(bind_side,bind_pad)
			toast("这页已恢复默认按键" if error=="" else error)
		"preset","trial":
			if bind_pad:
				input.single_pad=1-input.single_pad
				input.save_keys()
			else:
				var target:Array=Controls.LEVERLESS if bind_side==0 else Controls.COMPACT
				var error:String=input.install_layout(bind_side,target)
				toast(("空格跳跃，H 蓝防，Y 迸发，P 投技" if bind_side==0 else "2P 已改用主键区") if error=="" else error)
		"pad_seat":
			input.single_pad=1-input.single_pad
			input.save_keys()
		_: return
	sound.play("tick")

func _record_key(e:InputEvent):
	if (e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_START):
		bind_wait=false
		sound.play("back")
		return
	var code:int=Controls.capture_code(e,bind_pad)
	if code<0: return
	var error:String=input.bind(bind_side,bind_pad,bind_cursor,code)
	if not error.is_empty():
		toast(error)
		return
	bind_wait=false
	status_time=0
	sound.play("lock")

func _select(type:String):
	defense_drill.index=0
	mode=type
	school.reset(chosen[0],input.modern[0],0)
	styles=input.modern.duplicate()
	if mode in ["training","cpu"]: styles[1]=false
	if mode=="online":
		styles=[false,false]
		styles[net.seat]=input.modern[0]
	focus=net.seat if type=="online" else 0
	ready_flags=[false,false]
	ready_time=[0.0,0.0]
	alt_select=-1
	paused=false
	leave_armed=0
	sound.play_music("menu")
	_screen("select")
	if mode=="online":
		chosen=[0,1]
		_announce_pick()

func _announce_pick():
	if mode=="online" and net.state=="paired":
		net.send("PICK %d %d %d %d"%[chosen[net.seat],arena,int(ready_flags[net.seat]),int(styles[net.seat])])

func _guide(player:int=0):
	previous=screen
	guide_index=chosen[player] if screen in ["fight","select"] else 0
	guide_tab=1 if previous in ["fight","select"] else 0
	guide_face=sim.s.p[player].face if previous=="fight" else (-1 if previous=="select" and player==1 else 1)
	guide_side=player if mode=="local" and previous!="menu" else 0
	guide_move=0
	guide_modern=input.modern[guide_side]
	_screen("guide")

func _show_move(index:int):
	guide_move=posmod(index,Showcase.count(guide_index))
	if not showcase: showcase=Showcase.new()
	showcase.start(guide_index,guide_move,guide_modern,guide_face)
	input.clear()
	ui.targets.clear()
	hover=[]

func _watch(cmd:String):
	if cmd in ["cancel","esc","guide"]:
		showcase=null
		ui.targets.clear()
		input.clear()
		hover=[]
		sound.play("back")
		return
	match cmd:
		"left","right": _show_move(guide_move+(-1 if cmd=="left" else 1))
		"stage-","stage+":
			guide_index=posmod(guide_index+(-1 if cmd=="stage-" else 1),R.ROSTER.size())
			_show_move(guide_move)
		"style":
			guide_modern=not guide_modern
			_show_move(guide_move)
		"up","down":
			if guide_move>=5: return
			var power:int=posmod(showcase.power+(-1 if cmd=="up" else 1),4)
			if guide_modern: power=3 if showcase.power==1 else 1
			showcase.start(guide_index,guide_move,guide_modern,guide_face,power)
		"guide_flip":
			guide_face=-guide_face
			showcase.start(guide_index,guide_move,guide_modern,guide_face,showcase.power)
		"option": showcase.slow=not showcase.slow
		"boxes": showcase.boxes=not showcase.boxes
		"infinite": showcase.toggle_condition()
		"lock","accept": showcase.reset()
		_: return
	sound.play("tick")

func _start():
	paused=false
	votes=[-1,-1]
	cursor=0
	leave_armed=0
	last_inputs=[0,0]
	sim.new_match(chosen[0],chosen[1],mode=="training")
	if mode=="training":
		sim.s.infinite=infinite
		guard_start=-1
		guard_coin=false
		school.reset(chosen[0],input.modern[0],school.level)
		if defense_drill.index: defense_drill.setup(sim)
		elif school.level:
			sim.s.p[0].x=800-(school.distance()>>1)
			sim.s.p[1].x=sim.s.p[0].x+school.distance()
	history.clear()
	bot=Brain.new(difficulty)
	sync=Roll.new(sim,net.seat) if mode=="online" else null
	fx.reset()
	sound.play_music(Sound.song_for(playlist,arena))
	_screen("fight")
	if mode!="training":
		sound.play("ready")
		if arena==0: sound.play("radio",-3)

func _toggle_lock(i:int):
	if not i in [0,1]: return
	if mode=="online" and (i!=net.seat or ready_flags[i]): return
	ready_flags[i]=not ready_flags[i]
	ready_time[i]=clock
	sound.play("lock" if ready_flags[i] else "back")
	_announce_pick()
	if ready_flags[0] and ready_flags[1]:
		_start()
	elif ready_flags[i]:
		if mode!="online": focus=1-i
	else:
		focus=i

func _tile(i:int,participant:int=-1):
	var slot:int=focus if participant<0 else participant
	if mode=="online": slot=net.seat
	if ready_flags[slot] or chosen[slot]==i: return
	chosen[slot]=i
	sound.play("tick")
	_announce_pick()

func _stage(direction:int):
	if mode=="online" and (net.seat!=0 or ready_flags[0]): return
	arena=posmod(arena+direction,R.STAGES.size())
	sound.play("tick")
	_announce_pick()

func _choose(side:int,cmd:String):
	var i:int=focus
	if mode=="local" and cmd not in ["accept","esc"]:
		i=side
		focus=i
	elif mode=="online": i=net.seat
	if cmd=="esc" or cmd=="cancel":
		if mode=="online":
			if leave_armed>0: _leave_match()
			else:
				leave_armed=2.0
				toast("再按一次返回即可离开房间")
			return
		if mode=="local" and ready_flags[i]:
			_toggle_lock(i)
		elif ready_flags.has(true):
			_toggle_lock(ready_flags.find(true))
		else: _menu()
		sound.play("back")
	elif cmd in ["left","right","up","down"]:
		_tile(posmod(chosen[i]+{"left":-1,"right":1,"up":-4,"down":4}[cmd],R.ROSTER.size()),i)
	elif cmd=="lock" or cmd=="accept":
		if not ready_flags[i]: _toggle_lock(i)
		elif mode=="local" and cmd=="accept": _toggle_lock(1-i)
	elif cmd in ["stage-","stage+"]: _stage(-1 if cmd=="stage-" else 1)
	elif cmd=="option" and mode=="cpu":
		difficulty=(difficulty+1)%3
		_save()
		sound.play("tick")
	elif cmd=="guide" and (mode!="online" or not ready_flags[i]): _guide(i)
	elif cmd=="style": _style(0 if mode in ["cpu","training"] else i)

func _process(delta:float):
	sound.update(delta)
	clock+=delta
	age+=delta
	status_time=maxf(0,status_time-delta)
	leave_armed=maxf(0,leave_armed-delta)
	if screen=="fight" and not paused:
		fx.update(delta,sim.s)
	queue_redraw()

func _draw():
	if ui:
		ui.paint()

func _net_poll():
	var last:String=net.state
	net.poll()
	if net.state!=last and net.state not in ["paired","off","error"]:
		if net.state=="lobby" and screen!="join": _return_lobby()
		if net.state=="lobby":
			cursor=0
			fields[0].text=lobby_addr
			fields[1].text=""
		_refresh_fields()
		if ui: ui.targets.clear()
	if net.state=="lobby": cursor=clampi(cursor,0,3+net.public_rooms.size())
	if net.state=="error":
		var msg:String=net.why
		net.close()
		if screen!="join":
			_menu()
			toast(msg,3.5)
		else:
			net_note=msg
			_refresh_fields()
		return
	if net.state!="paired": return
	if screen=="join": _select("online")
	while not net.queue.is_empty():
		var m:PackedStringArray=net.queue.pop_front()
		var other:int=1-net.seat
		match m[0]:
			"LEAVE":
				_menu()
				toast("对方已离开房间")
				return
			"PICK":
				if (screen=="select" or screen in ["guide","bindings"] and mode=="online") and m.size()==5:
					styles[other]=m[4]=="1"
					var before:int=chosen[other]
					chosen[other]=clampi(m[1].to_int(),0,R.ROSTER.size()-1)
					if other==0: arena=clampi(m[2].to_int(),0,R.STAGES.size()-1)
					ready_flags[other]=m[3]=="1"
					ready_time[other]=clock
					if ready_flags[other]: sound.play("lock")
					elif chosen[other]!=before: sound.play("tick")
					if ready_flags[0] and ready_flags[1]: _start()
			"F":
				if sync and screen=="fight" and m.size()==3:
					if not sync.receive(m[1].to_int(),m[2].to_int()):
						_menu()
						toast("输入顺序异常，请与好友重新连接。")
						return
			"HASH":
				if sync and m.size()==3: sync.verify(m[1].to_int(),m[2].to_int())
			"AGAIN":
				if m.size()==2:
					votes[other]=clampi(m[1].to_int(),0,1)
					_next_match()

func _dummy_input()->int:
	if defense_drill.index: return defense_drill.partner(sim.s)
	var q:Dictionary=sim.s.p[1]
	var away:int=R.facing_bit(-q.face)
	q.planted=dummy in [1,2,3,10] or school.level>0
	var p:Dictionary=sim.s.p[0]
	var low:bool=not p.m.is_empty() and p.m[10]=="low"
	for shot in sim.s.shots:
		if shot.owner==0 and abs(shot.x-q.x)<140 and shot.wait<=1: low=shot.m[10]=="low"
	var defense:=away|(R.DOWN if low else 0)
	if school.level==3: return school.partner(p)
	if school.level>0 or dummy==3: return defense if q.regen>0 or q.a=="block" else 0
	match dummy:
		1: return away
		2: return away|R.DOWN
		4: return R.UP if q.a=="idle" and not q.held&R.UP else 0
		5:
			# Store a real down charge through knockdown or blockstun. Never
			# fake a charged reversal if the previous action left too little time.
			if q.a in ["down","block","hurt"] and q.left<=3 and not q.held&R.SPECIAL:
				if q.c!=5 or q.charge_y>=Duel.C.CHARGE: return R.SPECIAL|R.DOWN|R.ASSIST
			if q.c==5: return away|R.DOWN
			return away if q.a=="block" else 0
		6: return R.LP if (q.a in Duel.FREE or q.a in ["block","hurt","down"] and q.left<=2) and not q.held&R.LP else 0
		7: return R.IMPACT if sim.s.p[0].a=="impact" and sim.s.p[0].t>=10 and not q.held&R.IMPACT and q.a!="impact" else 0
		8: return R.GRAB if not sim.s.grab.is_empty() and sim.s.grab.window in [2,3] else 0
		9: return bot.think(sim)
		10:
			# Commit once per approach. After contact, guard the first real gap.
			if q.regen>0 or q.a=="block": return defense
			if p.a in R.ATTACK and p.t<=1 and guard_start!=sim.s.time-p.t:
				guard_start=sim.s.time-p.t
				guard_coin=bool(randi()&1)
			if guard_coin and (not sim.s.shots.is_empty() or (p.a in R.ATTACK and p.t>=p.m[0]-1)):
				return defense
	return 0

func _lesson(play:bool):
	defense_drill.index=0
	if play: school.level=maxi(1,school.level)
	else: school.level=posmod(school.level+1,4)
	_start()
	school.demo=play
	sound.play("ok" if play else "tick")

func _practice_reset():
	var dir:int=R.direction(last_inputs[0])
	_start()
	if defense_drill.index: return
	if dir!=0:
		var edge:int=R.RIGHT_WALL if dir>0 else R.LEFT_WALL
		sim.s.p[1 if dir>0 else 0].x=edge
		sim.s.p[0 if dir>0 else 1].x=edge-dir*(school.distance() if school.level>0 else 205)

func _record_input(bits:int):
	# The same direction edges used by the move reader must also be visible
	# in training, including a complete roll made between two physics ticks.
	var edges:=false
	for j in 3:
		var d:int=(bits>>(R.SUBSHIFT+4*j))&15
		if d<1 or d>9: continue
		history.append({"bits":-d,"t":0,"text":R.DIR_NAMES[d]})
		edges=true
	bits&=R.BASE_MASK
	if not edges and bits==(last_inputs[0]&R.BASE_MASK):
		if not history.is_empty() and history[-1].bits==bits: history[-1].t+=1
		return
	var glyph:String=R.DIR_NAMES[R.dir_num(bits)]
	var symbols:Array=["轻拳","中拳","重拳","轻脚","中脚","重脚","投","招","迸","冲","必","助","超"]
	if bits&R.MODERN: symbols[0]="轻"; symbols[1]="中"; symbols[2]="重"
	for k in symbols.size():
		if bits&(16<<k): glyph+=" "+symbols[k]
	history.append({"bits":bits,"t":1,"text":glyph})
	while history.size()>8: history.pop_front()

func _physics_process(_delta:float):
	physics_ticks+=1
	if net.state!="off":
		_net_poll()
	if screen=="guide" and showcase:
		if showcase.advance():
			for ev in showcase.sim.events:
				showcase.fx.cue(ev,showcase.sim.s,motion)
				sound.cue(ev)
			showcase.fx.update(1.0/60.0,showcase.sim.s)
		return
	if screen!="fight" or paused: return
	if mode=="training" and defense_drill.index and sim.s.time>=158 and sim.s.freeze==0 and sim.s.grab.is_empty() and sim.s.p[0].a in Duel.FREE and sim.s.p[1].a in Duel.FREE:
		_practice_reset()
	var p1:int=input.sample(0,mode=="local")
	var p2:int=0
	var cues:Array=[]
	if mode=="online":
		if not sync: return
		sync.tick(p1)
		for msg in sync.output: net.send(msg)
		if sync.mismatch:
			_menu()
			toast("两端对战数据不一致，请确认双方版本相同。",4)
			return
		cues=sync.sounds
	else:
		match mode:
			"local": p2=input.sample(1,true)
			"training":
				p2=_dummy_input()
				if school.demo: p1=school.sample(sim.s.p[0].face)
				_record_input(p1)
			"cpu": p2=bot.think(sim)
		sim.step(p1,p2)
		cues=sim.events
		if mode=="training":
			if defense_drill.index: defense_drill.observe(cues,sim.s)
			else: school.observe(cues,sim.s)
	last_inputs=[p1,p2]
	for ev in cues:
		if ev.kind=="round" and sim.s.wins==[1,1]:
			sound.play_music(Sound.song_for(playlist,arena,true))
		fx.cue(ev,sim.s,motion)
		sound.cue(ev)
		if rumble and ev.kind in ["hit","parry","ko","impact","tech","slam","wall","guard","grab","armor","od"]:
			var strength:float={"hit":0.78 if ev.value>89 else 0.36,"parry":0.86 if ev.grade=="perfect" else 0.35,
				"ko":1.0,"impact":0.79 if ev.grade=="return" else 0.42,"tech":0.59,"slam":0.95,"wall":1.0,
				"guard":0.24,"grab":0.39,"armor":0.48,"od":0.33}[ev.kind]
			if ev.kind=="hit" and ev.grade in ["return","punish"]: strength=1.0
			if mode=="local":
				input.vibrate(ev.i,true,strength*0.45)
				input.vibrate(1-ev.i,true,strength)
			else:
				input.vibrate(0,false,strength*(0.5 if ev.i==(net.seat if mode=="online" else 0) else 1.0))
	if sim.s.phase=="result":
		sound.play_music(Sound.song_for(playlist,arena,false,true))
		cursor=0
		_screen("result")
		_next_match()

func _next_match():
	if screen!="result" or mode!="online" or votes.has(-1): return
	if votes.has(1): _select("online")
	else: _start()

func _after(index:int):
	if index==2:
		_leave_match()
	elif mode=="online":
		if votes[net.seat]!=-1: return
		votes[net.seat]=index
		net.send("AGAIN "+str(index))
		_next_match()
	elif index==1: _select(mode)
	else: _start()

func _pause_action(index:int):
	sound.play("ok")
	match index:
		0:
			paused=false
			input.clear()
		1: _guide()
		2: _start()
		3: _select(mode)
		4: _bindings()
		5: _menu()

func _home_action(index:int):
	cursor=index
	sound.play("ok")
	match index:
		0: _select("cpu")
		1: _select("local")
		2: _join_menu()
		3: _select("training")
		4: _guide()
		5:
			cursor=0
			_screen("settings")
		6:
			cursor=0
			_screen("quit")

func _pref(index:int,dir:int):
	match index:
		0:
			music=clampi(music+dir,0,10)
			muted=false
		1:
			sfx=clampi(sfx+dir,0,10)
			muted=false
		2: motion=not motion
		3: rumble=not rumble
		4: _fullscreen()
		5:
			playlist=posmod(playlist+dir,Sound.OPTIONS.size())
			sound.play_music(Sound.song_for(playlist,arena,playlist==0),true)
		6:
			_bindings()
			return
		7:
			cursor=5
			_menu()
	_save()
	_volumes()
	sound.play("tick")

func _fullscreen():
	if DisplayServer.get_name()=="headless": return
	var full:=get_window().mode==Window.MODE_FULLSCREEN
	get_window().mode=Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN

func _change_net(n:int):
	if net.state not in ["off","error"]: return
	if net_mode==0: lobby_addr=fields[0].text.get_slice("/",0)
	if net_mode==2: lan_addr=fields[0].text
	net_mode=n
	fields[0].text=lobby_addr if n==0 else lan_addr
	net_note=""
	sound.play("tick")
	_refresh_fields()

func _step_cursor(key:String,n:int):
	var dir:int=1 if key in ["down","right"] else -1
	cursor=posmod(cursor+dir,n)
	sound.play("tick")

func nav(cmd:String, side:int=0):
	if cmd=="": return
	var ok:bool=cmd in ["lock","accept"]
	var back:bool=cmd in ["cancel","esc"]
	var which:int=-1 if cmd in ["up","left"] else 1
	if cmd=="sound":
		muted=not muted
		_volumes()
		_save()
		toast("已静音" if muted else "声音已开启")
		return
	if cmd=="motion":
		motion=not motion
		_save()
		toast("震屏开启" if motion else "震屏关闭")
		return
	if cmd=="fullscreen":
		_fullscreen()
		return
	if cmd=="bindings" and screen in ["menu","select","fight","settings"]:
		if screen=="fight" and mode=="online": return
		if screen=="fight": paused=true
		_bindings()
		return
	match screen:
		"bindings": _bind_nav(cmd)
		"menu":
			if cmd in ["up","down","left","right"]: _step_cursor(cmd,7)
			elif cmd=="esc":
				cursor=0
				_screen("quit")
			elif cmd=="guide": _guide()
			elif ok: _home_action(cursor)
		"quit":
			if back or (ok and cursor==0):
				cursor=0
				_menu()
			elif cmd in ["up","down","left","right"]: _step_cursor(cmd,2)
			elif ok: _quit_game()
		"settings":
			if back: _pref(7,1)
			elif cmd in ["up","down"]: _step_cursor(cmd,8)
			elif ok or cmd in ["left","right"]: _pref(cursor,which)
		"select": _choose(side,cmd)
		"fight":
			if mode=="online":
				if cmd=="esc":
					if leave_armed>0: _leave_match()
					else:
						leave_armed=2.0
						toast("再按一次离开房间")
				return
			if paused:
				if back: _pause_action(0)
				elif ok: _pause_action(pause_cursor)
				elif cmd in ["up","down"]:
					pause_cursor=posmod(pause_cursor+which,PAUSE.size())
					sound.play("tick")
				return
			if cmd in ["esc","guide"]:
				paused=true
				pause_cursor=0
				if cmd=="guide": _guide()
				else: sound.play("back")
				return
			if mode=="training":
				if cmd=="guide_flip":
					school.level=0
					defense_drill.next()
					_start()
					sound.play("tick")
				elif cmd=="dummy":
					if defense_drill.index:
						defense_drill.index=0
						dummy=0
						_start()
						return
					if school.level: school.reset(chosen[0],input.modern[0],0)
					guard_start=-1
					guard_coin=false
					dummy=(dummy+1)%DUMMIES.size()
					sound.play("tick")
				elif cmd=="boxes": boxes=not boxes
				elif cmd=="reset": _practice_reset()
				elif cmd=="history": show_history=not show_history
				elif cmd=="trial": _lesson(false)
				elif cmd=="reset_bind": _lesson(true)
				elif cmd=="infinite":
					if defense_drill.index:
						toast("防守练习用实战斗气，按 F1 返回自由训练")
						return
					infinite=not infinite
					sim.s.infinite=infinite
					toast("能量自动回满" if infinite else "能量按实战恢复")
		"result":
			if cmd in ["up","down","left","right"]: _step_cursor(cmd,END.size())
			elif ok: _after(cursor)
			elif back: _leave_match()
		"join":
			if back:
				if net.state=="wait" and net.lobby_server: net.leave_pair()
				elif net.state!="off":
					net.close()
					net_note=""
					_refresh_fields()
				else: _menu()
			elif net.state=="lobby":
				if cmd in ["up","down"]: _step_cursor(cmd,4+net.public_rooms.size())
				elif cmd in ["left","right"]:
					if cmd=="right" and cursor<4 and not net.public_rooms.is_empty(): cursor=4
					elif cmd=="left" and cursor>=4: cursor=0
					else: _step_cursor(cmd,4+net.public_rooms.size())
				elif cmd=="option": fields[1].grab_focus()
				elif ok: _lobby_action(cursor)
			elif cmd in ["up","down","left","right"] and net.state in ["off","error"]:
				_change_net(posmod(net_mode+which,3))
			elif cmd=="option":
				if fields[0].visible: fields[0].grab_focus()
				elif net_mode==1: invitation=(invitation+1)%local_ips.size()
			elif ok:
				if net.state in ["hosting","wait"]: _copy()
				elif net.state in ["off","error"]: _join_action()
		"guide":
			if showcase:
				_watch(cmd)
			elif back or cmd=="guide":
				_screen(previous)
				sound.play("back")
			elif cmd in ["left","right","stage-","stage+"]:
				guide_index=posmod(guide_index+(-1 if cmd in ["left","stage-"] else 1),R.ROSTER.size())
				guide_tab=1
				guide_move=mini(guide_move,Showcase.count(guide_index)-1)
				sound.play("tick")
			elif cmd=="guide_flip": guide_face=-guide_face
			elif cmd=="style":
				guide_modern=not guide_modern
				sound.play("tick")
			elif guide_tab==1 and ok: _show_move(guide_move)
			elif guide_tab==1 and cmd in ["up","down"]:
				guide_move=posmod(guide_move+which,Showcase.count(guide_index))
				sound.play("tick")
			elif ok or cmd in ["option","up","down"]:
				guide_tab=posmod(guide_tab+(-1 if cmd=="up" else 1),3)
				sound.play("tick")

func _point(pos:Vector2) -> Array:
	if not ui: return []
	for i in range(ui.targets.size()-1,-1,-1):
		var hit=ui.targets[i]
		if hit[0].has_point(pos):
			return [hit[1],hit[2]]
	return []

func _click(tag:String, n:int):
	match tag:
		"home": _home_action(n)
		"back": nav("esc")
		"choose":
			var side:int=net.seat if mode=="online" else focus
			if ready_flags[side]: return
			_tile(n,side)
			_toggle_lock(side)
		"slot":
			if mode=="online" and n!=net.seat: return
			if ready_flags[n]: _toggle_lock(n)
			else:
				focus=n
				_toggle_lock(n)
		"stage": _stage(n)
		"level": nav("option")
		"end": _after(n)
		"pause": _pause_action(n)
		"pref":
			cursor=n
			_pref(n,1)
		"minus": _pref(n,-1)
		"plus": _pref(n,1)
		"quit":
			cursor=n
			nav("accept")
		"tab":
			guide_tab=n
			sound.play("tick")
		"show_move": _show_move(n)
		"watch": _watch(["left","right","up","down","guide_flip","style","option","accept","boxes","infinite"][n])
		"guidecast":
			guide_index=n
			sound.play("tick")
		"style_side": _style(n)
		"lobby": _lobby_action(n)
		"binding":
			bind_cursor=n
			_bind_nav("accept")
		"bind_tab":
			bind_side=n%2
			bind_pad=n>=2
			sound.play("tick")
		"net": _change_net(n)
		"connect": _join_action()
		"copy": _copy()
		"ip": invitation=(invitation+1)%local_ips.size()
		_: nav(tag)

func _over(hit:Array):
	if hit==hover: return
	hover=hit
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hit else Input.CURSOR_ARROW)
	if hit.is_empty(): return
	match hit[0]:
		"home","quit","pref","end","lobby":
			if cursor!=hit[1]: sound.play("tick")
			cursor=hit[1]
		"pause":
			if pause_cursor!=hit[1]: sound.play("tick")
			pause_cursor=hit[1]
		"choose": _tile(hit[1])
		"binding": bind_cursor=hit[1]
		"show_move": guide_move=hit[1]

func _mouse_bound(btn:int) -> bool:
	var code:int=Controls.MOUSE_BASE+btn
	return code in input.keys[0] or (mode=="local" and code in input.keys[1])

func _input(ev:InputEvent):
	if not ui: return
	if screen=="bindings" and bind_wait:
		_record_key(ev)
		get_viewport().set_input_as_handled()
		return
	if screen=="fight" and not paused and ev is InputEventMouseButton:
		var mapped:bool=_mouse_bound(ev.button_index)
		if mapped or not ev.pressed:
			input.feed(ev,mode=="local")
			return
	if ev is InputEventMouseMotion:
		input.pad_last=false
		_over(_point(get_local_mouse_position()))
		return
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index==MOUSE_BUTTON_LEFT:
			var hit:=_point(get_local_mouse_position())
			if not hit.is_empty():
				_click(hit[0],hit[1])
				get_viewport().set_input_as_handled()
		elif ev.button_index==MOUSE_BUTTON_RIGHT and screen!="fight":
			nav("esc")
		return
	if screen=="join" and ev is InputEventKey and (fields[0].has_focus() or fields[1].has_focus()):
		if ev.pressed and ev.keycode in [KEY_ESCAPE,KEY_TAB]:
			for field in fields: field.release_focus()
			get_viewport().set_input_as_handled()
		return
	input.feed(ev,mode=="local")
	var pair=input.navigation(ev,mode=="local")
	if pair[0]!="":
		nav(pair[0],pair[1])
		if ev is InputEventKey: get_viewport().set_input_as_handled()

func _notification(what:int):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if input: input.clear()
		if screen=="fight" and mode!="online" and sim and sim.s.phase=="fight":
			paused=true
			pause_cursor=0
	elif what==NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_game()

func _quit_game(code:int=0):
	if leaving: return
	leaving=true
	set_process_input(false)
	set_physics_process(false)
	set_process(false)
	net.close()
	if sound.player:
		sound.stop_all()
		# A slow last rendered frame can consume a SceneTreeTimer immediately.
		# Give the mixer real time plus a few frames to drop playback refs.
		var started:=Time.get_ticks_msec()
		for i in 30:
			await get_tree().process_frame
			if i>=3 and Time.get_ticks_msec()-started>=100: break
	get_tree().quit(code)

func _verify_lobby():
	var checker=preload("res://scripts/verify.gd").new()
	var passed:bool=await checker.lobby(self)
	_quit_game(0 if passed else 1)

func _verify_graphics():
	var checker=preload("res://scripts/verify.gd").new()
	var passed:bool=await checker.run(self)
	_quit_game(0 if passed else 1)

func _smoke():
	# Automated noninteractive release validation, offline and without a listener.
	set_physics_process(false)
	_home_action(0)
	nav("accept")
	nav("right")
	nav("accept")
	var p1=Brain.new(2,1572)
	for t in 18000:
		if screen!="fight": break
		input.pulse[0]=p1.think(sim,0)
		_physics_process(1.0/60.0)
	print("PAPER_SMOKE ",screen," ",sim.s.wins," round=",sim.s.round)
	_quit_game(0 if screen=="result" else 1)
