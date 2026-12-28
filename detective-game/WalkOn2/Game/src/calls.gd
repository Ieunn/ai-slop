extends "res://src/reel.gd"
## A little movable comic page. Each row belongs to one person. Players
## can hold two slips together or move one directly. All 216 sequences
## can be read by column, replayed and left on the table for later.
var calls_drag=-1
var calls_to=-1
var hold_at=Vector2.ZERO
var calls_ink={}
var calls_sync=-1
var pulse_time=.0

func calls_start():
	empty_input(true)
	table_mode=true
	act="calls"
	meter=.0
	dragged=false
	calls_drag=-1
	calls_to=-1
	var paper=[]
	for p in book.data.calls.voices:
		for i in p.shuffle:paper.append(int(i))
	task={"layout":told.get("calls",paper).duplicate(),"pick":-1,"cursor":0,"show":-1,"reaction":-1,"hint":-1,"message":""}
	sound("paper",-18.)
	mix_room()

func calls_leave(chat=""):
	told.calls=task.layout.duplicate()
	dragged=false
	calls_drag=-1
	calls_to=-1
	close_action(chat)

func incorrect(a):
	var answers=book.data.calls.check
	for i in answers.size():
		var mark0=int(answers[i][0])
		if int(a[mark0])!=int(answers[i][1]):return i
	return -1

func replay_column(i):
	task.show=i
	task.pick=-1
	task.hint=-1
	task.message=""
	task.reaction=-1
	meter=0
	calls_sync=-1
	if i==3:
		task.reaction=incorrect(task.layout)
		if task.reaction<0:
			mark("groupCall")
			calls_leave("bothPhones")
		else:
			mark("triedCall")
			sound("paper",-19.,.9)
	elif i>=0:sound("flip",-20.,1.+i*.12)

func calls_tick(dt):
	if act!="calls":return
	pulse_time=maxf(.0,pulse_time-dt)
	var j=int(task.show)
	if j<0 or j>2:return
	var r=mini(2,int(meter/.46))
	if r==calls_sync:return
	calls_sync=r
	var s=book.data.calls.voices[r].pieces[int(task.layout[r*3+j])][2]
	if s!="":sound(s,-20.)

func move_call(a,b):
	if int(a/3)!=int(b/3) or a<0 or b<0:return
	var before=task.layout[a]
	task.layout[a]=task.layout[b]
	task.layout[b]=before
	told.calls=task.layout.duplicate()
	task.pick=-1
	task.cursor=b
	task.reaction=-1
	task.message=""
	sound("paper",-15.,1.17)
	pulse_time=.27
	queue_save=true

func paper_key(i):
	var j=int(task.pick)
	task.hint=-1
	task.message=""
	if j<0 or int(j/3)!=int(i/3):
		task.pick=i
		task.cursor=i
		sound("click",-17.)
	elif j==i:task.pick=-1
	else:move_call(j,i)

func call_command(id):
	var c=book.data.calls
	var step=int(task.show)
	if id in ["key:meet","close","keep"]:
		if step!=-1 and id!="keep":
			replay_column(-1)
			return true
		mark("leftCall")
		calls_leave()
		return true
	if step>=0:
		if id in ["advance","key:accept","key:interact","key:forward"]:
			replay_column(step+1 if step<3 else -1)
		elif id in ["undo","key:rehearse"]:replay_column(-1)
		elif id=="key:previous":replay_column(step-1)
		return true
	match id:
		"startCall","key:rehearse":replay_column(0)
		"callTip","key:quote":
			task.hint=(int(task.hint)+1)%c.guide.size()
			task.message=c.guide[int(task.hint)]
			task.pick=-1
			sound("paper",-19.)
		"key:accept","key:interact":paper_key(int(task.cursor))
		"key:previous","key:forward","key:up","key:down","key:nearby":
			var r=int(task.cursor)/3
			var i=int(task.cursor)%3
			var shift=-1 if id in ["key:previous","key:up"] else 1
			if id in ["key:up","key:down"]:r=posmod(r+shift,3)
			else:i=posmod(i+shift,3)
			task.cursor=r*3+i
		_:
			if id.begins_with("cell:"):paper_key(int(id.get_slice(":",1)))
			else:return false
	return true

func box_index(i):
	return Rect2(264+421*(i%3),180+float(int(i/3))*168,405,152)

func drag_calls(p,stage):
	if task.get("show",-1)>=0 or dialog():return
	if stage==0:
		calls_drag=int(press_id.get_slice(":",1)) if press_id.begins_with("cell:") else -1
		calls_to=-1
		dragged=false
		return
	if calls_drag<0:return
	if press_point.distance_to(p)>11.:dragged=true
	hold_at=p
	calls_to=-1
	var r=int(calls_drag/3)
	for j in 3:
		if box_index(r*3+j).has_point(p):calls_to=r*3+j
	if stage!=2:return
	if dragged:
		if calls_to>=0 and calls_to!=calls_drag:move_call(calls_drag,calls_to)
		else:task.pick=calls_drag
		press_id=""
	dragged=false
	calls_drag=-1
	calls_to=-1

func call_tile(i,ghost=false):
	var r=box_index(i)
	var config=book.data.calls
	var part=config.voices[int(i/3)]
	var s=part.pieces[int(task.layout[i])][0]
	var color=tint(part.color)
	var h=false if ghost else zone("cell:"+str(i),r)
	var chosen=(int(task.pick)==i) or (dragged and i==calls_to)
	var f=task.cursor==i
	var selected=dragged and calls_drag==i
	if selected and not ghost:
		slab(r,rgb(color,.2),color,3.,8.)
		return
	if ghost:
		r.position=hold_at-press_point+box_index(i).position
	var tilt=[5.,-8.,8.,-4.,8.,-6.,10.,-6.,6.][i]
	var hot0=chosen or h or ghost
	if h or ghost:r.position.y-=5.
	var shade=color if chosen or ghost else PAPER
	slab(Rect2(r.position+Vector2(5,7),r.size),INK,null,0.,tilt)
	slab(r,shade,color if h else INK,4.,tilt)
	var corner=r.position+Vector2(18,9)
	panel([corner,corner+Vector2(55,-.5),corner+Vector2(-5,16)],INK if chosen or ghost else color)
	block(s,r.grow_individual(-27,-20,-24,-13),25 if opt.font else 23,INK,2,1.32,false,true)
	if f and not ghost:
		var q=r.end-Vector2(18,14)
		rule(q-Vector2(52,0),q,RED,4.)
	if chosen or ghost:
		dot(r.position+Vector2(39,13),11,INK)
		dot(r.position+Vector2(39,12),7,RED)

func call_stage():
	var c=book.data.calls
	if task.show>=0:
		replay_view(c)
		return
	art("wood",FULL)
	slab(FULL,rgb(INK,.31))
	btitle(c.title,c.sub)
	for i in 3:
		var v=c.voices[i]
		var p=box_index(i)
		var q=box_index(i*3)
		var n=Rect2(56,q.position.y+5,177,138)
		port(v.key,n,-13,0)
		spot_title(c.header[i],Rect2(p.position.x+17,118,p.size.x-36,48),INK,GOLD,25)
		spot_title(cast[v.key].name+"  /  "+v.place,Rect2(43,q.end.y-39,196,42),INK,tint(v.color),20)
	for i in 9:call_tile(i)
	var pos=Rect2(49,703,1500,66)
	var msg=task.message
	if msg=="":msg=c.pick if task.pick>=0 or dragged else c.text
	slab(pos,INK,PAPER,2.,10.)
	label(msg,800,746,24,GOLD if task.message!="" else PAPER,2,.5,1430.)
	key_button("keep",c.skip,Rect2(52,788,337,75),PAPER,26)
	key_button("callTip",c.tip+"   {quote}",Rect2(445,788,363,75),MINT,25)
	key_button("startCall",c.play+"    {rehearse}",Rect2(943,788,609,75),GOLD,28)
	if dragged and calls_drag>=0:call_tile(calls_drag,true)

func replay_view(c):
	var col=int(task.show)
	art("line",FULL)
	slab(FULL,rgb(INK,.6))
	btitle(c.title,c.sub)
	if col==3:
		var fault_rule=c.check[int(task.reaction)]
		var voice=c.voices[int(int(fault_rule[0])/3)].key
		portrait(voice,Rect2(145,255,371,345),0,1)
		speech(fault_rule[2],Rect2(558,294,901,254),Vector2(365,457),letter_px(),PAPER)
		key_button("keep",c.skip,Rect2(164,746,395,79),PAPER,25)
		key_button("advance",c.retry,Rect2(806,746,589,79),GOLD,29)
		return
	spot_title(c.cols[col],Rect2(536,132,544,61),INK,GOLD,29)
	for i in 3:
		var v=c.voices[i]
		var x=56+504*i
		var part=v.pieces[int(task.layout[i*3+col])]
		var alpha=1. if i<=calls_sync or opt.motion else .50
		var r=Rect2(x+14,231,434,290)
		port(v.key,r,(i-1)*23,1,INK,6.,alpha)
		spot_title(cast[v.key].name,Rect2(x+115,491,222,55),INK,tint(v.color),25)
		slab(Rect2(x,570,464,132),PAPER,INK,5.,-12.)
		block(part[1],Rect2(x+26,579,411,110),letter_px()-1,INK,2,1.33,true,true)
	key_button("undo",c.retry,Rect2(54,779,339,71),PAPER,25)
	key_button("advance",c.continue if col<2 else c.show,Rect2(1036,774,509,75),GOLD,27)
	for i in 3:
		dot(Vector2(749+i*45,811),14.,INK)
		dot(Vector2(749+i*45,811),9.,GOLD if i==col else PAPER)
