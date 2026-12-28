extends "res://src/cutting.gd"
## One tray, handled from opposite ends of the same wall.
## A single click and the arrow keys are always alternatives to dragging.
var pickup=-1
var over_box=-1
var drawer_start=-1
var drawer_shift=.0
var round_positions=[Vector2(475.,506.),Vector2(1115.,506.),Vector2(795.,622.)]
var chair_names=["兰姨","石榴","小祝"]
var eat_pose=[Vector2(196,340),Vector2(381,328),Vector2(553,352)]
var room_left=Rect2(84,91,1432,631)

func sitter(n,at,h,mirrored=1,tone=WHITE):
	var k=int(cast[n].slot)
	var file="sitting"
	var src=grid_rect(file,k,3,2,2.)
	if book.data.art.has("seat."+n):
		file="seat."+n
		src=area(pic(file))
	var w=h*src.size.x/src.size.y
	state(at,.0,Vector2(mirrored,1.))
	art(file,Rect2(-w*.5,-h,w,h),1.,src,tone,false)
	state()

func supper_enter(cmd):
	cut_enter(cmd)
	pickup=-1
	over_box=-1
	if cmd=="drawer":
		task={"side":.0,"stage":0,"aim":-1.}
		drawer_start=-1
	elif cmd=="seats":
		task={"served":[false,false,false],"result":-1,"offset":.0,"keyboard":0}
		sound("spoon",-17.)

func tray_x():
	return 510.+clampf(task.side,.0,1.)*572.

func tray_step():
	if task.stage==0 and task.side>=.96:
		sound("spoon",-13.)
		task.stage=1
		task.aim=-1.
		task.side=1.
		dragged=false
		meter=.0
	elif task.stage==1 and task.side<=.04:
		sound("paper",-14.)
		task.stage=2
		task.side=.0
		task.aim=-1.
		dragged=false
		meter=.0

func tray_push():
	if task.stage>=2:close_action(art_steps.drawer.go);return
	task.aim=1. if task.stage==0 else 0.
	sound("latch",-15.,.82 if task.stage==0 else .95)

func drawer_drag(p,stage):
	if task.stage>1:return
	if stage==0:
		if press_id!="handle":return
		drawer_start=int(task.stage)
		drag_delta=Vector2(tray_x(),670)-p
		task.aim=-1.
		dragged=true
		drawer_shift=.0
	elif dragged:
		drawer_shift=maxf(absf(p.x-press_point.x),drawer_shift)
		task.side=clampf((p.x+drag_delta.x-510.)/572.,0.,1.)
		tray_step()
		if stage==2:
			if drawer_shift>15. and task.stage==drawer_start and absf(float(task.stage)-task.side)>.26:
				task.aim=1. if task.stage==0 else .0
			dragged=false

func supper_tick(dt):
	if act=="drawer" and not dragged and task.aim>=.0:
		task.side=move_toward(task.side,task.aim,dt*(5. if opt.motion else 1.49))
		tray_step()
	if act=="seats":task.offset=move_toward(task.offset,float(1 if task.result==2 else 0),dt*2.95)

func red_grip(p,dir):
	var w=224.
	var y=p.y
	var x=p.x
	var r=Rect2(p-Vector2(129.,49.),Vector2(258.,108.))
	slab(Rect2(x-146,y-36,292,87),Color("a05239"),INK,5.)
	slab(Rect2(x-146,y-28,292,65),Color("df9460"),INK,3.)
	for i in [x-w*.5,x+w*.5]:
		dot(Vector2(i,y-15),21,INK);dot(Vector2(i,y-15),15,RED)
		rule(Vector2(i,y-16),Vector2(i,y+18),INK,28.)
		rule(Vector2(i,y-16),Vector2(i,y+18),RED,18.)
		dot(Vector2(i,y+18),14.,INK)
	rule(Vector2(x-w*.5,y+18),Vector2(x+w*.5,y+18),INK,28.)
	rule(Vector2(x-w*.5-3,y+18),Vector2(x+w*.5+3,y+18),RED,17.)
	rule(Vector2(x-w*.5+8,y+13),Vector2(x+w*.5-8,y+13),PINK,3.)
	if dir==0:return
	var h=zone("handle",r.grow(25))
	var c=Vector2(p.x+dir*220,p.y+2.)
	mark_arrow(c,50.,dir,INK)
	mark_arrow(c,41.,dir,PAPER if h else GOLD)
	if h:
		rule(Vector2(x-93.,y+17.),Vector2(x+93,y+17.),GOLD,9.)

func draw_tray():
	var c=art_steps.drawer
	var level=int(task.stage)
	var t=task.side
	var x=tray_x()
	var under=clampf(t*1.16,0.,1.) if level==0 else 1.
	art(c.art,FULL)
	# When you pull the drawer toward you, the panel across the wall fills in.
	if under<1.:
		var a=1.-under
		panel([ZERO,Vector2(781,0),Vector2(778,900),Vector2(0,900)],rgb(INK,a*.92))
		if a>.24:
			cutout(c.art,[ZERO,Vector2(232,0),Vector2(118,900),Vector2(0,900)],FULL,Rect2(),rgb(PINK,a*.67))
	slab(Rect2(0,714,1600,186),INK)
	btitle(c.name)
	if level==0 and t<.29:
		caption(c.blank,Rect2(100,242,615,143),27,PAPER)
		caption(c.initial,Rect2(134,391,578,179),26,GOLD)
	elif level==1:
		caption(c.other2,Rect2(61,460,570,177),26,GOLD)
	elif level==2:
		var y=456.+22.*(1.-smoothstep(.0,.25,meter))
		caption(c.paper,Rect2(1004,425,526,176),26,PAPER)
		slab(Rect2(610,y+5,374,278),INK,INK,5.,17.)
		slab(Rect2(593,y,377,280),PAPER,INK,6.,13.)
		rule(Vector2(626,y+88),Vector2(947,y+88),RED,4.)
		block(c.receipt,Rect2(639,y+39,303,223),26,INK,2,1.42)
		zone("note",Rect2(590,y,379,278))
	if level<2:
		rule(Vector2(222,736),Vector2(1378,736),SMOKE,3.)
		for px in [510.,1082.]:dot(Vector2(px,736),8.,GOLD)
		slab(Rect2(x-132,731,264,11),RED,INK,1.)
		red_grip(Vector2(x,679),1 if level==0 else -1)
		label(c.guide if level==0 else c.other,800,807,29,PAPER,2,.5,1380)
		label(ui("也可以直接点红把手。"),800,856,23,SMOKE,0,.5)
	else:
		key_button("note",c.action+"   {interact}",Rect2(580,787,423,74),GOLD,27)

func dinner_now():
	var state0=0
	for i in task.served:
		if i:state0+=1
	return state0

func set_plate(i):
	if task.result==2:task.result=-1
	task.served[i]=not task.served[i]
	task.result=0 if dinner_now()==3 else -1
	task.keyboard=i
	sound("spoon",-16.,1.03+float(i)*.08)
	meter=.0

func set_party(i):
	if i==1:
		task.served=[true,true,false]
	elif i==0 or i==2:
		task.served=[true,true,true]
	elif i<0:task.served=[false,false,false]
	task.result=i
	task.keyboard=0
	sound("paper",-17.)

func commit_plate():
	if task.result<0:return
	var ending0=art_steps.seats.parties[int(task.result)]
	mark(ending0.id)
	close_action(ending0.story)

func seat_near(pos):
	var pick=-1
	var dist=199.
	for i in 3:
		var d=((pos-round_positions[i])*Vector2(1.,1.37)).length()
		if d<dist:
			dist=d
			pick=i
	return pick

func seat_drag(pos,phase0):
	if phase0==0:
		if not press_id.begins_with("plate:") and press_id!="rack":return
		pickup=-2 if press_id=="rack" else int(press_id[-1])
		dragged=false
		drag_xy=pos
	elif pickup!=-1:
		drag_xy=pos
		if press_point.distance_to(pos)>15:dragged=true
		over_box=seat_near(pos)
		if phase0==2:
			if dragged:
				var visible=(pickup>=0 and task.served[pickup])
				if visible and over_box<0:set_plate(pickup)
				elif over_box>=0 and over_box!=pickup and not task.served[over_box]:
					if visible:task.served[pickup]=false
					set_plate(over_box)
				elif over_box==pickup and not visible:set_plate(pickup)
				press_id=""
			pickup=-1
			dragged=false
			over_box=-1

func meal_key(id):
	if id=="close":close_action();return true
	if act=="drawer":
		if id=="handle" and drawer_start!=int(task.stage) and drawer_start!=-1:return true
		if id in ["key:interact","key:accept","handle","note"] or (id=="key:forward" and task.stage==0) or (id=="key:previous" and task.stage==1):
			tray_push()
			return true
	if act=="seats":
		if id.begins_with("plate:"):set_plate(int(id[-1]));return true
		if id.begins_with("party:"):set_party(int(id[-1]));return true
		match id:
			"key:interact","key:accept","eat","rack":
				if task.result>=0:commit_plate()
				else:
					for i in 3:
						if not task.served[i]:set_plate(i);break
			"key:previous","key:forward":
				if task.result==-1:set_party(0)
				else:set_party(wrapi(int(task.result)+(1 if id=="key:forward" else -1),0,3))
			"reset","key:rehearse":set_party(-1)
			_:return false
		return true
	return false


func draw_turntable():
	var c=art_steps.seats
	var group=task.offset
	var done=dinner_now()
	var serving=task.result>=0
	art("meal",FULL)
	slab(FULL,rgb(INK,.46))
	var band=Rect2(-103,361,1807,490)
	oval(band,Color("082541"),INK,7.,2.)
	oval(Rect2(band.position-Vector2(0,15),band.size),Color("136155"),INK,6.,2.)
	oval(Rect2(band.position-Vector2(-22,3),band.size-Vector2(44,18)),rgb(Color("63b894"),.4),MINT,3.,2.)
	cutout("wood",oval_points(band.grow(-25),2.,90),band,Rect2(),rgb(WHITE,.77))
	if group>.01:
		for i in 4:
			var q=[Vector2(183,426),Vector2(674,402),Vector2(931,397),Vector2(1411,421)][i]
			sitter(["钟叔","阿曲","谢蔓","甘导"][i],q+Vector2(0,26*(1.-group)),249,1,rgb(WHITE,group))
	sitter("兰姨",Vector2(452,462),351.-group*27.,1)
	sitter("石榴",Vector2(1133,462),351.-group*27.,1)
	if group>.01:
		for i in 4:
			var q=[Vector2(97,383),Vector2(622,369),Vector2(833,369),Vector2(1329,388)][i]
			obj(2,Rect2(q,Vector2(140.,112.)),.17*(i-2),group)
	if group<.12:
		obj(5,Rect2(719,397,176,129),-.2)
		var txt=c.myBox if done==2 and not task.served[2] else ui("我想坐在她们俩中间。") if done==3 else c.wait if task.result==1 else c.intro
		caption(txt,Rect2(602,177,400,178),23,PAPER)
	for i in 3:
		var p=round_positions[i]
		var box=Rect2(p-Vector2(141.,85.),Vector2(282.,170.))
		var v=zone("plate:"+str(i),box) or (dragged and over_box==i)
		var served=task.served[i] and not (dragged and pickup==i)
		oval(box,rgb(INK,.33),GOLD if v else MINT,4. if v else 2.4,2.)
		if served:
			var r=box.grow(14.)
			if task.keyboard==i and meter<.35:r.position.y-=6.*sin(meter*PI/.35)
			obj([2,0,2][i],r,.05 if i==0 else -.086)
		else:
			dot(p,27.,GOLD if v else PAPER)
			rule(p-Vector2(11,0),p+Vector2(11,0),INK,6.)
			rule(p-Vector2(0,11),p+Vector2(0,11),INK,6.)
		var name0=cast[chair_names[i]].name if i<2 else ui("我")
		spot_title(name0,Rect2(p.x-82,p.y+62,164,44),INK if served or v else PAPER,GOLD if served or v else INK,23)
	if done<3 and task.result!=1:
		var rest=3-done
		zone("rack",Rect2(38,444,262,247))
		for i in rest:
			if pickup==-2 and dragged and i==rest-1:continue
			obj(1,Rect2(49+i*6.,522-i*35,213,166),-.07+i*.04)
		spot_title(ui("还有")+" "+str(rest)+" "+ui("份"),Rect2(73,671,191,46),INK,PAPER,24)
	var reset_r=Rect2(1316,672,221,56)
	key_button("reset",c.reset+"   {rehearse}",reset_r,PAPER,23)
	if done>=2 and task.result!=1:
		key_button("party:1",c.alone,Rect2(1299,515,242,60),PAPER,24)
	elif task.result==1:key_button("party:0",ui("我也坐下"),Rect2(1299,515,242,60),PAPER,24)
	if task.result==2:
		key_button("party:0",ui("就我们三个"),Rect2(1287,588,265,60),PAPER,24)
	else:key_button("party:2",c.call,Rect2(1287,588,265,60),PAPER,24)
	slab(Rect2(0,766,1600,135),INK)
	btitle(c.title,c.upper)
	if serving:
		var entry=c.parties[int(task.result)]
		label(entry.title,69,824,32,PAPER,1,0.,878)
		label(ui("现在还能换座位。用左右键也可以。"),70,870,22,SMOKE)
		key_button("eat",c.go+"   {interact}",Rect2(1071,791,451,78),GOLD,28)
	else:
		label(c.tip,64,845,25,PAPER,2,0.,965)
		key_button("rack",ui("摆一份饭")+"   {interact}",Rect2(1106,799,397,66),GOLD,26)
	if dragged:
		obj(1,Rect2(drag_xy-Vector2(109,83),Vector2(218,167)),-.11)
