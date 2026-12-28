extends "res://code/ink.gd"

var nodes = {}
var decisions = []
var says = {}
var reveal = 0.0
var head_style = ""
var last_face = ""
var previous_face = ""
var face_age = 0.0
var beat_age = 0.0
var caption_age = 0.0
var last_line = ""
var line_at = 0
var log_view = 0
var end_instant = false
var story_load = []
var story_err = {}
var origin_talk = ""
var known_tests = []
var focus_position = Vector2(0,0)
var prev_action = ""
var look_here=Vector2(-1,-1)
var acts_hit = 0

func load_script():
	nodes.clear()
	var folder = root_dir.path_join("words")
	var fl = DirAccess.get_files_at(folder)
	fl.sort()
	for file in fl:
		if file.get_extension()!="txt":
			continue
		var node = ""
		var line_nr = 0
		for source in read_file("words/"+file).split("\n"):
			line_nr+=1
			var line=source.strip_edges()
			if line.is_empty() or line.begins_with("#"):
				continue
			if line.begins_with("[") and line.ends_with("]"):
				node = line.substr(1,line.length()-2)
				if nodes.has(node):
					warn_data("重复段落 "+node)
				nodes[node] = []
				continue
			if node.is_empty():
				warn_data("段落标题缺失 "+file+" "+str(line_nr))
				continue
			var line_cond = ""
			if line.begins_with("?"):
				line_cond = line.get_slice(" ",0).substr(1)
				line=line.substr(line_cond.length()+2)
			var a = line.split("|")
			var typ = a[0]
			if typ.begins_with("@"):
				nodes[node].append(["do",line_cond,typ.substr(1),a[1] if a.size()>1 else ""])
			elif typ.begins_with(">") and a.size()==2:
				nodes[node].append(["choice",line_cond,typ.substr(1),a[1]])
			elif a.size()==2:
				if not cast.has(typ) and not typ.begins_with("$"):
					warn_data("找不到说话人 "+file+" "+str(line_nr)+" "+typ)
				nodes[node].append(["line",line_cond,typ,a[1].replace("\\n","\n")])
			else:
				warn_data("读不懂这行 "+file+" "+str(line_nr)+" "+line)
	for n in nodes:
		for row in nodes[n]:
			if (row[0]=="choice" or (row[0]=="do" and row[2]=="goto")) and not nodes.has(row[3]) and not "{" in row[3]:
				warn_data(n+" 转向的段落不存在 "+row[3])
			if row[2]=="clue" and not memory.has(row[3]):
				warn_data("缺少物证 "+row[3])

func test(key):
	if key.is_empty() or key=="*":
		return true
	if key.begins_with("!"):
		return not test(key.substr(1))
	if key.begins_with("+"):
		return key.substr(1) in g.clues
	if key.begins_with("^"):
		return key.substr(1) in g.proof
	if key.begins_with("#"):
		return key.substr(1) in g.pin
	if key.begins_with(":"):
		return key.substr(1) in g.spoken
	if key.begins_with("act>"):
		return g.act > int(key.substr(4))
	if key.begins_with("count>"):
		return g.proof.size() > int(key.substr(6))
	if key.begins_with("has>"):
		return g.clues.size() > int(key.substr(4))
	if "=" in key:
		return str(g.get(key.get_slice("=",0),""))==key.get_slice("=",1)
	if key.begins_with("pair."):
		return key.substr(5) in g.pair
	if key.begins_with("first."):
		return g.habits.size()>0 and g.habits[0]==key.substr(6)
	if key in g.habits or g.lesson==key:
		return true
	return flag(key)

func check(expr):
	for any in expr.split("/"):
		var ok = true
		for clause in any.split("&"):
			if not test(clause):
				ok = false
				break
		if ok:
			return true
	return false

func real_id(id):
	if id.begins_with("$"):
		if id=="$skill":
			return g.lesson
		if id=="$a" or id=="$b":
			return g.habits[0 if id=="$a" else 1]
		if id=="$echo" or id=="$other":
			return traits.habits[g.habits[0 if id=="$echo" else 1]][3]
		return str(g.get(id.substr(1),"n"))
	return id

func expand(t):
	if not "{" in t:
		return t
	t=t.replace("{等了}",str(int(g.get("chair_seconds",0.))))
	t=t.replace("{下数}",str(house.cord.numerals[clampi(int(g.pulls),0,9)]))
	t=t.replace("{明}",str(int(g.other.get("silent",0)))).replace("{暗}",str(int(g.other.get("ring",0))))
	t=t.replace("{甲}",memory.get(g.pin[0],[""])[0] if g.pin.size()==2 else "")
	t=t.replace("{乙}",memory.get(g.pin[1],[""])[0] if g.pin.size()==2 else "")
	for index in range(4):
		var token=["{窗前}","{桌下}","{耳语}","{举杯}"][index]
		if token in t:
			t=t.replace(token,call("offer_name",index))
	for k in ["stance","room","route","trail","lesson","ending","foil","hand","witness","why","main","send","table"]:
		t = t.replace("{"+k+"}",str(g.get(k,"")))
	return t.replace("{化名}",g.nickname) if "{化名}" in t else t

func remember(id,reflection=false):
	var original=memory[id][3 if reflection else 1]
	var note=g.noticed.get(id,[])
	if note.size()==2:return note[1 if reflection else 0]
	return expand(original)

func clue(id):
	if memory.has(id) and id not in g.clues:
		g.clues.append(id)
		var detail=memory_sources.get(g.talk,[])
		if detail.size()==3 and detail[0]==id:
			g.noticed[id]=[expand(detail[1]),expand(detail[2])]
		else:
			g.noticed[id]=[expand(memory[id][1]),expand(memory[id][3])]
		# Freeze only lines the player actually heard. These fragments survive log rotation.
		g.quotes[id]=g.log.slice(maxi(0,g.log.size()-4))
		g.pending[id]=3 if g.log.size()<2 else 2
		g.flags.fresh = true
		fx("page",0.33,1.05)
	elif not memory.has(id):
		warn_data("未配置 "+id)

func log_line(id,s):
	g.log.append([id,s])
	for key in g.pending.keys():
		g.quotes[key].append([id,s])
		g.pending[key]-=1
		if g.pending[key]<=0:
			g.pending.erase(key)
	if g.log.size()>420:
		g.log.pop_front()
		g.roll=maxi(0,g.roll-1)

func add_note(t):
	g.note = expand(t)
	if not g.diary.has(g.note):
		g.diary.append(g.note)
	g.flags.update = true

func set_node(id):
	if not nodes.has(id):
		warn_data("未写段落 "+id)
		return false
	g.talk=id
	g.index=0
	if not id in g.spoken:
		g.spoken.append(id)
	return true

func talk(id,base=""):
	if mode!="talk":
		g.view=[look_here.x,look_here.y] if look_here.x>=0 and mode=="stage" else []
		look_here=Vector2(-1,-1)
		g.talk_from=mode
		display_base = base if not base.is_empty() else (mode if mode in ["tape","lift","water","abyss","splice","cross","returning"] else "stage")
		if base=="stage":
			g.talk_from="stage"
		g.face=""
		g.hue=""
		last_face=""
		previous_face=""
		g.roll = g.log.size()
		head_style=""
		beat_age=0
	face_age = 0.0
	modal=""
	swap("talk")
	if set_node(id):
		seek()
	else:
		walk_back()

func walk_back():
	g.pending.clear()
	g.talk = ""
	g.index = 0
	g.face = ""
	g.hue = ""
	decisions=[]
	says={}
	swap("stage")
	g.talk_from="stage"
	display_base="stage"
	call("reset_motion")
	save_to()
	call("stage_back")

func command(cmd,arg):
	match cmd:
		"set":
			for token in arg.split(","):
				g.flags[token]=true
		"clear":
			for token in arg.split(","):
				g.flags.erase(token)
		"value":
			var k = arg.get_slice("=",0)
			g[k] = arg.get_slice("=",1)
		"act":
			g.act = int(arg)
		"goto":
			if not set_node(arg):
				walk_back()
		"back":
			walk_back()
		"note":
			add_note(arg)
		"clue":
			clue(arg)
		"evidence":
			if arg not in g.proof:
				g.proof.append(arg)
		"music":
			track = arg
		"fx":
			fx(arg)
		"base":
			display_base = arg
		"face":
			g.face = arg
			last_face = arg
			face_age = 0.0
		"room":
			g.room=arg.get_slice(",",0)
			g.x=float(arg.get_slice(",",1))
			display_base="stage"
		"look":
			g.dir=float(arg)
		"play":
			g.talk=""
			decisions=[]
			says={}
			call("play",arg)
		"take":
			g.trail=arg
			fx("pick")
		"route":
			g.route=arg
			g.act=3
			track="below"
			fx("thud",0.55)
		"end":
			g.ending = arg
			g.act = 4
			g.talk=""
			swap("finish")
			save_to()
		"mind":
			walk_back()
			call("open_mind")
		_:
			warn_data("未知指令 "+cmd)

func is_thought(id):
	return id in traits.lesson or id in traits.habits or id in ["wife","friend","son","aunt","teacher"]

func enter_speech(entry,is_restore=false):
	var sp=real_id(entry[2])
	var s=expand(entry[3])
	says = {"id":sp,"body":s}
	var face = sp if not ink_face(sp).is_empty() else g.face
	if face!=last_face or (sp!="n" and is_thought(sp)!=is_thought(g.hue)):
		previous_face=last_face
		last_face=face
		face_age=0.0
	if sp!="n":
		g.hue=sp
	g.face = face
	focus_item=0
	reveal = 10000.0 if not quality.pace or is_restore else 1.0
	caption_age=0.0
	if not is_restore:
		log_line(sp,s)
	decisions.clear()
	# Only present a choice on the final visible speech of this beat.
	var c = g.index+1
	while g.talk in nodes and c<nodes[g.talk].size():
		var r = nodes[g.talk][c]
		if check(r[1]):
			if r[0]!="choice":
				break
			decisions.append([expand(r[2]),expand(r[3])])
		c+=1

func seek(is_restore=false):
	decisions.clear()
	for _i in range(110):
		if mode!="talk":
			return
		if g.talk not in nodes or g.index>=nodes[g.talk].size():
			walk_back()
			return
		var entry = nodes[g.talk][g.index]
		if not check(entry[1]):
			g.index+=1
			continue
		match entry[0]:
			"do":
				g.index+=1
				command(entry[2],expand(entry[3]))
				if entry[2] in ["play","back","end","mind"]:
					return
			"line":
				enter_speech(entry,is_restore)
				if not is_restore and (g.index<2 or not decisions.is_empty()):
					save_to()
				return
			"choice":
				warn_data("选择前没有正文 "+g.talk+" "+str(g.index))
				walk_back()
				return
	warn_data("循环跳转 "+g.talk)
	walk_back()

func advance(which=-1,immediate=false):
	if mode!="talk" or says.is_empty():
		return
	if not immediate and reveal<says.body.length() and which<0:
		reveal=10000
		return
	if decisions.size()>0:
		if which<0 or which>=decisions.size():
			reveal=10000
			return
		var answer=decisions[which]
		if g.act==2 and answer[1] in ["take_radio","take_lift","take_water","take_screen","take_table"]:
			# Keep this investigation, including its false leads, with its own save.
			g.erase("reserve")
			g.mode=mode
			g.stage=display_base
			g.scene=track
			g.seconds=live_time
			g.reserve=g.duplicate(true)
		log_line("you",answer[0])
		if not set_node(answer[1]):
			walk_back()
			return
		fx("pick",0.45)
	else:
		g.index+=1
	seek()

func tick_talk(dt):
	face_age+=dt
	beat_age+=dt
	caption_age+=dt
	if not says.is_empty() and reveal<says.body.length():
		reveal+=dt*(64.0 if quality.pace else 5000.0)

func close_scene():
	return mode=="talk" and display_base=="stage" and g.get("view",[]).size()==2 and g.act<3

func witness_frame(person,hue,phantom,v):
	if person=="" or ink_face(person)=="":
		return
	var src=ink_face(person)
	var plate=plates.faces.get(src,"")
	if has_plate(plate):src=plate_index[plate]
	var key=src.get_slice(":",0)
	var tex=pic(key)
	var base=Rect2(Vector2.ZERO,tex.get_size())
	if ":" in src:
		base.size.x*=0.55 if key=="keeper" else 0.5
		if src.ends_with("1"):base.position.x+=base.size.x
	var s=minf(base.size.x,base.size.y*0.64)
	var crop=Rect2(base.position.x+(base.size.x-s)*0.5,base.position.y,s,s*0.86)
	var origin=Vector2(655+(1.0-v)*16,203)
	if phantom:
		origin.x-=60
		hair(Vector2(110,630),origin,Vector2(-61,-67),Vector2(366,352),TAR,13)
		ribbon(Vector2(139,562),origin,Vector2(-96,37),Vector2(367,482),18,v)
	draw_set_transform(origin,(-0.095 if phantom else 0.04))
	var size=335 if phantom else 276
	var bounds=Rect2(-size*0.5,-size*0.43,size,size*0.86)
	draw_rect(bounds.grow(10),TAR)
	draw_rect(bounds.grow(4),MILK)
	draw_rect(bounds,hue)
	blob(Vector2(0,0),size*0.39,BLUE if phantom else MILK)
	sprite(key,bounds,crop,Color(1,1,1,0.7+0.3*v))
	draw_set_transform(Vector2.ZERO)
	if phantom and has_plate("36"):
		lay("36",Rect2(336,231,583,234),GOLD,true)
	elif phantom:
		waves(Vector2(432,379),Vector2(900,33),Vector2(685,247),Vector2(956,517),GOLD,11,7)

func talk_skin():
	if says.is_empty():
		return
	var sp=says.id
	var person=g.face
	if display_base=="clipping":
		person=""
	var c=ink(g.hue)
	var phantom=is_thought(g.hue)
	var v=1.0 if not quality.motion else 1-pow(1-clampf(face_age/0.20,0,1),3)
	var k=1.0 if not quality.motion else 1-pow(1-clampf(beat_age/0.24,0,1),3)
	var h=865
	var bx=837
	var mx = 530 if not phantom else 505
	var scenic=display_base not in ["stage",""]
	var big = phantom or person in ["hero","grin","pale"]
	if big:
		h = 1060
	if scenic:
		call("panel_face",person,c,phantom,v)
	elif close_scene():
		witness_frame(person,c,phantom,v)
	elif person in ["you","hero","grin","pale","scared","groom","lu","cook","dir","bride","coat","he"] or is_thought(person):
		box(0,0,1600,900,Color(TAR,0.23*k))
		var ink_bg = (c if not phantom else BLUE)
		quad(Vector2(193+80*(1-k),900),Vector2(461+90*(1-k),74),Vector2(1000,8),Vector2(1024,900),Color(ink_bg,0.90*k))
		quad(Vector2(184,900),Vector2(452,74),Vector2(465,70),Vector2(199,900),TAR)
		if phantom:
			blob(Vector2(546,360),300,Color(c,0.97))
			ribbon(Vector2(-40,250),Vector2(1040,36),Vector2(366,-120),Vector2(561,501),31,v)
		else:
			pen(Vector2(135,858),Vector2(253,478),MILK,2.5)
			pen(Vector2(336,84),Vector2(758,48),MILK,2.5)
		var y=88 if not big else 23
		var mirror = person not in ["grin","scared","bride","coat","he","friend","soft","cook","win","teacher"]
		var lean = cos(tick*1.7)*2.5 if quality.motion else 0.0
		if person=="hero":
			mirror=false
		portrait(person,mx+(v-1.0)*57,y+lean+(1-v)*14,h,mirror,Color(1,1,1,0.58+v*0.42))
		if phantom:
			ribbon(Vector2(-46,704),Vector2(957,676),Vector2(274,1028),Vector2(689,434),15,4)
		elif person=="hero":
			waves(Vector2(-20,852),Vector2(980,593),Vector2(422,945),Vector2(612,651),RED,17,11)
	# Leave a gutter for the previous line even on the first frame of a cut.
	var sh = 16*(1.0-k)
	quad(Vector2(bx+50+sh,0),Vector2(1650,0),Vector2(1650,900),Vector2(bx-16+sh,900),TAR)
	quad(Vector2(bx+53+sh,0),Vector2(bx+60+sh,0),Vector2(bx+sh,900),Vector2(bx-11+sh,900),c if phantom else MILK)
	if has_plate("32"):
		var border=use_plate("32")
		var size_b=border.get_size()
		draw_set_transform(Vector2(bx+54+sh,-7),.078)
		draw_texture_rect_region(border,Rect2(-13,0,29,930),Rect2(0,0,size_b.x*.18,size_b.y),c if phantom else RICE)
		draw_set_transform(Vector2.ZERO)
	if phantom:
		pen(Vector2(bx+43+sh,0),Vector2(bx-12+sh,900),RED,3)
	var x = 953.0
	var width=553.0
	var size = [25,28,32][int(quality.font)]
	var line_h = roundf(size*1.52)
	var choices_h = 0.0
	var opt_size = [23,25,28][int(quality.font)]
	for row in decisions:
		choices_h += maxf(60.0,lines_for(row[0],width-30,opt_size,heavy).size()*(opt_size*1.36)+23)
	var body_h = lines_for(says.body,width,size,SANS).size()*line_h
	var total_h=body_h+choices_h+118
	var title_y=clampf(442-total_h*0.42,101,319)
	if title_y+total_h>850:
		title_y=maxf(64,850-total_h)
	var upper=title_y-107
	var prev=g.log.size()-2
	if upper>56 and prev>=int(g.roll):
		var same = g.log[prev]
		var history_line = actor(same[0])
		if history_line!="":
			history_line += "　"
		history_line += same[1].replace("\n"," ")
		var hl=lines_for(history_line,width,20)
		if hl.size()>2:
			hl=[hl[-2],hl[-1]]
			hl[0]="…"+hl[0].substr(1)
		for j in range(hl.size()):
			text_at(hl[j],x,upper+(2-hl.size()+j)*30,20,Color(color_sheet.quiet))
	var start_y=title_y
	if sp!="n":
		text_at(actor(sp),x,start_y,35,c,heavy)
		var ln = tw(actor(sp),35,heavy)
		if phantom:
			star(Vector2(x+ln+24,start_y+25),10,c)
		pen(Vector2(x+ln+49,start_y+26),Vector2(1480,start_y+26),Color(c,0.41),1.4)
	var y = para(says.body,x,start_y+(78 if sp!="n" else 38),width,size,RICE if sp!="n" else MILK,SANS,line_h,int(reveal))
	if reveal>=says.body.length():
		if decisions.is_empty():
			var oy=13+4*sin(tick*3)
			poly([Vector2(x,y+oy+11),Vector2(x+16,y+oy+11),Vector2(x+8,y+oy+21)],c)
		else:
			y+=33
			var j=0
			for row in decisions:
				var ah=maxf(60,lines_for(row[0],width-30,opt_size,heavy).size()*(opt_size*1.36)+23)
				var hvr = hot("choose."+str(j),Rect2(x-10,y,width+17,ah-1))
				if hvr or (pad_help and focus_item==j):
					skew(x-19,y+2,width+47,ah-6,RED,10,-2)
					chevron(Vector2(x+4,y+ah*0.5),false,RICE,9)
				else:
					blob(Vector2(x+3,y+ah*0.5),3.5,GOLD)
				para(row[0],x+25,y+8,width-30,opt_size,RICE if hvr or (pad_help and focus_item==j) else GOLD,heavy,opt_size*1.36)
				y+=ah
				j+=1
	if debug_run and y>873:
		warn_data("文字越界 "+g.talk+" "+str(g.index)+" y="+str(y))

func handle_talk(id):
	if id.begins_with("choose."):
		advance(int(id.get_slice(".",1)))
	else:
		advance()
