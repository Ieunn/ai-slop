extends "res://src/supper.gd"
## Two co-workers get here first. Later visitors borrow the same room.
## The objects on the table are things the player already handled.
var speaker_nr=0
var topic_nr=0
var pull_id=""
var pointer_member=-1
var guest_list=[]
var meet_items=[]
var round_cells=[]
var next_man=""
var table_blend=.0

func list_talk():
	guest_list=active_members()
	if guest_list.size()<1:guest_list=["钟叔","兰姨"]
	if guest_list.size()>6:guest_list.resize(6)
	speaker_nr=clampi(int(told.get("speaker",0)),0,guest_list.size()-1)
	meet_items=[]
	for q in nav.topics:
		if can(q.when):meet_items.append(q)
	if meet_items.is_empty():meet_items.append(nav.topics.front())
	topic_nr=clampi(int(told.get("subject",0)),0,meet_items.size()-1)

func room_enter():
	wait_here()
	act=""
	task={}
	table_mode=true
	table_blend=.0
	list_talk()
	mix_room()
	sound("key",-17.)
	dragged=false
	empty_input(true)
	if not has("metCouncil"):start(nav.first)
	else:queue_save=true

func selected_person(i):
	list_talk()
	speaker_nr=wrapi(i,0,guest_list.size())
	told.speaker=speaker_nr
	sound("click",-16.,.84+speaker_nr*.065)
	focus=""

func subject_order(i):
	topic_nr=wrapi(i,0,meet_items.size())
	told.subject=topic_nr

func discuss(talker,j):
	if j<0 or j>=meet_items.size() or talker<0 or talker>=guest_list.size():return
	dragged=false
	subject_order(j)
	selected_person(talker)
	var t=meet_items[j]
	var name0=guest_list[talker]
	var chunk=t.first[int(cast[name0].slot)]
	topic=t.id
	told["topic"]=t.id
	told["lastfrom"]=name0
	told["lastid"]=chunk
	told["reply"]=t.echo
	var total=0
	var unheard=""
	var other=""
	for i in range(1,guest_list.size()):
		var n=guest_list[(i+talker)%guest_list.size()]
		if other=="":other=n
		if not has(t.first[int(cast[n].slot)]) and unheard=="":unheard=n
	told["other"]=unheard if unheard!="" else other
	told[chunk]=int(told.get(chunk,0))+1
	mark(chunk+" heard_"+topic)
	for q in nav.topics:
		if has("heard_"+q.id):total+=1
	if total>=2:mark("sharedTwo")
	if total>=3:mark("sharedThree")
	if total>=4:mark("sharedFour")
	previous=[]
	memo("我",t.ask)
	start(chunk)

func meeting_event(a):
	if a[1]=="reply":
		if not table_mode or guest_list.is_empty():list_talk()
		var name0=told.get("other","")
		var i=guest_list.find(name0)
		if i<0:
			finish_chat()
			return true
		var j=topic_nr
		var t=meet_items[j]
		var chunk=t.first[int(cast[name0].slot)]
		told["speaker"]=i
		speaker_nr=i
		told[chunk]=int(told.get(chunk,0))+1
		mark(chunk+" compared_"+t.id+" "+t.echo)
		start(chunk,true)
		return true
	if a[1]=="compare":
		if not has("compared_"+topic):
			var hold=say
			start("letOther",true)
			if not picks.is_empty():say=hold
		else:finish_chat()
		return true
	return false

func event_at(a):
	if a[1] in ["compare","reply"]:return meeting_event(a)
	return super.event_at(a)

func talk_corner(n):
	var seats=nav.places[str(guest_list.size())]
	return seats[n]

func talk_zone(i):
	var p=talk_corner(i)
	return Rect2(p[0]-p[2]*.425,p[1]-p[2]+8,p[2]*.85,p[2]-4.)

func meet_actions(id):
	if dialog():return false
	match id:
		"close","key:meet":
			leave_table()
			return true
		"key:up":selected_person(speaker_nr-1)
		"key:down":selected_person(speaker_nr+1)
		"key:previous":subject_order(topic_nr-1)
		"key:forward":subject_order(topic_nr+1)
		"key:interact","key:accept","startTopic":discuss(speaker_nr,topic_nr)
		"phonePuzzle","key:rehearse":
			if has("metLiu"):
				if has("groupCall"):start("thirdAgain")
				elif has("arrangeCall"):launch("calls")
				else:start("callCase")
		"ghost":start("whoElse")
		"doorway":start("corridor")
		_:
			if id.begins_with("who:"):selected_person(int(id[-1]))
			elif id.begins_with("what:"):discuss(speaker_nr,int(id[-1]))
			else:return false
	return true

func meet_pull(p,stage):
	if dialog():return
	if stage==0:
		if not press_id.begins_with("what:"):return
		pull_id=press_id
		dragged=false
		drag_xy=p
	elif pull_id!="":
		drag_xy=p
		if press_point.distance_to(p)>14.:dragged=true
		pointer_member=-1
		for i in guest_list.size():
			if talk_zone(i).grow(20.).has_point(p):pointer_member=i
		if stage==2:
			if dragged:
				if pointer_member>=0:discuss(pointer_member,int(pull_id[-1]))
				press_id=""
			dragged=false
			pointer_member=-1
			pull_id=""

func draw_room203():
	list_talk()
	art(nav.art,FULL)
	var n=guest_list.size()
	var type_talk=dialog()
	var dim=rgb(INK,.23)
	slab(FULL,dim)
	var base0=Rect2(-162,425,1915,613)
	oval(Rect2(base0.position+Vector2(-3,26),base0.size),RED,INK,6.,2.)
	oval(base0,Color("1a2340"),INK,7.,2.)
	oval(base0.grow(-14),Color("243154"),MINT,3.,2.)
	cutout("wood",oval_points(base0.grow(-17),2.,90),base0.grow(-17))
	var selected=speaker_nr
	if dragged and pointer_member>=0:selected=pointer_member
	var active_name=say.get("who","") if type_talk else guest_list[selected]
	for i in n:
		var person=guest_list[i]
		var p=talk_corner(i)
		var f=Vector2(p[0],p[1])
		var who=active_name==person
		var h=p[2]+(sin((tick+i*1.9)*2.)*1.25 if opt.motion==0 else 0.)
		if type_talk:f.y-=11.
		var flip=1
		var actor_id=int(cast[person].slot)
		if (i==0 and n==2 and actor_id in [1,2,3,5]) or (p[0]>900 and actor_id in [0,4]):flip=-1
		meet_zone[person]=Vector2(f.x,f.y-h*.57)
		var b=talk_zone(i)
		var hover=zone("who:"+str(i),b.grow(4.)) if not type_talk else false
		var bright=hover or who
		if bright and not type_talk:
			spot(f.x,f.y-h*.49,h*.48,h*.47,rgb(GOLD,.88))
		spot(f.x,f.y-5,h*.42,h*.043,rgb(INK,.56))
		sitter(person,f,h,flip,WHITE if bright or type_talk else Color("ddddef"))
		if not type_talk:
			var c=Rect2(f.x-83,f.y-27,166,50)
			spot_title(cast[person].name,c,INK if bright else PAPER,GOLD if bright else INK,23)
			zone("who:"+str(i),c,false)
	if type_talk:
		var which0=-1
		for i in meet_items.size():
			if meet_items[i].id==topic:which0=i
		if which0>=0:
			var x=1238 if meet_zone.get(active_name,MIDDLE).x<800 else 58
			var piece=meet_items[which0]
			obj(piece.item,Rect2(x,604,240,166),.14 if x>800 else -.13)
		hot=[]
		return
	spot_title(nav.title,Rect2(40,26,176,61),INK,GOLD,29)
	word_button("doorway",ui("听听走廊里的声音"),Rect2(42,104,258,55),21,PAPER,GOLD)
	key_button("close",ui("回去")+"   {meet}",Rect2(1324,26,224,58),PAPER,23)
	label(nav.topic_hint,800,66,23,WHITE,2,.5,1030,6,INK)
	var j=meet_items.size()
	var pitch=minf(237.,1270./j)
	var begin=800.-(j-1)*pitch*.5
	var who0=guest_list[speaker_nr]
	var u=topic_nr
	for i in j:
		var r=Rect2(begin+pitch*i-pitch*.48,606,pitch*.96,165)
		var id="what:"+str(i)
		if (r.has_point(mouse) and not drawer_active) or id==focus:u=i
	for i in j:
		var t=meet_items[i]
		var act0=t.first[int(cast[who0].slot)]
		var r=Rect2(begin+pitch*i-pitch*.48,593,pitch*.96,176)
		var c=r.get_center()
		var id="what:"+str(i)
		zone(id,r)
		var h=u==i
		var loc=Rect2(c-Vector2(78,80),Vector2(156.,135.))
		if h:loc.position.y-=8.
		spot(c.x,c.y+50,75.,13.,rgb(INK,.5))
		if pull_id!=id or not dragged:obj(t.item,loc,(i%3-1)*.105)
		spot_title(t.name,Rect2(c.x-91,719,182,47),INK if h else PAPER,GOLD if h else INK,22)
		if has(act0):tick_mark(Vector2(c.x+78,716),MINT,.82)
		if h:rule(Vector2(c.x-71.,775),Vector2(c.x+71.,772),GOLD,5.)
	slab(Rect2(0,792,1600,108),INK)
	label(cast[who0].name,51,841,28,GOLD,1)
	label(nav.remarks[who0],50,879,19,SMOKE,0,.0,440)
	var t=meet_items[u]
	block(t.ask,Rect2(470,797,740,95),25,PAPER,2,1.34,false,true)
	key_button("startTopic",nav.board.go+"   {interact}",Rect2(1291,814,257,64),GOLD,26)
	if has("metLiu"):
		var msg=book.data.calls.again if has("groupCall") else book.data.calls.enter
		key_button("phonePuzzle",msg+"  {rehearse}",Rect2(1144,105,404,56),PINK,22)
	if has("sharedTwo") and has("heard_key"):
		var r=Rect2(625,107,353,55)
		key_button("ghost",ui("我想问问我自己"),r,PAPER,23)
	if dragged and pull_id!="":
		var q=meet_items[int(pull_id[-1])].item
		obj(q,Rect2(drag_xy-Vector2(79,67),Vector2(158,134)),.12)
