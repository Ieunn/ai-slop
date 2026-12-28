extends "res://code/stage.gd"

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
	lay("34",Rect2(a-Vector2(10,13),Vector2(w+18,h+53)),TAR,true)
	for line in lines:
		center(line,Vector2(p.x,a.y+22+size*0.64),size,TAR,heavy)
		a.y+=size*1.43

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
