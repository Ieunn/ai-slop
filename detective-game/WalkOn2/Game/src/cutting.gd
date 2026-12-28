extends "res://src/balloons.gd"
var dragged=false
var drag_xy=ZERO
var drag_delta=ZERO
var film_panels=[Rect2(52,129,939,307),Rect2(52,468,939,307)]
var booth_light=.0

func obj(id,r,spin=.0,amount=1.):
	var n=int(id)
	var file="things"
	var box=rect_array(art_steps.things[n])
	if book.data.art.has("item."+str(n)):
		file="item."+str(n)
		box=area(pic(file))
	var factor=minf(r.size.x/box.size.x,r.size.y/box.size.y)
	var size=box.size*factor
	state(r.get_center(),spin)
	art(file,Rect2(-size*.5,size),amount,box,WHITE,false)
	state()

func btitle(t,tag=""):
	slab(Rect2(0,0,1600,101),INK)
	print_slant(t,59,71,45,PAPER,.0,-.016,.107,0,INK,880)
	if tag!="":label(tag,1285,62,22,GOLD,2,1.,404)
	key_button("close",ui("close")+"   {back}",Rect2(1345,22,210,59),PAPER,24,true,11.)

func title_band(title,tip):
	label(title,79,67,33,PAPER,1)
	label(tip,762,66,23,SMOKE)

func footer_hint(t):
	label(t,61,857,23,PAPER,0,0.,943,5,INK)

func close_action(chat=""):
	empty_input(true)
	act=""
	task={}
	meter=.0
	dragged=false
	mix_room()
	queue_save=true
	idle_for=.0
	if chat!="":start(chat)
	else:sound("paper",-19.)

func poster_display():
	art("rain",FULL)
	slab(FULL,rgb(INK,.82))
	var r=Rect2(141,46,520,801)
	slab(r.grow(8),PAPER,INK,4.)
	art("cover",r,1.,Rect2(),WHITE,false)
	var c=art_steps.poster
	print_slant(c.name,760,165,54,GOLD,.0,-.045,.13,0,INK,740)
	portrait("小祝",Rect2(1235,301,293,300),1,-1,false)
	speech(c.caption,Rect2(687,224,536,321),Vector2(1320,404),27,PAPER)
	caption(c.sub,Rect2(743,577,637,148),26)
	key_button("ask",c.read,Rect2(761,766,337,65),GOLD,25)
	key_button("close",ui("close")+"   {back}",Rect2(1137,766,284,65),PAPER,25)

func cut_enter(command):
	meter=.0
	act=command
	dragged=false
	task={}
	match act:
		"film":
			task={"x":745.,"y":326.,"waiting":false,"hint":false,"focus":-1}
		"poster":mark("poster")
	sound("paper",-16.)

func film_center():
	return Vector2(task.x,task.y)

func film_items():
	return art_steps.film.detail

func film_selection():
	for i in film_items().size():
		if rect_array(film_items()[i].area).has_point(film_center()):return i
	return -1

func film_done():
	var a=0
	for pt in film_items():
		if has(pt.id):a|=int(pt.group)
	return a

func film_move(d):
	if d==0:return
	var sel=film_selection()
	var order0=[2,0,1,4,3]
	var t=order0.find(sel)
	if t<0:t=-1 if d>0 else 0
	t=wrapi(t+d,0,order0.size())
	var center=film_items()[order0[t]].pos
	task.x=center[0]
	task.y=center[1]
	task.focus=-1
	sound("snap",-25.)

func slide_magnifier(p,idx):
	var r=film_panels[idx]
	var q=(p-r.position)/r.size
	var wh=rect_array(art_steps.film.cells[idx]).size
	task.x=clampf(q.x*wh.x,.0,wh.x-1.)
	task.y=clampf(q.y*wh.y,.0,wh.y-1.)
	task.focus=-1

func film_take():
	var i=film_selection()
	if i<0:
		task.hint=true
		return
	var box=film_items()[i]
	if not has(box.id):
		mark(box.id)
		sound("shutter",-18.)
		memo("我",box.body)
		if not pinboard.has(box.id):pinboard.append(box.id)
	else:sound("click",-22.)
	task.focus=i
	booth_light=.29
	queue_save=true

func film_commit():
	if film_done()!=3:
		task.hint=true
		return
	sound("flip",-17.)
	close_action("afterFilm")

func cut_command(id):
	if id=="close":
		close_action()
		return true
	if act=="poster":
		if id in ["ask","key:interact","key:accept"]:close_action(art_steps.poster.after);return true
	elif act=="film":
		match id:
			"key:forward","key:down":film_move(1)
			"key:previous","key:up":film_move(-1)
			"filmHint":task.hint=not task.hint
			"pin":film_take()
			"filmYes":film_commit()
			"key:interact","key:accept":
				if film_done()==3 and (film_selection()<0 or has(film_items()[film_selection()].id)):film_commit()
				else:film_take()
			_:
				if id.begins_with("lens:"):
					slide_magnifier(mouse,int(id[-1]))
				else:return false
		focus=""
		return true
	return false

func film_drag(pos,stage):
	if not press_id.begins_with("lens:"):return
	if stage==0:dragged=true
	if dragged:slide_magnifier(pos,int(press_id[-1]))
	if stage==2:dragged=false

func viewfinder(p,w,h,col):
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			var a=p+Vector2(w*x,h*y)*.5
			for dir in [Vector2(x*17,0),Vector2(0,y*17)]:
				rule(a,a-dir,INK,8)
				rule(a,a-dir,col,4)
			dot(a,2.8,col)

func draw_film():
	var cfg0=art_steps.film
	slab(FULL,INK)
	var sel=film_selection()
	var marked=sel>=0 and has(cfg0.detail[sel].id)
	var chosen=cfg0.detail[sel] if sel>=0 else {}
	var count=film_done()
	btitle(cfg0.title)
	label(cfg0.help,1318,63,22,GOLD,2,1.,650)
	for n in 2:
		var r=film_panels[n]
		var src=rect_array(cfg0.cells[n])
		var accent=GOLD if n==0 else MINT
		slab(r.grow(4),PAPER)
		art(cfg0.art,r,1.,src,WHITE,false)
		for x in [-20,947]:
			for i in 15:slab(Rect2(r.position+Vector2(x,21*i),Vector2(11,12)),PAPER)
		zone("lens:"+str(n),r,false)
		var p=r.position+film_center()/src.size*r.size
		for item in cfg0.detail:
			if has(item.id):
				var pt=r.position+point_array(item.pos)/src.size*r.size+Vector2(41,28)
				dot(pt,15.,INK);dot(pt,11.,GOLD)
				tick_mark(pt,INK,.46)
		var h=r.size.x/src.size.x
		var crop=Vector2(218,149)
		var look=(film_center()-crop*.5).clamp(ZERO,src.size-crop)
		var box=Rect2(r.position+look*h,crop*h)
		var dst=Rect2(1030+n*259,133,249,172)
		slab(dst.grow(3.),accent)
		art(cfg0.art,dst,1.,Rect2(src.position+look,crop),WHITE,false)
		var high=GOLD if marked else WHITE
		draw_rect(box,accent,false,2.)
		viewfinder(box.get_center(),box.size.x+4.,box.size.y+4.,accent)
		spot_title(cfg0.labels[n],Rect2(r.position.x+4,r.end.y-49,203,44),INK,accent,23)
		spot_title(cfg0.labels[n],Rect2(dst.position.x+18,dst.end.y+4,208,39),INK,accent,21)
		if task.hint and count!=3:
			for d in cfg0.detail:
				if int(d.group)==0 or count&int(d.group)>0 or d.id not in ["filmFace","filmGlass"]:continue
				var q=r.position+point_array(d.pos)*h
				hoop(q,49.,INK,8)
				hoop(q,49.,GOLD,4)
	slab(Rect2(1023,367,526,319),PAPER,INK,2.,14.)
	var heading=chosen.name if sel>=0 else ui("对照原片")
	if marked:heading+="    ✓"
	print_slant(heading,1060,424,33,INK,0.,-.015,.06,0,INK,445)
	var text0=chosen.body if sel>=0 else cfg0.empty
	if sel<0 and task.hint:text0=cfg0.guide
	if sel<0 and count==3:text0=cfg0.complete
	block(text0,Rect2(1059,448,450,142),letter_px()-2,INK,0,1.42)
	if sel>=0 and not marked:
		key_button("pin",cfg0.record,Rect2(1091,595,384,65),GOLD,26)
	elif marked:
		tick_mark(Vector2(1198,629),RED)
		label(cfg0.done,1231,640,25,INK,2)
	else:
		label(ui("跟着放大镜往两边看。"),1280,636,22,NIGHT,0,.5,453)
	var sentence=[cfg0.find,cfg0.one,cfg0.two,cfg0.complete][count]
	if task.hint and count!=3:sentence=cfg0.guide
	block(sentence,Rect2(52,796,930,80),24,PAPER,2,1.29,false,true)
	if count==3:
		key_button("filmYes",cfg0.continue+"   {interact}",Rect2(1038,768,486,77),GOLD,29)
	else:
		word_button("filmHint",ui("收起提示") if task.hint else cfg0.tip,Rect2(1030,708,508,61),24,GOLD,PAPER)
		label(cfg0.footer,1286,837,21,SMOKE,0,.5,498)
	if count!=3:
		for n in 2:
			var t=ui("拍摄时间") if n==1 else ui("穿红裙的人")
			var x=1068+n*233
			var col=MINT if (count&(1<<n))>0 else SMOKE
			if col==MINT:tick_mark(Vector2(x+7,794),col,.73)
			else:hoop(Vector2(x+7,794),8,col)
			label(t,x+31,802,21,col,1)
