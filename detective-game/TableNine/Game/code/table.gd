extends "res://code/stage.gd"

const HUB=Vector2(765,450)
const TABLE_SEATS=["groom","you","bride","coat"]
const FISH_DIRECTIONS=[0,PI/2,PI,-PI/2]
var rope=0.0
var hand_hold=false
var line_taps=0
var angle=0.0
var desired_angle=0.0
var spinning=false
var last_spin=0.0
var tray_held=false
var turn_time=0.0
var move_info=0
var title_word=""
var lit_seat=""
var marker=-1
var carry_time=0.0
var focus_dish=0
var caught_rope=false
var rope_t=0.0
var first_press=true
var last_rope_sfx=0.0

func play_game(id):
	swap(id)
	reset_motion()
	display_base=id
	if id=="turn":
		angle=0.0
		desired_angle=0.0
		g.table="groom"
		tray_held=false
		spinning=false
		turn_time=0.0
		move_info=0
	if id=="rope":
		rope=0.0
		rope_t=0.0
		line_taps=0
		caught_rope=false
		hand_hold=false
	save_to()

func rope_update(dt):
	rope_t+=dt
	if held and hand_hold or (not debug_run and (Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER))):
		rope=minf(1.0,rope+dt*0.71)
	if rope>=1 and not caught_rope:
		caught_rope=true
		carry_time=0.0
		fx("rope",0.79,1.02)
		hand_hold=false
	if caught_rope:
		carry_time+=dt
		if carry_time>0.68:
			g.act=1
			g.x=822.0
			g.dir=-1.0
			g.flags.in_deck=true
			g.room="deck"
			fx("cup",0.40,0.83)
			reset_motion()
			talk("rescue","stage")

func draw_bubbles(t,sky=RICE,n=30):
	for i in range(n):
		var position_y=950-fmod(137*i+t*(24+i%7*11),1020)
		var position_x=81+fmod(163.713*i,1479.0)+8*sin(t+i*0.37)
		var radius=2+fmod(i*0.53,7.0)
		if i%4==2:
			blob(Vector2(position_x,position_y),radius*0.46,sky)
		else:
			ring(Vector2(position_x,position_y),radius,Color(sky,0.64),1.55)

func comic_bubble(t,p,w=400,side=-1,clr=RICE,size=29):
	var lines=lines_for(t,w-65,size,heavy)
	var h=lines.size()*1.43*size+44
	var a=Vector2(p.x-w/2,p.y-h/2)
	quad(a+Vector2(5,7),a+Vector2(w+10,-1),a+Vector2(w, h+7),a+Vector2(-12,h+18),TAR)
	quad(a+Vector2(1,1),a+Vector2(w-2,-8),a+Vector2(w-7,h),a+Vector2(-7,h+8),clr)
	var tip = Vector2(p.x+(w*0.5-34)*side,p.y+h/2-11)
	poly([tip-Vector2(23,0),tip+Vector2(35,0),tip+Vector2(side*56,42)],clr)
	for line in lines:
		center(line,Vector2(p.x,a.y+22+size*0.64),size,TAR,heavy)
		a.y+=size*1.43

func draw_rope(active):
	box(0,0,1600,900,Color(color_sheet.deep))
	var ry=249-rope*260+14*sin(tick*1.64)
	if caught_rope:
		ry-=345*pow(carry_time,2)
	var px=877+sin(tick)*12
	for i in range(3):
		var yi=14+i*34
		waves(Vector2(-38,yi),Vector2(1681,yi-8),Vector2(460,yi+260),Vector2(1180,yi-104),MILK,37.0-i*10,32,0.5+i)
	quad(Vector2(336,57),Vector2(521,74),Vector2(306,931),Vector2(-250,922),Color(MILK,0.12))
	quad(Vector2(748,57),Vector2(839,66),Vector2(902,914),Vector2(599,966),Color(MILK,0.09))
	draw_bubbles(tick,MILK,46)
	hair(Vector2(-35,11),Vector2(px-38,ry+452),Vector2(509,413-rope*218),Vector2(637,ry+218),TAR,24)
	hair(Vector2(-35,11),Vector2(px-38,ry+452),Vector2(509,413-rope*218),Vector2(637,ry+218),RED,16)
	blit("wrist",Rect2(px-277,ry,555,832))
	var knot=Vector2(px-33,ry+461)
	hair(knot,Vector2(1539,978),knot+Vector2(130,25),Vector2(1174,862),RED,8)
	for k in range(3):
		waves(Vector2(246,907+k*20),Vector2(1422,856+k*39),Vector2(641,766-k*11),Vector2(1078,943),Color(AQUA,0.72),6+k*4,17,k)
	if rope>0.56:
		var d=(rope-0.56)/0.44
		for k in range(12):
			pen(Vector2(565+k*46.7,900),Vector2(612+k*42.2+sin(k*2.7)*87,906-d*(75+63*sin(k*0.65))),MILK,k%5+1)
	if active and not caught_rope:
		hot("rescue",PAGE)
		var z=book_ui.rope
		if rope<0.25:
			comic_bubble(z[0],Vector2(340,440),443,1,RICE,32)
		elif rope<0.72:
			comic_bubble(z[1],Vector2(1269,280),410,-1,GOLD,32)
		else:
			comic_bubble(z[2],Vector2(321,559),345,1,RICE,32)
		if rope<0.95:
			var t=Vector2(knot.x+140,knot.y+31)
			var r=43+4*sin(tick*3.4)
			if rope>0:
				draw_arc(knot,80,-PI/2,-PI/2+TAU*rope,50,MILK,5,true)
			if (PAGE.has_point(cursor) and cursor.distance_to(knot)<182) or rope_t>3.0:
				var txt=z[3] if rope_t<7 or rope>0 else z[4]
				skew(t.x-10,t.y-28,tw(txt,24,heavy)+63,55,TAR,8,-6)
				star(t+Vector2(14,0),10,RED)
				text_at(txt,t.x+33,t.y-22,24,RICE,heavy)
			else:
				ring(knot,r,RICE,2)

func pull_once():
	if caught_rope:
		return
	hand_hold=true
	rope=minf(1.0,rope+0.28)
	line_taps+=1
	fx("thud",0.25,1.20)
	last_rope_sfx=time

func spin_to(theta,make_sound=true):
	tray_held=false
	desired_angle=theta
	var index=posmod(roundi(theta/(PI/2.0)),4)
	var new_seat=TABLE_SEATS[index]
	if new_seat!=g.table:
		g.table=new_seat
		move_info+=1
		if make_sound:
			fx("pick",0.46,0.78+0.05*index)

func begin_turn(p):
	if p.distance_to(HUB)>45:
		spinning=true
		last_spin=(p-HUB).angle()
		spin_to(last_spin)
	else:
		spin_to(angle+PI/2)

func turn_update(dt):
	turn_time+=dt
	if held and spinning and cursor.distance_to(HUB)>50:
		last_spin=(cursor-HUB).angle()
		spin_to(last_spin)
	angle=lerp_angle(angle,desired_angle,1.0-exp(-dt*(30 if spinning else 13)))
	if not quality.motion:
		angle=desired_angle

func draw_plate(center_pos,theta,width=462.0,alpha=1.0):
	draw_set_transform(center_pos,theta,Vector2.ONE)
	sprite("fish",Rect2(-width/2,-width/3,width,width*2/3),Rect2(Vector2.ZERO,pic("fish").get_size()),Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)

func turn_bg():
	blit("hall",PAGE)
	box(0,0,1600,900,Color(INK,0.81))
	quad(Vector2(0,0),Vector2(1231,0),Vector2(902,900),Vector2(0,900),Color(INK,0.67))
	blob(HUB,474,TAR)
	blob(HUB,464,MILK)
	ring(HUB,446,TAR,3.5)
	ring(HUB,394,TAR,1.5)
	for k in range(4):
		var a=PI*0.25+k*PI/2
		var n=Vector2(cos(a),sin(a))
		draw_set_transform(HUB+n*376,a-PI*0.5,Vector2.ONE)
		blob(Vector2(0,0),60,INK)
		blob(Vector2(0,-4),58,MILK)
		ring(Vector2(0,-4),46,RED,2.5)
		ring(Vector2(0,-4),26,INK,1.5)
		pen(Vector2(63,-46),Vector2(73,65),TAR,5.5)
		pen(Vector2(69,-46),Vector2(83,65),TAR,5)
		draw_set_transform(Vector2.ZERO)
	blob(HUB,301,RED)
	ring(HUB,301,TAR,5.0)
	ring(HUB,283,MILK,1.7)
	for k in range(12):
		var aa=k*PI/6+angle
		draw_arc(HUB,253,aa-0.07,aa+0.09,8,MILK,6.0,true)
		var m=HUB+Vector2(cos(aa+0.28),sin(aa+0.28))*257
		star(m,8,MILK,aa)
	if not tray_held:
		draw_plate(HUB,angle,490)
	else:
		draw_plate(Vector2(1374,661),-0.2,341)
		text_at(book_ui.on_set.double,HUB.x,HUB.y-134,166,MILK,heavy,1)
	var off=Vector2(cos(angle),sin(angle))
	if not tray_held:
		var p=HUB+off*(304+6*sin(tick*3.1))
		var n=off.orthogonal()*16
		poly([p+n-off*15,p+off*21,p-n-off*15],TAR)

func draw_turn(active):
	turn_bg()
	var a=book_ui.turn
	if active:
		hot("rotate",Rect2(HUB-Vector2(312,311),Vector2(624,622)))
	var target_titles=[a[0],a[2],a[1],a[3]]
	for i in range(4):
		var selected=g.table==TABLE_SEATS[i]
		var d=Vector2(cos(FISH_DIRECTIONS[i]),sin(FISH_DIRECTIONS[i]))
		var p=HUB+d*366
		var hh=active and hot("seat."+str(i),Rect2(p-Vector2(94,48),Vector2(188,96)))
		if selected or hh:
			skew(p.x-79,p.y-33,159,65,RED if selected else TAR,8,-1)
		center(target_titles[i],p,28,RICE if selected or hh else INK,heavy)
		if not active:
			continue
		if i==2 or i==0:
			var pos=Vector2(155,457) if i==2 else Vector2(1380,387)
			var h=Rect2(pos.x-148,pos.y-234,293,445)
			hot("seat."+str(i),h)
			var col=RED if selected else GOLD
			skew(pos.x-165,pos.y-242,339,434,col if selected else Color(INK,0.80),45,-37)
			portrait(TABLE_SEATS[i],pos.x,pos.y-290,546,false)
			quad(pos+Vector2(-197,218),pos+Vector2(166,188),pos+Vector2(171,295),pos+Vector2(-176,307),TAR)
			pen(pos+Vector2(-173,213),pos+Vector2(168,184),col,5)
	if not active:
		return
	var note=book_ui.turn_note[g.table]
	var x=46
	var yy=35
	var y=para(note,x,yy,292,24,RICE,heavy,36)
	if g.table=="cook":
		btn("resetfish",a[9],41,744,246,69,true,INK,RICE)
	else:
		btn("away",a[4],41,744,246,69,true,INK,MILK)
	var label = a[5] if g.table=="cook" else a[8]
	var in_motion = spinning
	btn("serve",label,1210,765,316,74,not in_motion,RED,RICE,29)
	if g.table!="cook":
		var tag = a[6]+(actor(g.table) if g.table!="coat" else a[7])
		center(tag,Vector2(1360,710),24,RICE,heavy)

func turn_away():
	spinning=false
	tray_held=true
	g.table="cook"
	fx("cup",0.76,0.91)

func commit_fish():
	if spinning:
		return
	g.lost=g.table
	if g.lost=="coat":
		g.flags.empty_fish=true
	g.flags["fish_"+g.table]=true
	fx("pick",0.49)
	track="below"
	talk("fish_"+g.table,"stage")

func click_turn(id):
	if id.begins_with("seat."):
		spin_to(FISH_DIRECTIONS[int(id.get_slice(".",1))])
	elif id=="serve":
		commit_fish()
	elif id=="away":
		turn_away()
	elif id=="resetfish":
		spin_to(0)

var tap_time=-2.0
var tapped=""

func draw_knocks(active):
	var titles=book_ui.finger
	var c1=Vector2(465,333)
	var c2=Vector2(1116,555)
	var d=time-tap_time
	var z=sin(clampf(d/0.27,0,1)*PI)
	var rings=maxf(0,1-d/0.53)
	blit("hall",PAGE)
	box(0,0,1600,900,Color(TAR,0.88))
	quad(Vector2(0,0),Vector2(1600,0),Vector2(1600,268),Vector2(0,671),MILK)
	quad(Vector2(0,681),Vector2(1600,278),Vector2(1600,286),Vector2(0,693),RED)
	portrait("coat",1271,1,586)
	quad(Vector2(912,454),Vector2(1600,282),Vector2(1600,650),Vector2(864,608),TAR)
	pen(Vector2(899,453),Vector2(1600,277),RED,6)
	portrait("you",239,528,606,true)
	var on1=active and hot("mute",Rect2(91,70,775,410))
	var on2=active and hot("noisy",Rect2(788,428,811,310))
	if on1:
		blob(c1,146,GOLD)
	if on2:
		blob(c2,137,RED)
	ware(0,c1,203)
	ware(3,c1+Vector2(131,(-87 if tapped!="mute" else -87+z*47)),198)
	ware(0,c2+Vector2((z*11 if tapped=="noisy" else 0),0),167)
	if tapped=="noisy" and rings>0:
		for k in [0,1,2]:
			draw_arc(c2,94+15*k+54*(1-rings),-1.7,0.96,32,Color(GOLD,rings),4,true)
	if tapped=="mute" and z>0:
		star(c1+Vector2(62,-41),19,TAR)
	text_at(titles[1],91,95,40,TAR,heavy)
	para(titles[2],91,175,244,24,TAR,SANS)
	text_at(titles[3],752,485,39,RICE,heavy)
	para(titles[4],752,555,233,23,MILK,SANS)
	for j in range(5):
		var u=Vector2(141+j*35,332)
		var b=Vector2(779+j*35,670)
		ring(u,8,INK,2.6)
		ring(b,8,MILK,2.6)
		if j<g.other.silent:
			blob(u,7,RED)
		if j<g.other.ring:
			blob(b,7,GOLD)
	text_at(titles[0],823,69,32,TAR,serif)
	if active:
		link("zero",titles[6],575,787,24,NOTE)
		btn("ask",titles[5],958,767,455,72,g.other.silent+g.other.ring>0,RED,RICE,27)

func knock_press(id):
	if id=="zero":
		g.other.silent=0
		g.other.ring=0
		fx("page")
	elif id in ["mute","noisy"]:
		if id=="mute":
			g.other.silent=mini(5,int(g.other.silent)+1)
		else:
			g.other.ring=mini(5,int(g.other.ring)+1)
			fx("cup",0.68,1.05)
		tap_time=time
		tapped=id
	elif id=="ask" and g.other.silent+g.other.ring>0:
		g.flags.same_count=g.other.silent==g.other.ring
		g.flags.none_silent=g.other.silent==0
		g.flags.none_ring=g.other.ring==0
		g.flags.mark_three=(g.other.silent==3 or g.other.ring==3)
		talk("answer_knocks","stage")
