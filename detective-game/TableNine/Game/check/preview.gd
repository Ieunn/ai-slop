extends RefCounted
# A spoiler-light cut of the running game, produced with Godot Movie Maker at 30 fps.
var a
var tr
var frames=0
var fps=30.0
var fast=false

func pause_for(n):
	var count=roundi(n*fps)
	for i in range(count):
		await a.get_tree().process_frame
		frames+=1

func location(id):
	for pair in a.regions:
		if pair[0]==id:
			return pair[1].get_center()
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
	await tr.snap(id)

func run(ctx,request):
	tr=ctx
	a=ctx.game
	a.simulation_saves=true
	fast=request=="preview-check"
	a.end_instant=false
	a.quality={"sound":0.86,"score":0.78,"font":1,"motion":true,"full":false,"hints":false,"pace":true}
	a.g.flags.clear()
	a.seen_slots.clear()
	a.pad_help=false
	a.modal=""
	a.cursor=Vector2(-200,-110)
	a.tick=0
	a.mode="title"
	a.quiet=fast
	a.cut=.19
	await pause_for(.69)
	await shot("01-cover")
	await pause_for(1.36)
	await press("main.new")
	await press("lesson.trick")
	await press("habit.nose")
	await press("habit.soft")
	await pause_for(.43)
	await shot("02-character")
	await pause_for(1.18)
	await press("aboard")
	await pause_for(1.15)
	await shot("03-line")
	await slide(Vector2(837,707),Vector2(865,205),1.08)
	await pause_for(1.66)
	if a.mode!="talk":tr.failed+=1
	await shot("04-bride")
	await pause_for(1.55)
	advance_silently()
	await pause_for(1.48)
	advance_silently()
	await pause_for(2.39)
	cut_to("",["grip"])
	await pause_for(.5)
	await shot("05-deck")
	await pause_for(.53)
	await toward("coat")
	await pause_for(1.42)
	await shot("06-talk")
	advance_silently()
	await pause_for(1.45)
	cut_to("",["guess_name"])
	await pause_for(.3)
	await press("hud.mind")
	await pause_for(.54)
	await slide(location("card.double"),location("card.spoon"),.91)
	await pause_for(.58)
	await shot("07-thought")
	await pause_for(1.66)
	await press("accept")
	cut_to()
	await pause_for(.38)
	await toward("hall_gate")
	await pause_for(1.5)
	advance_silently()
	await pause_for(2.71)
	cut_to()
	await pause_for(.6)
	await shot("08-banquet")
	await toward("fish")
	await pause_for(.44)
	await shot("09-fish")
	a.cursor=a.HUB+Vector2(200,1)
	a.pointer_down(a.cursor)
	for n in range(45):
		var alpha=smoothstep(0.0,1.0,float(n+1)/45.0)
		a.cursor=a.HUB+Vector2.from_angle(-PI*alpha)*208
		await pause_for(1/fps)
	a.pointer_up(a.cursor)
	await pause_for(.55)
	await press("seat.1")
	await pause_for(.82)
	await press("serve")
	await pause_for(2.13)
	cut_to("take_holiday",["take_holiday"])
	await pause_for(1.30)
	await shot("10-goodbye")
	cut_to("trace",["palm_script"])
	await pause_for(2.82)
	await shot("11-wife")
	cut_to()
	await pause_for(.4)
	await toward("cups")
	cut_to("",["bet_cups"])
	await pause_for(.64)
	await press("cup.2")
	await pause_for(.59)
	await press("cup.0")
	await pause_for(.49)
	await press("cup.1")
	await pause_for(.78)
	await shot("12-wager")
	await press("reveal_cup")
	await pause_for(.78)
	await press("reveal_cup")
	cut_to()
	await pause_for(.26)
	await toward("deck_gate")
	cut_to()
	await pause_for(.27)
	await toward("sea_line")
	cut_to("",["look_water"])
	await pause_for(.6)
	await slide(Vector2(637,530),Vector2(778,352),1.03)
	await pause_for(.61)
	await shot("13-sea")
	await pause_for(1.36)
	a.mode="title"
	a.cut=.23
	a.track=""
	a.cursor=Vector2(-70,-30)
	await pause_for(1.62)
	for n in range(15):
		a.cut=(n+1)*0.015+0.04
		a.quality.score*=0.75
		a.quality.sound*=0.75
		await pause_for(1/fps)
	a.stop_voices()
	a.cut=1.0
	await pause_for(.18)
	print("TEASER ",frames," frames, ",float(frames)/fps," seconds, failures ",ctx.failed)
