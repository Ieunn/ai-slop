extends RefCounted
## Whitelist of readable fields. Image identifiers, choices, map links and
## expressions share their JSON arrays and are deliberately not editable here.
var database
var rows=[]
var section=""
var group=""
var filename=""

func section_at(name,file,code):
	section=name
	filename=file
	group=code

func line(address,title=""):
	var body=database[filename]
	var location=PackedStringArray()
	for k in address:
		if body is Dictionary and not body.has(k):return
		body=body[k]
		location.append(str(k))
	if not body is String or body.is_empty():return
	rows.append({"group":group,"name":section,"file":"data/"+filename+".json","path":address,"body":body,
		"caption":title if title!="" else section,"trace":" / ".join(location)})

func list_strings(address,title):
	var base=database[filename]
	for k in address:base=base[k]
	for i in base.size():line(address+[i],title+" "+str(i+1))

func headings(address,fields,tag=""):
	for k in fields:line(address+[k],tag)

func collect(d):
	database=d
	rows=[]
	section_at("笔记","evidence","notes")
	for j in d.evidence.items.size():
		var t=d.evidence.items[j]
		line(["items",j,"name"],"笔记标题")
		line(["items",j,"body"],t.name)
	list_strings(["columns"],"笔记栏目")
	section_at("同事","crew","people")
	for n in d.crew:
		line([n,"name"],n+"的称呼")
		line([n,"job"],n+"的工作")
		line([n,"why"],n+"的心思")
	section_at("房间","rooms","rooms")
	for r in d.rooms:
		var room=d.rooms[r]
		line([r,"name"],"地名")
		line([r,"hint"],room.name)
		line([r,"aside"],room.name+"的闲事")
		for i in room.spots.size():
			for k in ["first","later"]:line([r,"spots",i,k],room.spots[i].label)
	section_at("二〇三","roundtable","table")
	var q=d.roundtable
	headings([],["title","topic_hint"])
	line(["board","go"],"开口")
	for n in q.remarks:line(["remarks",n],n+"的说法")
	for i in q.topics.size():
		line(["topics",i,"name"],"桌上的东西")
		line(["topics",i,"ask"],q.topics[i].name)
	section_at("三只听筒","calls","calls")
	var calls=d.calls
	headings([],["title","sub","enter","again","text","pick","play","show","tip","skip","retry","continue"])
	for key in ["header","cols","guide"]:list_strings([key],"玩法提示" if key=="guide" else "时间")
	for i in calls.voices.size():
		var v=calls.voices[i]
		line(["voices",i,"place"],v.key+"站的位置")
		for j in v.pieces.size():
			line(["voices",i,"pieces",j,0],v.key+"的纸条 "+str(j+1))
			line(["voices",i,"pieces",j,1],v.key+"的回忆 "+str(j+1))
	for i in calls.check.size():line(["check",i,2],"对不上时的反应")
	var s=d.shots
	section_at("两段片子","shots","film")
	headings(["film"],["title","help","find","record","done","continue","tip","guide","complete"])
	list_strings(["film","labels"],"胶片")
	for i in s.film.detail.size():
		line(["film","detail",i,"name"],"画面里的细节")
		line(["film","detail",i,"body"],s.film.detail[i].name)
	section_at("电影海报","shots","poster")
	headings(["poster"],["name","caption","sub","read"])
	section_at("抽屉","shots","drawer")
	headings(["drawer"],["name","handle","guide","other","other2","action","blank","initial","paper","receipt"])
	section_at("摆饭","shots","seats")
	headings(["seats"],["title","intro","myBox","next","wait","many","one","empty","go","upper","tip","call","alone","reset"])
	for i in s.seats.parties.size():line(["seats","parties",i,"title"],"谁和谁吃")
	section_at("录音","shots","foley")
	headings(["foley"],["title","next","another","guide","hush","end"])
	list_strings(["foley","timeline"],"时间线")
	for i in s.foley.voices.size():
		var v=s.foley.voices[i]
		headings(["foley","voices",i],["title","hint"],"录音 "+str(i+1))
		for j in v.track.size():line(["foley","voices",i,"track",j,2],v.title)
	section_at("试灯","shots","walktest")
	headings(["rehearsal"],["title","guide","next","heard","ask","ignore","hint","finish"])
	section_at("地图和说明","guide","map")
	line(["note"])
	for n in d.guide.people:line(["people",n,1],n+"的介绍")
	for i in d.guide.icons.size():
		line(["icons",i,2],"地图小字")
	for i in d.guide.help.size():
		for j in 2:line(["help",i,j],"怎么玩")
	section_at("游戏菜单","letters","menu")
	var l=d.letters
	for i in l.paths.size():line(["paths",i,1],"暂停")
	for k in l.menu:line(["menu",k],"标题")
	for k in l.prompts:
		for j in 2:line(["prompts",k,j],"提醒")
	for k in l.slots:line(["slots",k],"存档")
	for i in l.settings.size():
		line(["settings",i,1],"设置")
		list_strings(["settings",i,2],"选项")
	section_at("片尾","letters","end")
	headings(["end"],["title","part","heading","accounts","tomorrow","before","again","menu"])
	for i in l.end.what.size():
		for j in [2,3]:line(["end","what",i,j],"饭后")
	for i in l.end.sums.size():
		for j in [1,2]:line(["end","sums",i,j],"对账")
	for i in l.end.after.size():line(["end","after",i,1],"第二天")
	for i in l.end.echo.size():line(["end","echo",i,1],"明信片")
	return rows

static func change(body,path,val):
	var here=body
	for k in range(path.size()-1):
		here=here[path[k]]
	here[path[-1]]=val
