extends "res://code/table.gd"

const LENS_SPOTS=[Vector2(443,442),Vector2(792,371),Vector2(775,704),Vector2(1179,515)]
const TAPE_MARKS=[0.264,0.375,0.474,0.712]
const SCALE_WEIGHTS=[1,2,4]
var shift=-0.207
var playing=-1.0
var listening=0
var latched=0.0
var scan_t=-1.0
var tape_done=false
var took_part=[]
var stage_lift=0.0
var lift_bounds=[]
var lift_id=-1
var reel_drag=false
var move_lens=false
var lens_at=Vector2(662,598)
var lens_to=Vector2(662,598)
var lens_age=0.0
var lens_hint=-1
var dive_a=0.0
var look_now=-1
var bubbles_seen=[]
var balance_time=0
var sample_no=-1
var scanned=[]
var red_wire=[]
var prog_tid=-1
var probe_key=""

func setup_probe(id,old=false):
	probe_key=id
	move_lens=false
	reel_drag=false
	lift_id=-1
	playing=-1.0
	scan_t=-1.0
	tape_done=false
	dive_a=0.0
	var q=g.tunings
	if id=="tape":
		shift = q.get("shift", -0.17 if g.lesson!="audio" else -0.052)
		latched=shift
		sample_no = int(q.get("sample",-1))
		scanned=q.get("scan",[]).duplicate()
		tape_done=sample_no>=0
		listening=0
	if id=="lift":
		took_part=q.get("dish",[]).duplicate()
		for i in range(took_part.size()):
			took_part[i]=int(took_part[i])
		stage_lift=lift_aim()
		balance_time=0
	if id=="water":
		lens_to=Vector2(q.get("lx",636),q.get("ly",530))
		lens_at=lens_to
		lens_age=0
		look_now=-1
		bubbles_seen=q.get("bubbles",[]).duplicate()
	if not old:
		swap(id)
		display_base=id
		reset_motion()
		track="below"
		save_to()

func store_probe():
	# Only the instrument in use belongs to the current save. Other variables
	# may still reflect a different slot until that instrument is opened.
	match mode:
		"tape":
			g.tunings.shift=shift
			g.tunings.sample=sample_no
			g.tunings.scan=scanned.duplicate()
		"lift":
			g.tunings.dish=took_part.duplicate()
		"water":
			g.tunings.lx=lens_to.x
			g.tunings.ly=lens_to.y
			g.tunings.bubbles=bubbles_seen.duplicate()

func leave_probe():
	store_probe()
	track=""
	walk_back()

func preview_tape():
	if playing>=0:
		return
	latched=shift
	playing=0.0
	scan_t=0.0
	tape_done=false
	sample_no=-1
	fx("pick",0.6,0.86)

func tape_scrub(x):
	var pos=clampf((x-802.0)/1932.0,-0.226,0.226)
	if absf(pos)<0.014:
		pos=0.0
	if absf(pos-latched)>0.016 or pick_tape(pos)!=sample_no:
		tape_done=false
		sample_no=-1
	shift=pos
	playing=-1
	scan_t=-1

func pick_tape(x):
	return 0 if x<-0.053 else (1 if x<=0.053 else 2)

func play_tape(dt):
	if held and reel_drag:
		tape_scrub(cursor.x)
	if playing<0:
		return
	var old=playing
	playing+=dt
	for i in range(TAPE_MARKS.size()):
		var zone=TAPE_MARKS[i]*2.54
		if zone>=old and zone<playing:
			fx("thud",0.50,0.89+i*0.08)
		var second=(TAPE_MARKS[i]+latched)*2.54
		if second>=old and second<playing:
			fx("cup",0.31,0.91+i*0.04)
	scan_t=playing/2.54
	if playing>2.54:
		playing=-1
		scan_t=-1.0
		tape_done=true
		sample_no=pick_tape(latched)
		if not sample_no in scanned:
			scanned.append(sample_no)
		store_probe()

func reel(p,r,rev=false):
	var t=tick*0.13 if playing<0 else tick*3
	if has_plate("58"):
		draw_set_transform(p,t*(-1 if rev else 1))
		lay("58",Rect2(-r,-r,r*2,r*2))
		draw_set_transform(Vector2.ZERO)
		return
	blob(p,r+13,TAR)
	blob(p,r,MILK)
	blob(p,r*0.92,INK)
	blob(p,r*0.77,Color("#9a534b"))
	ring(p,r*0.78,TAR,5)
	blob(p,r*0.53,TAR)
	blob(p,r*0.27,MILK)
	for i in range(3):
		var a=t*(-1 if rev else 1)+i*TAU/3.0
		var unit=Vector2(cos(a),sin(a))
		var n=unit.orthogonal()
		quad(p+n*r*0.14,p+unit*r+n*0.22*r,p+unit*r-n*0.22*r,p-n*0.14*r,MILK)
	blob(p,r*0.10,TAR)
	ring(p,r*0.77,TAR,2)

func wave(pos,delta,hue):
	var x0=pos.x
	var w=1032.0
	var y=pos.y
	skew(x0-20,y-61,w+40,122,INK,9)
	pen(Vector2(x0,y),Vector2(x0+w,y),Color(hue,0.60),1)
	var count=258
	for i in range(count):
		var progress=float(i)/count-delta
		var high=0.0
		for j in range(TAPE_MARKS.size()):
			var diff=progress-TAPE_MARKS[j]
			var scale_v=0.56+j*0.18
			if diff>0:
				high=maxf(high,exp(-diff*26)*scale_v)
			else:
				high=maxf(high,exp(diff*95)*scale_v)
		var variation=cos((progress+0.4)*138.97)+sin(progress*378.1)+sin(736.2*progress)
		var ht=high*(42+variation*6)+absf(variation*2.5)
		var x=x0+w*i/count
		pen(Vector2(x,y-ht),Vector2(x,y+ht),RICE if high>0.59 else hue,2.8)
	for m in TAPE_MARKS:
		var p=Vector2(x0+(m+delta)*w,y-43)
		poly([p+Vector2(-4,-11),p+Vector2(4,-11),p],hue)
	if scan_t>0:
		var x=x0+scan_t*w
		pen(Vector2(x,y-59),Vector2(x,y+59),RED,4.2)

func draw_tape(active):
	blit("sound",PAGE)
	box(0,0,1600,900,Color(TAR,0.68))
	quad(Vector2(0,0),Vector2(1480,0),Vector2(1373,900),Vector2(-30,900),Color("#138f99"))
	skew(118,92,1340,708,TAR,34,-11)
	skew(140,111,1291,659,Color("#156368"),27,-10)
	var ss=book_ui.reel
	var line=book_ui.listen
	pen(Vector2(293,167),Vector2(1265,167),MILK,3)
	reel(Vector2(301,166),92)
	reel(Vector2(1269,166),92,true)
	skew(408,100,716,126,TAR,20,-3)
	if sample_no<0:
		center(line[0],Vector2(776,160),28,RICE,heavy)
	else:
		var t=book_ui.reels[sample_no]
		var parts=lines_for(t,632,26,heavy)
		for i in range(parts.size()):
			center(parts[i],Vector2(762,164+(i-(parts.size()-1)/2.0)*42),26,RICE,heavy)
	wave(Vector2(328,324),0,GOLD)
	wave(Vector2(328,475),shift,AQUA)
	text_at(ss[0],200,304,29,MILK,heavy)
	text_at(ss[1],194,452,29,AQUA,heavy)
	for i in range(29):
		var x=365+31.2*i
		pen(Vector2(x,576),Vector2(x,594+(12 if i%7==0 else 0)),RICE,2.5 if i%7==0 else 1)
	pen(Vector2(359,605),Vector2(1242,605),TAR,11)
	var knob=Vector2(802+1932*shift,603)
	skew(knob.x-28,knob.y-29,58,59,RED,7,-4)
	pen(knob-Vector2(0,15),knob+Vector2(0,15),MILK,4)
	pen(knob-Vector2(28,0),knob+Vector2(28,0),Color(TAR,0.4),1.5)
	for side in [-1,1]:
		chevron(Vector2(knob.x+side*54,605),side<0,MILK)
	if not active:
		return
	hot("scrub",Rect2(297,414,1089,224))
	close_x("putback")
	btn("preview",ss[2] if not tape_done else ss[3],335,670,267,71,playing<0,TAR,MILK)
	if tape_done and sample_no>=0:
		btn("keep",ss[4],957,666,317,72,true,RED,RICE)
		center(line[sample_no+1],Vector2(800,840),26,RICE,heavy)
	elif playing>=0:
		for i in range(3):
			blob(Vector2(1170+23*i,701),4+sin(tick*7.0-i)*3,MILK)
	else:
		if page_time>3.9:
			center(book_ui.extra.tape,Vector2(982,703),22,MILK,heavy)

func commit_tape():
	if not tape_done or sample_no<0:
		return
	store_probe()
	g.fields.tape=sample_no
	g.flags["tape"+str(sample_no)]=true
	fx("foley",0.67)
	talk("heard_"+str(sample_no),"stage")

func lift_aim():
	var load_v=0
	for i in took_part:
		load_v+=SCALE_WEIGHTS[int(i)]
	return float(load_v)-4

func lift_result():
	return 0 if lift_aim()<0 else (1 if lift_aim()==0 else 2)

func draw_crock(i,p,sc=1.0):
	var extent=[91,142,142][i]*sc
	var hh=[0.50,0.338,0.494][i]*extent
	ware(i,p-Vector2(0,hh),extent)

func add_ware(i):
	if i in took_part:
		took_part.erase(i)
		fx("cup",0.53,1.23-0.11*i)
	else:
		took_part.append(i)
		fx("cup",0.55,1.02-0.17*i)
	store_probe()

func draw_scale(active):
	blit("galley",PAGE)
	box(0,0,1600,900,Color(TAR,0.73))
	skew(0,0,871,900,Color("#c2dc26"),101,-15)
	skew(80,-7,708,930,TAR,39)
	var y=443+stage_lift*53
	pen(Vector2(90,443),Vector2(734,443),GOLD,2)
	for k in range(-4,4):
		var hh=443+k*53
		pen(Vector2(102,hh),Vector2(139 if k!=0 else 179,hh),GOLD if k==0 else MILK,3)
		pen(Vector2(680,hh),Vector2(711,hh),MILK,3)
	for cx in [180,592]:
		pen(Vector2(cx,0),Vector2(cx,y),MILK,4)
		pen(Vector2(cx+4,0),Vector2(cx+4,y),GOLD,1.5)
	blob(Vector2(378,726),125,Color("#1c1c2a"))
	blob(Vector2(378,755-stage_lift*6),90,TAR)
	var gap = 799-y
	for i in range(2):
		ring(Vector2(352+i*38,728-stage_lift*19),11,Color(ROSE,0.8),3)
		blob(Vector2(352+i*38,729-stage_lift*19),3,RICE)
	skew(151,y,478,26,MILK,7)
	skew(143,y+24,479,10,RED,9)
	var z=book_ui.lift
	var cx=381-79*(took_part.size()-1)
	for j in range(took_part.size()):
		var i=took_part[j]
		draw_crock(i,Vector2(cx+j*158,y),1.0)
		if active:
			hot("dish."+str(i),Rect2(cx+j*158-78,y-146,156,146))
	if absf(stage_lift)<0.24:
		pen(Vector2(621,446),Vector2(862,446),GOLD,6)
		star(Vector2(743,446),24,RED)
	else:
		star(Vector2(130,y+9),12,MILK)
	var l=lift_result()
	var t=book_ui.probes.lift[0] if took_part.is_empty() else z[5+l]
	var tt=lines_for(t,587,31,heavy)
	for i in range(tt.size()):
		text_at(tt[i],872,155+i*47,31,RICE,heavy)
	if not took_part.is_empty():
		para(book_ui.extra.weights[l],874,262,526,25,GOLD,SANS)
	elif quality.hints or page_time>2.6:
		para(book_ui.extra.lift,873,261,562,24,GOLD,SANS)
	for i in range(3):
		var p=Vector2(930+i*207,533)
		var slot=Rect2(p.x-94,p.y-163,188,263)
		var hh=active and hot("dish."+str(i),slot)
		var incl=i in took_part
		skew(p.x-87,p.y-172,180,182,(RED if hh else MILK) if not incl else Color(TAR,0.72),10,-7)
		if incl:
			chevron(p-Vector2(0,87),false,MILK,15)
		else:
			draw_crock(i,p+Vector2(0,-13),1.0)
		center(z[i],p+Vector2(0,52),24,RICE if not incl else GOLD,heavy)
		for k in range(SCALE_WEIGHTS[i]):
			blob(p+Vector2((k-(SCALE_WEIGHTS[i]-1)*0.5)*15,86),4,GOLD)
	if active:
		close_x("putback")
		btn("release",z[3],990,716,340,80,not took_part.is_empty(),RED,RICE,30)

func commit_lift():
	if took_part.is_empty():
		return
	store_probe()
	var n=lift_result()
	g.fields.lift=n
	g.flags["dish"+str(n)]=true
	fx("rope",0.56,0.65)
	talk("hoist_"+str(n),"stage")

func point_lens(pos):
	lens_to=Vector2(clampf(pos.x,121,1480),clampf(pos.y,136,755))
	lens_age=0.0

func water_tick(d):
	lens_age+=d
	if held and move_lens:
		point_lens(cursor)
	lens_at=lens_at.lerp(lens_to,1.0-exp(-d*16.5))
	var v=-1
	var best=115
	for i in range(LENS_SPOTS.size()):
		var r=lens_at.distance_to(LENS_SPOTS[i])
		if r<=best:
			v=i
			best=r
	if look_now!=v:
		look_now=v
		if v>=0 and not v in bubbles_seen:
			bubbles_seen.append(v)
			fx("cup",0.35,0.72+v*0.15)

func glass(center_at,radius,tex_name):
	var src=pic(tex_name)
	var pts=PackedVector2Array()
	var uv=PackedVector2Array()
	var dots = 84
	for i in range(dots):
		var d=Vector2(cos(TAU*i/dots),sin(TAU*i/dots))
		pts.append(center_at+d*radius)
		uv.append((center_at+d*radius*0.81)/Vector2(1600,900))
	draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,src)
	ring(center_at,radius+4,TAR,13)
	ring(center_at,radius,MILK,4)
	ring(center_at,radius-11,Color(MILK,0.64),1.5)
	draw_arc(center_at,radius-26,3.32,4.56,30,MILK,4.0,true)

func draw_water(active):
	blit("deep",PAGE)
	box(0,0,1600,900,Color(BLUE,0.73))
	for i in range(13):
		var y=52+i*69+sin(tick*1.5+i)*4
		var v=6+14*sin(tick*0.7+i*31)
		hair(Vector2(-60,y),Vector2(1661,y+10),Vector2(460,y+v*6),Vector2(1102,y-v*7),Color("#050d76",0.45),37)
	draw_bubbles(tick*1.5,AQUA,36)
	for i in range(LENS_SPOTS.size()):
		var p=LENS_SPOTS[i]
		var al=0.85+0.1*cos(tick*3+i)
		ring(p,16+fmod((tick+i*0.5)*23,33),Color(MILK,0.36),1.7)
		star(p,8+cos(tick*4)*4,GOLD)
		for j in range(3):
			ring(p+Vector2(j*6-5,-fmod(j*27+tick*31,84)),2+(j%2)*3,MILK,1.4)
	var a=lens_at
	var rad=187+sin(tick*2)*3
	hair(Vector2(0,382),a+Vector2(-rad,0),Vector2(133,487),a-Vector2(while_far(a),220),RED,9)
	glass(a,rad,"deep")
	if look_now==0:
		pen(Vector2(423,454),Vector2(452,436),RED,6)
	elif look_now==1:
		star(Vector2(785,412),10,RED)
	elif look_now==2:
		for side in [-1,1]:
			draw_set_transform(Vector2(772+side*29,741),side*0.22,Vector2(0.61,1.0))
			blob(Vector2.ZERO,31,TAR)
			pen(Vector2(-18,7),Vector2(21,9),GOLD,6)
		draw_set_transform(Vector2.ZERO)
	elif look_now==3:
		hair(Vector2(1140,523),Vector2(1217,508),Vector2(1179,551),Vector2(1191,464),RED,6)
		ring(Vector2(1194,508),15,GOLD,5)
	poly([a+Vector2(-22,-rad),a+Vector2(22,-rad),a+Vector2(0,-rad+18)],RED)
	if not active:
		return
	hot("lens",PAGE)
	close_x("putback")
	if look_now>=0:
		var side_x=253 if look_now==3 or a.x>845 else 1339
		comic_bubble(book_ui.sight[look_now],Vector2(side_x,289),372,1 if side_x==253 else -1,MILK,25)
		btn("tug",book_ui.sight[4],side_x-161,422,321,75,true,RED,RICE,27)
	elif lens_age>2.1:
		center(book_ui.sight[5],Vector2(800,839),25,MILK,heavy)

func while_far(a):
	return minf(280,a.x*0.51)

func commit_water():
	if look_now<0:
		return
	store_probe()
	g.fields.water=look_now
	g.flags["water"+str(look_now)]=true
	fx("rope",0.76)
	talk("dive_"+str(look_now),"stage")
