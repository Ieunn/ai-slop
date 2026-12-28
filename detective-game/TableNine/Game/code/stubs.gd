extends "res://code/leave.gd"

# The two halves share a polyline in save data. Never reconstruct it from the alias.
const PAPER_H=397.0
const SPLIT=603.0
const TEAR_SAMPLES=32
const START=Vector2(288,217)
const STUB_DOCK=Vector2(802,224)
const OPEN_GAP=Vector2(137,79)
var alias_box:LineEdit
var case_held=""
var ink_at=Vector2.ZERO
var tear_part=[]
var ticket_move=Vector2.ZERO
var ticket_gap=OPEN_GAP
var took_ticket=false
var input_at=Vector2.ZERO
var drag_start=Vector2.ZERO
var creak_time=0.0

func stash_ticket():
	if alias_box!=null:
		g.other.draft=safe_alias(alias_box.text)

func safe_alias(raw):
	var value=""
	# One printed name and one line in the transcript. No script interpolation.
	for i in raw.length():
		var n=raw.unicode_at(i)
		if n>=0x3400 and n<=0x9fff or n>=0x3041 and n<=0x30ff or n>=48 and n<=57 or n>=65 and n<=90 or n>=97 and n<=122 or n==0xb7:
			value+=raw[i]
		if value.length()>=8:break
	return value

func put_name(value):
	g.nickname=safe_alias(value)
	g.other.draft=g.nickname
	if alias_box!=null:
		alias_box.text=g.nickname

func alias_submit(_t):
	if alias_box!=null:
		alias_box.release_focus()
		pad_help=true
		focus_item=0

func draft_update(value):
	g.other.draft=safe_alias(value)

func remove_box():
	if is_instance_valid(alias_box):
		alias_box.hide()
		alias_box.release_focus()
		alias_box.queue_free()
		alias_box=null

func prepare_ticket():
	remove_box()
	tear_part=[]
	var names=house.ticket.list
	if g.nickname=="":
		g.other.name_id=randi_range(0,names.size()-1)
		put_name(names[int(g.other.name_id)])
	if g.tear.size()>0:
		return
	alias_box=LineEdit.new()
	alias_box.max_length=8
	alias_box.text=g.other.get("draft",g.nickname)
	alias_box.select_all_on_focus=true
	alias_box.alignment=HORIZONTAL_ALIGNMENT_CENTER
	alias_box.context_menu_enabled=false
	alias_box.shortcut_keys_enabled=true
	alias_box.add_theme_font_override("font",BRUSH)
	alias_box.add_theme_font_size_override("font_size",57)
	for k in ["normal","read_only","focus"]:
		alias_box.add_theme_stylebox_override(k,StyleBoxEmpty.new())
	for k in ["font_color","font_uneditable_color","caret_color","font_placeholder_color"]:
		alias_box.add_theme_color_override(k,TAR)
	alias_box.add_theme_color_override("selection_color",Color(RED,0.3))
	alias_box.add_theme_color_override("font_selected_color",INK)
	alias_box.caret_blink=true
	alias_box.text_submitted.connect(alias_submit)
	alias_box.text_changed.connect(draft_update)
	add_child(alias_box)
	alias_box.position=START+Vector2(50,157)
	alias_box.size=Vector2(496,99)

func cycle_alias(direction):
	var list=house.ticket.list
	g.other.name_id=wrapi(int(g.other.name_id)+direction,0,list.size())
	put_name(list[int(g.other.name_id)])
	alias_box.release_focus()
	fx("page",0.48)
	save_to()

func commit_alias(secret):
	if alias_box==null:return
	var v=safe_alias(alias_box.text)
	if v.is_empty():
		v=g.nickname
	put_name(v)
	g.flags.secret=secret
	fx("pick",0.6)
	remove_box()
	g.tear=[0.0]
	tear_part=[0]
	focus_item=0
	save_to()

func tear_to(pos):
	var amount=clampi(int(round((pos.y-START.y)*TEAR_SAMPLES/PAPER_H)),1,TEAR_SAMPLES)
	var before=g.tear.size()-1
	if before<0 or before>=amount:return
	var base_x=clampf(pos.x-START.x-SPLIT,-65,65)
	var prev=float(g.tear[before])
	for j in range(before+1,amount+1):
		var ratio=float(j-before)/float(amount-before)
		var torn=lerpf(prev,base_x,ratio)+randf_range(-6,6)
		g.tear.append(snappedf(clampf(torn,-64,64),0.25))
	if time-creak_time>0.085:
		fx("page",0.32,randf_range(0.89,1.3))
		creak_time=time
	if g.tear.size()>TEAR_SAMPLES:
		fx("pick",0.81)
		save_to()

func tear_rest():
	if g.tear.is_empty():return
	var a=g.tear.size()
	for j in range(a,TEAR_SAMPLES+1):
		var p=START+Vector2(SPLIT+randf_range(-27,27),PAPER_H*j/TEAR_SAMPLES)
		tear_to(p)

func valid_half():
	return g.tear.size()>TEAR_SAMPLES

func seal_ticket():
	if not valid_half():return
	remove_box()
	cancel_stub()
	talk("torn","torn")

func cancel_stub():
	case_held=""
	ticket_move=Vector2.ZERO

func stub_begin(id,p):
	drag_start=p
	if id=="rip" and not g.tear.is_empty():
		case_held=id
	elif id=="stub":
		case_held=id
		ticket_move=ticket_gap
	elif alias_box!=null and not Rect2(alias_box.position,alias_box.size).has_point(p):
		alias_box.release_focus()

func stub_drag(p):
	match case_held:
		"rip":
			tear_to(p)
		"stub":
			var delta=ticket_move+p-drag_start
			ticket_gap=Vector2(clampf(delta.x,-116,238),clampf(delta.y,-173,199))

func stub_end(p):
	if case_held=="rip":
		if drag_start.distance_to(p)<20:
			tear_rest()
		else:
			tear_to(p)
	elif case_held=="stub":
		stub_drag(p)
		if ticket_gap.length()<61 or drag_start.distance_to(p)<16:
			dock_ticket()
		else:
			g.other.gap=[ticket_gap.x,ticket_gap.y]
			save_to()
	cancel_stub()

func dock_ticket():
	ticket_gap=Vector2.ZERO
	g.other.gap=[0,0]
	took_ticket=true
	fx("thud",0.6,1.4)
	save_to()

func stub_pick(id):
	match id:
		"roll":cycle_alias(1)
		"hush","name":commit_alias(id=="hush")
		"again":
			g.tear=[]
			prepare_ticket()
			save_to()
		"give":seal_ticket()
		"join":
			if took_ticket:
				talk("stub_match","fit")
			else:
				dock_ticket()
		"rip":tear_rest()

func paper_edge(at,past=false):
	var pts=PackedVector2Array()
	for i in range(TEAR_SAMPLES+1):
		var d=0.0
		if i<g.tear.size():d=g.tear[i]
		elif past:d=sin(i*17.45)*10
		pts.append(at+Vector2(d,i*PAPER_H/TEAR_SAMPLES))
	return pts

func half_ticket(at,left,fill,calm=false,rot=0.0,zoom=1.0):
	var u=house.ticket
	draw_set_transform(at,rot,Vector2(zoom,zoom))
	var points=paper_edge(Vector2.ZERO,true)
	var lim=-SPLIT if left else 373.
	points.append(Vector2(lim,PAPER_H))
	points.append(Vector2(lim,0))
	poly(points,fill)
	if has_plate("54"):
		var paper=use_plate("54")
		var uv=PackedVector2Array()
		for p in points:uv.append(Vector2((p.x+SPLIT)/(SPLIT+373.),p.y/PAPER_H))
		draw_colored_polygon(points,Color(fill,.59),uv,paper)
	for i in range(12):
		blob(Vector2(lim,14+i*33.5),7,TAR)
	if left:
		pen(Vector2(-566,31),Vector2(-99,31),TAR,6)
		text_at(u.face,-562,49,55,TAR,BRUSH)
		text_at(u.pass,-89,74,23,RED,heavy,2)
		center(g.nickname,Vector2(-329,202),51,TAR,BRUSH)
		pen(Vector2(-564,257),Vector2(-99,257),TAR,2)
		text_at(u.gift,-556,288,42,RED,BRUSH)
		text_at(house.venue,-93,308,29,INK,heavy,2)
	else:
		pen(Vector2(88,29),Vector2(343,29),TAR,6)
		text_at(u.printed,108,53,38,TAR,heavy)
		pen(Vector2(98,122),Vector2(339,122),TAR,3)
		ring(Vector2(208,230),80,RED,6)
		ring(Vector2(208,230),68,RED,2)
		center(house.stage.free,Vector2(208,221),92,RED,BRUSH)
		center(u.pass,Vector2(208,355),27,INK,heavy)
	if calm:
		pen(Vector2(lim-20*signf(lim),PAPER_H-19),Vector2(78*signf(lim),PAPER_H-19),Color(TAR,.2),1)
	draw_set_transform(Vector2.ZERO)

func draw_unbroken():
	var u=house.ticket
	var p=START
	var w=976.
	skew(p.x+29,p.y+21,w,PAPER_H,TAR,6,-4)
	box(p.x,p.y,w,PAPER_H,MILK)
	box(p.x+SPLIT,p.y,373,PAPER_H,Color("#f4cd81"))
	lay("54",Rect2(p,Vector2(w,PAPER_H)),Color(1,1,1,.55),true)
	for i in range(12):
		for x in [p.x,p.x+w]:
			blob(Vector2(x,p.y+14+i*33.5),7,TAR)
	for i in range(28):
		pen(p+Vector2(SPLIT,i*14),p+Vector2(SPLIT,i*14+7),Color(TAR,.6),2)
	for off in [0.0,PAPER_H]:
		blob(p+Vector2(SPLIT,off),13,TAR)
	text_at(u.face,p.x+47,p.y+35,68,TAR,BRUSH)
	text_at(u.pass,p.x+527,p.y+60,27,RED,heavy,2)
	pen(p+Vector2(44,126),p+Vector2(538,126),TAR,3)
	pen(p+Vector2(48,260),p+Vector2(533,260),RED if alias_box!=null else TAR,3)
	text_at(u.label,p.x+52,p.y+278,25,TAR,heavy)
	text_at(u.gift,p.x+520,p.y+282,38,RED,BRUSH,2)
	if alias_box==null:
		center(g.nickname,p+Vector2(295,207),55,TAR,BRUSH)
	else:
		hot("field",Rect2(alias_box.position,alias_box.size))
	var pivot=p+Vector2(789,193)
	ring(pivot,99,RED,7)
	ring(pivot,88,RED,2)
	center(house.stage.free,pivot-Vector2(0,7),111,RED,BRUSH)
	center(house.venue,p+Vector2(785,329),28,INK,heavy)
	center(u.printed,p+Vector2(784,55),22,TAR,serif)
	if g.tear.size()>=1:
		var edge_points=paper_edge(p+Vector2(SPLIT,0))
		if g.tear.size()>1:
			draw_polyline(edge_points.slice(0,g.tear.size()),TAR,8.0,true)
		var k=mini(TEAR_SAMPLES,g.tear.size()-1)
		var tip=edge_points[k]
		blob(tip,14,RED)
		star(tip,9,RICE)
		var y=tip.y+25+5*sin(tick*4)
		poly([Vector2(tip.x-12,y),Vector2(tip.x+12,y),Vector2(tip.x,y+18)],RED)
		hot("rip",Rect2(p.x+SPLIT-122,p.y-41,244,PAPER_H+100))

func draw_ticket(active):
	var u=house.ticket
	box(0,0,1600,900,TAR)
	quad(Vector2(0,652),Vector2(1640,248),Vector2(1630,950),Vector2(0,950),RED)
	quad(Vector2(0,673),Vector2(1600,267),Vector2(1600,278),Vector2(0,679),GOLD)
	portrait("he",1478,44,862,true)
	quad(Vector2(1420,522),Vector2(1600,459),Vector2(1600,900),Vector2(1299,900),TAR)
	var printed=valid_half()
	if printed:
		half_ticket(START+Vector2(SPLIT-22,9),true,MILK,true,-0.025)
		half_ticket(START+Vector2(SPLIT+26,-26),false,GOLD,false,0.066)
	else:
		draw_unbroken()
	if g.tear.is_empty():
		text_at(u.line,277,97,44,MILK,heavy)
		if active:
			link("roll",u.swap,1108,126,24,GOLD)
			btn("hush",u.silent,369,709,347,87,true,TAR,MILK,30)
			btn("name",u.aloud,824,709,347,87,true,TAR,MILK,30)
			if pad_help:star(Vector2(342+focus_item*455,751),13,TAR)
	elif not printed:
		text_at(u.tear,277,97,44,MILK,heavy)
	else:
		text_at(g.nickname,284,86,62,GOLD,BRUSH)
		if active:
			link("again",u.retry,364,745,26,INK)
			btn("give",u.send,651,703,481,89,true,TAR,MILK,29)

func draw_matching(active):
	var u=house.ticket
	box(0,0,1600,900,TAR)
	quad(Vector2(0,0),Vector2(986,0),Vector2(544,903),Vector2(0,903),BLUE)
	half_ticket(STUB_DOCK,true,Color("#eac08d"),true)
	half_ticket(STUB_DOCK+ticket_gap,false,RICE)
	if active:
		text_at(u.fold,189,85,48,RICE,heavy)
		hot("stub",Rect2(STUB_DOCK+ticket_gap-Vector2(35,2),Vector2(436,PAPER_H+15)))
		if not took_ticket:
			chevron(STUB_DOCK+ticket_gap+Vector2(195,-51),true,RED,25)
			chevron(STUB_DOCK+ticket_gap+Vector2(241,-51),true,RED,25)
		else:
			var pts=paper_edge(STUB_DOCK)
			draw_polyline(pts,RED,4,true)
			for i in [0,11,22,32]:star(pts[i],12,GOLD)
		btn("join",u.join,596,754,392,81,true,RED,RICE,30)
