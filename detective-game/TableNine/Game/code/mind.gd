extends "res://code/probe.gd"

const STAIN={"sea":Color("#4754ff"),"kin":Color("#fc5368"),"work":Color("#ffae32"),"show":Color("#42eacb")}
var piles={}
var shuffled=[]
var focus_cards=[]
var selected_card=""
var held_card=""
var card_grab=Vector2.ZERO
var card_delta=Vector2.ZERO
var card_page=0
var slot_heat=0.0
var mind_t=0.0
var m_action=0.0
var lead_actor=""
var side_actor=""
var right_hover=""
var ink_spot=Vector2.ZERO
var magnify=0
var delay_flip=0.0
var read_log=0
var excerpt=""
var past_ideas=false
var log_lines=[]
var note_list=[]
var hovered=[]
var scribble_glow=0.0
var link_result=[]
var card_boxes={}
var front_card=""
var landed=""
var memory_from=""
var backdrop_over=""
var label_ages={}

func make_mind():
	piles=data("associations.json")

func open_mind():
	if g.habits.size()!=2 or g.clues.is_empty():
		open_log()
		return
	modal="mind"
	past_ideas=false
	excerpt=""
	g.flags.fresh=false
	held_card=""
	front_card=""
	mind_t=0
	card_page=0
	shuffled=g.clues.duplicate()
	shuffled.reverse()
	focus_cards=g.pin.duplicate()
	lead_actor=traits.habits[g.habits[0]][3]
	side_actor=traits.habits[g.habits[1]][3]
	selected_card=shuffled[0] if focus_cards.size()==0 else focus_cards[-1]
	update_link()
	delay_flip=0
	fx("page",0.44)

func align_cards():
	var amount = mini(8,shuffled.size()-card_page*8)
	var pts=[]
	for i in range(amount):
		var col=posmod(i,4)
		var row=int(i/4)
		var p=Vector2(43+col*226+row*16,509+row*144+sin(col*1.93)*12)
		pts.append(p)
	return pts

func card_keys():
	return shuffled.slice(card_page*8,mini(card_page*8+8,shuffled.size()))

func card_pos(id,d):
	var a=g.board.get(id,[])
	if a.size()==3 and int(a[2])==card_page:
		return Vector2(a[0],a[1])
	return d

func card_under(p,exclude=""):
	var ids=card_boxes.keys()
	ids.reverse()
	for k in ids:
		if k!=exclude and card_boxes[k].has_point(p):
			return k
	return ""

func draw_token(id,pos,active,drag=false):
	var info=memory[id]
	var tone=STAIN[info[2]]
	var r=Rect2(pos,Vector2(208,124))
	var hh=false
	if active:
		card_boxes[id]=r
		hh=hot("card."+id,r)
	var on = id in focus_cards
	var col=MILK
	var angle_v=float(id.hash()%37-18)*0.003
	if drag:
		angle_v=0.085
		col=GOLD
	elif hh and held_card=="" or id==landed:
		col=RICE
		pos.y-=8
	var center_at=pos+Vector2(104,62)
	draw_set_transform(center_at,angle_v,Vector2.ONE)
	box(-96,-55,206,122,TAR)
	box(-105,-63,210,126,tone if on else TAR)
	box(-101,-59,202,118,col)
	lay("35",Rect2(-101,-59,202,118),Color(col,.92),true)
	box(-98,-54,196,5,tone)
	pen(Vector2(-82,34),Vector2(80,34),Color(TAR,0.4),1.4)
	if info[2]=="sea":
		for k in range(3):
			draw_arc(Vector2(-72+k*10,39),6,PI*0.03,PI*0.9,8,tone,1.8,true)
	elif info[2]=="work":
		ring(Vector2(-71,38),9,tone,3)
	elif info[2]=="show":
		poly([Vector2(-75,31),Vector2(-75,47),Vector2(-61,39)],tone)
	else:
		star(Vector2(-70,37),11,tone)
	var fs=26 if info[0].length()<=6 else 22
	center(info[0],Vector2(1,-6),fs,TAR,heavy)
	if on:
		blob(Vector2(82,39),12,TAR)
		center(str(focus_cards.find(id)+1),Vector2(82,38),14,MILK,heavy)
	draw_set_transform(Vector2.ZERO)

func pair_key(a,b):
	var items=[a,b]
	items.sort()
	return items[0]+"+"+items[1]

func recommend(a,b):
	return piles.pairs.get(pair_key(a,b),piles.fallback[pair_key(memory[a][2],memory[b][2])])

func follow_pin(event):
	if g.pin.size()!=2 or g.act==0 or g.act>=3:
		return ""
	var k=piles.tests.get(pair_key(g.pin[0],g.pin[1]),"")
	if k=="" or flag("asked_"+k):return ""
	var rule=piles.visits[k]
	if event in rule.at and check(rule.when):
		return "ask_"+k
	return ""

func update_link():
	if focus_cards.size()==2:
		link_result=recommend(focus_cards[0],focus_cards[1])
	else:
		link_result=[]
	slot_heat=0.0

func mind_skin():
	var a=clampf(mind_t*6,0,1) if quality.motion else 1.0
	var selected=focus_cards.size()==2
	var lead=g.habits[0]
	var side=g.habits[1]
	box(0,0,1600,900,Color(TAR,0.77*a))
	quad(Vector2(-100,-50),Vector2(963,0),Vector2(841,554),Vector2(-69,691),Color(BLUE,0.81*a))
	quad(Vector2(-100,0),Vector2(547,0),Vector2(298,532),Vector2(0,583),Color(ink(lead),0.94*a))
	ribbon(Vector2(-100,164),Vector2(1096,387),Vector2(451,458),Vector2(702,-145),15,1.8)
	portrait(lead_actor,211,19+(1-a)*110,587,lead_actor not in ["friend","teacher"])
	portrait(side_actor,763,63+(1-a)*98,537,side_actor in ["friend","teacher"])
	portrait("hero",462,75+(1-a)*187,637,false)
	quad(Vector2(0,460),Vector2(1036,392),Vector2(1137,913),Vector2(-80,913),TAR)
	pen(Vector2(-7,461),Vector2(1005,392),MILK,3)
	skew(25,353,tw(actor(lead),22,heavy)+48,47,TAR,8,-3)
	text_at(actor(lead),47,359,22,ink(lead),heavy)
	skew(758,328,tw(actor(side),22,heavy)+48,46,TAR,8,-4)
	text_at(actor(side),777,332,22,ink(side),heavy)
	quad(Vector2(995,0),Vector2(1600,0),Vector2(1600,900),Vector2(942,900),Color("#191823"))
	pen(Vector2(992,-10),Vector2(940,902),RICE,3)
	card_boxes.clear()
	var keys=card_keys()
	var places=align_cards()
	for i in range(keys.size()):
		var k=keys[i]
		if k!=held_card and k!=front_card:
			draw_token(k,card_pos(k,places[i]),true)
	if front_card in keys and held_card!=front_card:
		draw_token(front_card,card_pos(front_card,places[keys.find(front_card)]),true)
	var p1=Vector2(1087,115)
	var p2=Vector2(1428,104)
	if focus_cards.size()>0 and card_boxes.has(focus_cards[0]):
		p1=card_boxes[focus_cards[0]].get_center()
	if selected and card_boxes.has(focus_cards[1]):
		p2=card_boxes[focus_cards[1]].get_center()
	if held_card!="":
		draw_token(held_card,card_grab+card_delta,false,true)
	if selected and card_boxes.has(focus_cards[0]) and card_boxes.has(focus_cards[1]):
		if p1.distance_to(p2)>30:
			hair(p1+Vector2(2,35),p2+Vector2(2,35),p1+Vector2(-26,141),p2+Vector2(-66,97),RED,3)
			hair(p1+Vector2(2,35),p2+Vector2(2,35),p1+Vector2(-26,137),p2+Vector2(-66,93),GOLD,1)
	if held_card!="" and card_delta.length()>12:
		waves(ink_spot,cursor,ink_spot+Vector2(70,111),cursor+Vector2(13,54),AQUA,7,5)
	close_x()
	if past_ideas:
		idea_shelf()
	else:
		mind_right()
		if g.ideas.size()>=2:
			link("history",book_ui.notes.history,1368,805,21,NOTE)
	var l=book_ui.extra
	if card_page>0:
		link("shelf.prev",l.prev,58,820,22,MILK)
	if (card_page+1)*8<shuffled.size():
		link("shelf.next",l.next,788,820,22,MILK)
	if not g.board.is_empty():
		link("arrange",l.shelf,398,820,22,NOTE)
	elif shuffled.size()>1 and not selected and not flag("made_link"):
		center(l.link_tip,Vector2(462,837),21,NOTE)
	if shuffled.size()>8:
		for j in range(ceili(shuffled.size()/8.0)):
			blob(Vector2(401+j*18,792),4,RED if j==card_page else MIST)

func idea_shelf():
	var x=1032
	text_at(book_ui.notes.history,x,86,34,MILK,heavy)
	pen(Vector2(x,153),Vector2(1499,149),RED,4)
	for i in range(g.ideas.size()):
		var row=g.ideas[i]
		var first=memory[row[0]][0]
		var second=memory[row[1]][0]
		var y=185+73*i
		var key=pair_key(row[0],row[1])
		var current=g.pin.size()==2 and pair_key(g.pin[0],g.pin[1])==key
		var tag=STAIN[recommend(row[0],row[1])[0]]
		if current:star(Vector2(x+7,y+15),10,tag)
		else:ring(Vector2(x+7,y+15),6,tag,2.5)
		var fs=23 if (first+second).length()<=14 else 19
		link("idea."+str(i),first+" × "+second,x+42,y,fs,MILK if current else RICE,431)
	link("history",book_ui.notes.resume,x,805,21,GOLD)

func mind_right():
	var x=1034
	var w=462
	var info=memory[selected_card]
	var fs=[21,23,25][int(quality.font)]
	if focus_cards.size()==2:
		var c=STAIN[link_result[0]]
		var l=memory[focus_cards[0]][0]
		var r=memory[focus_cards[1]][0]
		var font_size=26 if l.length()+r.length()<12 else 23
		text_at(l,x,119,font_size,MILK,heavy)
		text_at("×",x+tw(l,font_size,heavy)+17,116,29,RED,heavy)
		text_at(r,x+tw(l,font_size,heavy)+57,119,font_size,MILK,heavy)
		pen(Vector2(x,183),Vector2(1504,174),c,4)
		var y=para(link_result[1],x,229,w,fs+4,RICE,heavy)
		var a=g.habits[1]
		var by=maxf(471,y+29)
		text_at(actor(side_actor),x,by,24,ink(a),heavy)
		var reply=piles.respond[side_actor][link_result[0]]
		var visit=piles.tests.get(pair_key(focus_cards[0],focus_cards[1]),"")
		if visit!="":
			reply=piles.visits[visit].lines[side_actor]
		para(reply,x,by+49,w,fs,NOTE)
		if focus_cards==g.pin:
			link("unpin",book_ui.extra.again,x+4,737,24,GOLD)
		else:
			btn("accept",book_ui.extra.kept,x-14,698,393,73,true,RED,MILK,25)
		link("clear",book_ui.mind[1],x+6,805,22,NOTE)
	else:
		var color=STAIN[info[2]]
		text_at(info[0],x,102,39,MILK,heavy)
		pen(Vector2(x,181),Vector2(1496,172),color,5)
		var y=para(remember(selected_card),x,217,w,fs+2,RICE)
		var by=maxf(y+38,486)
		text_at(actor(lead_actor),x,by,26,ink(g.habits[0]),heavy)
		para(remember(selected_card,true),x,by+51,w,fs,NOTE)
		if not g.quotes.get(selected_card,[]).is_empty():
			link("origin",book_ui.notes.from,x,694,23,AQUA)
		if g.pin.size()==2:
			link("recall",book_ui.notes.pin,x,805,21,GOLD)
		elif focus_cards.size()==1:
			link("clear",book_ui.mind[1],x,805,22,NOTE)

func start_card(id):
	past_ideas=false
	held_card=id
	card_grab=card_boxes[id].position
	card_delta=Vector2.ZERO
	ink_spot=card_boxes[id].get_center()
	fx("pick",0.38,1.14)

func release_card():
	if held_card=="":
		return
	var k=held_card
	held_card=""
	front_card=k
	var other=card_under(cursor,k) if card_delta.length()>13 else ""
	if other!="":
		focus_cards=[other,k]
		fx("cup",0.46,1.23)
		g.flags.made_link=true
	elif card_delta.length()<13 or cursor.x>980:
		if k in focus_cards and focus_cards.size()==2:
			focus_cards=[k]
		elif k in focus_cards:
			focus_cards=[]
		elif focus_cards.size()==1:
			focus_cards.append(k)
			g.flags.made_link=true
			fx("cup",0.48,1.12)
		else:
			focus_cards=[k]
	else:
		var xy=card_grab+card_delta
		g.board[k]=[clampf(xy.x,19,711),clampf(xy.y,410,660),card_page]
		focus_cards=[k]
	selected_card=k
	landed=""
	update_link()

func mind_hit(id):
	if id.begins_with("idea."):
		var pick=int(id.get_slice(".",1))
		if pick>=0 and pick<g.ideas.size():
			focus_cards=g.ideas[pick].duplicate()
			selected_card=focus_cards[-1]
			card_page=int(shuffled.find(selected_card)/8)
			update_link()
			past_ideas=false
			fx("page",0.45)
		return
	match id:
		"history":
			past_ideas=not past_ideas
			fx("page",0.4)
		"origin":
			open_log(selected_card)
		"accept":
			g.pin=focus_cards.duplicate()
			for i in range(g.ideas.size()-1,-1,-1):
				if g.pin[0] in g.ideas[i] and g.pin[1] in g.ideas[i]:
					g.ideas.remove_at(i)
			g.ideas.push_front(g.pin.duplicate())
			if g.ideas.size()>8:g.ideas.pop_back()
			g.stance=link_result[0]
			g.why=link_result[1]
			g.flags.made_link=true
			g.flags.thought=true
			fx("pick",0.68)
			g.flags.update=true
			modal=""
			var moment="mind_"+g.stance+str(g.act)
			if mode=="stage" and not flag(moment):
				g.flags[moment]=true
				talk("idea_"+g.stance,"stage")
			else:
				save_to()
		"unpin":
			g.pin=[]
			g.stance=""
			g.why=""
			focus_cards=[]
			update_link()
			save_to()
		"recall":
			focus_cards=g.pin.duplicate()
			selected_card=focus_cards[-1]
			update_link()
		"arrange":
			g.board.clear()
		"shelf.next","shelf.prev":
			card_page=clampi(card_page+(1 if id=="shelf.next" else -1),0,maxi(0,ceili(shuffled.size()/8.0)-1))
			fx("page",0.42)
		"clear":
			focus_cards=[]
			update_link()
		"back":
			modal=""
			held_card=""
			save_to()

func open_log(key=""):
	modal="log"
	excerpt=key
	if excerpt=="":g.flags.update=false
	read_log=0
	fx("page",0.42)

func log_text():
	return g.log if excerpt=="" else g.quotes.get(excerpt,[])

func draw_log():
	box(0,0,1600,900,Color(TAR,0.963))
	quad(Vector2(70,0),Vector2(631,0),Vector2(552,900),Vector2(0,900),MILK)
	portrait("you",301,379,667)
	pen(Vector2(121,120),Vector2(534,112),RED,3)
	var source=log_text()
	var headline=book_ui.mind[5] if excerpt=="" else memory[excerpt][0]
	text_at(headline,123,48,40 if headline.length()<=9 else 32,TAR,BRUSH)
	var fs=23+2*int(quality.font)
	var body=expand(g.note) if excerpt=="" else remember(excerpt)
	if body=="":
		body=book_ui.extra.no_log
	var y=para(body,123,155,383,fs,TAR,heavy)
	if excerpt!="":
		link("back_quote",book_ui.notes.resume,124,maxf(322,y+8),21,RED)
	elif g.pin.size()==2:
		if y<364:
			text_at(memory[g.pin[0]][0]+" × "+memory[g.pin[1]][0],121,maxf(y+12,338),20,RED,heavy)
	var right_col=795
	text_at(book_ui.mind[4],725,53,38,MILK,heavy)
	text_at(book_ui.acts[int(g.act)] if excerpt=="" else book_ui.notes.then,1489,76,22,NOTE,SANS,2)
	pen(Vector2(727,137),Vector2(1488,130),MILK,2)
	var end_idx=source.size()-read_log
	var list=[]
	var h=0.0
	var yy=789.0
	var i=end_idx-1
	while i>=0 and yy>182:
		var entry=source[i]
		var lines=lines_for(entry[1],612,fs-2)
		var height=lines.size()*(fs+10)+26
		if yy-height<160:
			break
		yy-=height
		list.append([i,yy,entry])
		i-=1
	if list.is_empty():
		text_at(book_ui.extra.no_log,739,268,24,NOTE)
	for row in list:
		var who=row[2][0]
		var color=NOTE if who=="n" else ink(who)
		text_at(actor(who),713,row[1],fs-3,color,heavy)
		para(row[2][1],858,row[1],612,fs-2,RICE if row[0]==source.size()-1 else NOTE,SANS,fs+10)
	log_lines=list
	if i>=0:
		link("older",book_ui.more.past,750,816,23,AQUA)
	if read_log>0:
		link("newer",book_ui.more.present,1279,816,23,GOLD)
	close_x()

func move_log(old):
	var step=maxi(1,log_lines.size()-1)
	read_log=clampi(read_log+(step if old else -step),0,maxi(0,log_text().size()-1))
	fx("page",0.35,1.1)

func icons(eye_ok):
	if modal!="":
		return
	var symset=["pause","log"]
	if eye_ok and not g.clues.is_empty():
		symset.append("mind")
	for i in range(symset.size()):
		var p=Vector2(1551-i*61,49)
		var key=symset[i]
		var on=hot("hud."+key,Rect2(p-Vector2(27,27),Vector2(54,54)))
		var tint=MILK
		if on:
			tint=RICE
		blob(p,22.5,RED if on else Color(TAR,0.89))
		var own=lay(plates.icons[key],Rect2(p-Vector2(13,13),Vector2(26,26)),tint)
		if own:
			if (key=="log" and flag("update")) or (key=="mind" and flag("fresh")):blob(p+Vector2(13,-13),4,GOLD)
		elif key=="pause":
			for dy in [-4,4]:
				pen(p+Vector2(dy,-8),p+Vector2(dy,8),tint,3)
		elif key=="log":
			poly([p+Vector2(-8,-10),p+Vector2(4,-10),p+Vector2(9,-4),p+Vector2(9,10),p+Vector2(-8,10)],tint)
			for dy in [-4,0,4]:
				pen(p+Vector2(-5,dy),p+Vector2(5,dy),TAR,1.6)
			if flag("update"):
				blob(p+Vector2(13,-13),4,GOLD)
		else:
			hair(p-Vector2(15,0),p+Vector2(15,0),p+Vector2(-7,-12),p+Vector2(6,-12),tint,2)
			hair(p-Vector2(15,0),p+Vector2(15,0),p+Vector2(-7,12),p+Vector2(6,12),tint,2)
			blob(p,5.5,AQUA if flag("fresh") else tint)
			blob(p-Vector2(1,-0.5),2,TAR)
			if flag("fresh"):
				star(p+Vector2(17,-15),7,GOLD)
		if on:
			bubble(book_ui.hot[key],Vector2(p.x,86),MILK,false)
