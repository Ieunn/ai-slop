extends RefCounted
## All reader-facing materials are normal UTF-8 files in Book. Nothing is
## fetched or interpreted as executable code. The compiled copy of this script
## never needs access to the authoring workstation.
const Tests=preload("res://src/fields.gd")
const TABLES=["art","rooms","guide","crew","evidence","settings","ui","roundtable","letters","shots","dolls","sound","calls"]
var base=""
var data={}
var text={}
var locations={}
var art={}
var faults=[]
var warnings=[]
var file_store={}
var stamps={}
var over={}
var rev=""

func load_issue(directory:String,cache:Variant=null)->bool:
	base=directory.simplify_path()
	if not DirAccess.dir_exists_absolute(base):
		faults.append("找不到内容目录  "+base)
		return false
	for name in TABLES:
		var path="data/"+name+".json"
		var reader=JSON.new()
		var code=reader.parse(file_body(path))
		if code!=OK:
			faults.append("%s  第 %d 行  %s"%[path,reader.get_error_line(),reader.get_error_message()])
			continue
		data[name]=reader.data
	var files=DirAccess.get_files_at(base.path_join("lines"))
	files.sort()
	for k in files:
		if k.get_extension().to_lower()=="txt":
			_add_lines("lines/"+k)
	if text.is_empty():faults.append("没有找到对白。请检查 Book/lines。")
	if faults.size()>0:return false
	Tests.verify(data,faults)
	if faults.size()>0:return false
	check_structure()
	extra_rules()
	verify_lookups()
	if faults.size()>0:return false
	if cache!=null:
		for key in data.art:
			if not cache.art.has(key):continue
			var oldrow=cache.data.art.get(key,"")
			if oldrow!=data.art[key]:continue
			var file=asset(key)
			if cache.stamps.get(key,"")==fingerprint(file):
				art[key]=cache.art[key]
				stamps[key]=cache.stamps[key]
	warm_pictures()
	return faults.size()==0

func check_structure():
	for name in TABLES:
		if typeof(data[name])!=TYPE_DICTIONARY:faults.append(name+".json 的最外层应该是一组带名字的项目。")
	if not faults.is_empty():return
	for n in data.art:
		if not data.art[n] is String or not safe(data.art[n]) or not FileAccess.file_exists(asset(n)):
			faults.append("图像路径有误  "+str(n)+"  "+str(data.art[n]))
	for id in text:
		var block=text[id]
		if block.size()==0:faults.append("对白段落没有内容  "+id)
		for line in block:
			var a=line.part
			var k=a[0]
			var where=locations[id][0]+"   "+str(line.line)
			if k in [">","~"]:
				if k==">" and a.size()<3:
					faults.append(where+"   选项少了去处")
					continue
				var dest=a[2] if k==">" else a[1]
				if dest!="." and not text.has(dest):faults.append(where+"   跳转不到 "+dest)
			elif k not in ["+","-","@","*"] and not data.crew.has(k.trim_suffix("2").trim_suffix("3")):
				faults.append(where+"   找不到说话的人 "+k)
	for r in data.rooms:
		var room=data.rooms[r]
		if not room is Dictionary or not room.has_all(["art","name","left","right","spots","ground"]):
			faults.append(r+" 的场景设置不完整")
			continue
		if not data.art.has(room.art):faults.append("找不到场景图  "+room.art)
		for edge in ["left","right"]:
			if not data.rooms.has(room[edge]):faults.append(r+" 的门通向不存在的地点 "+str(room[edge]))
		var found=[]
		for sp in room.spots:
			if not sp is Dictionary or not sp.has_all(["id","label","x","y","act"]):
				faults.append(r+" 有一个可互动位置缺少属性")
				continue
			if sp.id in found:faults.append(r+" 里有重名的位置 "+sp.id)
			found.append(sp.id)
			if not (sp.x is int or sp.x is float) or not (sp.y is int or sp.y is float):faults.append(r+"/"+sp.id+" 的位置应该是数字")
			if sp.get("actor","")!="" and not data.crew.has(sp.actor):faults.append(r+" 找不到人物 "+sp.actor)
	for path in ["phone","bellTooSoon"]:
		if not text.has(path):faults.append("请保留开场对白 "+path)
	if not data.guide.has("steps"):faults.append("guide.json 里没有引导步骤")
	else:
		for step in data.guide.steps:
			if not step is Dictionary or not step.has_all(["at","todo","aim","when"]):
				faults.append("引导步骤缺少属性")
				continue
			var r=step.at.get_slice(".",0)
			var id=step.at.get_slice(".",1)
			if not data.rooms.has(r) or not data.rooms[r].has("spots"):
				faults.append(step.at+" 的地点不存在")
				continue
			var found=false
			for sp in data.rooms[r].spots:
				if sp is Dictionary and sp.get("id","")==id:found=true
			if not found:faults.append("引导指向了不存在的位置 "+step.at)

func fingerprint(path):
	return str(FileAccess.get_modified_time(path))+"-"+FileAccess.get_md5(path)

func safe(relative):
	if not relative is String:return false
	return not relative.is_empty() and not relative.begins_with("/") and not relative.contains("..") and not relative.contains(":") and not relative.contains("\\")

func file_body(relative):
	if file_store.has(relative):return file_store[relative]
	var path=base.path_join(relative)
	if not safe(relative) or not FileAccess.file_exists(path):
		faults.append("没找到 "+relative)
		return ""
	var body=FileAccess.get_file_as_string(path).trim_prefix("\ufeff").replace("\r","")
	file_store[relative]=body
	return body

func asset(id):
	return base.path_join("art").path_join(data.art.get(id,""))

func picture(id):
	if art.has(id):return art[id]
	if not data.art.has(id):
		if not ("图像编号不存在 "+id) in faults:faults.append("图像编号不存在 "+id)
		return null
	var f=asset(id)
	var img=Image.load_from_file(f)
	if img==null or img.is_empty():
		if not ("图像打不开 "+id) in faults:faults.append("图像打不开 "+id)
		return null
	if img.get_width()>=512:img.generate_mipmaps()
	var res=ImageTexture.create_from_image(img)
	art[id]=res
	stamps[id]=fingerprint(f)
	return res

func _add_lines(filename:String):
	var origin=file_body(filename).split("\n")
	var id=""
	for i in origin.size():
		var line=origin[i].strip_edges()
		if line.is_empty() or line.begins_with("#"):continue
		var where=filename+"   "+str(i+1)
		if line.begins_with("["):
			if not line.ends_with("]"):
				faults.append(where+"   段落标题需要右方括号")
				continue
			id=line.substr(1,line.length()-2).strip_edges()
			if text.has(id):
				faults.append(where+"   重复的段落名  "+id)
				continue
			text[id]=[]
			locations[id]=[filename,i+1]
			continue
		var cond=""
		if line.begins_with("?"):
			if not line.contains(" "):
				faults.append(where+"   条件后面请留一个空格")
				continue
			cond=line.get_slice(" ",0).substr(1)
			line=line.substr(line.find(" ")+1).strip_edges()
		var pieces=line.split("|")
		if id=="" or pieces.size()<2:
			faults.append(where+"   这句话没有段落名，或者少了分隔线  |")
			continue
		var a=[]
		for part in pieces:a.append(part.strip_edges().replace("\\n","\n"))
		text[id].append({"part":a,"test":cond,"line":i+1})


func warm_pictures():
	# Read the pictures while the book is opened, not halfway through a step.
	# Main thread alone creates the textures. Decode ordinary images in parallel.
	var requests=[]
	var images=[]
	for key in data.art:
		if not art.has(key):
			requests.append(asset(key))
			images.append(null)
	if requests.is_empty():return
	var task=WorkerThreadPool.add_group_task(func(i):
		var im=Image.new()
		if im.load(requests[i])==OK and not im.is_empty():
			if im.get_width()>=512:im.generate_mipmaps()
			images[i]=im
	,requests.size(),mini(6,requests.size()))
	WorkerThreadPool.wait_for_group_task_completion(task)
	for key in data.art:
		if art.has(key):continue
		var i=requests.find(asset(key))
		if i<0 or images[i]==null:
			faults.append("图片打不开  "+data.art[key])
			continue
		art[key]=ImageTexture.create_from_image(images[i])
		stamps[key]=fingerprint(asset(key))

func require_keys(dict,keys,path):
	for key in keys:
		if not dict.has(key):faults.append(path+" 缺少 "+str(key))

func extra_rules():
	var q0=data.calls
	if q0.voices.size()!=3 or q0.check.size()!=6:faults.append("calls.json  请保留三个人的纸条和六处线索。")
	for v in q0.voices:
		if not data.crew.has(v.key) or v.pieces.size()!=3 or v.shuffle.size()!=3 or not (0.0 in v.shuffle and 1.0 in v.shuffle and 2.0 in v.shuffle):faults.append("calls.json  每排需要三张不同的纸条。")
	for a0 in q0.check:
		if int(a0[0])<0 or int(a0[0])>=9 or not a0[0].is_valid_int() or not a0[1].is_valid_int():faults.append("calls.json  请检查线索的位置。")
	var c=data.settings
	var nav=data.roundtable
	var a=data.shots
	var ds=data.dolls
	require_keys(data.rooms,["rain","lobby","wardrobe","cut","sound","meal","pier",c.start.place],"rooms.json")
	require_keys(data.art,["her","people","cover","dusk","crew","rig","coat","sitting","things","table","evidence","through","lunchtin","quiet","wood",nav.art,a.film.art,a.drawer.get("art","")],"art.json")
	require_keys(data.crew,["小祝","祝好","我","钟叔","兰姨","石榴","甘导","阿曲","谢蔓"],"crew.json")
	require_keys(c.keys,["interact","map","notes","meet","tips","nearby","back","forward","previous","up","down","travel","review","editor","save","read","rehearse","quote","reload","fullscreen"],"settings.json / keys")
	var pressed={}
	for key in c.keys:
		for s in c.keys[key]:
			var k=OS.find_keycode_from_string(s)
			if k==KEY_NONE:faults.append("settings.json / keys  认不出按键 "+s)
			if pressed.has(k) and pressed[k]!=key:faults.append("settings.json / keys  重复使用了按键 "+s)
			pressed[k]=key
	for key in c.colors:
		var s=c.colors[key].trim_prefix("#")
		if s.length() not in [3,4,6,8] or not s.is_valid_hex_number(false):faults.append("settings.json / colors  请检查颜色 "+key)
	for k in ["size","large"]:
		if c.text[k]<13 or c.text[k]>56:faults.append("settings.json / text  字号请用 13 到 56 的数字。")
	if c.walk.actor<=0 or c.walk.get("speed",322)<50 or c.walk.get("accel",2300)<100:faults.append("settings.json / walk  请检查人物大小、速度和加速度。")
	if ds.turn.boxes.size()!=6 or ds.turn.seconds<.0 or ds.turn.height<10:faults.append("dolls.json / turn  请检查转身时间、高度和六个姿势。")
	for k in ["thigh","shin","step","ease_in","ease_out","scale"]:
		if ds[k]<=0:faults.append("dolls.json  这里需要正数 "+k)
	for k in ["rig","coat"]:
		require_keys(ds[k],["head","body","waist","upper","lower","call","thigh","shin","shoe"],"dolls.json / "+k)
		for key in ds[k]:
			var joint=ds[k][key]
			if joint[2] is Array and joint[2]==joint[1]:faults.append(k+"/"+key+" 的两个关节点不能重叠。")
	for k in data.crew:
		var ch=data.crew[k]
		if ch.has("face"):
			if not data.art.has(ch.face) or not ch.has("slot") or ch.slot<0 or ch.slot>5:faults.append("crew.json  请检查人物头像 "+k)
		if ch.has("alt") and not data.art.has(ch.alt):faults.append("crew.json  请检查第二张头像 "+k)
	for k in data.letters.settings:
		if not c.defaults.has(k[0]) or c.defaults[k[0]]<0 or c.defaults[k[0]]>=(11 if k[0] in ["sound","music"] else k[2].size()):faults.append("请检查设置选项 "+k[0])
	var destinations=["@table"]
	for key in data.rooms:
		var loc=data.rooms[key]
		if loc.ground>815 or loc.ground<90:faults.append("rooms.json / "+key+"  地面不在可走的范围里。")
		for sp in loc.spots:
			destinations.append(key+"."+sp.id)
			if sp.has("actor") and not sp.has_all(["stand","height"]):faults.append("rooms.json / "+key+" / "+sp.id+"  人物缺少站位或身高。")
			if sp.act.begins_with("go:"):
				if not data.rooms.has(sp.act.substr(3)):faults.append(key+" 找不到 "+sp.act)
			elif not data.guide.actions.has(sp.act) and not text.has(sp.act):faults.append(key+" 找不到对白或互动 "+sp.act)
	for i in data.evidence.items:
		if not i.at in destinations:faults.append("evidence.json  没有这个位置 "+i.at)
	for k in data.guide.people:
		if data.guide.people[k][0] not in destinations or not data.crew.has(k):faults.append("guide.json  人物或地址不对 "+k)
	for k in data.guide.actions:
		for act in data.guide.actions[k]:
			if not text.has(act[1]) and act[1] not in ["@film","@table","@drawer","@seats","@poster","@walktest","@foley","@calls"]:faults.append("guide.json / actions  请检查去处 "+act[1])
	if data.guide.icons.size()!=data.guide.tiles.size():faults.append("guide.json  地图上图和文字的个数不一致。")
	if data.guide.steps.back().when!="*":faults.append("guide.json  请在步骤列表末尾保留一条默认引导。")
	for m in data.guide.tiles:
		if m[0]!="@table" and not data.rooms.has(m[0]):faults.append("guide.json  地图上有未知地点 "+m[0])
	for b in nav.extra+nav.parties:
		if not data.crew.get(b[1],{}).has_all(["face","slot","why"]):faults.append("roundtable.json  这位客人缺少人物资料 "+b[1])
		if not nav.remarks.has(b[1]):faults.append("roundtable.json  请补上 "+b[1]+" 的介绍。")
	for i in range(1,7):
		if nav.places.get(str(i),[]).size()!=i:faults.append("roundtable.json  请检查 "+str(i)+" 个人的坐法。")
	require_keys(text,[nav.first],"二〇三开场对白")
	for q in nav.topics:
		if q.first.size()<6:faults.append(q.name+" 要有六个人的回应。")
		require_keys(text,q.first,"二〇三 / "+q.name)
	for q in a.seats.parties:require_keys(text,[q.story],"晚饭")
	if a.seats.parties.size()!=3 or a.foley.voices.size()!=3 or a.things.size()<9 or a.foley.timeline.size()<3 or a.foley.length<=0:faults.append("shots.json  请检查晚饭的坐法、录音和物品列表。")
	if data.evidence.columns.size()<5:faults.append("evidence.json  请保留五个栏目。")
	for i in text:
		for item in text[i]:
			var parts=item.part
			var path=locations[i][0]+"  第 %d 行  "%item.line
			if parts[0]=="*" and parts[1]!="." and (not a.splash.has(parts[1]) or not data.art.has(parts[1])):faults.append(path+"找不到画面 "+parts[1])
			if parts[0]=="@" and parts[1] not in ["checkpoint","end","ring","hang","sound","seat","door","clear","reply","compare","findChung","walktest","drawer","film","poster","table","seats","foley","calls"]:faults.append(path+"没有这个动作 "+parts[1])
			if parts[1].strip_edges()=="":faults.append(path+"少了内容。")
			if parts[0]==">" and parts.size()>4:faults.append(path+"选项内容里请别用竖线。")


func verify_lookups():
	# Cross-file references checked before installing a new edition. Report the
	# item in the editable file rather than crashing half a scene later.
	var a=data.shots
	var guide=data.guide
	var nav=data.roundtable
	var c=data.settings
	var common=["小祝","祝好","钟叔","兰姨","石榴","甘导","阿曲","谢蔓"]
	require_keys(guide.people,common,"guide.json / people")
	for who in common:
		if not data.crew.get(who,{}).has_all(["face","slot","job"]):faults.append("crew.json  请补上头像、位置和工作  "+who)
	require_keys(data.letters.menu,["pause","options","plan","map","tips","review","notes","files","credits","error","quit","leave","load","overwrite","new"],"letters.json / menu")
	require_keys(data.letters.prompts,["quit","leave","load","overwrite","new"],"letters.json / prompts")
	require_keys(data.letters.slots,["now","auto","a","b","c"],"letters.json / slots")
	require_keys(nav.board,["go"],"roundtable.json / board")
	require_keys(a.poster,["name","caption","sub","read","after"],"shots.json / poster")
	require_keys(a.drawer,["art","go","name","guide","other","other2","action","blank","initial","paper","receipt"],"shots.json / drawer")
	require_keys(text,[a.poster.get("after",""),a.drawer.get("go","")],"shots.json")
	require_keys(data.rooms,[a.rehearsal.room],"shots.json / rehearsal")
	if a.rehearsal.start>=a.rehearsal.mark or a.rehearsal.mark>=a.rehearsal.end:
		faults.append("shots.json / rehearsal  黄胶带要放在起点和终点之间。")
	if c.text.hold<0 or c.text.seconds_per_char<0 or c.walk.links<0 or c.walk.get("overlap",0)<0:
		faults.append("settings.json  等待和过渡的秒数不能小于零。")
	for k in c.defaults:
		var v=c.defaults[k]
		if k in ["help","speed","font","motion","full","sound","music","auto"] and (v!=int(v) or v<0 or v>(10 if k in ["music","sound"] else 2 if k in ["help","speed"] else 1)):
			faults.append("settings.json / defaults  选项数值有误  "+k)
	for row in guide.icons:
		if row[1]!="" and not data.crew.has(row[1]):
			faults.append("guide.json / icons  找不到 "+row[1]+"。第二格要填 crew.json 里的人物名。")
	for row in data.letters.end.what:
		if not data.art.has(row[1]):faults.append("letters.json / end 找不到图像 "+row[1])
	for loc in data.rooms:
		for s in data.rooms[loc].spots:
			if s.has("actor") and not data.crew.get(s.actor,{}).has("slot"):
				faults.append("rooms.json / "+loc+" 缺少站姿  "+s.actor)
			if s.has("reach") and (s.reach[0]<=0 or s.reach[1]<=0):
				faults.append("rooms.json / "+loc+" 互动范围要大于零  "+s.id)
	for q in nav.topics+data.evidence.items:
		if q.item!=int(q.item) or q.item<0 or q.item>=a.things.size():
			faults.append(q.name+" 的道具序号超出了 shots.json 里列出的范围。")
	for r in a.things+a.film.cells:
		if r[2]<=0 or r[3]<=0:faults.append("shots.json  道具和胶片的宽高都要大于零。")
	var groups=0
	var ids={}
	for row in a.film.detail:
		if row.group not in [0.,1.,2.] or ids.has(row.id):faults.append("shots.json / film  请检查分组和重复的编号  "+row.id)
		groups=groups|int(row.group)
		ids[row.id]=true
	if groups!=3:faults.append("shots.json / film  至少留一处认人的细节和一处判断时间的细节。")
	for i in mini(2,a.foley.voices.size()):
		if a.foley.voices[i].get("when","") not in ["","*"]:
			faults.append("shots.json / foley  现场和补录两条声音要能随时收听。条件请放在第三条上。")
	for v in a.foley.voices:
		var last=-1.
		for entry in v.track:
			if entry[0]<0 or entry[0]<last or entry[0]>a.foley.length or (entry.size()>3 and typeof(entry[3]) not in [TYPE_FLOAT,TYPE_INT]):
				faults.append("shots.json / foley  请检查 "+v.title+" 的时间顺序和音量。")
			last=entry[0]
	var positions={}
	var checks=[[],[],[]]
	for r in data.calls.check:
		if not r[0].is_valid_int() or not r[1].is_valid_int():continue
		var at=int(r[0])
		var pick=int(r[1])
		if at<0 or at>8:continue
		var subject=at/3
		if positions.has(at) or pick<0 or pick>2 or pick in checks[subject]:
			faults.append("calls.json / check  检查一下第 %d 格的编号和时间，同一张纸条只能摆一次。"%(at+1))
		positions[at]=true
		checks[subject].append(pick)
	for j in checks.size():
		if checks[j].size()!=2:faults.append("calls.json / check  第 %d 排需要两个不同位置的提示。"%(j+1))
