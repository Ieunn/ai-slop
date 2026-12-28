extends RefCounted

var a
var tr
var run_number=0
var lens=0
var voice=0
var paths=0
var views={}
var endings={}
var branches={}
var spoken={}
var hit={}
var response={}
var msg={}
var f_seen={}
var pick=0
var jump=[]
var act_log=[]
var card_cases=0
var steps=0
var result_log=[]
var preserve=false
var story_out=""
var mark_frames=0
var overflows={}
var errors=0
var full_check=false
var enabled_side=false
var picked={}
var visited={}
var reached_items={}
var knifework={}
var days_seen={}
var builds={}
var branch_targets={}

func fail(reason):
	errors+=1
	if errors<14:
		print("FAIL ",run_number," ",a.mode," ",a.g.talk,":",a.g.index," ",reason)
	tr.failed+=1

func expect(yes,reason):
	if not yes:
		fail(reason)
	return yes

func tag():
	return a.g.talk+"+"+str(a.g.index)

func observe():
	if not a.mode=="talk":
		return
	if not expect(not a.says.is_empty(),"blank speech"):
		return
	spoken[a.g.talk]=1
	views[tag()]=1
	steps+=1
	if preserve:
		result_log.append(a.actor(a.says.id)+" "+a.says.body)
	if "{" in a.says.body or "}" in a.says.body:
		fail("tag remains "+a.says.body)
	if not a.decisions.is_empty():
		for d in a.decisions:
			var k=tag()+":"+d[1]
			branches[k]=1
			if d[1] not in a.nodes:
				fail("no jump "+str(d))
	var signkey=tag()+a.says.body+str(a.decisions)
	if not signkey in msg:
		msg[signkey]=1
		caption_bounds()

func caption_bounds():
	var body=a.says.body
	var items=a.decisions
	for f in range(3):
		var fs=[25,28,32][f]
		var os=[23,25,28][f]
		var lines=a.lines_for(body,553,fs)
		var choices=0.0
		for row in items:
			choices+=maxf(60.0,a.lines_for(row[0],523,os,a.heavy).size()*(os*1.36)+23)
		var body_h=lines.size()*roundf(fs*1.52)
		var total=body_h+choices+118
		var title=clampf(442-total*0.42,101,319)
		if title+total>850:
			title=maxf(64,850-total)
		if title+total>877:
			if tag() not in overflows:
				print("CLIP ",tag()," ",fs," y=",title+total," ",body)
				overflows[tag()]=1
				fail("overflow")
		for line in lines:
			if a.tw(line,fs)>615:
				fail("width "+line)

func next_step(plan=[]):
	if not expect(a.mode=="talk" and not a.says.is_empty(),"talk expected"):
		return
	observe()
	if a.decisions.is_empty():
		a.advance(-1,true)
		return
	var which=-1
	for target in plan:
		for i in range(a.decisions.size()):
			if a.decisions[i][1]==target:
				which=i
				break
		if which>=0:
			break
	if which<0:
		which=(pick+run_number)%a.decisions.size()
	pick+=1
	var item=a.decisions[which]
	picked[a.g.talk+"|"+item[1]]=1
	var key=tag()+":"+item[1]
	hit[key]=1
	if preserve:
		result_log.append("→ "+item[0]+"\n")
	act_log.append(item[1])
	a.advance(which,true)

func read(plan=[],arrive="",first=""):
	var guard=0
	while a.mode=="talk" and guard<180:
		if first!="" and a.g.talk==first:
			break
		next_step(plan)
		guard+=1
		if a.says.is_empty() and a.mode=="talk":
			break
	if guard>=180:
		fail("loop "+str(act_log))
	if arrive!="" and a.mode!=arrive:
		fail("expected "+arrive+" at "+str(plan)+" history "+str(act_log))

func go(id,slow=false):
	if not expect(a.mode=="stage","cannot walk to "+id):
		return
	var hot=a.active_points(a.g.room)
	if not expect(hot.has(id),"no hotspot "+id+" in "+a.g.room):
		return
	if slow:
		a.start_walk("at."+id,hot[id].area.get_center())
		var guard=0
		while a.mode=="stage" and a.target_x>=0 and guard<650:
			a.world_time(1./85)
			guard+=1
		if guard>=650:
			fail("walk never ended "+id)
	else:
		a.fire(hot[id].event)

func route_to(r,slow=false):
	if a.g.room==r:
		return
	var order=["sound","deck","hall","galley"]
	for k in range(4):
		var n=order.find(a.g.room)
		var j=order.find(r)
		if n==j:
			return
		var target=order[n+signi(j-n)]
		go(target+"_gate",slow)
		read([],"stage")
		if not expect(a.g.room==target,"wrong room after door"):
			return

func visit(id,targets=[]):
	if errors or a.mode!="stage":return
	go(id)
	if errors:return
	var plan=targets.duplicate()
	plan.append("stop")
	read(plan,"stage")

func at_the_party():
	var r=run_number
	var decline=r%11==0
	if r==10:
		visit("bride")
		visit("bride")
		visit("bride")
		expect(a.flag("let_breathe"),"missed the reunion with Tang")
	if decline:visit("bride")
	if decline:visit("guest")
	for j in range(4):
		visit("bride",[["slap","lie_bride","give_badge"][r%3],["boy","two_boys"][r%2],["remove_flower","earring","left_shoes"][int(r/3)%3],["pull_knot","wet_shoe","paper_shoe"][r%3],"left_shoes"])
	for j in range(3):
		visit("groom",[["show_sole","why_sole","swap_sole"][r%3],["groom_trick","groom_share","groom_ticket","groom_stall"][r%4],"groom_ticket"])
	visit("tea")
	visit("guest",[["sign_new","sign_self","cash"][r%3]])
	visit("guest")
	visit("chair",["empty",["empty_again","shrimp","stowaway"][r%3]])
	visit("chair",[] if r%2==1 else ["empty_again"])
	visit("sea")
	visit("fish",[] if decline else [["fish_lesson","fish_third"][r%2]])
	visit("fish")
	route_to("deck")
	visit("ship")
	visit("planks")
	if decline:visit("coat")
	visit("coat",[["check_boot","get_name","coat_swim"][r%3]])
	visit("rescue")
	visit("rescue")
	visit("sea_line")
	route_to("sound")
	visit("bag")
	visit("mix")
	visit("mix")
	visit("monitor",[["watch_yellow","watch_self","watch_feet","watch_time"][r%4]])
	for j in range(6):
		visit("lu",[["dog","turn_down","ear_memory"][r%3],["borrow_line","wait_father"][r%2],["hear_dir","hear_bride","hear_mine"][j%3]])
	visit("lu")
	if decline:visit("spool")
	else:visit("lu",["listen_reel"])
	visit("phone")
	route_to("deck")
	for j in range(3):
		visit("dir",[] if r%3==1 else ["caught_director",["do_groom","plot"][r%2],["her_page","help_dir"][int(r/2)%2]])
	route_to("galley")
	visit("bell")
	visit("windows",["sing"])
	for j in range(5):
		visit("cook",["cake",["more_cake","half_cake"][r%2],"help_cook","chef_lift"])
	visit("cook")
	visit("cook",["soup"])
	visit("cook",["chef_lift","open_lift"])
	visit("pot")
	visit("pot")
	visit("cloth")
	visit("cloth",["pocket"])
	visit("cloth",["pocket"])
	visit("cloth",["untie"])
	visit("knife")
	visit("knife")
	visit("coat",["check_boot"])
	route_to("hall")
	visit("bride")
	# Carry an idea back to the world only after earning both actual cards.
	try_association("fish","red","hall","tea")
	if r%2==1:try_association("kettle","fish","hall","guest")
	try_association("ink","ticket","hall","groom")
	try_association("ankle","fish","hall","groom")
	try_association("sole","yellow","deck","planks",["own_hair" if r%2 else "heel_down"])
	try_association("pot","yellow","galley","cook")
	try_association("line","still","galley","windows")
	try_association("spoon","line","hall","bride")
	explore_cards("spoon","double")
	route_to("hall")
	visit("bride",["pick_bone" if r%2 else "under_tongue"])
	if not a.flag("coin_played"):visit("chair")

func try_association(first,second,room,id,plan=[]):
	if first not in a.g.clues or second not in a.g.clues:return
	explore_cards(first,second)
	route_to(room)
	visit(id,plan)
	var k=a.piles.tests[a.pair_key(first,second)]
	expect(a.flag("asked_"+k),"unavailable idea "+first+" "+second)

func after_call(id):
	try_association("blade","knife","galley","knife")
	try_association("knife","match","galley","cook")
	try_association("ear","order","sound","mix")
	try_association("fish","lip","sound","monitor")
	try_association("name","yellow","galley","cook")
	if run_number%2==0:try_association("roster","yellow","hall","guest")
	route_to("hall")
	visit("bride")
	visit("groom")
	visit("sea")
	route_to("galley")
	visit("cook")
	if id=="water":visit("windows",["chef_window"])
	if id=="lift":
		visit("cage",["bell"])
		visit("cage")
	route_to("deck")
	visit("planks")
	visit("dir")
	visit("dir",["cough"])
	if id=="water":
		visit("sea_line",["dive_decide"])
		visit("sea_line")
	route_to("sound")
	visit("lu")
	visit("monitor")
	if id=="tape":
		visit("spool",["landline","screen_offer"])
		visit("spool")

func chapter_one(work,h1,h2,fish,slow=false):
	act_log.clear()
	a.begin_cast()
	a.cast_pick("lesson."+work)
	a.cast_pick("habit."+h1)
	a.cast_pick("habit."+h2)
	a.cast_pick("aboard")
	if not expect(a.mode=="rope" and a.g.lesson==work and a.g.habits==[h1,h2],"casting"):
		return
	a.pull_once()
	a.held=true
	for k in range(138):
		if a.mode=="rope":
			a.rope_update(.016)
	if not expect(a.mode=="talk" and a.g.talk=="rescue","rope did not start rescue"):
		return
	a.held=false
	read([],"stage")
	if enabled_side:
		visit("coat",[["pay","fake_old","guess_name"][run_number%3]])
		visit("coat")
		visit("bride",[] if run_number%2==0 else ["bride_stunt"])
		visit("bride")
		visit("sound_gate")
		visit("sea_line")
		visit("planks")
	if run_number%4==1 and not slow:
		go("coat")
		read(["guess_name"],"stage")
	if run_number%5==0 and not slow:
		go("bride")
		read(["bride_dare"],"stage")
	go("hall_gate",slow)
	read([],"stage")
	if enabled_side:
		for id in ["bride","groom","coat","lamp","galley_gate"]:
			visit(id)
	go("fish",slow)
	if not expect(a.mode=="turn","cannot turn"):
		return
	if fish=="cook":
		a.dispatch("away")
	else:
		a.dispatch("seat."+str(a.TABLE_SEATS.find(fish)))
	a.dispatch("serve")
	read(["palm_script"] if enabled_side and run_number%2==0 else [],"stage")
	expect(a.g.flags.has("fish_"+fish) and a.g.lost==fish and a.g.act==2,"seat consequences missing")

func probe_test(id,index,math=true,slow=false):
	var scene={"water":"deck","tape":"sound","lift":"galley"}[id]
	route_to(scene,slow)
	go({"water":"sea_line","tape":"spool","lift":"cage"}[id],slow)
	read(["look_water","use_tape","use_lift"],id)
	if a.mode!=id:
		return
	if id=="tape":
		a.tape_scrub([420,805,1048][index])
		a.dispatch("preview")
		for k in range(165):
			a.play_tape(0.016)
		expect(a.sample_no==index,"reel mismatch "+str(index))
		a.dispatch("keep")
	elif id=="water":
		a.point_lens(a.LENS_SPOTS[index])
		a.water_tick(1.0)
		expect(a.look_now==index,"lens mismatch "+str(index))
		a.dispatch("tug")
	elif id=="lift":
		if index==0:
			a.add_ware(0)
		elif index==1:
			a.add_ware(2)
		else:
			a.add_ware(0)
			a.add_ware(2)
		expect(a.lift_result()==index,"lift mismatch")
		a.dispatch("release")
	var prefs=["lend","decline","switch","bargain","echo_name","tie"]
	var plan=["arithmetic" if math else "skip_math",prefs[posmod(run_number,prefs.size())],"echo_name","tie","switch"]
	if enabled_side:
		plan.push_front(["wisecrack","id_her","location","stab"][run_number%4])
		if run_number%3==0:plan.push_front("broken_math")
	read(plan)
	if a.mode=="knocks":
		for n in range(run_number%4 if full_check else 1):
			a.knock_press("mute")
		for n in range(2):
			a.knock_press("noisy")
		a.knock_press("ask")
		read([],"stage")
	if not expect(a.mode=="stage" and a.g.proof.has(id) and a.g.fields[id]==index,"probe not confirmed "+id+" "+str(index)):
		return
	expect(a.flag("coat_left"),"did not see knife scene")

func end_episode(route,which,folds,slow=false):
	if route=="screen":
		route_to("sound",slow)
		go("monitor",slow)
		read(["darkroom" if which==0 else "mute_room","who_cut"],"fold")
	else:
		route_to({"tape":"sound","lift":"galley","water":"deck"}[route],slow)
		go({"tape":"phone","lift":"bell","water":"diving"}[route],slow)
		read([{"water":"take_water","tape":"take_radio","lift":"take_lift"}[route]],{"tape":"splice","lift":"cross","water":"returning"}[route])
		if not a.mode in ["splice","cross","returning"]:
			return
		a.dispatch("tip."+str(which))
		a.dispatch("do_test")
		read([],"fold")
	if not expect(a.mode=="fold","no slip"):
		return
	for i in [0,1]:
		if (folds & (1<<i)):
			a.press_paper(i,Vector2.ZERO)
			a.release_paper(Vector2.ZERO)
			a.crease_tick(.5)
	if slow:
		read_back("paper")
	a.dispatch("hold_light")
	read(["day_off"] if full_check and run_number%5 in [1,2] else [])
	if a.mode=="leave":
		var mark=run_number%4
		if mark==1:a.move_carbon(false)
		if mark>0:a.leave_pick("night" if mark==2 else "day")
		if mark not in days_seen:read_back("leave")
		expect(a.leave_mask()==mark,"wrong carbon copy")
		a.leave_pick("file_leave")
		days_seen[mark]=1
		read([],"finish")
	expect(a.mode=="finish","episode not completed")
	var want=route+"_"+["a","b","c"][which]
	var f=["plain","left","right","both"][folds]
	if expect(a.g.ending==want and a.g.foil==f and a.g.act==4,"wrong ending "+a.g.ending+" expected "+want+" "+f):
		for key in a.g.spoken:visited[key]=1
		for key in a.g.clues:reached_items[key]=1
		knifework[a.g.hand]=1
		builds[a.g.lesson+"|"+str(a.g.habits)+"|"+a.g.lost]=1
		endings[want]=int(endings.get(want,0))+1
		f_seen[a.g.foil]=1
		response[a.g.witness]=1
		paths+=1

func read_back(label):
	var hold=a.simulation_saves
	a.simulation_saves=false
	var old_mode=a.mode
	var old_node=a.g.talk
	var old_index=a.g.index
	var old_speech=a.says.get("body","")
	var old_flags=a.g.flags.duplicate()
	var old_log=a.g.log.size()
	var old_pin=a.g.pin.duplicate()
	var old_lesson=a.g.lesson
	var ok=a.save_to(2)
	if expect(ok,"save error "+label):
		a.init_state()
		a.seen_slots.clear()
		a.read_slots()
		a.restore(2)
		expect(a.mode==old_mode and a.g.talk==old_node and a.g.index==old_index and a.g.lesson==old_lesson,"load fail "+label)
		if old_mode=="talk":
			expect(a.says.get("body","")==old_speech,"moved speech "+label)
		expect(a.g.flags==old_flags and a.g.log.size()==old_log and a.g.pin==old_pin,"load state "+label)
	a.simulation_saves=hold

func explore_cards(first,second):
	var k=a.recommend(first,second)
	a.open_mind()
	a.focus_cards=[first,second]
	a.update_link()
	a.mind_hit("accept")
	expect(a.g.stance==k[0] and a.g.pin==[first,second],"pair lost")
	read([],"stage")

func guest_trial(which):
	var k=int(which/27)
	var pair=[["spoon","double"],["spoon","line"],["line","double"],["line","fish"]][k]
	explore_cards(pair[0],pair[1])
	var kind=["sea","kin","show","work"][k]
	expect(a.g.stance==kind,"unexpected chair guest")
	go("cups",which%10==0)
	read(["bet_cups"],"cups")
	if a.mode!="cups":return
	var settings=[which%3,int(which/3)%3,int(which/9)%3]
	for i in range(3):
		a.cup_select(settings[i])
		if i==1:
			a.cup_change(0)
			a.cup_select(settings[0])
			expect(a.g.experiment.step==2,"correction skipped a mark")
		if i==0 and which==4:read_back("cup choice")
	expect(a.g.experiment.step==3 and a.g.experiment.marks==settings,"mark lost")
	a.cup_reply()
	if which%27==11:read_back("cup reply")
	var expected=settings[[0,0,2,1][k]]
	expect(a.g.experiment.reply==expected and (a.flag("coin_clear")==(settings.count(expected)==1)),"wrong channel")
	a.reading_at=2.0
	a.cup_reply()
	read([],"stage")
	expect(a.flag("cup_witness")==(settings.count(expected)==1),"ambiguous response presented as proof")
	expect(a.active_points("hall").has("cups")==false,"duplicate guest")

func one_path(fish,work,h1,h2,id,i,j,m,collect=false):
	chapter_one(work,h1,h2,fish,collect)
	if a.mode!="stage":
		return
	if collect:
		read_back("hall")
		go("groom",true)
		if a.mode=="talk":
			read_back("speaking")
			read([],"stage")
		go("guest",true)
		read(["sign_self"],"stage")
	explore_cards("spoon","line" if run_number%3 else "double")
	if full_check and run_number<108:
		guest_trial(run_number)
	if enabled_side:
		at_the_party()
	if collect:
		read_back("mind")
	probe_test(id,i,run_number%7!=5,collect)
	if a.mode!="stage":
		return
	if enabled_side:after_call(id)
	if collect:
		for q in ["tape","water","lift"]:
			if q not in a.g.proof:
				probe_test(q,0,true,true)
		read_back("third clue")
	if run_number%2:
		explore_cards("knife","phone")
	end_episode(id,j,m,collect)
	if collect:
		read_back("end")
		expect(a.g.has("reserve"),"missing memory point")
		a.dispatch("rewind")
		expect(a.mode=="talk" and a.g.act==2 and a.decisions.size()>=2 and not a.g.has("reserve"),"bad branch restore")

func instrument_slots():
	# Check that switching slots mid-investigation does not leak old prop state.
	var held=a.simulation_saves
	a.simulation_saves=false
	tr.ready_state()
	a.setup_probe("lift")
	a.add_ware(2)
	expect(a.save_to(3),"lift save")
	tr.ready_state()
	a.setup_probe("tape")
	a.tape_scrub(920)
	expect(a.save_to(1),"tape save")
	a.read_slots()
	a.restore(3)
	expect(a.mode=="lift" and a.took_part==[2],"missing dish")
	a.add_ware(0)
	a.restore(1)
	expect(a.mode=="tape" and absf(a.shift-118./1932.)<0.0001,"lost slider")
	a.leave_probe()
	a.setup_probe("lift")
	expect(a.took_part.is_empty(),"dish leaked to a different game")
	a.leave_probe()
	a.setup_probe("water")
	a.point_lens(Vector2(441,360))
	expect(a.save_to(3),"water save")
	expect(a.write_cfg("story3.json",{"v":a.SAVE_VERSION,"flags":{}}),"simulated damaged save")
	a.read_slots()
	a.restore(3)
	expect(a.mode=="water" and a.lens_to==Vector2(441,360),"backup slot failed")
	a.save_to(3)
	a.simulation_saves=held
	print("SLOT BOUNDARIES dish / tape / water and previous save")

func exercise_visits():
	var runs=0
	for key in a.piles.tests:
		var types=key.split("+")
		var test=a.piles.tests[key]
		var rule=a.piles.visits[test]
		for event in rule.at:
			tr.ready_state()
			a.g.clues=[types[0],types[1]]
			a.g.act=1 if event in ["give_coat","deck_bride"] else 2
			a.g.flags.coat_left=test=="lens" or event=="prints"
			a.g.pin=[types[0],types[1]]
			a.g.stance=a.recommend(types[0],types[1])[0]
			a.g.why=a.recommend(types[0],types[1])[1]
			var stage=""
			var point=""
			for room in a.room_data:
				a.g.room=room
				var active=a.active_points(room)
				for id in active:
					if active[id].event==event:
						stage=room
						point=id
			if not expect(not point.is_empty(),"no target "+event):continue
			a.g.room=stage
			go(point)
			expect(a.g.talk=="ask_"+test,"pin "+key+" skipped at "+event)
			read([],"stage")
			expect(a.flag("asked_"+test) and a.follow_pin(event)=="","repeat "+test)
			expect(a.g.clues.size()==3,"no trace for "+test)
			runs+=1
	print("FOLLOW-UP VISITS ",runs," in ",a.piles.visits.size()," scenes / ",a.piles.tests.size()," pairs")

func contexts():
	var all_nodes=a.nodes.keys()
	for round_nr in range(6):
		if tr.failed>24:
			return
		tr.ready_state()
		a.g.lesson=a.traits.lesson.keys()[round_nr%3]
		a.g.habits=[a.traits.habits.keys()[round_nr%5],a.traits.habits.keys()[(round_nr+2)%5]]
		a.g.act=2
		a.g.lost=["groom","bride","you","coat","cook","groom"][round_nr]
		a.g.main="tape_b"
		a.g.route=["water","lift","tape","screen"][round_nr%4]
		a.g.stance=["","kin","work","show","sea",""][round_nr]
		a.g.flags.coat_left=true
		a.g.flags.dinner_call=true
		a.g.flags.interference=true
		a.g.flags.last_knock=true
		a.g.other.silent=1
		a.g.other.ring=2
		a.g.pin=["spoon","ear"]
		if round_nr>=3:
			a.g.clues=a.memory.keys()
			a.g.proof=["tape","water","lift"]
		var base=a.g.duplicate(true)
		for u in all_nodes:
			if tr.failed>24: return
			a.g=base.duplicate(true)
			a.mode="stage"
			a.modal=""
			a.talk(u,"stage")
			read()

func run(ctx,request):
	tr=ctx
	a=ctx.game
	full_check=request=="traces-all"
	preserve=request.begins_with("traces-story")
	a.simulation_saves=true
	a.end_instant=true
	var faces=["groom","bride","coat","you","cook"]
	var lessons=a.traits.lesson.keys()
	var moods=a.traits.habits.keys()
	var routes=["water","tape","lift"]
	var total=300 if full_check else (1 if preserve else 18)
	if preserve:
		var v=int(request.get_slice("-",2))
		run_number=v
	for n in range(total):
		a.warnings.clear()
		if errors>12:break
		if not preserve:run_number=n
		var id=routes[posmod(run_number,3)]
		var m=run_number
		var h=m%5
		var h2=posmod(m+1+int(m/5)%4,5)
		var work=lessons[int(m/20)%3]
		enabled_side=full_check and n%7 in [1,3]
		one_path(faces[(m+int(m/60))%5],work,moods[h],moods[h2],id,int(m/3)%(4 if id=="water" else 3),int(m/9)%3,int(m/15)%4,n==0 or (n==80 and full_check))
		if n%20==1:
			await a.get_tree().process_frame
	if not preserve and errors<=6:
		enabled_side=false
		for w in range(2):
			run_number=321+2*w
			chapter_one("trick","soft","guard","groom")
			probe_test("lift",2,true)
			if a.mode=="stage":end_episode("screen",w,w+1)
		for x in a.memory:
			for y in a.memory:
				if x!=y:
					var res=a.recommend(x,y)
					expect(res.size()==2 and a.recommend(y,x)==res,"card asymmetry "+x+" "+y)
					card_cases+=1
		if full_check:
			for k in a.nodes:
				for row in a.nodes[k]:
					if row[0]=="choice":branch_targets[k+"|"+row[3]]=1
			print("NATURAL ",visited.size(),"/",a.nodes.size()," nodes, ",picked.size(),"/",branch_targets.size()," choices, ",reached_items.size()," cards, ",knifework.size()," knife responses, ",builds.size()," cast/table combinations")
			print("UNCOVERED ",a.nodes.keys().filter(func(k): return not k in visited))
			print("TIME OFF ",days_seen.keys())
			print("UNTRIED ",branch_targets.keys().filter(func(k):return not k in picked))
			expect(visited.size()==a.nodes.size() and picked.size()==branch_targets.size(),"unreached story content")
			expect(reached_items.size()==a.memory.size() and builds.size()==300,"missing clue or background")
			expect(days_seen.size()==4 and endings.size()==11 and response.size()==7 and knifework.size()==6,"missed interventions")
			exercise_visits()
			instrument_slots()
			contexts()
			print("TRIAL CONDITIONS 4 guests x 27 placements, including ambiguous observations")
	if preserve:
		var out=FileAccess.open(tr.destination.path_join(request+".txt"),FileAccess.WRITE)
		out.store_string("\n".join(result_log))
		out.close()
	print("JOURNEYS ",paths," ENDINGS ",endings," FOLDS ",f_seen," WITNESSES ",response)
	print("DIALOGUE LAYOUTS ",msg.size()," TEXT VISITS ",steps," CARD SYMMETRIES ",card_cases)
	print("OBSERVED FLAGS ",a.g.flags.size()," ERRORS ",errors)
