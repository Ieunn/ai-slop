extends RefCounted
# A spoiler-light cut of the running game, produced with Godot Movie Maker at 30 fps.
var a
var tr
var frames=0
var fps=30.0
var fast=false

func pause_for(n):
	var count=maxi(1,roundi(n*fps*(.23 if fast and n>.45 else 1.)))
	for i in range(count):
		await a.get_tree().process_frame
		frames+=1

func location(id):
	for pair in a.regions:
		if pair[0]==id:
			var cell=pair[1]
			for uv in [Vector2(.5,.5),Vector2(.2,.4),Vector2(.8,.7),Vector2(.6,.27)]:
				var p=cell.position+cell.size*uv
				if a.touched(p)==id:return p
			return cell.get_center()
	printerr("Missing input ",id," in ",a.mode," / ",a.modal)
	tr.failed+=1
	return Vector2(-50,-50)

func point(id):
	a.cursor=location(id)
	await pause_for(0.23)

func press(id):
	await point(id)
	a.pointer_down(a.cursor)
	await pause_for(0.08)
	a.pointer_up(a.cursor)
	a.cursor=Vector2(-20,-30)
	await pause_for(0.13)

func slide(src,dst,duration):
	var start=src
	a.cursor=src
	a.pointer_down(src)
	var n=roundi(duration*fps)
	for i in range(n):
		a.cursor=start.lerp(dst,smoothstep(0,1,float(i+1)/n))
		await pause_for(1.0/fps)
	a.pointer_up(dst)
	a.cursor=Vector2(-75,-61)

func toward(id):
	await press("at."+id)
	var limit=0
	while a.mode=="stage" and a.target_x>=0 and limit<5*fps:
		await pause_for(1.0/fps)
		limit+=1
	await pause_for(.32)

func advance_silently(preferred=[]):
	if a.decisions.is_empty():
		a.advance(-1,true)
		return
	for dest in preferred:
		for i in range(a.decisions.size()):
			if a.decisions[i][1]==dest:
				a.advance(i,true)
				return
	a.advance(0,true)

func cut_to(node="",preferred=[]):
	var hold=a.quiet
	a.quiet=true
	for i in range(95):
		if a.mode!="talk" or (a.g.talk==node and node!=""):
			break
		advance_silently(preferred)
	a.quiet=hold
	a.cursor=Vector2(-70,-15)
	a.cut=.20

func shot(id):
	if not fast:return
	await tr.snap(id)

func at_mode(expected):
	if a.mode==expected:return true
	printerr("PREVIEW expected ",expected,", got ",a.mode,"/",a.g.talk)
	tr.failed+=1
	return false

func tell(to="",preferred=[]):
	var i=0
	while a.mode=="talk" and (to.is_empty() or a.g.talk!=to) and i<90:
		i+=1
		var n=a.says.body.length()
		if not a.decisions.is_empty():n+=38
		print("LINE ",frames," ",a.g.talk," ",a.g.index," ",a.says.id," ",n)
		await pause_for(maxf(1.10,.58+n/10.5))
		if fast and i in [1,4,7,13,16]:await shot(a.g.talk+str(i))
		advance_silently(preferred)
		if a.mode=="talk":await pause_for(.07)
	if i==90:tr.failed+=1

func run(ctx,request):
	tr=ctx
	a=ctx.game
	a.simulation_saves=true
	fast=request=="preview-check"
	a.end_instant=false
	a.quality={"sound":0.79,"score":0.74,"font":1,"motion":true,"full":false,"hints":false,"pace":true}
	a.g.flags.clear()
	a.seen_slots.clear()
	a.pad_help=false
	a.modal=""
	a.cursor=Vector2(-200,-110)
	a.tick=0
	a.mode="title"
	a.quiet=fast
	a.cut=.19
	await pause_for(1.56)
	await shot("01-cover")
	await press("main.new")
	await press("lesson.trick")
	await press("habit.nose")
	await press("habit.soft")
	await pause_for(.52)
	await shot("02-character")
	await pause_for(1.35)
	await press("aboard")
	if not at_mode("talk"):return
	await tell()
	if not at_mode("mic"):return
	await pause_for(1.42)
	await shot("03-microphone")
	await slide(location("mic.hand"),location("mic.0"),.79)
	if not at_mode("talk"):return
	await tell()
	if not at_mode("angle"):return
	await pause_for(1.26)
	await shot("04-choose")
	await slide(Vector2(622,103),Vector2(266,86),.91)
	if not at_mode("talk"):return
	await tell("cut_house")
	await tell("wedding_invite",["guest_yesterday"])
	await tell()
	if not at_mode("ticket"):return
	await pause_for(.7)
	await press("field")
	a.alias_box.text="常"
	a.alias_box.caret_column=1
	await pause_for(.23)
	a.alias_box.text="常乐"
	a.alias_box.caret_column=2
	await pause_for(.68)
	await press("hush")
	await pause_for(.58)
	await slide(Vector2(890,220),Vector2(930,413),.55)
	await slide(Vector2(930,411),Vector2(877,653),.65)
	await pause_for(.64)
	await shot("05-ticket")
	await press("give")
	await pause_for(2.4)
	cut_to()
	if not at_mode("stage"):return
	await pause_for(.83)
	await shot("06-foyer")
	await toward("guest")
	if not at_mode("talk"):return
	await pause_for(1.5)
	cut_to("open_guest",["book_snatch"])
	await tell("read_test",["read_test"])
	cut_to()
	if not at_mode("matchstub"):return
	await pause_for(.74)
	var stub=location("stub")
	await slide(stub,stub-a.ticket_gap,1.23)
	await pause_for(1.07)
	await shot("07-joined")
	await press("join")
	if not at_mode("talk"):return
	await tell("see_me",["see_me"])
	cut_to()
	if not at_mode("stage"):return
	await pause_for(.52)
	await press("hud.mind")
	await pause_for(.77)
	await press("card.stub")
	await pause_for(.73)
	await press("card.receipt")
	await pause_for(2.21)
	await shot("08-memory")
	await press("back")
	await pause_for(.55)
	await toward("silver")
	cut_to()
	if not at_mode("film"):return
	await pause_for(.82)
	await slide(location("view.0"),location("view.1"),1.23)
	await pause_for(1.56)
	await shot("09-pot")
	print("PREVIEW ",frames," frames, ",frames/fps," seconds, issues=",tr.failed)
