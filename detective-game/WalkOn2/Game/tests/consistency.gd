extends RefCounted
## Exercise edits only in memory. Save fixtures live inside the rules profile.
const Edition=preload("res://src/book.gd")
var tested=0
var game
var qa

func reject(table,fields,value,remove=false):
	var d=game.book.data[table].duplicate(true)
	var current=d
	for i in fields.size()-1:current=current[fields[i]]
	if remove:current.erase(fields.back())
	else:current[fields.back()]=value
	var b=Edition.new()
	b.file_store["data/"+table+".json"]=JSON.stringify(d)
	qa.ok(not b.load_issue(game.base,game.book) and not b.faults.is_empty(),"accepted broken "+str(fields))
	tested+=1

func run(g,t):
	game=g
	qa=t
	var before=game.book
	reject("calls",["check",2],g.book.data.calls.check[0])
	reject("calls",["voices",0,"shuffle"],[0,1,1])
	reject("shots",["foley","voices",0,"when"],"late")
	reject("shots",["foley","voices",0,"track",0,0],-1)
	reject("shots",["drawer","go"],"missingScene")
	reject("shots",["rehearsal","mark"],10000)
	reject("guide",["steps",1,"at"],"rain.wrong")
	reject("guide",["icons",0,1],"missing")
	reject("rooms",["lobby","left"],"invalid")
	reject("rooms",["rain","spots",1,"reach"],[-2,3])
	reject("settings",["keys","travel"],["F1"])
	reject("settings",["defaults","font"],9)
	reject("art",["cover"],"../some.jpg")
	reject("dolls",["turn","boxes"],[])
	reject("letters",["menu","plan"],null,true)
	reject("evidence",["items",0,"item"],94)
	reject("roundtable",["topics",0,"first",1],"missing")
	reject("crew",["小祝","face"],null,true)
	t.ok(before==g.book and g.book.faults.is_empty(),"damaged live book")
	var pref=Vector2i(1440,810)
	for area in [Vector2i(1280,680),Vector2i(1366,728),Vector2i(1600,860),Vector2i(1920,1032)]:
		var fit=g.size_for_work_area(pref,area)
		t.ok(fit.x+32<=area.x and fit.y+68<=area.y and fit.x*9==fit.y*16 and fit.x<=pref.x,"window does not fit")
	g.new_game()
	g.mark("case sound bill")
	for action in ["poster","film","drawer","seats","walktest","foley","calls"]:
		g.launch(action)
		var d=g.export_state()
		t.ok(g.validate_save(d),"new save "+action)
		var reader=JSON.new()
		reader.parse(JSON.stringify(d))
		t.ok(g.validate_save(reader.data),"restored "+action)
		if action=="calls":
			var bad=d.duplicate(true)
			bad.task.layout[0]=bad.task.layout[1]
			t.ok(not g.validate_save(bad),"bad slips")
		if action=="foley":
			g.play_tape(2)
			g.mark("sound",false)
			g.count_tapes()
			t.ok(g.task.play==0 and not g.task.spin,"third recording still active")
		g.new_game()
		g.mark("case sound bill")
	var path=g.save_name("fixture")
	var good=g.export_state()
	t.ok(g.write_file(path,JSON.stringify(good)),"first file")
	var broken=good.duplicate(true)
	broken.act="calls"
	broken.task={}
	t.ok(g.write_file(path,JSON.stringify(broken)),"unusable file")
	var read=g.get_file(path,true)
	t.ok(g.validate_save(read) and read.act==good.act and is_equal_approx(read.x,good.x),"previous copy recovered")
	print("CHECKS ",tested," invalid edits / 4 work areas / 7 resumable activities / recovered backup")
