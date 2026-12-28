extends "res://code/cups.gd"

# One signature. The file under the carbon reverses the two jobs.
var carbon_x=0.0
var carbon_grab=-1.0
var carbon_start=0.0
var fresh_stamp=0.0
var shift_time=0.0
const BLUE_PEN=Color("#1833b5")
const INKPAD=Color("#cc211d")

func begin_leave(restoring=false):
	if not restoring:
		g.other.duty=0
		g.other.through=true
		swap("leave")
		reset_motion()
		display_base="leave"
		save_to()
	g.other.duty=int(g.other.duty)
	carbon_grab=-1.0
	carbon_x=1.0 if g.other.through else 0.0
	fresh_stamp=1.0
	shift_time=0.25 if restoring else 0.0

func leave_mask():
	return 3 if g.other.duty==1 and g.other.through else int(g.other.duty)

func shift_tick(dt):
	fresh_stamp+=dt
	shift_time+=dt
	if carbon_grab>=0:
		carbon_x=clampf(carbon_start+(cursor.x-carbon_grab)/388.0,0.0,1.0)
	else:
		var aim=1.0 if g.other.through else 0.0
		carbon_x=lerpf(carbon_x,aim,1-exp(-dt*19)) if quality.motion else aim

func shift_down():
	carbon_grab=cursor.x
	carbon_start=carbon_x

func shift_release():
	var change=not g.other.through if absf(cursor.x-carbon_grab)<30 else (cursor.x>carbon_grab)
	carbon_grab=-1.0
	move_carbon(change)

func move_carbon(change):
	if g.other.through==change:return
	g.other.through=change
	fx("page",0.7,0.88 if change else 1.11)
	fresh_stamp=0
	save_to()

func leave_pick(id):
	if id in ["day","night","clear_name"]:
		var hand=1 if id=="day" else (2 if id=="night" else 0)
		g.other.duty=0 if hand==g.other.duty else hand
		fresh_stamp=0
		fx("thud" if g.other.duty else "page",0.5,1.21)
		save_to()
	elif id=="carbon":
		move_carbon(not g.other.through)
	elif id=="file_leave":
		var n=leave_mask()
		g.other.result=n
		fx("page",0.65)
		talk(["leave_none","leave_day","leave_night","leave_trade"][n],"stage")

func leave_key(dx,dy,key,yes):
	if dx:move_carbon(dx>0)
	if dy:leave_pick("day" if dy<0 else "night")
	if key==KEY_SPACE:leave_pick("clear_name")
	if yes:leave_pick("file_leave")

func leave_sheet(origin,under,active):
	var ui=book_ui.shift
	var i=1 if under else 0
	var paper=Color("#e4f0ff") if under else MILK
	var fg=Color("#16205d") if under else INK
	var inked=BLUE_PEN if under else INKPAD
	var id="night" if under else "day"
	var b=Vector2(427,156)
	var signed_here=(leave_mask() & (i+1))!=0
	var over=active and hot(id,Rect2(origin+Vector2(408,141),Vector2(314,101)))
	draw_set_transform(origin)
	skew(-16,12,746,266,TAR,8,-5)
	skew(-24,0,746,266,paper,8,-5)
	lay("38",Rect2(-22,-2,745,266),Color(paper,.88),true)
	for j in range(17):
		blob(Vector2(-3,13+j*15),3.5,Color(TAR,0.6))
	text_at(ui.head[i],24,14,41,fg,BRUSH)
	text_at(ui.day,323,26,26,fg,heavy)
	text_at(ui.time,679,28,23,fg,serif,2)
	pen(Vector2(23,81),Vector2(681,79),fg,3.6)
	text_at(ui.reason,29,99,23,fg,serif)
	text_at(ui.why,162,85,43,fg,BRUSH)
	pen(Vector2(20,145),Vector2(682,145),Color(fg,0.43),2)
	text_at(ui.on if under else ui.off,25,177,28,fg,heavy)
	text_at(ui.who,168,163,48,fg,BRUSH)
	pen(Vector2(136,229),Vector2(303,229),fg,2)
	text_at(ui.off if under else ui.on,351,177,28,fg,heavy)
	pen(Vector2(462,229),Vector2(679,229),inked,4)
	if signed_here:
		var cold=under and g.other.duty==1
		var p=clampf(fresh_stamp*7,0,1) if quality.motion else 1.0
		var scale=1+(1.0-p)*(1.0-p)*0.17
		draw_set_transform(origin+Vector2(567,191),-0.065,Vector2(scale,scale))
		if cold:
			center(ui.you,Vector2(2,0),65,Color(BLUE_PEN,.24),BRUSH)
		center(ui.you,Vector2(0,0),65,BLUE_PEN if cold else INKPAD,BRUSH)
	else:
		center(ui.seal,Vector2(567,192),26,inked if over else Color(fg,.60),serif)
		if not over:star(Vector2(652,191),10+1.6*sin(tick*3+i),inked)
	if over:
		draw_set_transform(origin)
		pen(b+Vector2(35,81),b+Vector2(245,81),inked,2)
	draw_set_transform(Vector2.ZERO)

func draw_leave(active):
	var ui=book_ui.shift
	box(0,0,1600,900,Color("#ff3c27"))
	quad(Vector2(797,-20),Vector2(1618,-50),Vector2(1629,920),Vector2(666,927),GOLD)
	pen(Vector2(792,-60),Vector2(655,920),INK,15)
	blob(Vector2(1264,329),331,MILK)
	portrait("he",1294,12+sin(tick*1.9)*3.0,883,false)
	quad(Vector2(828,600),Vector2(1608,532),Vector2(1617,929),Vector2(726,950),TAR)
	pen(Vector2(827,596),Vector2(1601,528),MILK,6.0)
	var a=clampf(shift_time*5.3,0,1) if quality.motion else 1.0
	var dy=49.0*pow(1.0-a,3.0)
	var bottom=Vector2(181,536+dy)
	var top=Vector2(91,70-dy)
	leave_sheet(bottom,true,active)
	var tab_x=689-(1-carbon_x)*388.0
	var base_x=tab_x-655
	skew(base_x+11,299,791,215,Color(TAR,0.83),22,-15)
	skew(base_x-3,286,795,219,BLUE_PEN,18,-13)
	pen(Vector2(base_x+26,479),Vector2(base_x+772,471),Color(AQUA,.6),1.4)
	pen(Vector2(base_x+30,469),Vector2(base_x+778,461),Color(AQUA,.6),1.4)
	var r=Rect2(maxf(9,base_x+1),356,tab_x+125-maxf(9,base_x+1),153)
	var hover=active and hot("carbon",r)
	skew(tab_x-50,359,250,101,AQUA if hover or carbon_grab>=0 else TAR,11,-3)
	var tc=INK if hover or carbon_grab>=0 else RICE
	var nudge=4*sin(tick*3.25)
	chevron(Vector2(tab_x-8+nudge,409),g.other.through,tc,17)
	text_at(ui.together,tab_x+31,366,29,tc,heavy)
	text_at(ui.out if g.other.through else ui.back,tab_x+32,409,23,tc)
	if active:hot("carbon",Rect2(tab_x-52,350,254,121))
	leave_sheet(top,false,active)
	var result=leave_mask()
	para(ui.now[result],977,613,540,30,MILK,heavy)
	if active:
		if g.other.duty!=0:
			link("clear_name",ui.plain,980,755,24,NOTE)
		btn("file_leave",ui.go,1179,728,318,84,true,RED,RICE,31)
