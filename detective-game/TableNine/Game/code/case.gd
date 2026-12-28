extends "res://code/panels.gd"

const CASE_TOOLS=["mic","angle","ticket","matchstub","film","cord","edit","gesture"]
const CLAIMS=["heel","bell","uncle","me"]
const TRACKS=["late","tight","honest"]
const AIMS=["groom","kin","empty"]
const SHOTS=["hands","feet","empty","mother"]
const GESTURES=["end_sleeve","end_mic","end_let","end_ticket"]
const FRAME_AT=[Vector2(363,346),Vector2(721,500),Vector2(1081,363),Vector2(1328,346)]
const LIGHT_AT=[Vector2(979,349),Vector2(1190,349),Vector2(1404,349)]
const CUE_TAPE=[428.,804.,1198.]
var film_focus=-1
var film_fade=0.
var cord_drop=0.0
var cord_time=0.
var cord_pulse=-1.
var count_arm=true
var cut_token=-1
var swing=-1
var edit_key=0
var edited_time=0.0
var heard_play=false
var film_held=false

func drop_case():
	cancel_case_drag()
	remove_box()
	cord_drop=0.
	cord_pulse=-1.
	film_focus=-1
	heard_play=false
	cut_token=-1

func start_case(tool,old=false):
	drop_case()
	if not old:
		swap(tool)
		reset_motion()
		display_base=tool
		g.view=[]
	case_held=""
	focus_item=0
	match tool:
		"ticket":
			prepare_ticket()
		"matchstub":
			var r=g.other.get("gap",[OPEN_GAP.x,OPEN_GAP.y])
			ticket_gap=Vector2(r[0],r[1]) if old else OPEN_GAP
			took_ticket=ticket_gap.length()<1
		"film":
			film_focus=int(g.other.get("shot",-1)) if old else -1
			film_fade=0
		"cord":
			g.pulls=int(g.pulls) if old else 0
			cord_time=0.
			count_arm=true
			if flag("sitting_in") and not old:
				g.chair_seconds=0.
				g.chair_answer=-1.
				g.flags.stood_up=false
				g.flags.seat_under_one=false
		"edit":
			if not old:
				g.claimed=""
				g.aim="groom"
				g.cutline="honest"
			edit_key=0
		"gesture":
			focus_item=0
	if not old:save_to()

func cancel_case_drag():
	case_held=""
	big_drag=false
	film_held=false
	cut_token=-1
	swing=-1
	cord_drop=0
	count_arm=true

func case_tick(d):
	match mode:
		"ticket","matchstub":
			if held:stub_drag(cursor)
		"film":
			film_fade=minf(film_fade+d*6.0,1)
			if held and case_held=="film":
				film_drag(cursor)
		"cord":
			cord_time+=d
			cord_pulse-=d
			if flag("sitting_in") and not (held and case_held!="string"):advance_chair(d)
			if held and case_held=="string":
				string_drag(cursor)
			else:
				cord_drop=lerp(cord_drop,0.0,minf(1,d*22))
		"edit":
			if held and case_held=="aim":spot_drag(cursor)
			if held and case_held=="clip":cut_token=clip_near(cursor.x)
			if heard_play:play_edit(d)

func draw_case(id,active):
	match id:
		"mic","angle":draw_opening(id,active)
		"ticket":draw_ticket(active)
		"matchstub":draw_matching(active)
		"film":draw_film(active)
		"cord":draw_cord_scene(active)
		"edit":draw_edit(active)
		"gesture":draw_gesture(active)

func case_down(id,p):
	drag_start=p
	match mode:
		"mic","angle":
			if id==mode+".hand" or id.begins_with(mode+"."):
				case_held="reach"
		"ticket","matchstub":
			stub_begin(id,p)
		"film":
			if id.begins_with("view.") or id=="negative":
				case_held="film"
				film_drag(p)
		"cord":
			if id=="string":
				case_held="string"
				count_arm=true
				swing=0
		"edit":
			if id.begins_with("aim.") or id=="spot":
				case_held="aim"
				spot_drag(p)
			if id=="clip":
				case_held="clip"
				cut_token=TRACKS.find(g.cutline)

func case_release(_id,p):
	match case_held:
		"reach":
			var pick=opening_target(mode,p)
			if mode=="angle" and _id=="angle.1" and drag_start.x-p.x>78 and absf(drag_start.y-p.y)<145:pick=1
			if pick>=0:finish_opening(pick)
		"rip","stub":
			stub_end(p)
		"film":
			film_drag(p)
			g.other.shot=film_focus
		"string":
			string_drag(p)
			if swing==0 and p.distance_to(drag_start)<32:
				tug_once()
		"aim":
			spot_drag(p)
		"clip":
			set_time(clip_near(p.x))
	cancel_case_drag()

func case_pick(id):
	match mode:
		"mic","angle":
			if id.begins_with(mode+".") and id.get_slice(".",1).is_valid_int():finish_opening(int(id.get_slice(".",1)))
		"ticket","matchstub":stub_pick(id)
		"film":
			if id.begins_with("view."):
				select_shot(int(id.get_slice(".",1)))
			elif id=="see_shot":freeze_film()
			elif id=="putback":walk_back()
		"cord":
			match id:
				"take_seat":
					if g.act==3 and not flag("sitting_in") and g.pulls==0:talk("borrow_seat","stage")
				"shutter":
					if flag("sitting_in"):advance_chair(19.)
				"rise":
					if flag("sitting_in"):close_chair()
				"string":tug_once()
				"restart":
					if flag("sitting_in"):return
					g.pulls=0
					cord_pulse=-1
					fx("page")
					save_to()
				"let_go":let_rope_go()
		"edit":
			if id.begins_with("claim."):set_claim(int(id.get_slice(".",1)))
			if id.begins_with("aim."):set_spot(int(id.get_slice(".",1)))
			if id.begins_with("cut."):set_time(int(id.get_slice(".",1)))
			if id=="audition":listen_edit()
			if id=="perform" and CLAIMS.has(g.claimed):
				heard_play=false
				talk("acted","projection")
		"gesture":
			if id.begins_with("end."):
				choose_gesture(int(id.get_slice(".",1)))

func case_key(key,dx,dy,yes):
	var go=key==KEY_SPACE or yes
	match mode:
		"mic","angle":
			if dx or dy:
				var n=OPEN_LINES[mode].size()
				focus_item=wrapi(focus_item+dx+dy,0,n)
			if go:finish_opening(focus_item)
		"ticket":
			if alias_box!=null:
				if dx or dy:focus_item=1-focus_item
				if key==KEY_TAB:alias_box.grab_focus()
				if key==KEY_SPACE:cycle_alias(1)
				if yes:commit_alias(focus_item==0)
			elif go:
				if valid_half():seal_ticket()
				else:tear_rest()
		"matchstub":
			if go:stub_pick("join")
		"film":
			if dx or dy:select_shot(wrapi(film_focus+dx+dy,0,4))
			if go:
				if film_focus<0:select_shot(0)
				else:freeze_film()
		"cord":
			if key==KEY_SPACE or dy==1:tug_once()
			elif flag("sitting_in"):
				if dx>0:advance_chair(19.)
				elif yes:close_chair()
			elif key==KEY_BACKSPACE:case_pick("restart")
			elif dx<0 and g.pulls==0 and g.act==3:case_pick("take_seat")
			elif yes:let_rope_go()
		"edit":
			if dy:edit_key=wrapi(edit_key+dy,0,4)
			if dx:
				match edit_key:
					0:set_claim(wrapi(CLAIMS.find(g.claimed)+dx,0,4))
					1:set_spot(wrapi(AIMS.find(g.aim)+dx,0,3))
					2:set_time(wrapi(TRACKS.find(g.cutline)+dx,0,3))
			if key==KEY_SPACE:listen_edit()
			if yes:
				if g.claimed=="":set_claim(0)
				elif edit_key==3:case_pick("perform")
				else:edit_key+=1
		"gesture":
			if dx or dy:focus_item=wrapi(focus_item+dx+dy,0,4)
			if go:choose_gesture(focus_item)

func film_drag(p):
	var d=328.
	var k=-1
	for i in FRAME_AT.size():
		var span=p.distance_to(FRAME_AT[i])
		if span<d:
			k=i
			d=span
	if k>=0 and k!=film_focus:select_shot(k)

func select_shot(k):
	if k<0 or k>=SHOTS.size():return
	film_focus=k
	g.other.shot=k
	fx("pick",0.48,0.85+0.09*k)
	film_fade=0

func freeze_film():
	if film_focus<0:return
	fx("page")
	talk("film_"+SHOTS[film_focus],"stage")

func draw_film(active):
	var u=house.film
	box(0,0,1600,900,TAR)
	cine_band(62,PLUM,MILK)
	cine_band(683,PLUM,MILK)
	box(0,106,1600,570,Color("#f5dfbb"))
	box(0,479,1600,197,CARMINE)
	blob(Vector2(485,360),252,GOLD)
	# A bright silver surface breaks up a static wedding shot.
	portrait("groom",372,114,705,false)
	portrait("bride",792,125,638,true)
	stage_chair(Vector2(1030,481),.86)
	guest_seat(Vector2(1328,302),1.75,TAR,2,true)
	box(0,469,1600,204,Color("#d88863"))
	quad(Vector2(-77,487),Vector2(1538,421),Vector2(1640,607),Vector2(-19,656),MILK)
	if not lay("47",Rect2(252,267,242,210)):
		for i in range(11):
			var a=float(i)*TAU/11
			blob(Vector2(368+cos(a)*73,345+sin(a)*61),29,TAR)
			blob(Vector2(368+cos(a)*73,345+sin(a)*61),23,RED if i%3 else PINK)
			star(Vector2(368+cos(a)*73,345+sin(a)*61),11,MILK)
		blob(Vector2(359,357),62,RED)
	silver_pot(Vector2(693,489),1.0)
	ellipse(Vector2(702,496),95,.61,INK)
	ellipse(Vector2(698,490),88,.61,Color("#789bc2"))
	for j in [0,1]:
		var a=clampf(film_fade*1.6,0,1) if film_focus==1 else 0.0
		var p=Vector2(676+j*68,490-9*j)
		poly([p+Vector2(-14,-35),p+Vector2(6,-39),p+Vector2(24,30),p+Vector2(-31,31),p+Vector2(-31,15),p+Vector2(-8,7)],Color(TAR,.24+a*.76))
		pen(p+Vector2(-28,19),p+Vector2(-12,14),MILK,2)
	hair(Vector2(744,491),Vector2(613,500),Vector2(677,465),Vector2(715,525),CARMINE,4.2 if film_focus==1 else 1.6)
	if film_focus==1:
		loose_circle(Vector2(697,501),108,RED,5)
		ring(Vector2(691,497),120,TAR,4)
	box(0,675,1600,225,TAR)
	cine_band(675,TAR,MILK)
	if not active:return
	hot("negative",Rect2(1,116,1599,551))
	for i in FRAME_AT.size():
		var p=FRAME_AT[i]
		var on=hot("view."+str(i),Rect2(p-Vector2(115,126),Vector2(230,253)))
		var chosen=film_focus==i
		if chosen or on:
			loose_circle(p,118+4*sin(tick*3),RED if chosen else TAR,5.6)
			skew(p.x-92,p.y-185,184,49,TAR,7,-4)
			center(u.names[i],p-Vector2(0,165),24,MILK,heavy)
		else:
			cue(p)
	close_x("putback",Vector2(1548,43),RED)
	text_at(u.title,83,11,28,MILK,serif)
	text_at(u.see[film_focus] if film_focus>=0 else u.mood,170,774,32,MILK,heavy)
	if film_focus>=0:
		btn("see_shot",u.focus,1110,755,349,88,true,RED,RICE,29)

func string_drag(p):
	var dy=clampf(p.y-drag_start.y,0.,170.)
	cord_drop=dy
	if dy>68 and count_arm:
		tug_once()
		swing+=1
		count_arm=false
	if dy<32:count_arm=true

func tug_once():
	if g.pulls>=9 or (flag("sitting_in") and g.chair_seconds>=19.):return
	g.pulls+=1
	if flag("sitting_in"):g.chair_answer=g.chair_seconds
	fx("rope",0.74,0.8+0.054*g.pulls)
	cord_pulse=0.37
	save_to()

func let_rope_go():
	if g.pulls<1 or flag("sitting_in"):return
	g.flags.n_three=g.pulls==3
	g.flags.n_four=g.pulls==4
	fx("pick")
	talk("cord_final" if g.act==3 else "cord_reply","cord")

func draw_cord_scene(active):
	var u=house.cord
	box(0,0,1600,900,Color("#090915"))
	var z=sin(PI*clampf(cord_pulse/0.37,0,1)) if quality.motion else 0
	var bend=cord_drop+z*68
	var p=Vector2(730 if active else 397,423+bend)
	quad(Vector2(0,0),Vector2(371,0),Vector2(1576,900),Vector2(664,900),SWIM)
	if not active:
		quad(Vector2(56,0),Vector2(681,0),Vector2(490,933),Vector2(-81,912),Color("#1731bc"))
	print_dots(Vector2(0,141),21,39,12.8,Color(MILK,.18),2.5)
	if not lay("49",Rect2(1003,566,507,142)):ellipse(Vector2(1261,651),251,.153,GOLD)
	stage_chair(Vector2(1326,495),1.07,Color("#d6d3ee"))
	quad(Vector2(1182,0),Vector2(1333,0),Vector2(1288,516),Vector2(1130,516),MILK)
	poly([Vector2(1199,12),Vector2(1310,5),Vector2(1268,501),Vector2(1142,484)],TAR)
	var a=Vector2(1220-19*z,533-5*z)
	draw_set_transform(a,z*.097)
	if not lay("60",Rect2(-213,-132,300,243),Color.WHITE,true):
		poly([Vector2(-71,-72),Vector2(66,-67),Vector2(86,61),Vector2(63,97),Vector2(-201,97),Vector2(-218,83),Vector2(-188,49),Vector2(-108,21)],TAR)
		pen(Vector2(-199,95),Vector2(47,96),MILK,7)
		pen(Vector2(-66,-30),Vector2(-29,-24),MILK,5)
		pen(Vector2(-81,-10),Vector2(-57,-2),MILK,5)
		pen(Vector2(-90,10),Vector2(-59,23),MILK,5)
		hair(Vector2(-176,62),Vector2(-103,49),Vector2(-148,45),Vector2(-145,40),Color("#9cb1d2"),6)
	draw_set_transform(Vector2.ZERO)
	for i in [0,1]:
		var w=15-i*6
		var c=TAR if i==0 else CARMINE
		hair(Vector2(-45,390),p,Vector2(83,446),Vector2(284,p.y+103),c,w)
		hair(p,a-Vector2(57,71),p+Vector2(233,-77),a+Vector2(-266,-177+bend),c,w)
		hair(a-Vector2(57,71),a+Vector2(57,-81),a+Vector2(-27,-31),a+Vector2(51,-25),c,w)
	loose_circle(p,68,TAR,25)
	loose_circle(p,68,CARMINE,17)
	loose_circle(p,63,GOLD,2)
	poly([p+Vector2(-11,8),p+Vector2(12,8),p+Vector2(0,25)],GOLD)
	pen(p-Vector2(0,21),p+Vector2(0,10),GOLD,4)
	if active:
		if flag("sitting_in"):
			draw_chair_clock(p)
			return
		hot("string",Rect2(95,260,1066,412))
		for j in range(9):
			var o=Vector2(159+j*76,180)
			ring(o,16,RICE,3)
			if j<int(g.pulls):
				blob(o,12,GOLD)
				star(o,6,TAR)
		text_at(u.ask,132,65,34,MILK,heavy)
		center(u.first,p+Vector2(0,133),27,MILK,heavy)
		if g.pulls==0 and g.act==3:
			btn("take_seat",house.seat.offer,957,753,465,78,true,RICE,TAR,30)
		if g.pulls>0:
			link("restart",u.reset,181,772,25,MILK)
			btn("let_go",u.done,928,748,499,86,true,RED,MILK,31)
	else:
		for j in range(4):
			var pulse=clampf((caption_age-.18*j)*6.0,0,1)
			if not quality.motion:pulse=1
			var o=Vector2(201+j*100,220)
			if pulse>0.05:star(o,34*pulse,GOLD)

func set_claim(k):
	if k<0 or k>=CLAIMS.size():return
	if CLAIMS[k]!=g.claimed:fx("page",0.51,0.86+k*.11)
	g.claimed=CLAIMS[k]
	save_to()

func set_time(k):
	if k<0 or k>=TRACKS.size():return
	heard_play=false
	if TRACKS[k]!=g.cutline:fx("pick")
	g.cutline=TRACKS[k]
	save_to()

func set_spot(k):
	if k<0 or k>=AIMS.size():return
	if AIMS[k]!=g.aim:fx("pick",.36,1.0+k*.09)
	g.aim=AIMS[k]

func spot_drag(p):
	set_spot(clampi(roundi((p.x-979.)/211.),0,2))

func clip_near(x):
	if x<609:return 0
	if x<995:return 1
	return 2

func listen_edit():
	heard_play=true
	edited_time=-0.01
	fx("page",0.31,1.5)

func play_edit(d):
	var was=edited_time
	edited_time+=d
	var start=.6 if g.cutline=="late" else .08
	var flash=.03 if g.cutline=="late" else (1.2 if g.cutline=="tight" else 2.86)
	for b in [0,.21,.42,.82]:
		if was<=start+b and edited_time>start+b:
			fx("cup" if g.claimed in ["bell","uncle"] else "heel",.71,1.23 if g.claimed=="bell" else .91)
	if was<=flash and edited_time>flash:fx("pick",.89)
	if edited_time>maxf(start+1.42,flash+.54):heard_play=false

func draw_claim(k,p,selected):
	var clr=GOLD if selected else MILK
	draw_set_transform(p)
	match k:
		0:
			poly([Vector2(-19,-28),Vector2(36,-28),Vector2(47,17),Vector2(41,26),Vector2(-48,26),Vector2(-39,5),Vector2(-18,-3)],clr)
			pen(Vector2(-13,-7),Vector2(7,0),TAR,4)
			pen(Vector2(-24,5),Vector2(-5,13),TAR,4)
		1:
			blob(Vector2(0,-27),9,clr)
			blob(Vector2(0,27),10,clr)
			blob(Vector2.ZERO,25,clr)
			poly([Vector2(-36,20),Vector2(36,20),Vector2(19,-3),Vector2(-19,-3)],clr)
			pen(Vector2(-37,20),Vector2(35,20),TAR,4)
		2:
			blob(Vector2(-17,-8),18,clr)
			pen(Vector2(-6,4),Vector2(34,33),clr,8)
			pen(Vector2(-31,28),Vector2(20,-28),clr,6)
			ring(Vector2(21,-23),12,clr,4)
		3:
			ring(Vector2(-23,2),21,clr,4)
			ring(Vector2(23,2),21,clr,4)
			pen(Vector2(-47,-11),Vector2(48,-11),clr,5)
	if selected:star(Vector2(46,-34),9,RED)
	draw_set_transform(Vector2.ZERO)

func draw_edit(active):
	var u=house.edit
	box(0,0,1600,900,TAR)
	quad(Vector2(29,0),Vector2(801,0),Vector2(684,506),Vector2(-18,550),PLUM)
	quad(Vector2(794,-12),Vector2(1620,0),Vector2(1620,492),Vector2(675,503),Color("#9d1d2a"))
	var aim_i=AIMS.find(g.aim)
	if aim_i<0:aim_i=0
	var p=LIGHT_AT[aim_i]
	quad(Vector2(1096,0),Vector2(1203,0),p+Vector2(118,52),p+Vector2(-99,52),SODIUM)
	ellipse(p+Vector2(10,52),109,.23,MILK)
	text_at(u.claim,87,55,34,RICE,heavy)
	text_at(u.light,1256,54,32,MILK,heavy)
	for j in 3:
		var at=LIGHT_AT[j]
		if j<2:
			var sc=0.462
			draw_set_transform(at-Vector2(0,-48),0,Vector2(sc if j==0 else -sc,sc))
			var idx=FRAMES["groom" if j==0 else "cook"]
			if not private_person("16" if j==0 else "19",500):
				sprite("cast",Rect2(-CAST_CENTERS[idx],-503,512,512),Rect2((idx%3)*512,int(idx/3)*512,512,512))
			draw_set_transform(Vector2.ZERO)
		else:
			stage_chair(at-Vector2(0,49),.64)
		var on=active and hot("aim."+str(j),Rect2(at.x-106,112,210,366))
		if on or j==aim_i:
			skew(at.x-71,417,151,49,TAR,6)
		center(u.gaze[j],Vector2(at.x,439),25,GOLD if j==aim_i else RICE,heavy)
		if on:star(Vector2(at.x,132),12,MILK)
	if active:
		blob(Vector2(1146,15),37,TAR)
		ring(Vector2(1146,15),23,GOLD,5)
		hot("spot",Rect2(1093,0,108,78))
	for k in 4:
		var at=Vector2(85+(k%2)*290,148+int(k/2)*133)
		var chosen=CLAIMS[k]==g.claimed
		var on=active and hot("claim."+str(k),Rect2(at.x-5,at.y-4,278,125))
		skew(at.x,at.y,268,113,Color("#c41c24") if on or chosen else TAR,6,-5)
		draw_claim(k,at+Vector2(70,53),chosen)
		text_at(u.name[k],at.x+139,at.y+30,34,GOLD if chosen else RICE,heavy)
	if g.claimed!="":
		text_at(u.explain[CLAIMS.find(g.claimed)],92,433,25,RICE,serif)
	cine_band(492,TAR,MILK)
	box(0,537,1600,154,Color("#163c42"))
	var current=cut_token if cut_token!=-1 else TRACKS.find(g.cutline)
	var co=CUE_TAPE[current]
	var four_at=624.
	var order_at=co
	if cut_token!=-1:
		order_at=clampf(cursor.x,276,1320)
	for j in 29:
		var x=291+j*38
		pen(Vector2(x,580),Vector2(x,636 if j%4==0 else 611),Color(AQUA,.43),2)
	for j in [0.,18.,36.,74.]:
		pen(Vector2(four_at+j-36,568),Vector2(four_at+j-36,627),GOLD,6)
	center(u.beats,Vector2(four_at,652),22,GOLD,heavy)
	for j in 3:
		var x=CUE_TAPE[j]
		if active:
			hot("cut."+str(j),Rect2(x-115,546,229,132))
		if j!=current:
			chevron(Vector2(x,603),x<four_at,MILK,11)
	if current==2:
		pen(Vector2(731,612),Vector2(1087,612),MILK,2)
		center(u.time,Vector2(906,586),24,MILK,serif)
	skew(order_at-79,560,158,103,RED,6,-3)
	center(u.line,Vector2(order_at,612),31,MILK,heavy)
	if active:hot("clip",Rect2(order_at-81,556,166,110))
	cine_band(694,TAR,MILK)
	if active:
		link("audition",u.repeat,101,778,26,AQUA)
		for i in 3:
			var dx=397+i*266
			var h=hot("cut."+str(i),Rect2(dx-108,750,229,102))
			if i==current or h:
				pen(Vector2(dx-93,828),Vector2(dx+94,823),RED,6)
			center([u.after,u.cut,u.restore][i],Vector2(dx,793),26,GOLD if current==i else MILK,heavy)
		btn("perform",u.snap,1144,751,364,87,g.claimed!="",RED,MILK,30)
		if pad_help:
			star([Vector2(69,66),Vector2(1235,75),Vector2(312,787),Vector2(1119,789)][edit_key],13,GOLD)
	if heard_play:
		var target_span=2.78 if current==2 else (1.14 if current==1 else 1.46)
		var left=order_at if current==0 else four_at-55
		var right=four_at+126 if current==0 else order_at+62
		var q=lerpf(left,right,clampf(edited_time/target_span,0,1))
		pen(Vector2(q,528),Vector2(q,697),RICE,5)

func draw_statement():
	box(0,0,1600,900,TAR)
	quad(Vector2(-50,-9),Vector2(905,0),Vector2(891,720),Vector2(0,870),PLUM)
	var u=house.edit
	var chosen=maxi(0,CLAIMS.find(g.claimed))
	var i=AIMS.find(g.aim)
	var person=["groom","cook","he"][i]
	quad(Vector2(91,0),Vector2(180,0),Vector2(775,689),Vector2(158,738),SODIUM)
	if i==2:
		stage_chair(Vector2(413,457),1.43,TAR)
	else:
		portrait(person,411,100,841,i==0)
	skew(75,553,678,212,TAR,21,-12)
	draw_claim(chosen,Vector2(172,609),true)
	text_at(u.explain[chosen],255,583,26,MILK,heavy)
	text_at(u.timing[maxi(0,TRACKS.find(g.cutline))],126,686,29,GOLD,heavy)
	cine_band(26)
	cine_band(786)

func choose_gesture(k):
	if k<0 or k>=4:return
	fx("pick")
	talk(GESTURES[k],"balcony")

func draw_gesture(active):
	var u=house.curtain
	wall_of_eyes()
	quad(Vector2(758,0),Vector2(1057,0),Vector2(1570,831),Vector2(106,893),GOLD)
	portrait("you",662,87+sin(tick)*3,991,true)
	portrait("hero",1217,24+sin(tick*1.1)*3,1162,false)
	lay("57",Rect2(-42,346,618,310))
	hair(Vector2(0,572),Vector2(1472,731),Vector2(138,209),Vector2(665,917),TAR,19)
	hair(Vector2(0,572),Vector2(1472,731),Vector2(138,209),Vector2(665,917),RED,11)
	quad(Vector2(0,638),Vector2(1600,548),Vector2(1600,900),Vector2(0,900),TAR)
	comic_bubble(u.quote,Vector2(297,181),463,1,MILK,29)
	if not active:return
	for j in 4:
		var x=76+j*368
		var y=705-(j%2)*18
		var h=hot("end."+str(j),Rect2(x-7,y-33,352,122)) or pad_help and j==focus_item
		if h:
			skew(x-3,y-25,331,99,RED,15,-5)
			star(Vector2(x+10,y+13),15,GOLD)
		center(u.moves[j],Vector2(x+166,y+19),33,MILK if h else GOLD,heavy)

# The handheld microphone is a prop. It can be passed, or the player can
# touch a panel directly. The same hit boxes drive focus, release and replay.
const OPEN_LINES={
	"mic":["pass_mic","bathtub","paid","sit_down"],
	"angle":["look_under","look_back","look_her"]
}
const OPEN_AREAS={
	"mic":[Rect2(38,22,603,476),Rect2(947,20,616,491),Rect2(923,526,637,258),Rect2(38,513,626,271)],
	"angle":[Rect2(8,256,821,532),Rect2(8,26,903,216),Rect2(958,19,623,769)]
}

func opening_target(id,p):
	for i in OPEN_AREAS[id].size():
		if OPEN_AREAS[id][i].has_point(p):return i
	return -1

func finish_opening(pick):
	if not OPEN_LINES.has(mode) or pick<0 or pick>=OPEN_LINES[mode].size():return
	var scene=mode
	cancel_case_drag()
	log_line("you",house.opening[scene].written[pick])
	fx("pick",0.48)
	talk(OPEN_LINES[scene][pick],"chairfall" if scene=="angle" else "prologue")

func draw_opening(id,active):
	var chosen=-1
	if active:
		chosen=focus_item if pad_help else opening_target(id,cursor)
		for i in OPEN_AREAS[id].size():
			hot(id+"."+str(i),OPEN_AREAS[id][i])
	var u=house.opening[id]
	if id=="mic":
		mic_panels(chosen)
		if active:hot("mic.hand",Rect2(657,132,262,567))
	else:
		sight_panels(chosen)
	var anchors=[Vector2(330,434),Vector2(1243,434),Vector2(1240,716),Vector2(356,716)] if id=="mic" else [Vector2(409,719),Vector2(516,98),Vector2(1250,719)]
	for i in anchors.size():
		var pt=anchors[i]
		var w=tw(u.words[i],36,heavy)+87
		var fore=MILK if chosen!=i else TAR
		var back=TAR if chosen!=i else GOLD
		var h=-6.0 if i%2==0 else 4.
		skew(pt.x-w/2-4,pt.y-35,w+8,77,RED if chosen==i else MILK,15,h)
		skew(pt.x-w/2,pt.y-31,w,69,back,15,h)
		center(u.words[i],pt,36,fore,heavy)
		if chosen==i:star(pt+Vector2(-w/2-8,-17),24,RED,0.17)
	quad(Vector2(-2,810),Vector2(1601,786),Vector2(1601,923),Vector2(-2,932),TAR)
	pen(Vector2(12,818),Vector2(1597,794),RED,5)
	center(u.cue if chosen<0 else u.speech[chosen],Vector2(800,850),33 if chosen<0 else 37,MILK if chosen<0 else GOLD,heavy)

func mic_panels(chosen):
	box(0,0,1600,900,TAR)
	quad(Vector2(-2,-1),Vector2(693,-1),Vector2(599,503),Vector2(-3,512),GOLD)
	quad(Vector2(912,11),Vector2(1603,2),Vector2(1603,531),Vector2(1005,478),SWIM)
	blob(Vector2(338,202),241,RED)
	print_dots(Vector2(49,31),10,22,16,Color(TAR,.52),3.5)
	portrait("he",316,25,651,false)
	quad(Vector2(927,110),Vector2(1321,0),Vector2(1578,486),Vector2(1117,392),MILK)
	portrait("groom",1258,5,638,true)
	quad(Vector2(-5,518),Vector2(669,481),Vector2(621,875),Vector2(-6,890),TAR)
	quad(Vector2(909,467),Vector2(1609,504),Vector2(1609,863),Vector2(859,817),TAR)
	quad(Vector2(12,532),Vector2(656,500),Vector2(610,814),Vector2(12,839),CARMINE)
	quad(Vector2(935,484),Vector2(1602,519),Vector2(1602,866),Vector2(912,812),MILK)
	hair(Vector2(-31,691),Vector2(320,609),Vector2(132,739),Vector2(203,496),TAR,22)
	draw_set_transform(Vector2(351,598),-0.079)
	box(-142,-50,284,100,TAR)
	edge(-125,-36,250,72,MILK,3)
	box(-114 if chosen!=3 else 1,-26,111,53,GOLD)
	pen(Vector2(-60,-16),Vector2(-60,16),TAR,7)
	ring(Vector2(68,0),13,MILK if chosen!=3 else TAR,5)
	draw_set_transform(Vector2.ZERO)
	draw_set_transform(Vector2(1278,557),0.044)
	for i in range(4):pen(Vector2(-327,i*52),Vector2(309,i*52),Color(BLUE,0.38),1.6)
	text_at(house.curtain.quote,-195,-7,42,TAR,BRUSH)
	text_at(house.curtain.reply,-36,43,49,TAR,BRUSH)
	pen(Vector2(-62,100),Vector2(250,92),RED,4)
	draw_set_transform(Vector2.ZERO)
	for i in 12:
		pen(Vector2(984+i*16,246),Vector2(906+i*11,313),MILK,2)
	var aim=Vector2(799,319+5*sin(tick*2.3))
	var heading=0.16
	if case_held=="reach":
		aim=cursor
		heading=clampf((cursor.x-804)/510.,-1.,1.)
	elif chosen>=0:
		heading= -.68 if chosen in [0,3] else .68
		aim.x+=heading*54
		aim.y+=164 if chosen>=2 else -42
	draw_mic(aim,heading)

func draw_mic(pos,tilt):
	var jack=pos+Vector2(0,302).rotated(tilt)
	hair(Vector2(919,923),jack,Vector2(689,760),Vector2(jack.x-64,jack.y+290),TAR,22)
	hair(Vector2(919,923),jack,Vector2(689,760),Vector2(jack.x-64,jack.y+290),RED,10)
	draw_set_transform(pos,tilt)
	if lay("24",Rect2(-107,-108,214,428)):
		draw_set_transform(Vector2.ZERO)
		return
	quad(Vector2(-60,48),Vector2(60,48),Vector2(32,317),Vector2(-32,317),MILK)
	quad(Vector2(-54,49),Vector2(54,49),Vector2(25,310),Vector2(-25,310),TAR)
	pen(Vector2(-31,125),Vector2(-16,278),Color("#587a94"),13)
	box(-4,158,24,61,MILK)
	box(0,161,16,25,RED)
	blob(Vector2.ZERO,105,MILK)
	blob(Vector2.ZERO,98,TAR)
	blob(Vector2(-5,-8),82,Color("#466086"))
	for i in range(-6,7):
		var m=10.0*i
		var l=sqrt(70*70-m*m)
		pen(Vector2(-l,m).rotated(.61),Vector2(l,m).rotated(.61),MILK,3)
		pen(Vector2(-l,m).rotated(-.89),Vector2(l,m).rotated(-.89),TAR,4)
	pen(Vector2(-90,21),Vector2(90,21),TAR,24)
	pen(Vector2(-83,15),Vector2(22,15),MILK,3)
	star(Vector2(-66,-65),27,GOLD)
	draw_set_transform(Vector2.ZERO)

func sight_panels(chosen):
	var k=0.
	if case_held=="reach" and pressed_id=="angle.1":k=clampf((drag_start.x-cursor.x)/451.,0.,1.)
	show_chair(k)
	quad(Vector2(913,-5),Vector2(1600,0),Vector2(1600,910),Vector2(863,924),TAR)
	quad(Vector2(939,-5),Vector2(1600,0),Vector2(1600,899),Vector2(889,911),RED)
	blob(Vector2(1230,352),307,GOLD)
	print_dots(Vector2(1294,11),20,10,17,TAR,3)
	portrait("he",1256,88,794,true)
	pen(Vector2(1177,157),Vector2(1121,103),MILK,9)
	pen(Vector2(1149,178),Vector2(1076,159),MILK,6)
	var d=Vector2(259-112*k,88)
	for i in 2:
		var at=d+Vector2(i*63,0)
		poly([at+Vector2(-65,12),at+Vector2(0,-23),at+Vector2(0,47)],RED if chosen==1 else GOLD)
	if chosen==0:loose_circle(Vector2(278,609),117,RED,6)
	if chosen==2:
		ring(Vector2(1226,314),232,MILK,3)
		star(Vector2(1079,159),32,GOLD)

# The watch runs only when the player has deliberately taken his seat.
# Choosing to wait advances to the same frame as waiting in real time.
func advance_chair(d):
	if not flag("sitting_in") or mode!="cord":return
	var t=float(g.chair_seconds)
	if t>=19.:return
	var next=minf(19.,t+d)
	g.chair_seconds=next if next<18.99999 else 19.
	if g.chair_seconds>=19.:
		cord_pulse=-1.
		fx("pick",.57)
		save_to()
	elif int(t)<int(next) and int(next)%3==0:
		fx("cup",.21,.85+next*.013)

func close_chair():
	if not flag("sitting_in") or mode!="cord":return
	g.flags.stood_up=g.chair_seconds<19.
	g.flags.seat_under_one=g.chair_seconds<1.
	g.flags.seat_late=g.chair_seconds>15.
	g.flags.seat_reply_late=g.chair_answer>14.
	g.flags.n_three=g.pulls==3
	g.flags.n_four=g.pulls==4
	fx("page")
	talk("seat_result","stage")

func draw_chair_clock(p):
	var u=house.seat
	var t=float(g.chair_seconds)
	var taken=t>=19.
	var at=Vector2(239,294)
	var angle=-PI*.5+(t if quality.motion else floor(t))*TAU/60.
	var factor=clampi(int(t/3.),0,6)
	quad(Vector2(76,-6),Vector2(221,-12),Vector2(508,905),Vector2(326,925),PLUM)
	pen(at-Vector2(28,178),at-Vector2(28,227),GOLD,20)
	ring(at-Vector2(29,228),22,GOLD,6)
	if not lay("61",Rect2(at-Vector2(199,199),Vector2(398,398)),Color.WHITE,true):
		blob(at,199,TAR)
		blob(at,188,GOLD)
		blob(at,175,MILK)
		blob(at,130,RICE)
	draw_arc(at,155,-PI*.5,-PI*.5+TAU*19./60.,51,Color("#ed765d"),11.,true)
	for k in range(60):
		var n=Vector2.UP.rotated(k*TAU/60.)
		pen(at+151*n,at+n*(124 if k%5==0 else 142),TAR,4 if k%5==0 else 2)
	center(str(int(t))+u.unit,at+Vector2(0,61),34,TAR,heavy)
	var direct=Vector2.RIGHT.rotated(angle)
	pen(at-direct*31,at+direct*160,CARMINE,8)
	blob(at,13,TAR)
	blob(at,7,RED)
	var quote=u.finish if taken else u.replies[factor]
	skew(489,69,892,87,MILK,20,-6)
	text_at(quote,539,84,32,TAR,heavy)
	for j in range(9):
		var dot=Vector2(528+j*57,214)
		ring(dot,13,TAR,7)
		ring(dot,12,MILK,2.5)
		if j<g.pulls:blob(dot,9,GOLD)
	if taken:
		btn("rise",u.photo,934,739,481,87,true,GOLD,TAR,32)
		return
	hot("string",Rect2(464,261,531,412))
	center(house.cord.first,p+Vector2(0,135),27,MILK,heavy)
	link("shutter",u.wait,166,761,31,MILK)
	btn("rise",u.fetch,934,739,481,87,true,RED,MILK,32)
