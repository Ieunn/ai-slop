extends "res://src/benches.gd"
var selected_leaf={}
var in_files=""
var cache_rows=[]
var cache_id=""
var saved_item=""
var saved_index=0
var back_notes=[]
var leaf_index=0
var select_slot=""
var details=""
var last_thumb=-1

func heading(t,sub="",escape=""):
	hot=[]
	slab(FULL,rgb(INK,.87))
	var band=Rect2(34,45,23,66)
	slab(band,RED,null,0.,11.)
	print_slant(t,78,98,51,PAPER,0.,-.027,.11,0,INK,598)
	if sub!="":label(sub,1287,87,23,GOLD,2,1.,619)
	key_button("back",escape if escape!="" else ui("返回")+"   {back}",Rect2(1331,46,216,61),PAPER,23)

func paper(r,fill=PAPER,tilt=13.,tape=true):
	slab(Rect2(r.position+Vector2(7,10),r.size),RED,INK,5.,tilt)
	slab(r,fill,INK,5.,tilt)
	if tape:
		var x=r.position.x+74.
		state(Vector2(x,r.position.y-8),-.05)
		slab(Rect2(0,-7,103,38),rgb(GOLD,.89),rgb(INK,.6),2.,3.)
		rule(Vector2(10,10),Vector2(93,8),rgb(PAPER,.28),4.)
		state()

func page_arrow(pos,txt,id,c=PAPER,px=22):
	word_button(id,txt,Rect2(pos.x-88,pos.y-27,176,59),px,c,RED)

func switches(n,current,p,width=453.,fg=PAPER):
	if n<=1:return
	var r0=Rect2(p.x,p.y,width,53)
	var c=r0.get_center()
	label(str(int(current)+1)+"   /   "+str(n),c.x,c.y+9.,22,fg,1,.5)
	word_button("prev",ui("上一页"),Rect2(p.x,p.y,130,54),22,fg,RED)
	word_button("next",ui("下一页"),Rect2(r0.end.x-139,p.y,130,54),22,fg,RED)

func view_plan():
	heading(letters.menu.plan,cfg.episode)
	var f=spot_at(target_room(),target_id())
	var r=Rect2(57,181,605,490)
	feature_strip(sets[target_room()].art,r,48.)
	if f.has("actor"):
		var p=Rect2(257,308,352,342)
		portrait(f.actor,p,1,-1,true)
	elif target_id()=="phone":
		var file=pic("rain")
		var part=area(file)
		feature_strip("rain",Rect2(247,335,343,298),-26.,Rect2(part.size.x*.38,part.size.y*.26,part.size.x*.255,part.size.y*.395))
	elif target_id()!="sail":
		var obj_id={"viewer":3,"papers":8,"slot":0,"boxes":1,"seats":2}.get(target_id(),-1)
		if obj_id>=0:
			slab(Rect2(248,318,335,315),rgb(INK,.74),PAPER,4.,22.)
			obj(obj_id,Rect2(271,326,286,289),-.09)
	spot_title(sets[target_room()].name,Rect2(76,632,318,65),INK,GOLD,31)
	paper(Rect2(684,162,847,518),PAPER,37.)
	label(agenda.aim,767,261,28,NIGHT,0,.0,680)
	print_slant(agenda.todo,762,350,44,INK,0.,-.022,.09,0,INK,658)
	rule(Vector2(762,379),Vector2(1445,364),RED,5.)
	block(agenda.help,Rect2(762,419,664,152),29,INK,0,1.52)
	if step_nr>0:
		tick_mark(Vector2(775,612),RED,1.1)
		label(guide.steps[step_nr-1].done,817,622,23,NIGHT,2,0.,563)
	word_button("tips",ui("看看操作说明")+"   {tips}",Rect2(82,761,410,63),24)
	if has("case"):
		key_button("map",ui("地图")+"   {map}",Rect2(704,746,287,84),PAPER,26)
	key_button("travel",ui("guide")+"   {travel}",Rect2(1046,746,443,84),GOLD,31)

func show_map():
	heading(letters.menu.map,ui("点一个地方，直接过去。"))
	var notice=sets[room].hint
	for q in guide.tiles:
		var place=q[0]
		var meet=place=="@table"
		var body=nav.art if meet else sets[place].art
		var title=nav.title if meet else sets[place].name
		var people=null
		for data in guide.icons:
			if data[0]==place:people=data
		var protagonist=people[1] if people!=null else ""
		if protagonist=="石榴" and not has("money"):protagonist=""
		var r=Rect2(q[1],q[2],q[3],q[4])
		var id="place:"+place
		var h=zone(id,r.grow(4))
		if h:notice=nav.topic_hint if meet else sets[place].get("aside",sets[place].hint)
		var later=place==target_room()
		var here0=place==room
		var accent=RED if h else GOLD if later else MINT if here0 else PAPER
		if h:r.position.y-=5.
		slab(Rect2(r.position+Vector2(5,6),r.size),INK,INK,3.,17.)
		slab(r.grow(4),accent,null,0.,17.)
		wedge(body,r,17.,Rect2(),WHITE,INK,3.)
		if protagonist!="":
			var tile=Rect2(r.end.x-126,r.end.y-134,121,120)
			port(protagonist,tile,13.,0,INK,4.)
		if here0:
			spot_title(ui("我在这里"),Rect2(r.position.x+22,r.position.y-21,139,42),INK,MINT,21)
		if later and opt.help>0:
			spot_title(ui("下一步"),Rect2(r.end.x-133,r.position.y-21,129,42),INK,GOLD,21)
		var tag0=title
		var w=188.
		spot_title(tag0,Rect2(r.position.x-10,r.end.y-68,w,51),PAPER if h else INK,accent,26)
		var whole=Rect2(r.position.x-6,r.end.y-15,r.size.x+3,47.)
		var l=cast[protagonist].name if not meet and protagonist!="" else ""
		if l!="":l+="    "
		if people!=null:l+=people[2]
		spot_title(l,whole,accent,INK,21)
		zone(id,whole,false)
	slab(Rect2(80,773,1430,82),INK,PAPER,2.,16.)
	block(notice,Rect2(119,777,887,73),24,PAPER,0,1.31,false,true)
	key_button("travel",agenda.todo,Rect2(1034,786,451,58),GOLD,24,true,12.)

func note_select(page):
	pane_page=page
	sheet_meta["index"]=0
	sheet_meta["part"]=0
	cache_id=""
	focus=""
	sound("flip",-22.)

func actor_list():
	var a=["小祝","石榴","钟叔","兰姨","谢蔓","阿曲","甘导"]
	if can("guest/mirror/triedSelf/otherShore/under"):a.append("祝好")
	return a

func note_rows():
	var found=[]
	if pane_page==3:
		for who in actor_list():
			var t=guide.people[who]
			var room_id=t[0]
			if who=="石榴" and not has("money"):room_id="rain.phone"
			found.append({"who":who,"name":cast[who].name,"at":room_id,"body":text_format(t[1])})
	else:
		var kind=["main","side","thought"][int(pane_page)]
		for e in clues.items:
			if kind==e.kind and can(e.when):found.push_front(e)
	return found

func note_at(r):
	if r.at=="@table":return nav.title
	var id=r.at.get_slice(".",0)
	return sets[id].name if sets.has(id) else ""

func draw_notes():
	if pane_page==4:
		draw_log(true)
		return
	heading(letters.menu.notes,ui("记下我已经知道的事。"))
	note_tabs()
	var rows=note_rows()
	var n=rows.size()
	if n==0:
		paper(Rect2(187,316,1220,343))
		var t=ui("还没问到这里。我先把眼前的事忙完。")
		if pane_page==2:t=ui("二〇三里有些事，我还得找机会跟他们聊聊。")
		if pane_page==0:t=cfg.intro
		block(t,Rect2(258,387,1077,171),32,INK,2,1.6,true,true)
		return
	var idx=clampi(int(sheet_meta.get("index",0)),0,n-1)
	var curr=rows[idx]
	var pg=int(idx/5)
	var r=Rect2(636,278,882,512)
	paper(r,PAPER,29.)
	for i in range(pg*5,mini(pg*5+5,n)):
		var rec=rows[i]
		var b=Rect2(70,(i%5)*100+271,518,86)
		var h=zone("inspect:"+str(i),b)
		var on=i==idx
		var paper0=RED if h else GOLD if on else INK
		var ink0=INK if on and not h else PAPER
		slab(b,paper0,PAPER,2.,12.)
		if pane_page==3:port(rec.who,Rect2(b.position.x+12,b.position.y+5,89,76),10.,0,INK,2.)
		else:obj(rec.item,Rect2(b.position.x+22,b.position.y+6,76,73),-.04)
		label(rec.name,b.position.x+121,b.position.y+40,26,ink0,2,0.,374)
		label(cast[rec.who].job if rec.has("who") else note_at(rec),b.position.x+123,b.position.y+70,19,ink0,0,0.,277)
	print_slant(curr.name,716,375,43,INK,.0,-.025,.08,0,INK,530)
	rule(Vector2(713,407),Vector2(1300,390),RED,4.)
	if curr.has("who"):
		port(curr.who,Rect2(1246,279,261,253),20.,1,INK,5.)
		block(curr.body,Rect2(719,437,492,227),27,INK,0,1.51)
	else:
		obj(curr.item,Rect2(1289,241,206,190),.12)
		block(curr.body,Rect2(709,445,713,203),letter_px(),INK,0,1.45)
	var at=note_at(curr)
	if not dialog() and not table_mode and act=="" and has("case") and at!="":
		key_button("visit:"+curr.at,ui("去")+at,Rect2(1031,670,379,72),GOLD,27)
	if pane_page!=3:word_button("review",ui("回看原话")+" {review}",Rect2(697,681,266,61),23,INK,RED)
	else:label(cast[curr.who].job,718,717,23,INK,2)
	switches(ceili(n/5.),pg,Vector2(100,790))
	label(agenda.todo,1487,861,21,GOLD,1,1.,932)

func note_tabs():
	for i in clues.columns.size():
		var r=Rect2(72+i*294,153,271,68)
		var id="tab:"+str(i)
		var h=zone(id,r)
		var bg=RED if h else GOLD if pane_page==i else PAPER
		spot_title(clues.columns[i],r,PAPER if h else INK,bg,24)

func show_history():
	var items=logbook
	var count=items.size()
	var is_book=pane=="notes"
	var per=4 if is_book else 5
	var pages=maxi(1,ceili(count/float(per)))
	var pg=clampi(int(sheet_meta.get("part",0)),0,pages-1)
	var stop=count-pg*per
	var start0=maxi(0,stop-per)
	return [pg,pages,start0,stop]

func draw_log(tabbed=false):
	heading(letters.menu.review,ui("从上往下读。可以用滚轮翻页。"))
	if tabbed:note_tabs()
	var h=show_history()
	var y=255 if tabbed else 145
	if logbook.is_empty():
		caption(ui("还没人跟我说过话。"),Rect2(290,277,1037,277),32,PAPER)
	else:
		for i in range(h[2],h[3]):
			var row=logbook[i]
			var name0=row.who
			var a=cast.get(name0,{})
			var tint0=tint(a.get("tone","MINT"))
			var r=Rect2(97,y,1388,113)
			slab(r,rgb(NIGHT,.95),rgb(SMOKE,.5),1.7,11.)
			if a.has("face"):port(name0,Rect2(108,y+5,123,102),9.,int(row.mood),INK,3.)
			else:obj(8 if name0 in ["收据","工单","便条"] else 4,Rect2(121,y+13,93,78),-.08,.81)
			var label0=a.get("name",name0)
			label(label0,250,y+47,23,tint0,1,.0,153)
			var place=nav.title if row.place=="table" else sets.get(row.place,{}).get("name","")
			label(place,251,y+85,19,SMOKE,0,.0,161)
			rule(Vector2(427,y+16),Vector2(423,y+97),rgb(SMOKE,.54),2.)
			block(row.text,Rect2(459,y+9,978,95),26 if opt.font==1 else 24,GOLD if row.get("echo",false) else PAPER,0,1.35,false,true)
			y+=128
	if h[0]<h[1]-1:word_button("prev",ui("再往前翻"),Rect2(150,791,301,60))
	if h[0]>0:
		word_button("next",ui("往后翻"),Rect2(1039,791,209,60))
		word_button("recent",ui("最后一句"),Rect2(1297,791,202,60))
	label(str(h[1]-h[0])+"   /   "+str(h[1]),800,837,23,PAPER,1,.5)


func go_marker(where):
	panel_close(true)
	if where=="@table":
		launch("table")
		return
	var r=where.get_slice(".",0)
	var p=where.get_slice(".",1) if where.contains(".") else ""
	if sets.has(r):nav_go(r,p,false)

func book_acts(id):
	var pair=id.split(":")
	if pair.size()>1:
		match pair[0]:
			"place","visit":go_marker(pair[1])
			"tab":note_select(int(pair[1]))
			"inspect":
				sheet_meta.index=int(pair[1])
				sound("paper",-23.)
			_:return false
	elif pane=="review" or (pane=="notes" and pane_page==4):
		var h=show_history()
		if id=="recent":sheet_meta.part=0
		elif id in ["prev","next"]:
			sheet_meta.part=clampi(h[0]+(1 if id=="prev" else -1),0,h[1]-1)
			sound("flip",-23.)
		else:return false
	elif id in ["prev","next"] and pane=="notes":
		var d=1 if id=="next" else -1
		var n=note_rows().size()
		if n<=5:return true
		var prev=int(sheet_meta.get("index",0)/5)
		sheet_meta.index=wrapi(prev+d,0,ceili(n/5.))*5
		sound("paper",-23.)
	else:return false
	focus=""
	return true

func tips_sheet():
	heading(letters.menu.tips,ui("需要时按 H 再看。"))
	paper(Rect2(69,172,555,589),PAPER,26.)
	port("小祝",Rect2(140,225,403,304),23.,1,INK,5)
	print_slant(cast["小祝"].name,148,618,56,INK,0.,-.046,.08)
	label(cast["小祝"].job,530,616,25,NIGHT,2,1.)
	rule(Vector2(135,645),Vector2(542,638),INK,3.)
	var work=ui("今天在旅店跟组。")
	if has("case"):work=text_format(ui("这两天我$job。"))
	label(work,141,710,26,INK,2,0.,402)
	var n=ceili(guide.help.size()/3.)
	for i in range(pane_page*3,mini((pane_page+1)*3,guide.help.size())):
		var d=guide.help[i]
		var y=216.+(i%3)*195
		print_slant(d[0],735,y,34,GOLD,.0,-.023,.07)
		block(d[1],Rect2(735,y+22,754,124),24 if opt.font==0 else 27,PAPER,0,1.44)
	switches(n,pane_page,Vector2(851,783),496.)
	label(ui("改文案和图片请按 F10。"),117,834,22,SMOKE,2)

func options_screen():
	heading(letters.menu.options,ui("改完直接返回，设置会保存。"))
	for i in letters.settings.size():
		var row=letters.settings[i]
		var k=row[0]
		var value=int(opt[k])
		var y=155.+i*86
		var r=Rect2(193,y,1217,73)
		var h=zone("o:"+k,r)
		slab(r,GOLD if h else PAPER,INK,3.,21.)
		label(row[1],265,y+46,26,INK,2)
		var ext=row[2].size()
		if ext>0:
			label(row[2][value],1038,y+46,26,INK,1,.5,585.)
		else:
			for j in 10:
				var p=Rect2(783+j*48,y+18,41,36)
				slab(p,RED if j<value else SMOKE,INK,2.,6.)
				zone("level:"+k+":"+str(j+1),p,false)
			label(str(value),1263,y+44,23,INK,1)
		for sign0 in [-1,1]:
			var p=Vector2(682 if sign0<0 else 1345,y+36)
			var hover=zone(("less:" if sign0<0 else "more:")+k,Rect2(p-Vector2(37,32),Vector2(74,64)))
			mark_arrow(p,22,sign0,RED if hover else INK)
	if opt.font:label(ui("这句话和游戏中的大号对白一样大。"),800,878,34,PAPER,0,.5)
	else:label(ui("这句话和游戏中的标准对白一样大。"),800,878,29,PAPER,0,.5)

func option_change(id):
	var p=id.split(":")
	var k=p[1]
	var inc=-1 if p[0]=="less" else 1
	var size=0
	for row in letters.settings:
		if row[0]==k:size=row[2].size()
	var value=int(opt[k])
	if size==0:
		var v=int(p[2]) if p[0]=="level" else value+inc
		opt[k]=clampi(v,0,10) if p[0]!="o" else wrapi(v,0,11)
	else:opt[k]=wrapi(value+inc,0,size)
	if k=="full":call("apply_display")
	if k=="auto":readgo=4.
	if k=="sound":sound("key",-15.)
	else:sound("click",-21.)
	if not write_file(save_name("options"),JSON.stringify(opt)):toast(ui("saveError"))

func files_sheet():
	heading(letters.menu.files,ui("自动存档会在下一次进展后更新。") if mode=="play" else ui("选一个位置继续。"))
	for i in all_slots.size():
		var id=all_slots[i]
		var r=Rect2(130.,159.+134*i,1330,112)
		var filled=snaps.has(id)
		var can_save=mode=="play" and id!="auto"
		slab(r,PAPER if filled else NIGHT,INK,2.,21.)
		var c=INK if filled else PAPER
		var y=r.position.y
		var label0=letters.slots[id]
		label(label0,178,y+67,28,c,1,0.,194)
		if filled:
			var row=snaps[id]
			wedge(sets[row.room].art,Rect2(367,y+4,187,104),12.,Rect2(),WHITE,INK,3.)
			label(sets[row.room].name+"   /   "+row.agenda,581,y+48,24,c,2,.0,453)
			label(str(row.clock)+"     "+time_label(row.playtime),581,y+83,21,NIGHT,0,.0,421)
			key_button("read:"+id,ui("open"),Rect2(1078,y+26,148,58),GOLD,24,true,10.)
		else:label(ui("这里还没有存档"),430,y+67,24,SMOKE,0)
		if can_save:key_button("save:"+id,ui("save"),Rect2(1253,y+26,144,58),MINT,24,true,10.)
	label(ui("F5 快速保存　　 F9 打开存档"),804,865,22,SMOKE,0,.5)

func pause_sheet():
	slab(FULL,rgb(INK,.72))
	var r=Rect2(881,0,647,900)
	slab(r,INK,PAPER,6.,108.)
	feature_strip("dusk",Rect2(-185,140,1034,549),126.,Rect2(),WHITE)
	spot_title(sets[room].name,Rect2(63,655,322,68),INK,GOLD,30)
	var q=letters.paths
	print_slant(letters.menu.pause,1084,119,51,PAPER,.0,-.052,.1)
	for i in q.size():
		var row=q[i]
		var rr=Rect2(1048-i*11,180+i*89,359,66)
		key_button(row[0],row[1],rr,GOLD if i==0 else PAPER,26,true,13.)
	label(time_label(total_time),1159,852,21,SMOKE,2,.5)
	label(agenda.todo,54,829,30,PAPER,1,.0,743,6,INK)

func credits_sheet():
	var row=letters.credits[pane_page]
	heading(letters.menu.credits)
	var r=Rect2(55,178,780,555)
	if row[3]=="cover":
		r=Rect2(187,174,404,621)
		slab(r.grow(7),PAPER,INK,6.)
		art(row[3],r,1.,Rect2(),WHITE,false)
	else:feature_strip(row[3],r,43.)
	label(row[0],916,334,46,GOLD,1,.0,557)
	label(row[1],916,408,32,WHITE,2,.0,595)
	block(row[2],Rect2(914,469,563,234),27,PAPER,0,1.62)
	switches(letters.credits.size(),pane_page,Vector2(887,760),552.)

func approval():
	hot=[]
	slab(FULL,rgb(INK,.79))
	paper(Rect2(273,238,1043,423),PAPER,33.)
	print_slant(letters.menu[pane],378,352,41,INK,0.,-.026,.082,0,INK,843)
	var p=letters.prompts[pane]
	var text0=p[0]
	if pane=="quit" and mode!="play":text0=ui("下次见。")
	if pane=="load" and mode!="play":text0=ui("继续之前的进度。")
	if pane=="overwrite" and sheet_meta.has("slot"):text0=letters.slots[sheet_meta.slot]+"　"+text0
	block(text0,Rect2(372,388,835,114),27,INK)
	key_button("back",ui("算了"),Rect2(379,536,318,71),PAPER,27)
	key_button("yes",p[1],Rect2(832,536,368,71),GOLD,27)

func show_errors():
	heading(letters.menu.error,ui("还在用上一次读进来的内容。"))
	paper(Rect2(119,182,1351,565),PAPER)
	block("\n".join(fault_list.slice(0,9)),Rect2(197,240,1203,440),24,INK,0,1.45)
	label(ui("改好以后再按 F6。"),785,836,24,GOLD,2,.5)
