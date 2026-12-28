extends "res://src/street.gd"
## The reader sets the pace. A speaker keeps a side of the sheet.
## Location, balloons, inset panels and physical actions share the same page.
var note_rects=[]
var meet_zone={}
var flip_timer=.0
var safe_ink=[]

func remember(id,r):
	if dev_mode:
		safe_ink.append([id,r])

func letter_px():
	return int(cfg.text.large if opt.font else cfg.text.size)

func feature_strip(photo,r,lean=27.,cell=Rect2(),light=WHITE,alt=MINT):
	slab(Rect2(r.position+Vector2(10,10),r.size),RED,INK,6.,lean)
	slab(r.grow(5),PAPER,INK,4.,lean)
	wedge(photo,r,lean,cell,light,INK,5)

func caption(body,r,pt=27,fill=GOLD):
	var w=pt
	var ht=lines_of(body,r.size.x-60,w,2).size()
	var h=clampf(ht*w*1.44+42.,88.,r.size.y)
	r.size.y=h
	slab(Rect2(r.position+Vector2(9,8),r.size),INK,null,0.,19.)
	slab(r,fill,INK,4.,19.)
	block(body,r.grow_individual(-36,-13,-33,-13),w,INK,2,1.4,false,true)
	remember("caption",r)
	return r

func portrait(name,r,mood,side,role=true):
	var color=tint(cast[name].tone)
	var skew=side*31.
	var shadow=Rect2(r.position+Vector2(7*side,7),r.size)
	slab(shadow.grow(8),color,INK,6.,skew)
	slab(r.grow(4.),PAPER,null,0.,skew)
	port("祝好" if name=="小祝" and has("wear") and mode=="play" else name,r,skew,int(mood),INK,4.)
	var c=r.get_center()
	var mx=r.position.x+42. if side>0 else r.end.x-215.
	var y=r.end.y-37.
	var job=cast[name].get("job","")
	var label_name=cast[name].name
	var w=maxf(140.,text_w(label_name,30,1)+46.)
	slab(Rect2(mx+3,y+3,w,57),INK,INK,3.,12.)
	slab(Rect2(mx,y,w,57),color,INK,3.,12.)
	print_slant(label_name,mx+w*.5,y+40,31,INK,.5,-.02,.1)
	if role and job!="" and r.size.x>250:
		var w0=text_w(job,20,2)+40.
		var x=mx+w-13.
		if side<0:x=mx-w0+13
		spot_title(job,Rect2(x,y+14,w0,42),PAPER,INK,20)
	remember("head",r)

func light_break(txt,n,w,px):
	var hits=lines_of(txt,w,px,2)
	if hits.size()<=1:return w
	var max_cost=1e9
	var width=w
	for i in 18:
		var span=floorf(w-i*px)
		if span<330.:break
		var lines=lines_of(txt,span,px,2)
		if lines.size()!=n:break
		var cost=.0
		var ideal=text_w(txt,px,2)/n
		for l in lines:
			cost+=absf(text_w(l,px,2)-ideal)
			if l!="" and l[-1] in "。！？；，」…”：":cost-=px*1.82
		if cost<max_cost:
			width=span
			max_cost=cost
	return width

func speech(txt,bound,tail,px,background=PAPER,align=true):
	var alt_px=px
	var w=bound.size.x-119.
	var h=bound.size.y
	var n=lines_of(txt,w,alt_px,2).size()
	# Balance the lines at natural pauses to avoid one-character final lines.
	if n>1:
		w=light_break(txt,n,w,alt_px)
	while n*alt_px*1.42+58.>h and alt_px>21:
		alt_px-=1
		n=lines_of(txt,w,alt_px,2).size()
	var need=clampf(67.+n*alt_px*1.43,132.,h)
	var box0=Rect2(bound.position+Vector2(.0,(h-need)*.48),Vector2(bound.size.x,need))
	if n<2:
		var sm=minf(bound.size.x,maxf(402.,text_w(txt,alt_px,2)+173.))
		if tail!=null and tail.x>bound.get_center().x:box0.position.x+=bound.size.x-sm
		elif tail==null:box0.position.x+=(bound.size.x-sm)*.5
		box0.size.x=sm
	var margin=maxf(52.,(box0.size.x-w)*.5) if n>1 else 52.
	var pen=box0.grow_individual(-margin,-18.,-margin,-18.)
	ball(Rect2(box0.position+Vector2(6.,7.),box0.size),tail,INK,INK,6.,3.08)
	ball(box0,tail,background,INK,5.,3.08)
	block(txt,pen,alt_px,INK,2,1.4,align,true)
	remember("speech",box0)
	return box0

func thought_line():
	var k=say.who
	var txt=say.text
	if k in ["心里话","我","你"]:
		var id="祝好" if has("mirror") or k=="你" or table_mode else "小祝"
		var clip=Rect2(1118,92,373,313)
		portrait(id,clip,2,-1,false)
		var r=caption(txt,Rect2(214,106,834,299),letter_px(),PAPER if k=="我" else GOLD)
		dot(Vector2(r.end.x+3,r.end.y-37),19,INK)
		dot(Vector2(r.end.x+3,r.end.y-37),14,GOLD)
		dot(Vector2(r.end.x+47,r.end.y-18),12,INK)
		dot(Vector2(r.end.x+47,r.end.y-18),8,GOLD)
	else:
		var r=Rect2(193,110,1146,315) if not table_mode else Rect2(204,76,1140,284)
		caption(txt,r,letter_px(),GOLD if k=="旁白" else PAPER)
		if k!="旁白":spot_title(cast[k].name,Rect2(r.position.x+24,r.position.y-44,164,48),PAPER,INK,24)

func line_art():
	if say.is_empty():return
	var k=say.who
	var conf=cast[k]
	var b=letter_px()
	var me=k in ["小祝","祝好","我"]
	var up=not picks.is_empty()
	var height=267. if up else 330.
	var text0=say.text
	var id=int(say.mood)
	if not up and art_steps.get("splash",{}).has(vignette):
		var layout=art_steps.splash[vignette]
		if conf.has("face"):
			var bb=rect_array(layout.voice)
			var pin=layout.pins.get(k)
			var tip=point_array(pin) if pin!=null else null
			if tip!=null and tip.x>800:bb.position.x=maxf(95.,bb.position.x-40)
			var balloon=speech(text0,bb,tip,b,PAPER if k!="祝好" else GOLD)
			var zx=balloon.position.x+27 if tip==null or tip.x<800 else balloon.end.x-199
			spot_title(conf.name,Rect2(zx,balloon.end.y-17,170,46),INK,tint(conf.tone),23)
		else:
			caption(text0,rect_array(layout.caption),b,PAPER if k=="我" else GOLD)
		return
	if not conf.has("face"):
		thought_line()
		return
	if table_mode and k in meet_zone and vignette=="" and not up:
		var p=meet_zone[k]
		var started=clampf(p.x-460.,88.,543.)
		var tail=p+Vector2(42 if p.x<800 else -42,51)
		var bubble=speech(text0,Rect2(started,530,971,269),tail,b,PAPER)
		var xx=clampf(p.x-82,bubble.position.x+31.,bubble.end.x-201)
		spot_title(conf.name,Rect2(xx,bubble.end.y-22,168,45),INK,tint(conf.tone),22)
		return
	var tail=null
	var dir=-1 if me else 1
	var panel_r=Rect2(1109 if me else 96,76,395,height+15.)
	var rs=Rect2(210 if me else 501,80,873,height-15.)
	if up:
		panel_r=Rect2(1134 if me else 125,72,337,256)
		rs=Rect2(206 if me else 466,59,922,263)
	if vignette!="":
		panel_r=Rect2(1204 if me else 100,561 if not up else 64,310,237)
		rs=Rect2(267 if me else 411,515 if not up else 58,936,289)
		if not up and vignette in ["through","lunchtin"]:
			panel_r=Rect2(1206 if me else 83,70,302,251)
			rs=Rect2(263 if me else 401,49,940,284)
	if up and picks.size()>=5:
		panel_r.position.y-=7
		panel_r.size.y-=33
		rs.size.y-=38
	portrait(k,panel_r,id,dir,true)
	tail=panel_r.get_center()+Vector2(dir*52.,panel_r.size.y*.13)
	if k=="祝好":speech(text0,rs,tail,b,Color("fff2a1"))
	else:speech(text0,rs,tail,b)

func choice_board():
	var count=picks.size()
	var unit=86. if count<=4 else 77. if count<=5 else 66.
	var height=unit*count
	var y=minf(497.,820.-height)
	var x=252. if count<=4 else 206.
	var w=1600.-x*2.
	var note=ui("confirm")
	var heading=Rect2(x+8.,y-60.,183.,51.)
	spot_title(note,heading,INK,GOLD,27)
	for i in count:
		var row=picks[i]
		var id="pick:"+str(i)
		var off=(i%2)*16.
		var r=Rect2(x+off,y+i*unit,w,unit-11.)
		var h=zone(id,r)
		var on=GOLD if h else PAPER
		slab(Rect2(r.position+Vector2(5,6),r.size),INK,INK,3.,20.)
		slab(r,on,INK,4.,20.)
		var c=r.get_center()
		var num_r=Rect2(r.position,Vector2(95.,r.size.y))
		slab(num_r,RED if h else INK,INK,3.,21.)
		print_slant(str(i+1),num_r.get_center().x,c.y+12,35,PAPER,.5,-.04,.13)
		var core=r.grow_individual(-119,-4,-65,-4)
		block(row.text,core,letter_px()-1,INK,2,1.24,false,true)
		if h:mark_arrow(Vector2(r.end.x-45.,c.y),17.,1.,RED)
		remember(id,r)
	if y+height<813.:label(ui("tipOptions"),800,y+height+31,20,PAPER,0,.5,950,7,INK)

func draw_chat():
	# Keep the room and the person at work under the exchange.
	var a=.10 if picks.is_empty() else .42
	slab(FULL,rgb(INK,a))
	if picks.is_empty():zone("forward",FULL,false)
	line_art()
	if not picks.is_empty():choice_board()
	var band=Rect2(28.,827.,416.,53.)
	slab(band,INK,PAPER,2.,11.)
	word_button("review",ui("listen")+" {review}",Rect2(39,831,116,44),21)
	word_button("pause",ui("pause")+" {back}",Rect2(279,831,150,44),21)
	word_button("auto",ui("自动阅读") if not opt.auto else ui("停一下"),Rect2(151,831,130,44),21,GOLD if opt.auto else PAPER)
	if picks.is_empty():
		var r=Rect2(1196,820,370,62)
		var h=zone("forward",r,false)
		slab(r,RED if h else INK,PAPER,2.,14.)
		var lbl=ui("skip") if not opt.auto else ui("自动阅读")
		label(lbl,1367,860,22,PAPER,2,.5,293)
		mark_arrow(Vector2(1527,851),16,1.,GOLD)
		if opt.auto:
			var time0=clampf(readgo/maxf(.001,readgo+listen_for),.0,1.)
			rule(Vector2(1218,875),Vector2(1218.+317.*(1.-time0),875),GOLD,4.)
