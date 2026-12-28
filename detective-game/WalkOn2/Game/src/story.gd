extends "res://src/actor.gd"
# A beat is a piece of playable action, a conversation, or both.
# Every mutable story item is serialisable. UI state never advances a scene.
const Mixing=preload("res://src/booth.gd")
var mixer=Mixing.new()
var base=""
var mode="home"
var room="rain"
var feet=Vector2(488,787)
var face=1
var prior_face=1
var turn_left=.0
var momentum=ZERO
var moving=.0
var phase=.0
var gait=.0
var stride_sound=0
var destination={}
var target_pos=ZERO
var arrow_keys={}
var trail_time=.0
var street_time=.0
var idle_for=.0
var here_time=.0
var call_time=.0
var listen_for=.0
var using_phone=false
var table_mode=false
var topic=""
var open_book=""
var book_page=0
var pane=""
var panes=[]
var pane_page=0
var leaf=0
var sheet_meta={}
var alert_text=""
var alert_time=.0
var progress_flash=.0
var flags={}
var seen={}
var logbook=[]
var pinboard=[]
var step_nr=0
var memo_page=0
var agenda={}
var stage_start=0
var told={}
var queue_save=false
var readgo=.0
var act=""
var task={}
var meter=.0
var vignette=""
var say={}
var picks=[]
var segment=""
var line_no=0
var previous=[]
var spoken=""
var total_time=.0
var stamp=0
var snaps={}
var all_slots=["now","auto","a","b","c"]
var store_path="user://"
var take_last=""
var cut_clock=.0
var cut_duration=.0
var scene_from=""
var editor_on=false
var scene_steps=0
var history_count=0
var ending=0
var hold_list=.0
var request_go=""
var exit_time=.0
var last_pos=ZERO
var use_captures=false
var fault_list=[]
var note_log=[]
var idle_if=false

func has(key):
	return bool(flags.get(key,false))

func can(filter,bag=null):
	if filter=="" or filter=="*":return true
	if bag==null:bag=flags
	for disj in filter.split("/"):
		var ok=true
		for key in disj.split("&"):
			if key=="*":continue
			var neg=key.begins_with("!")
			if (bag.get(key.substr(1) if neg else key,false)==true)==neg:
				ok=false
				break
		if ok:return true
	return false

func mark(keys,value=true):
	for key in keys.split(" ",false):
		if value:flags[key]=true
		else:flags.erase(key)
	refresh_step()

func find_step():
	for i in guide.steps.size():
		if can(guide.steps[i].when):return i
	return guide.steps.size()-1

func refresh_step():
	if guide.is_empty():return
	var index=find_step()
	if index>step_nr:
		progress_flash=4.
		idle_for=.0
		queue_save=true
	step_nr=index
	agenda=guide.steps[index]

func target_room():
	return agenda.at.get_slice(".",0)

func target_id():
	return agenda.at.get_slice(".",1)

func spot_at(which,what):
	for p in sets[which].spots:
		if p.id==what:return p
	return {}

func present(which):
	var result=[]
	for p in sets[which].spots:
		if can(p.get("when","")):result.append(p)
	return result

func text_format(s):
	var t=s.replace("$here",sets[room].name).replace("$next",agenda.todo)
	if t.contains("$job"):
		t=t.replace("$job",ui("jobLights") if has("light") else ui("jobDress") if has("costume") else ui("jobSound"))
	if t.contains("$partner"):
		t=t.replace("$partner","兰姨" if has("bill") else "甘导" if has("bluff") else "石榴姐")
	return t

func dialog():
	return not say.is_empty() or not picks.is_empty()

func is_busy():
	return dialog() or act!="" or table_mode or pane!="" or mode!="play" or editor_on

func empty_input(stop=false):
	focus=""
	press_id=""
	if stop:
		arrow_keys.clear()
		destination={}
		request_go=""
		momentum=ZERO
		moving=.0
		exit_time=.0
	ui_touched=true

func sound(id,db=null,pitch=1.):
	mixer.play(id,db,pitch)

func mix_room():
	var id=room
	if mode=="home":id="home"
	elif mode=="end" or vignette=="lunchtin":id="end"
	elif table_mode and segment!="firstScreening":id="table"
	mixer.scene(id,room if mode=="play" else "")

func toast(s,hold=3.0):
	alert_text=s
	alert_time=hold

func memo(name,words0,mood=0,id="",idx=0,echo=false):
	var h={"who":name,"text":words0,"mood":mood,"place":room if not table_mode else "table","block":id,"index":idx,"echo":echo}
	if logbook.size()>=1800:logbook.pop_front()
	logbook.append(h.duplicate())
	return h

func start(s,retain=false):
	if s=="" or s==".":finish_chat();return
	if not book.text.has(s):
		toast("这段对白还没接上。  "+s)
		report.append("对白 "+s)
		return
	empty_input(true)
	alert_time=.0
	segment=s
	line_no=0
	if not retain:
		previous=[]
		spoken=""
		vignette=""
		stage_start=step_nr
		history_count=logbook.size()
	picks=[]
	say={}
	pump()

func pump():
	empty_input()
	readgo=.0
	ui_touched=true
	stage_time_reset()
	var hops=0
	while hops<180:
		hops+=1
		if segment=="" or not book.text.has(segment) or line_no>=book.text[segment].size():
			finish_chat()
			return
		var chunk=book.text[segment]
		var item=chunk[line_no]
		line_no+=1
		var a=item.part
		if a[0]==">":
			picks=[]
			var j=line_no-1
			while j<chunk.size() and chunk[j].part[0]==">":
				if can(chunk[j].test):
					var p=chunk[j].part
					picks.append({"text":text_format(p[1]),"to":p[2],"at":j,"style":p[3] if p.size()>3 else ""})
				j+=1
			line_no=j
			if not picks.is_empty():
				if not say.is_empty():say.stale=true
				return
			continue
		if not can(item.test):continue
		match a[0]:
			"+":mark(a[1])
			"-":mark(a[1],false)
			"~":
				if a[1]==".":finish_chat();return
				segment=a[1]
				line_no=0
			"@":
				if event_at(a):return
			"*":
				vignette="" if a[1]=="." else a[1]
				mix_room()
			_:
				var name=a[0]
				var mood=0
				if name.ends_with("2") or name.ends_with("3"):
					mood=int(name[-1])-1
					name=name.left(-1)
				if not say.is_empty():
					previous.append(say)
					if previous.size()>6:previous.pop_front()
				if name in ["小祝","祝好","我","心里话","你"]:spoken="self"
				elif cast[name].has("face"):spoken="other"
				say=memo(name,text_format(a[1]),mood,segment,line_no-1)
				say["art"]=vignette
				if a.size()>2:say.style=a[2]
				readgo=(cfg.text.hold+say.text.length()*cfg.text.seconds_per_char)/([.75,1.,1.34][int(opt.speed)])
				return
	finish_chat()
	report.append("跳转过多")

func stage_time_reset():
	listen_for=.0
	idle_for=.0

func pick_one(i):
	if i<0 or i>=picks.size():return
	var choice=picks[i]
	memo("我",choice.text,0,segment,choice.at,true)
	sound("click",-15.,.96+float(i)*.035)
	if choice.style!="":mark(choice.style)
	if choice.to==".":finish_chat()
	else:start(choice.to,true)

func forward_line():
	if not picks.is_empty():
		if focus.begins_with("pick:"):pick_one(int(focus.get_slice(":",1)))
		return
	if say.is_empty():return
	pump()

func finish_chat():
	var left=vignette!=""
	segment=""
	line_no=0
	say={}
	picks=[]
	previous=[]
	spoken=""
	vignette=""
	if using_phone:
		sound("hang")
		using_phone=false
	if left:mix_room()
	topic=""
	stage_time_reset()
	if step_nr!=stage_start:progress_flash=4.
	if mode=="play":queue_save=true
	empty_input(true)

func event_at(parts):
	match parts[1]:
		"ring":
			if not using_phone:sound("click")
			using_phone=true
		"hang":
			if using_phone:sound("hang")
			using_phone=false
		"checkpoint":queue_save=true
		"sound":
			if parts.size()>=3:sound(parts[2])
		"seat":
			table_mode=true
			mix_room()
		"door":
			table_mode=false
			mix_room()
		"clear":
			say={}
			previous=[]
		"end":
			finish_chat()
			queue_save=false
			ending=0
			mode="end"
			mix_room()
			sound("end")
			return true
		_:
			var command=parts[1]
			finish_chat()
			launch(command)
			return true
	return false

func launch(command):
	pass

func active_members():
	var result=[]
	for pair in nav.parties+nav.extra:
		if can(pair[0]) and not pair[1] in result:result.append(pair[1])
	return result

func panel_open(id,info={},page=0):
	if pane!="":panes.append([pane,pane_page,sheet_meta,focus])
	sheet_meta=info
	pane=id
	pane_page=page
	empty_input()
	arrow_keys={}
	alert_time=.0
	sound("paper",-21.)

func panel_close(all=false):
	if all:panes=[]
	empty_input()
	if panes.is_empty():
		pane=""
		sheet_meta={}
		pane_page=0
	else:
		var a=panes.pop_back()
		pane=a[0];pane_page=a[1];sheet_meta=a[2];focus=a[3]
	sound("paper",-24.,1.16)
	readgo=maxf(1.6,readgo)
	idle_for=.0

func move_scene(to,side=0,immediate=false):
	if not sets.has(to):return
	if room!=to:
		scene_from=room
		cut_duration=.0 if immediate or opt.motion==1 else float(cfg.walk.links)
		cut_clock=cut_duration
		room=to
		here_time=.0
		seen[room]=true
		feet.x=sets[room].player if side==0 else 112 if side>0 else 1488
		feet.y=maxf(sets[room].ground+46.,775.)
		face=1 if side>=0 else -1
		turn_left=.0
		mix_room()
		stage_time_reset()
		queue_save=true
		if not immediate:sound("latch",-23.0)
	destination={}
	momentum=ZERO
	moving=.0
	focus=""
	exit_time=.0
	ui_touched=true

func save_name(slot):
	return store_path.path_join(slot+".json")

func write_file(path,body):
	var tmp=path+".part"
	var prev=path+".bak"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if f==null:return false
	f.store_string(body)
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if not ok:return false
	if FileAccess.file_exists(path):
		if DirAccess.rename_absolute(path,prev)!=OK:return false
	if DirAccess.rename_absolute(tmp,path)==OK:return true
	if FileAccess.file_exists(prev):DirAccess.rename_absolute(prev,path)
	return false

func get_file(path,for_play=false):
	for ext in ["",".bak"]:
		if not FileAccess.file_exists(path+ext):continue
		var j=JSON.new()
		if j.parse(FileAccess.get_file_as_string(path+ext))==OK and j.data is Dictionary:
			if not for_play or validate_save(j.data):return j.data
	return {}

func story_layout():
	if segment=="" or not book.text.has(segment):return ""
	var parts=PackedStringArray()
	for row in book.text[segment]:
		var op=row.part[0]
		parts.append(row.test+" "+op+(" "+row.part[1] if op in ["+","-","~","@","*"] else ""))
	return "\n".join(parts)

func export_state():
	return {"version":3,"stamp":Time.get_unix_time_from_system(),"clock":Time.get_datetime_string_from_system(false,true).left(16),
		"playtime":total_time,"room":room,"x":feet.x,"y":feet.y,"face":face,"phase":phase,"flags":flags.duplicate(),"seen":seen.duplicate(),
		"log":logbook.duplicate(true),"pins":pinboard.duplicate(true),"told":told.duplicate(true),"agenda":agenda.todo,
		"layout":story_layout(),"segment":segment,"line":line_no,"say":say.duplicate(),"spoken":spoken,"previous":previous.duplicate(true),
		"picks":picks.duplicate(true),"art":vignette,"using_phone":using_phone,"table":table_mode,"topic":topic,
		"task":task.duplicate(true),"act":act,"start":stage_start,"steps":scene_steps}

func read_options():
	opt=cfg.defaults.duplicate(true)
	var s=get_file(save_name("options")) if not dev_mode or release_test else {}
	for k in opt:
		if s.has(k) and (s[k] is float or s[k] is int):
			var cap=10 if k in ["music","sound"] else 2 if k in ["help","speed"] else 1
			opt[k]=clampi(int(s[k]),0,cap)
		else:opt[k]=int(opt[k])

func get_save_names():
	for slot in all_slots:
		var data=get_file(save_name(slot),true)
		if validate_save(data):snaps[slot]=data
		else:snaps.erase(slot)

func validate_save(d):
	if not d is Dictionary or not d.has_all(["version","room","flags","log","stamp","clock","playtime","agenda","x","y","act","picks","say","previous","task","segment"]):return false
	if d.version!=3 or not sets.has(d.room):return false
	if not (d.flags is Dictionary and d.task is Dictionary and d.log is Array and d.picks is Array and d.say is Dictionary):return false
	if d.segment!="" and not book.text.has(d.segment):return false
	return preload("res://src/save_check.gd").valid(d)

func latest():
	var slot=""
	var last=-1.
	for s in ["now","auto","a","b","c"]:
		if snaps.has(s) and snaps[s].stamp>last:
			last=snaps[s].stamp
			slot=s
	return slot

func save(slot,quiet=false):
	if mode!="play" or editor_on or slot not in all_slots:return false
	var d=export_state()
	if not write_file(save_name(slot),JSON.stringify(d)):
		toast(ui("saveError"),6.)
		return false
	snaps[slot]=d
	if not quiet:toast(ui("saved"),1.9)
	return true

func read_slot(id):
	if not snaps.has(id) or not validate_save(snaps[id]):toast(ui("noSave"));return
	restore(snaps[id].duplicate(true))
	if not diag_input_ok():
		finish_chat()
		toast(ui("changed"),5.)

func diag_input_ok():
	for p in picks:
		if not book.text.has(p.to) and p.to!=".":return false
	if not say.is_empty() and not cast.has(say.who):return false
	return true

func restore(d):
	panes=[]
	pane=""
	panel_close(true)
	empty_input(true)
	act=d.get("act","")
	task=d.get("task",{})
	meter=.0
	room=d.get("room",cfg.start.place)
	face=int(d.get("face",1))
	turn_left=.0
	gait=.0
	feet=Vector2(d.get("x",cfg.start.x),d.get("y",cfg.start.y))
	phase=float(d.get("phase",.0))
	total_time=d.get("playtime",.0)
	flags=d.get("flags",{})
	seen=d.get("seen",{})
	seen[room]=true
	told=d.get("told",{})
	logbook=d.get("log",[])
	pinboard=d.get("pins",[])
	segment=d.get("segment","")
	line_no=int(d.get("line",0))
	say=d.get("say",{})
	spoken=d.get("spoken","")
	previous=d.get("previous",[])
	picks=d.get("picks",[])
	vignette=d.get("art","")
	using_phone=d.get("using_phone",false)
	table_mode=d.get("table",false)
	topic=d.get("topic","")
	stage_start=int(d.get("start",0))
	scene_steps=int(d.get("steps",0))
	stage_time_reset()
	step_nr=0
	refresh_step()
	progress_flash=.0
	momentum=ZERO
	cut_clock=.0
	cut_duration=.0
	listen_for=.0
	readgo=5.
	here_time=.0
	call_time=1.3
	alert_time=.0
	hold_list=.0
	queue_save=false
	ending=0
	mode="play"
	mix_room()
	last_pos=feet
	if task.has("moving"):task.moving=false

func new_game():
	restore({})
	sound("key",-18.)
	call_time=.4

func return_home():
	if mode=="play":save("now",true)
	pane=""
	panes=[]
	empty_input(true)
	mode="home"
	alert_time=.0
	editor_on=false
	table_mode=false
	act=""
	say={}
	picks=[]
	vignette=""
	mix_room()

func time_label(s):
	return "%d 小时 %02d 分"%[int(s/3600),int(s/60)%60] if s>=3600 else "%d 分 %02d 秒"%[int(s/60),int(s)%60]

func wait_tick(dt):
	if pane!="" or editor_on:return
	here_time+=dt
	if cut_clock>.0:cut_clock=maxf(.0,cut_clock-dt)
	if mode!="play":return
	total_time+=dt
	if queue_save and not dialog() and act=="" and cut_clock<=.0:
		queue_save=false
		save("auto",true)
	listen_for+=dt
	if dialog():
		if opt.auto==1 and picks.is_empty():
			readgo-=dt
			if readgo<=0.:forward_line()
	elif not is_busy():
		street_time+=dt
		progress_flash=maxf(.0,progress_flash-dt)
		if momentum.length()<.2 and destination.is_empty():idle_for+=dt
		else:idle_for=.0
		if not has("case") and room=="rain":
			call_time-=dt
			if call_time<.0:
				sound("phone",-14. if here_time<10. else -20.)
				call_time=5.8 if here_time<10. else 11.3

func keep_point(id):
	if mode!="play" or dialog() or table_mode or act!="":return
	var d=export_state()
	snaps[id]=d
	if not write_file(save_name("point_"+id),JSON.stringify(d)):toast(ui("saveError"))

func return_point(id):
	var d=snaps.get(id,{})
	if not validate_save(d):d=get_file(save_name("point_"+id),true)
	if validate_save(d):
		restore(d.duplicate(true))
		save("now",true)
	else:read_slot("auto")
