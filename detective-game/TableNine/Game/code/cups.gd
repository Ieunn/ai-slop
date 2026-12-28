extends "res://code/fold.gd"

# Three independent observations. The offscreen contact can only act on one of them.
const CUP_TINT=[Color("#ed3024"),Color("#303aaf"),Color("#ffbb29")]
const CUP_AT=[342.,800.,1258.]
var offer_dx=0.0
var offer_in=-1
var reading_at=0.0

func begin_cups(old=false):
	if not old:
		g.experiment={"step":0,"marks":[-1,-1,-1],"reply":-1,"path":g.stance}
		swap("cups")
		display_base="cups"
		reset_motion()
		save_to()
	offer_dx=0.0
	offer_in=-1
	cup_reset_view()

func cup_reset_view():
	var expmt=g.experiment
	expmt.step=int(expmt.step)
	expmt.reply=int(expmt.reply)
	for i in range(3):
		expmt.marks[i]=int(expmt.marks[i])
	reading_at=0.0
	focus_item=1
	pressed_id=""

func cup_select(which):
	var d=g.experiment
	if d.step>=3 or which not in [0,1,2]:
		return
	d.marks[d.step]=which
	d.step=d.marks.find(-1)
	if d.step<0:
		d.step=3
	reading_at=0
	fx("cup",0.51,0.93+0.065*which)
	save_to()

func cup_change(which):
	var d=g.experiment
	if d.step<4 and d.marks[which]!=-1:
		d.step=which
		reading_at=0
		fx("page")
		save_to()

func cup_reply():
	var d=g.experiment
	if d.step==4:
		if reading_at>0.50 or not quality.motion:
			talk("tip_"+d.path,"stage")
		return
	if d.step<3 or -1 in d.marks:
		return
	var channel={"show":2,"kin":0,"sea":0,"work":1}[d.path]
	d.reply=d.marks[channel]
	d.step=4
	reading_at=0
	g.flags.coin_played=true
	g.flags["guest_"+d.path]=true
	g.flags["coin_real" if d.reply==d.marks[1] else "coin_wrong"]=true
	if d.marks.count(d.reply)==1:
		g.flags.coin_clear=true
	if d.marks[0]!=d.marks[1] and d.marks[0]!=d.marks[2] and d.marks[1]!=d.marks[2]:
		g.flags.coin_three=true
	clue("cups")
	fx("thud",0.73,0.74)
	save_to()

func offer_pick(id):
	if id.begins_with("cup."):
		cup_select(int(id.get_slice(".",1)))
	elif id.begins_with("revise."):
		cup_change(int(id.get_slice(".",1)))
	elif id=="reveal_cup":
		cup_reply()
	elif id=="not_now" and g.experiment.step<4:
		walk_back()

func cup_key(dx,yes):
	var d=g.experiment
	if d.step<3:
		focus_item=wrapi(focus_item+dx,0,3)
		if yes:cup_select(focus_item)
	elif yes:cup_reply()

func offer_name(k):
	if g.experiment.is_empty():
		return book_ui.on_set.cup_name
	var i=g.experiment.reply if k==3 else g.experiment.marks[k]
	if i<0:return book_ui.on_set.cup_name
	return book_ui.cups.icons[int(i)]+book_ui.on_set.cup_suffix

func draw_emblem(k,p,w=32.0):
	var tone=MILK if k!=2 else TAR
	blob(p,w,CUP_TINT[k])
	ring(p,w+1.5,TAR,3.5)
	if k==0:
		for i in range(5):
			var a=TAU*i/5.0-PI/2
			blob(p+w*0.442*Vector2(cos(a),sin(a)),w*0.30,tone)
		blob(p,w*0.13,RED)
	elif k==1:
		draw_set_transform(p,0,Vector2(1,0.64))
		blob(Vector2(3,0),w*0.57,tone)
		draw_set_transform(Vector2.ZERO)
		poly([p+Vector2(-w*0.32,0),p-Vector2(0.70*w,0.40*w),p+Vector2(-0.70*w,0.40*w)],tone)
		blob(p+Vector2(11,-2),w*0.068,TAR)
	else:
		blob(p,w*0.667,tone)
		blob(p+Vector2(w*0.22,-w*0.21),w*0.51,CUP_TINT[k])

func offer_coin(p,r):
	blob(p+Vector2(0,5),r+4,TAR)
	blob(p,r+3,TAR)
	blob(p,r,GOLD)
	ring(p,r*0.81,TAR,1.5)
	box(p.x-0.2*r,p.y-0.2*r,r*0.4,r*0.4,TAR)
	star(p+Vector2(-0.70*r,-0.66*r),r*0.45,RICE)

func draw_cups(active):
	var ui=book_ui.cups
	var state=g.experiment
	var t=state.step
	var stopped=t==4
	var clock=reading_at if quality.motion else 10.0
	var fade=1-pow(1-clampf(clock*3.1,0,1),3)
	var watch=-1
	if t<3 and active:
		for i in range(3):
			if hot("cup."+str(i),Rect2(CUP_AT[i]-176,309,352,336)) or (pad_help and focus_item==i):
				watch=i
	var answer=state.reply
	var marks=state.marks
	var eye_x=800+offer_dx
	var user_eye=t==0 or stopped
	var page_col=Color(color_sheet.hall)
	box(0,0,1600,900,page_col)
	blit("hall",Rect2(0,-83,1600,900),Color(1,0.73,0.56))
	box(0,0,1600,420,Color(TAR,0.32))
	if user_eye:
		var pp=Vector2(eye_x,235)
		quad(Vector2(425,196),Vector2(982,90),Vector2(1187,260),Vector2(730,365),TAR)
		quad(Vector2(474,208),Vector2(965,119),Vector2(1144,256),Vector2(721,335),MILK)
		blob(pp,97,CUP_TINT[1] if not stopped else RED)
		blob(pp,63,TAR)
		blob(pp-Vector2(28,26),13,MILK)
		hair(Vector2(445,174),Vector2(1124,158),Vector2(851,31),Vector2(927,74),TAR,6)
	else:
		var w=800*(fade if t==1 else 1.0)
		box(0,0,w,516,RED)
		box(1600-w,0,w+1,500,RED)
		for i in range(5):
			var dx2=w*(i+0.36)/5
			poly([Vector2(dx2-14,-7),Vector2(dx2+49,415),Vector2(dx2-39,469)],Color("#b61928"))
			poly([Vector2(1600-dx2+16,-2),Vector2(1600-dx2-50,415),Vector2(1600-dx2+37,458)],Color("#ba1822"))
		if t==2:
			ware(5,Vector2(800,257),232)
			for i in range(4):
				var dd=151+i*22+sin(tick*3-i)*7
				draw_arc(Vector2(814,247),dd,-0.48,0.46,26,MILK,3,true)
				draw_arc(Vector2(777,247),dd,PI-0.48,PI+0.46,26,MILK,3,true)
		elif t==1:
			var p=Vector2(800,239)
			blob(p,106,TAR)
			offer_coin(p,62)
		else:
			hair(Vector2(-30,143),Vector2(1620,236),Vector2(472,480),Vector2(1032,40),TAR,8)
			portrait("grin",804,113,567,false)
	quad(Vector2(-2,439),Vector2(1600,349),Vector2(1600,900),Vector2(0,900),TAR)
	quad(Vector2(-2,450),Vector2(1600,358),Vector2(1600,900),Vector2(0,900),MILK)
	pen(Vector2(102,673),Vector2(1494,656),Color("#ad8078"),2)
	for i in range(3):
		var center_point=Vector2(CUP_AT[i],506-(i-1)*11)
		var revealed=stopped and answer==i
		var up=(124*fade if revealed else (38.0 if i==watch else 0.0))
		if revealed:
			blob(center_point-Vector2(0,44),156,TAR)
			star(center_point-Vector2(0,46),143,CUP_TINT[i],-0.32)
		elif watch==i:
			blob(center_point-Vector2(0,22),145,CUP_TINT[i])
		draw_set_transform(center_point+Vector2(0,72),0,Vector2(1,0.187))
		blob(Vector2.ZERO,130,Color(TAR,0.9))
		draw_set_transform(Vector2.ZERO)
		var oncup=center_point-Vector2(0,up)
		inverted_cup(i,oncup-Vector2(0,10),191)
		if (t==1 and watch==i) or (t==3 and i==marks[1]) or (stopped and i==marks[1] and i==answer):
			offer_coin(center_point+Vector2(0,69),22)
		if revealed and i!=marks[1]:
			ring(center_point+Vector2(0,77),25,MILK,2)
		var caption=ui.icons[i]
		if revealed:
			caption=ui.tapped+" "+caption
		center(caption,Vector2(CUP_AT[i],635),25,TAR,heavy)
	if t<3 and watch>=0 and t!=1:
		star(Vector2(CUP_AT[watch],319),18,MILK)
	# Only the live action goes in the balloon. The strips below are the player's notes.
	var header=ui.stages[t]
	if t==3:
		header=ui.address[state.path]
	var w=tw(header,35,heavy)+105
	skew(795-w/2,34,w,83,TAR,19,-4)
	center(header,Vector2(797,74),35,RICE,heavy)
	box(0,715,1600,186,TAR)
	for j in range(3):
		var x=130+j*308
		var h=not stopped and marks[j]>=0 and active and hot("revise."+str(j),Rect2(x-32,731,243,142))
		var tone=AQUA if j==t or h else (MILK if marks[j]>=0 else MIST)
		text_at(ui.list[j],x,747,23,tone,heavy)
		if marks[j]>=0:
			draw_emblem(marks[j],Vector2(x+20,835),19)
			text_at(ui.icons[marks[j]],x+56,811,28,MILK,heavy)
		else:
			pen(Vector2(x,837),Vector2(x+109,837),tone,3.0)
	if t<3:
		link("not_now",ui.leave,1320,780,24,NOTE)
	elif active:
		btn("reveal_cup",ui.take if not stopped else ui.finish,1128,773,350,70,not stopped or clock>0.5,RED,RICE,27)

func draw_print():
	world(false)
	box(0,0,1600,900,Color(TAR,0.68))
	waves(Vector2(-81,144),Vector2(1260,799),Vector2(752,-129),Vector2(941,876),RED,117,6)
	var sheet=Rect2(103,206,684,456)
	quad(Vector2(53,53),Vector2(809,65),Vector2(838,853),Vector2(63,828),MILK)
	pen(Vector2(101,179),Vector2(788,179),INK,5)
	text_at(book_ui.press[0],104,82,63,TAR,BRUSH)
	text_at(book_ui.press[1],782,127,23,TAR,serif,2)
	edge(101,204,688,460,INK,4)
	blit("print",sheet)
	box(440,206,4,456,Color(TAR,0.24))
	box(444,206,6,456,Color(RICE,0.32))
	text_at(book_ui.press[2],104,683,31,INK,serif)
	pen(Vector2(105,748),Vector2(787,748),TAR,1.6)
	var ready=not (g.talk=="news" and g.index>0)
	var line=book_ui.detail.get(g.other.get("pictured",""),book_ui.press[3]) if ready else book_ui.press[3]
	text_at(line,778,767,21,INK,serif,2)
	if modal!="" or not ready:
		return
	var focus=[Vector2(382,368),Vector2(369,549),Vector2(615,383)]
	for i in range(3):
		var at=focus[i]
		var detail=["ear","red","tape"][i]
		var h=hot("photo."+detail,Rect2(at-Vector2(54,54),Vector2(108,108)))
		if not h and not flag("saw_"+detail) and (show_hot or quality.hints or fmod(tick+2.17*i,8.0)<0.9):
			star(at+Vector2(15,6),10.2,INK)
			star(at+Vector2(15,6),7.0,RICE)
		if h:
			var center_at=at+(cursor-at)*0.3
			var pts=PackedVector2Array()
			var uv=PackedVector2Array()
			for m in range(72):
				var offset=Vector2.from_angle(TAU*m/72)*122
				pts.append(center_at+offset)
				uv.append((center_at+offset*0.455-sheet.position)/sheet.size)
			draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,pic("print"))
			ring(center_at,124,TAR,8)
			ring(center_at,117,RICE,2.5)
