extends "res://code/payoff.gd"

const THIRD = 340.0
const RECEIPT_Y = 289
const CREASES = [630.0,970.0]
var folds = [0.0,0.0]
var paper_hold = -1
var paper_first = 0
var page_back = [0.0,0.0]
var flap_t = 0.0
var flash_edge=0.0
var paper_at = Vector2.ZERO
var moving_paper=false

func begin_fold(old=false):
	if not old:
		g.other.creased=[0.0,0.0]
		g.other.top=1
		swap("fold")
		reset_motion()
		display_base="fold"
	folds=g.other.get("creased",[0.0,0.0]).duplicate()
	paper_first=1-int(g.other.get("top",1))
	paper_hold=-1
	flap_t=0.0
	flash_edge=0
	if not old:
		save_to()

func press_paper(id,p):
	paper_hold=id
	paper_first=1-id
	g.other.top=id
	page_back=folds.duplicate()
	paper_at=p
	moving_paper=false

func touch_paper(p):
	var i=paper_hold
	if i<0:
		return
	var travel=(p.x-paper_at.x)*(1.0 if i==0 else -1.0)
	if absf(travel)>10 or moving_paper:
		moving_paper=true
		folds[i]=clampf(page_back[i]+travel/412.0,0.0,1.0)

func release_paper(p):
	touch_paper(p)
	var i=paper_hold
	if i<0 or mode!="fold":
		paper_hold=-1
		return
	g.other.creased[i]=roundf(folds[i]) if moving_paper else (1.0-g.other.creased[i])
	if not quality.motion:
		folds[i]=g.other.creased[i]
	paper_hold=-1
	moving_paper=false
	fx("page",0.56,0.90+0.06*i)
	flash_edge=0.25

func crease_tick(d):
	flap_t+=d
	flash_edge-=d
	if held and paper_hold>=0:
		touch_paper(cursor)
	for i in range(2):
		if i!=paper_hold:
			folds[i]=move_toward(folds[i],g.other.creased[i],d*4.2)

func paper_panel(side,sx,anchor,back,shaded=false):
	var p=book_ui.fold
	var sheet=Color(color_sheet.paper)
	var rule=Color("#9c7461")
	var faded=Color("#716052")
	if absf(sx)<0.002:
		return
	draw_set_transform(Vector2(anchor,RECEIPT_Y),0,Vector2(sx,1))
	var x=-THIRD if side==0 else 0.0
	if back:
		x=0.0
	box(x+7,16,THIRD,324,Color(TAR,0.82))
	box(x,0,THIRD,318,sheet.darkened(0.06 if shaded else 0.0))
	box(x,6,THIRD,3,RED)
	box(x,309,THIRD,2,RED)
	pen(Vector2(x+6,4),Vector2(x+6,312),Color(rule,0.45),1.5)
	pen(Vector2(x+333,4),Vector2(x+333,312),Color(rule,0.45),1.5)
	if not back:
		center([p.slip,p.slip2,p.id][side],Vector2(x+170,44),30,INK if side!=1 else RED,serif)
		for y in [80,126,238,293]:
			pen(Vector2(x+13,y),Vector2(x+327,y),rule,1.5)
		center(p.tabs[side],Vector2(x+170,104),21,faded,heavy)
		center(p.values[side],Vector2(x+167,180),41,INK,BRUSH)
		center(p.foot[side],Vector2(x+171,266),23,INK,serif)
		if side==2:
			ring(Vector2(278,244),40,Color(RED,0.68),3)
			center(book_ui.on_set.borrow,Vector2(278,247),38,RED,BRUSH)
	else:
		var n=0 if side==0 else 2
		center(p.back[n],Vector2(170,73),30,rule,BRUSH)
		center(p.back[n+1],Vector2(170,251),39,rule,BRUSH)
		pen(Vector2(35,97),Vector2(302,127),Color(rule,0.37),2)
		pen(Vector2(61,283),Vector2(279,270),Color(rule,0.37),2)
		for j in range(6):
			pen(Vector2(51+j*13,137),Vector2(121+j*14,208),Color(faded,0.19),2)
	var k=1 if side!=1 and not back else -1
	var cut_p=Vector2(x+(227 if k==1 else 113),182)
	var e=Vector2(13*k,-35)
	var tip=cut_p+e
	var tail=cut_p-e
	for j in range(5):
		var a=tip.lerp(tail,(j+0.37)/5.0)
		var v=Vector2((10 if j%2==0 else -12)*k,-1.0)
		pen(a,a+v,Color(RED,0.84),1.2+posmod(j,2))
	poly([tail-Vector2(k,0),tip+Vector2(-5*k,0),cut_p+Vector2(5*k,-3),tail+Vector2(3*k,2)],TAR)
	pen(tip,tail,RED,1.7)
	if back and folds[0]>=0.99 and folds[1]>=0.99:
		pen(tip+Vector2(4,0),tail+Vector2(2,0),GOLD,4.6)
		star(cut_p,9,RICE)
	draw_set_transform(Vector2.ZERO)

func outer_flap(i):
	var fac=cos(PI*folds[i])
	if fac>=0:
		paper_panel(2*i,fac,CREASES[i],false,folds[i]>0.05)
	else:
		var anchor=CREASES[i] if i==0 else CREASES[i]+THIRD*fac
		paper_panel(2*i,-fac,anchor,true,fac>-0.96)

func draw_fold(active):
	var pp=book_ui.fold
	blit("hall",PAGE)
	box(0,0,1600,900,Color(TAR,0.92))
	waves(Vector2(-30,208),Vector2(1660,685),Vector2(182,855),Vector2(1482,184),RED,38,5)
	blob(Vector2(800,449),367,Color("#df451f"))
	ring(Vector2(800,449),348,MILK,1.5)
	skew(504,61,598,100,TAR,28,-6)
	center(pp.head,Vector2(800,105),44,MILK,serif)
	var n=int(folds[0]>0.94)+int(folds[1]>0.94)
	center(pp.drops[n],Vector2(800,217),24,MILK,heavy)
	paper_panel(1,1.0,630.0,false)
	outer_flap(paper_first)
	outer_flap(1-paper_first)
	for x in CREASES:
		for i in range(14):
			pen(Vector2(x,RECEIPT_Y+6+i*22),Vector2(x,RECEIPT_Y+17+i*22),Color(INK,0.55),2)
	if not active:
		return
	for i in range(2):
		var x=233 if i==0 else 1365
		var f=g.other.creased[i]
		if f==1:
			x+=324 if i==0 else -324
		var p=Vector2(x,448)
		var hit_area=Rect2(184 if i==0 else 972,278,443,338)
		if f>0:
			hit_area=Rect2(487 if i==0 else 925,282,185,345)
		var h=hot("fold."+str(i),hit_area)
		blob(p,37,RED if h or paper_hold==i else TAR)
		ring(p,37,MILK,2.5)
		chevron(p,(i==1)!=(f>0),MILK,15)
		if f==0 and folds[i]==0 and h:
			pen(Vector2(x+(57 if i==0 else -57),296),Vector2(x+(57 if i==0 else -57),596),RED,7)
	btn("hold_light",pp.ask,637,734,326,76,flash_edge<=0.02,TAR,RICE,29)
	pen(Vector2(703,821),Vector2(897,816),MILK,2.3)

func inspect_paper():
	var left=g.other.creased[0]>0.5
	var right=g.other.creased[1]>0.5
	var result="plain"
	if left and right:
		result="both"
	elif left:
		result="left"
	elif right:
		result="right"
	g.foil=result
	g.flags["paper_"+result]=true
	fx("pick",0.7,0.8)
	talk("light_"+result,"stage")
