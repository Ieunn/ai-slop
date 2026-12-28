extends "res://code/menu.gd"

const PLUGS=[Vector2(1147,239),Vector2(1147,451),Vector2(1147,667)]
const RING_SPOTS=[Vector2(771,652),Vector2(772,424),Vector2(1210,430)]
const DISH_POS=[Vector2(981,368),Vector2(1329,368),Vector2(1157,599)]
var commit_item=-1
var big_drag=false
var plug_tip=Vector2(688,475)
var copy_delta=Vector2.ZERO
var under_flow=0.0
var saved_word=""
var finish_after=false

func begin_test(id,old=false):
	big_drag=false
	commit_item=int(g.other.get("choice",-1)) if old else -1
	if id=="splice":
		plug_tip=Vector2(724,492) if commit_item==-1 else PLUGS[commit_item]
	elif id=="returning":
		plug_tip=Vector2(465,652) if commit_item==-1 else RING_SPOTS[commit_item]
	else:
		plug_tip=Vector2(435,522)
	if not old:
		g.other.choice=-1
		swap(id)
		reset_motion()
		display_base=id
		save_to()

func test_item(i):
	if i<0 or i>2:
		return
	commit_item=i
	g.other.choice=i
	big_drag=false
	fx("pick",0.6)
	if mode=="splice":
		plug_tip=PLUGS[i]
	elif mode=="returning":
		plug_tip=RING_SPOTS[i]

func release_test():
	big_drag=false
	var nearest=-1
	var distance=999.0
	for j in range(3):
		var p=PLUGS[j] if mode=="splice" else RING_SPOTS[j]
		var d=cursor.distance_to(p)
		if d<distance:
			distance=d
			nearest=j
	if distance<162:
		test_item(nearest)
	else:
		commit_item=-1
		g.other.choice=-1
		plug_tip=Vector2(724,492) if mode=="splice" else Vector2(465,652)

func name_end(idx):
	return g.route+"_"+["a","b","c"][idx]

func launch_test():
	if commit_item<0:
		return
	g.main=name_end(commit_item)
	g.flags["chose_"+g.main]=true
	fx("cup" if mode=="cross" else ("rope" if mode=="returning" else "thud"),0.8)
	talk("resolve_"+g.main,"stage")

func thought_banner(x,y,w):
	var full=g.why
	if full=="":
		full=book_ui.moves[g.route].opening
	var fs=24
	para(full,x,y,w,fs,MILK,serif,36)

func draw_splice(active):
	blit("sound",PAGE)
	box(0,0,1600,900,Color(TAR,0.65))
	skew(-92,-10,740,949,TAR,93,-28)
	skew(1003,37,573,825,Color("#26bab1"),55,8)
	var m=book_ui.moves.tape
	portrait("lu",288,16,565,true)
	quad(Vector2(-4,451),Vector2(685,496),Vector2(541,928),Vector2(-50,920),INK)
	pen(Vector2(-8,452),Vector2(665,493),MILK,3)
	text_at(m.title,74,519,37,AQUA,heavy)
	thought_banner(75,601,458)
	for j in range(3):
		var p=PLUGS[j]
		var selected=commit_item==j
		var row=m.three[j]
		var on=active and hot("tip."+str(j),Rect2(p.x-72,p.y-87,410,172))
		skew(p.x-80,p.y-83,423,163,RED if selected else (MILK if on else TAR),18,-4)
		blob(p,50,MILK)
		blob(p,42,TAR)
		ring(p,27,AQUA,3)
		blob(p,17,Color.BLACK)
		text_at(row[0],p.x+75,p.y-59,27,MILK if selected or not on else INK,heavy)
		para(row[1],p.x+75,p.y-7,229,20,RICE if selected or not on else INK,SANS,27)
	var p=plug_tip
	hair(Vector2(443,857),p,Vector2(1082,952),p-Vector2(225,15),TAR,27)
	hair(Vector2(443,857),p,Vector2(1082,952),p-Vector2(225,15),RED,17)
	pen(p-Vector2(85,0),p,GOLD,23)
	pen(p-Vector2(105,0),p-Vector2(39,0),TAR,45)
	pen(p-Vector2(94,0),p-Vector2(45,0),MILK,4)
	star(p-Vector2(70,0),10,RED)
	if active:
		hot("plug",Rect2(p-Vector2(113,44),Vector2(152,88)))
		btn("do_test",m.verb,641,748,303,73,commit_item>=0,RED,RICE)

func object_tool(id,p):
	ware([3,4,0][id],p,[135,152,106][id])

func draw_cross(active):
	blit("galley",PAGE)
	box(0,0,1600,900,Color(TAR,0.70))
	quad(Vector2(-30,-30),Vector2(888,-40),Vector2(719,900),Vector2(-80,902),Color("#070711"))
	for j in [157,697]:
		pen(Vector2(j,-18),Vector2(j,546),LIME,5)
		pen(Vector2(j+8,-18),Vector2(j+8,546),MILK,1.5)
	var a=book_ui.moves.lift
	text_at(a.title,213,97,41,LIME,heavy)
	thought_banner(211,191,423)
	skew(98,541,648,30,LIME,12,-3)
	skew(103,567,637,11,MILK,8,-3)
	if commit_item!=-1:
		object_tool(commit_item,Vector2(425,468+sin(tick)*4))
	for j in range(3):
		var p=DISH_POS[j]
		var rect=Rect2(p.x-150,p.y-153,292,216)
		var on=active and hot("tip."+str(j),rect)
		skew(rect.position.x,rect.position.y,294,207,RED if commit_item==j or on else INK,7,-9)
		if j!=commit_item:
			object_tool(j,p-Vector2(4,81))
		else:
			star(p-Vector2(0,85),18,MILK)
		center(a.three[j][0],p+Vector2(-3,11),28,RICE,heavy)
	if commit_item>=0:
		center(a.three[commit_item][1],Vector2(420,646),25,MILK,heavy)
	if active:
		btn("do_test",a.verb,245,728,332,74,commit_item>=0,RED,RICE)

func draw_return(active):
	blit("deep",PAGE)
	draw_bubbles(tick*1.2,MILK,31)
	var a=book_ui.moves.water
	quad(Vector2(0,0),Vector2(473,0),Vector2(283,900),Vector2(0,900),TAR)
	text_at(a.title,47,105,36,GOLD,heavy)
	thought_banner(47,203,289)
	for j in range(3):
		var p=RING_SPOTS[j]
		if j==2:
			portrait("you",p.x+60,p.y-156,374,true)
		var on=active and hot("tip."+str(j),Rect2(p-Vector2(134,109),Vector2(269,215)))
		if on or j==commit_item:
			ring(p,110,GOLD,4)
		elif not big_drag:
			cue(p)
		var label=p+Vector2(0,124 if j!=1 else -146)
		skew(label.x-103,label.y-25,206,54,RED if j==commit_item else TAR,5,-2)
		center(a.three[j][0],label,23,MILK,heavy)
		if active:
			hot("tip."+str(j),Rect2(label.x-106,label.y-27,212,62))
	var p=plug_tip
	hair(Vector2(-65,677),p-Vector2(98,3),Vector2(264,882),p-Vector2(264,26),RED,11)
	ring(p,96,TAR,37)
	ring(p,96,RED,29)
	for k in range(4):
		var a1=PI*0.25+k*PI/2
		draw_arc(p,96,a1-0.24,a1+0.24,12,MILK,29,true)
	if active:
		hot("plug",Rect2(p-Vector2(100,100),Vector2(200,200)))
	if commit_item>=0:
		comic_bubble(a.three[commit_item][1],Vector2(1199,157),511,-1,MILK,24)
	if active:
		btn("do_test",a.verb,1149,753,323,76,commit_item>=0,RED,RICE)

func draw_abyss():
	blit("deep",PAGE)
	draw_bubbles(tick,MILK,33)
	var col=ink(g.habits[0])
	ribbon(Vector2(209,690),Vector2(1677,396),Vector2(523,1091),Vector2(872,61),12,3)
	for k in range(2):
		var who=traits.habits[g.habits[k]][3]
		portrait(who,297+k*577,320+k*46+sin(tick+k)*6,655,k==0,Color(1,1,1,0.85))
	quad(Vector2(0,806),Vector2(1600,667),Vector2(1600,900),Vector2(0,900),INK)
	pen(Vector2(0,805),Vector2(1600,668),col,5)
