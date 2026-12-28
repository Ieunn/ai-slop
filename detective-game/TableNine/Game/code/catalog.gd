extends RefCounted

# Resolve dependencies when loading the loose files. The resulting messages
# belong in the game log or the package check, never in the story itself.
const PARTS=["sea","kin","show","work"]
const ACTIONS=["mic","angle","ticket","matchstub","edit","cord","gesture","film","fold","cups","leave","knocks","tape","water","lift","cross","splice","returning"]
const COMMANDS=["act","set","clear","value","goto","back","note","clue","evidence","music","fx","base","face","room","look","play","take","route","end","mind"]
const IMAGES=["deck","sound","galley","hall","hero","runner","bride","pair1","pair2","cast","keeper","walk","deep","wares","exchange","aftermath","wagers"]
const FOLEY=["ashore","below","set","receipt","harbor","knock","cup","rings","rope","steps","foley","pick","page","thud","sole","heel"]
const GRIDS=["lesson","habits"]

static func missing(game,d,fields,file_name):
	for name in fields:
		if not name in d:
			game.warn_data(file_name+" 缺少 "+name)

static func inspect(game):
	missing(game,game.library,IMAGES,"images.json")
	missing(game,game.house,["opening","ticket","edit","film","cord","curtain","pauses","stage","seat","cutaways"],"house.json")
	missing(game,game.plates,["assets","faces","rooms","cast","ware","icons","offset"],"plates.json")
	missing(game,game.traits,GRIDS,"traits.json")
	missing(game,game.room_data,["deck","hall","galley","sound"],"places.json")
	missing(game,game.book_ui,["cups","on_set","fold","notes","moves","shift","title","config","hot","ends","help","more","start"],"print.json")
	missing(game,game.piles,["pairs","fallback","respond","visits","tests"],"associations.json")
	for name in FOLEY:
		if name not in game.soundbank and name not in game.tunes:
			game.warn_data("music.json 缺少 "+name)
	if not game.warnings.is_empty():return
	missing(game,game.house.seat,["offer","fetch","wait","photo","unit","label","replies","finish","finish_label","stand"],"house.seat")
	if game.house.seat.get("replies",[]).size()!=7:game.warn_data("换座时应有七句席间的话")
	if game.house.cutaways.get("boxoffice",[]).size()!=10:game.warn_data("票价或出勤单文案不完整")
	for key in game.cast:
		var person=game.cast[key]
		if not person is Array or person.size()<3 or not str(person[2]).is_valid_html_color():
			game.warn_data("人物信息不完整 "+key)
		elif person[1]!="" and str(person[1]).get_slice(":",0) not in game.library:
			game.warn_data("没有这张脸 "+key)
	for h in game.traits.habits:
		var row=game.traits.habits[h]
		if h not in game.cast or not row is Array or row.size()!=4 or row[3] not in game.cast:
			game.warn_data("缺少内心人物 "+h)
	for key in game.memory:
		var value=game.memory[key]
		if not value is Array or value.size()!=4 or value[2] not in PARTS:
			game.warn_data("无效记忆 "+key)
	for source in game.memory_sources:
		var copy=game.memory_sources[source]
		if not game.nodes.has(source) or not copy is Array or copy.size()!=3 or copy[0] not in game.memory:
			game.warn_data("回想来源有误 "+source)
			continue
		if not game.nodes[source].any(func(v):return v[0]=="do" and v[2]=="clue" and v[3]==copy[0]):
			game.warn_data("回想没有对应线索 "+source)
	var events=[]
	for site in game.room_data:
		var room=game.room_data[site]
		if not room is Dictionary or not room.has_all(["actors","spots","name","base","hero"]):
			game.warn_data("地点信息不完整 "+site)
			continue
		for row in room.actors:
			if not row is Array or row.size()!=7 or row[0] not in game.cast or not game.nodes.has(row[6]):
				game.warn_data("地点人物错误 "+site+" "+str(row))
			else:
				events.append(row[6])
		for row in room.spots:
			if not row is Array or row.size()!=6 or not row[2] is Array or row[2].size()!=4:
				game.warn_data("物件配置错误 "+site+" "+str(row))
				continue
			if row[5].begins_with("walk:"):
				if not game.room_data.has(row[5].get_slice(":",1)):game.warn_data("未知地点 "+row[5])
			elif not game.nodes.has(row[5]):
				game.warn_data("未知地点段落 "+row[5])
			else:
				events.append(row[5])
	for k in game.piles.visits:
		var visit=game.piles.visits[k]
		if not game.nodes.has("ask_"+k) or not visit.has_all(["at","when","lines"]):
			game.warn_data("缺少试探 "+k)
			continue
		for target in visit.at:
			if target not in events:game.warn_data("试探位置不存在 "+target)
		for h in game.traits.habits.values():
			if h.size()==4 and not visit.lines.has(h[3]):game.warn_data("缺少搭话 "+k+" "+h[3])
	for key in game.piles.tests:
		if not game.piles.visits.has(game.piles.tests[key]) or not game.piles.pairs.has(key):
			game.warn_data("缺少联想 "+key)
	for combo in game.piles.pairs:
		var parts=combo.split("+")
		if parts.size()!=2 or parts[0]==parts[1] or game.pair_key(parts[0],parts[1])!=combo:
			game.warn_data("组合顺序错误 "+combo)
		for id in parts:
			if not game.memory.has(id):game.warn_data("缺少物证 "+id)
	for x in PARTS:
		for y in PARTS:
			var fallback=game.pair_key(x,y)
			if fallback not in game.piles.fallback:game.warn_data("缺少一般联想 "+fallback)
	for key in game.nodes:
		var last_kind=""
		for row in game.nodes[key]:
			if row[0]=="choice" and last_kind not in ["line","choice"]:
				game.warn_data(key+" 选项须紧跟一句对白或旁白 "+row[3])
			last_kind=row[0]
			if row[0]!="do":continue
			var arg=row[3]
			if row[2] not in COMMANDS:game.warn_data(key+" 未知指令 "+row[2])
			match row[2]:
				"play":
					if arg not in ACTIONS:game.warn_data(key+" 动作不存在 "+arg)
				"face":
					if arg not in game.cast:game.warn_data(key+" 人物不存在 "+arg)
				"room":
					if arg.get_slice(",",0) not in game.room_data:game.warn_data(key+" 地点不存在 "+arg)
				"music":
					if arg!="" and arg not in game.tunes:game.warn_data(key+" 音乐不存在 "+arg)
				"fx":
					if arg not in game.soundbank:game.warn_data(key+" 音效不存在 "+arg)
