extends "res://check/traces.gd"
# Vary visit order without teleporting or setting plot flags. Stop just before
# an irreversible scene. Keep the full-game routes in traces for the finale.
var weights={}
var reached={}
var earned={}
var visited={}
var cases=0
var rng=RandomNumberGenerator.new()
var run_modes={}
var exits=0

func audit():
	for id in a.g.spoken:reached[id]=true
	for id in a.g.clues:earned[id]=true
	for id in a.g.noticed:
		expect(not ("{" in a.remember(id) or "{" in a.remember(id,true)),"memory "+id)

func mark():
	super.mark()
	reached[a.g.talk]=true
	if a.g.get("spoken",[]).size()>1:reached[a.g.spoken[-2]]=true

func step_choice():
	var high=-9999.
	var choice=0
	for i in a.decisions.size():
		var option=a.decisions[i][1]
		var w=rng.randf_range(0.0,3.0)-float(weights.get(option,0))
		if option not in reached:w+=32.
		if option in ["showtime","take_table","take_radio","take_lift","take_screen","take_water"]:w-=8000.
		if w>high:
			high=w
			choice=i
	var best=a.decisions[choice][1]
	weights[best]=1+weights.get(best,0)
	a.advance(choice,true)

func action():
	if not good:return
	var k=run_modes.get(a.mode,0)
	run_modes[a.mode]=k+1
	match a.mode:
		"talk":
			if a.g.talk=="interrupt":
				exits+=1
				return
			mark()
			if not a.decisions.is_empty():step_choice()
			else:a.advance(-1,true)
		"matchstub":
			a.dock_ticket()
			a.stub_pick("join")
		"film":
			if k%6==4:a.case_pick("putback")
			else:
				a.select_shot(k%4)
				a.freeze_film()
		"tape":
			a.tape_scrub([545,812,1064][k%3])
			a.preview_tape()
			for j in 100:a.play_tape(.04)
			a.commit_tape()
		"lift":
			for piece in a.took_part.duplicate():a.add_ware(piece)
			for i in [[0,1],[2],[0,2]][k%3]:a.add_ware(i)
			a.commit_lift()
		"water":
			a.point_lens(a.LENS_SPOTS[k%4])
			a.water_tick(.8)
			a.commit_water()
		"cord":
			for j in 1+(k%6):a.tug_once()
			a.let_rope_go()
		"fold":
			a.g.other.creased=[k%2,1 if k%4>=2 else 0]
			a.crease_tick(1.)
			a.inspect_paper()
		"knocks":
			for i in k%4+1:a.knock_press("mute")
			for i in int(k/4)%4:a.knock_press("noisy")
			a.knock_press("ask")
		"cups":
			for j in 3:a.cup_select((j+k)%3 if k%3 else 2)
			a.cup_reply()
			a.reading_at=2
			a.cup_reply()
		"leave":
			a.move_carbon(k%4==3)
			a.leave_pick(["day","night","clear_name","day"][k%4])
			a.leave_pick("file_leave")
		_:
			expect(false,"free roam to "+a.mode)

func clear_scene():
	for i in 250:
		if not good or a.mode=="stage" or a.g.talk=="interrupt":
			audit()
			return
		action()
	expect(false,"loop in free roam")

func touch(k):
	if not good or a.mode!="stage":return
	var pts=a.active_points(a.g.room)
	if not pts.has(k):return
	visited[a.g.room+"."+k]=true
	var at=pts[k].area.get_center()
	a.start_walk("at."+k,at)
	for j in 620:
		if not good or a.mode!="stage" or a.target_x<0:break
		a.world_time(.013)
	if not expect(a.target_x<0,"arrive "+k):return
	clear_scene()
	cases+=1

func room():
	var list=[]
	for k in a.active_points(a.g.room):
		if not a.active_points(a.g.room)[k].event.begins_with("walk:"):
			list.append(k)
	for i in list.size():
		var idx=rng.randi_range(i,list.size()-1)
		var old=list[i]
		list[i]=list[idx]
		list[idx]=old
	for k in list:touch(k)
	for k in ["groom","bride","cook","lu","dir","coat"]:touch(k)
	if a.mode=="stage" and a.g.clues.size()>2:
		var cards=a.g.clues
		var fi=rng.randi_range(0,cards.size()-1)
		var sj=(fi+rng.randi_range(1,cards.size()-1))%cards.size()
		a.open_mind()
		a.focus_cards=[cards[fi],cards[sj]]
		a.update_link()
		a.mind_hit("accept")
		clear_scene()

func tour():
	fresh()
	speak()
	a.case_pick("mic."+str(variant%4))
	speak(["refund","cash_back"])
	a.case_pick("angle."+str(variant%3))
	speak(["guest_invite","guest_yesterday"])
	if not expect(a.mode=="ticket","torn"):return
	a.alias_box.text="第七位不速之客啊"
	a.commit_alias(variant%2)
	a.tear_rest()
	a.seal_ticket()
	speak()
	if variant%4==1:touch("curtain")
	if variant%4==2:touch("groom")
	if variant%4==3:touch("guest")
	for cycle in 2:
		if cycle==0 and variant%2==0:room()
		if variant%3:
			touch("galley_gate")
			room()
			touch("hall_gate")
		touch("deck_gate")
		room()
		touch("sound_gate")
		room()
		touch("deck_gate")
		touch("hall_gate")
		if not variant%3:
			touch("galley_gate")
			room()
			touch("hall_gate")
		room()
		if not good or a.mode!="stage":return
		roll("tour")
		for key in ["groom","bride"]:touch(key)
	audit()

func run(ctx,_request):
	rng.seed=176201
	await super.run(ctx,"traces-all")
	if not good:return
	for i in range(40):
		variant=i+90
		tour()
		if not good:return
		if i%4==0:await a.get_tree().process_frame
	for k in scenes:reached[k]=true
	var missed=[]
	for k in a.nodes:
		if k not in reached:missed.append(k)
	print("ROAM visited=",visited.size()," visits=",cases," cards=",earned.size()," scenes=",reached.size(),"/",a.nodes.size()," tools=",run_modes)
	print("UNVISITED ",missed)
	expect(missed.is_empty(),"Unvisited scenes "+str(missed))
