extends RefCounted
# Execute the book through the same controller and save/restore paths as a playthrough.
var ui
var a
var good=true
var variant=0
var steps=0
var endings={}
var called={}
var seen={}
var probes={}
var restored={}
var scenes={}
var transcript=[]
var counter=0
var rounds=0
var evidence_counts=[]
var ask_count=0

func expect(state,context):
	if state:return true
	if good:
		ui.failed+=1
		print("FAIL ",variant," ",context," ",a.mode," ",a.g.talk,":",a.g.index," ",a.decisions," ",a.g.proof)
	good=false
	return false

func mark():
	steps+=1
	seen[a.mode]=true
	if a.mode=="talk":
		scenes[a.g.talk]=true
		expect(not ("{" in a.says.body or "|" in a.says.body),"unexpanded")
		if variant<6:
			transcript.append((a.actor(a.says.id)+"　" if a.says.id!="n" else "")+a.says.body)
		if a.decisions.size()>0:
			for fs in [23,25,28]:
				var big=[25,28,32][[23,25,28].find(fs)]
				var h=a.lines_for(a.says.body,553,big,a.SANS).size()*roundf(big*1.52)+115
				for reply in a.decisions:
					h+=maxf(60,a.lines_for(reply[0],523,fs,a.heavy).size()*(fs*1.36)+23)
				expect(h<787,"typeset "+str(h))

func roll(tag=""):
	var before=a.mode
	var cursor=a.g.index
	var body=a.says.get("body","")
	a.save_to(3)
	var value=JSON.parse_string(JSON.stringify(a.g))
	if not expect(a.readable_slot(value),"save "+tag):return
	a.seen_slots[3]=value
	a.restore(3)
	expect(a.mode==before and a.g.index==cursor,"restore")
	if a.mode=="talk":expect(a.says.body==body,"content changed after load "+tag)
	restored[a.mode]=true

func speak(prefer=[],to_node=""):
	for _i in 178:
		if not good or a.mode!="talk":return
		if to_node!="" and a.g.talk==to_node:return
		mark()
		if a.decisions.is_empty():
			a.advance(-1,true)
		else:
			var pick=-1
			for dst in prefer:
				for j in a.decisions.size():
					if a.decisions[j][1]==dst:
						pick=j
						break
				if pick!=-1:break
			if pick==-1:
				expect(false,"No preference "+str(prefer))
				return
			if variant<6:transcript.append("› "+a.decisions[pick][0])
			a.advance(pick,true)
	expect(false,"scene loop")

func visit(id,route=[]):
	if not expect(a.mode=="stage","wanted "+id):return
	var items=a.active_points(a.g.room)
	if not expect(items.has(id),"no point "+id+" in "+a.g.room):return
	var b=items[id].area
	a.start_walk("at."+id,b.get_center())
	for j in 550:
		if a.mode!="stage" or a.target_x<0:break
		a.world_time(1./80.)
	expect(a.target_x<0,"could not arrive")
	speak(route)

func fresh():
	good=true
	transcript=[]
	a.drop_case()
	a.g={}
	a.mode="title"
	a.begin_cast()
	a.cast_pick("lesson."+a.traits.lesson.keys()[variant%3])
	var habits=a.traits.habits.keys()
	var lead=variant%5
	var side=(lead+1+int(variant/5)%4)%5
	a.cast_pick("habit."+habits[lead])
	a.cast_pick("habit."+habits[side])
	a.cast_pick("aboard")
	expect(a.mode=="talk" and a.g.talk=="house","start")
	a.simulation_saves=true

func opening():
	fresh()
	if variant==0:roll("on opening")
	speak()
	if not expect(a.mode=="mic","mic"):return
	if variant==0:roll("mic")
	a.case_pick("mic."+str([0,2,1,3][variant%4]))
	speak([["refund","cash_back"][int(variant/4)%2]])
	if not expect(a.mode=="angle","angle"):return
	if variant==1:roll("angle")
	a.case_pick("angle."+str(variant%3))
	speak([["guest_yesterday","guest_invite"][int(variant/3)%2]])
	if not expect(a.mode=="ticket","ticket"):return
	a.alias_box.text="小狗{九}W"
	if variant==1:roll("typing")
	a.commit_alias(bool(variant%2))
	expect(a.g.nickname=="小狗九W","unsafe alias")
	a.tear_to(Vector2(892+variant%50,393))
	var edge=a.g.tear.size()
	if variant==0:roll("partial tear")
	expect(a.g.tear.size()==edge and edge<33,"torn")
	a.tear_rest()
	var torn=a.g.tear.duplicate()
	a.seal_ticket()
	speak()
	if not expect(a.mode=="stage" and not a.test("+request"),"roam"):return
	visit("guest",[["know_actor","yes_actor","book_snatch"][variant%3],"veil_account",["ink_test","read_test","money_test"][int(variant/3)%3]])
	if not expect(a.mode=="matchstub","matching"):return
	a.case_pick("join")
	if variant==0:roll("matched")
	expect(a.g.tear.size()==torn.size() and a.took_ticket,"lost stub")
	a.case_pick("join")
	speak([["see_me","see_her"][variant%2]])
	expect(a.mode=="stage" and a.g.room=="hall" and a.g.act==2 and a.test("+request"),"room")
	expect(a.g.log.any(func(row):return "小狗九W" in row[1]),"name missing in log")
	if variant==0:roll("stage")

func screen():
	visit("silver")
	if not expect(a.mode=="film","screen"):return
	a.select_shot(variant%4)
	if variant==1:roll()
	a.freeze_film()
	speak(["back_hall","delete_print","almost_done"])

func sea():
	visit("deck_gate")
	if not good:return
	visit("sea_line",["refract"])
	if not expect(a.mode=="water","water"):return
	a.point_lens(a.LENS_SPOTS[int(variant/2)%4])
	a.water_tick(.75)
	if variant==0:
		roll()
		a.water_tick(.75)
	a.commit_water()
	speak(["send_print","not_yet"])
	visit("diving")
	if not expect(a.mode=="cord","rope try"):return
	for n in 1+variant%6:a.tug_once()
	if variant==0:roll()
	a.let_rope_go()
	speak()
	if not good:return
	visit("hall_gate")

func galley():
	visit("galley_gate")
	if not good:return
	if variant%3==0:
		visit("bell",["paper_bell"])
		if not expect(a.mode=="fold","paper"):return
		if variant==0:roll()
		a.g.other.creased=[1.,1.]
		a.crease_tick(1.)
		a.inspect_paper()
		speak(["match_print","swap_ear"])
	visit("cage",["use_lift"])
	if not expect(a.mode=="lift","hoist"):return
	for i in [[0,1],[2],[2,0]][int(variant/2)%3]:a.add_ware(i)
	if variant==0:roll()
	a.commit_lift()
	speak(["match_print","swap_ear"])
	if good:visit("hall_gate")

func sound():
	visit("deck_gate")
	if not good:return
	visit("sound_gate")
	if not good:return
	visit("spool")
	if not expect(a.mode=="tape","listen"):return
	a.tape_scrub(802+(-1+int(variant/2)%3)*259)
	a.preview_tape()
	for i in 85:a.play_tape(.04)
	if variant==0:roll()
	a.commit_tape()
	speak(["keep_sound","match_print","almost_done"])
	if not good:return
	visit("phone",["ahead","wrong_cue"])
	if not good:return
	visit("deck_gate")
	if good:visit("hall_gate")

func optional():
	visit("guest",["bill"])
	if not expect(a.mode=="leave","leave"):return
	a.leave_pick(["day","night","clear_name","day"][variant%4])
	a.move_carbon(variant%4==3)
	if variant==0:roll()
	a.leave_pick("file_leave")
	speak()
	visit("tea",["see_guest","turn_guest"] if variant%2 else ["turn_guest"])
	if not expect(a.mode=="knocks","knocks"):return
	for i in 3:a.knock_press("mute")
	for i in variant%5:a.knock_press("noisy")
	if variant==0:roll()
	a.knock_press("ask")
	speak(["back_hall"])
	if not good:return
	a.open_mind()
	a.focus_cards=["receipt","stub"]
	a.selected_card="stub"
	a.update_link()
	a.mind_hit("accept")
	speak()
	visit("galley_gate")
	visit("cook")
	expect(a.flag("asked_ticket"),"asked")
	if not good:return
	visit("hall_gate")
	visit("chair",["pick_guest",["seat_kin","seat_show","seat_work","seat_sea"][variant%4]])
	if not expect(a.mode=="cups","wager"):return
	for i in 3:a.cup_select((i+variant)%3)
	if variant==0:roll()
	a.cup_reply()
	a.reading_at=1
	a.cup_reply()
	speak(["watch_coin","ask_coin","all_cups"])
	expect(a.test("+ally") and a.flag("coin_clear"),"ally")

func finale(chosen):
	if not expect(a.mode=="stage","lost before finale"):return
	evidence_counts.append(a.g.proof.size())
	visit("curtain",["showtime",["grab_bride","too_late","early_stop"][variant%3],chosen,["gown_sit","gown_carry"][variant%2],["resolve_film_a","resolve_film_b"][int(variant/4)%2],["where_were","reason_he","one_minute"][variant%3],["living","ad_lib","all_wrong","last_play"][int(variant/4)%4],"last_play",["she_stays","she_gone","she_me"][int(variant/3)%3]])
	if not good:return
	if a.mode in ["splice","returning","cross"]:
		a.test_item(int(variant/4)%3)
		if not restored.has(a.mode):roll()
		a.launch_test()
		speak([["where_were","reason_he","one_minute"][variant%3],["living","ad_lib","all_wrong","last_play"][int(variant/4)%4],"last_play",["she_stays","she_gone","she_me"][int(variant/3)%3]])
	if not expect(a.mode=="edit","editor"):return
	probes[a.g.main]=true
	a.set_claim(variant%4)
	a.set_spot(int(variant/4)%3)
	a.set_time(int(variant/12)%3)
	if variant<3:roll()
	a.case_pick("perform")
	speak()
	if not expect(a.mode=="cord","second cord"):return
	if variant==63:
		a.case_pick("take_seat")
		speak(["seat_back"])
		if not expect(a.mode=="cord" and not a.flag("sitting_in"),"decline seat"):return
	if variant>=64:
		var n=variant-64
		a.case_pick("take_seat")
		speak(["seat_start"])
		if not expect(a.mode=="cord" and a.flag("sitting_in"),"take seat"):return
		var amount=[0,4,3,2,5,1,0,4,2,3,4,4][n]
		var elapsed=[5.2,2.,1.,3.,4.,11.,0.,17.,15.,4.,2.,11.][n]
		a.case_tick(elapsed)
		for i in amount:a.tug_once()
		if n==1 or n==7:a.case_tick(1.2)
		var stamp=a.g.chair_seconds
		roll("clock")
		if not expect(absf(stamp-a.g.chair_seconds)<.001 and a.g.pulls==amount,"watch from disk"):return
		if n<6:
			if n%2:
				for i in 19*30:a.case_tick(1./30.)
			else:a.case_pick("shutter")
			if not expect(a.g.chair_seconds==19.,"timeout"):return
			a.tug_once()
			expect(a.g.pulls==amount,"frozen")
		a.case_pick("rise")
		var whither=["seat_still","seat_sworn","seat_sos","seat_invent","seat_invent","seat_invent"][n] if n<6 else "seat_early"
		expect(a.g.talk==whither,"wrong chair "+str(a.g.talk))
		for k in a.g.spoken:scenes[k]=true
	else:
		for i in (4 if variant%5==1 else (3 if variant%2 else 2)):a.tug_once()
		a.let_rope_go()
	speak(["return_print" if variant%2 else "seat_leave","give_reply" if variant%3==0 else "fetch_her",["other_shoe","own_shoe"][variant%2],["ask_picture","ask_other","leave_them","ask_wages"][variant%4],["nobody_knows","dangerous"][int(variant/4)%2],["story_public","story_trade","story_her","story_photo"][int(variant/3)%4],["headline_change","headline_leave"][variant%2],["behind_pay","behind_light","behind_cloth"][variant%3]])
	if variant<64 and variant%5==1 and variant%3!=0:expect(a.test("+overshoe") and not a.test(":cord_answered"),"promise")
	if variant>=64:expect(a.test("+printtest") and a.flag("tested_seat") and a.test(":cord_answered")==bool(variant%2),"rehearsal")
	if not expect(a.mode=="gesture","gesture"):return
	if variant<3:roll()
	a.choose_gesture(int(variant/2)%4)
	speak()
	if not expect(a.mode=="finish","no ending"):return
	endings[a.g.verdict+"-"+a.g.ending]=true
	expect(a.test("+missing") and a.test("+picture") and a.test("+coat"),"act missed")
	expect(not a.g.get("reserve",{}).is_empty(),"no checkpoint")
	if variant<4:
		roll()
		var first=a.g.main
		a.dispatch("rewind")
		expect(a.mode=="talk" and a.g.talk=="interrupt" and a.g.act==2,"checkpoint")
	if variant<6:record("full"+str(variant))
	rounds+=1

func record(key):
	var f=FileAccess.open(ui.destination.path_join(key+".txt"),FileAccess.WRITE)
	if f:f.store_string("\n".join(transcript));f.close()

func links():
	for k in a.piles.visits:
		for h in a.traits.habits:
			ui.ready_state()
			var other="guard" if h!="guard" else "nose"
			a.g.habits=[h,other]
			var v=a.piles.visits[k]
			for pair in a.piles.tests:
				if a.piles.tests[pair]==k:
					a.g.pin=Array(pair.split("+"))
					break
			a.g.clues=a.g.pin.duplicate()
			a.g.stance=a.recommend(a.g.pin[0],a.g.pin[1])[0]
			if not expect(a.follow_pin(v.at[0])=="ask_"+k,"pair visit "+k):return
			a.fire(v.at[0])
			speak(["sound_lie","sound_sync"])
			if not expect(a.flag("asked_"+k) and a.mode=="stage","pair finish "+k):return
			ask_count+=1

func edges():
	for id in a.nodes:
		for row in a.nodes[id]:
			if row[0]=="choice":expect(a.nodes.has(row[3]),"no "+row[3])
			if row[0]=="do" and row[2]=="base":
				expect(row[3] in ["stage","abyss","cord","cross","returning","splice","torn","fit","ledger","prologue","borrowed_voice","old_trick","price","chairfall","glassbox","below_table","selfie","seats","aisle","playbill","family","second_print","projection","balcony"],"scene "+row[3])
			for opt in row[1].split("/"):
				for part in opt.split("&"):
					var v=part.trim_prefix("!")
					if v.begins_with("+"):expect(v.substr(1) in a.memory,"condition "+v)
					if v.begins_with(":"):expect(v.substr(1) in a.nodes,"node condition "+v)
	for r in a.room_data:
		for p in a.room_data[r].spots:
			if p[5].begins_with("walk:") and p[5]!="walk:hall":
				expect(a.nodes.has("enter_"+p[5].get_slice(":",1)),"door")

func run(owner,job):
	ui=owner
	a=owner.game
	a.simulation_saves=true
	a.end_instant=true
	a.quality.pace=false
	edges()
	if not good:return
	for q in (76 if job=="traces-all" else 5):
		variant=q
		opening()
		if not good:return
		if q<8:optional()
		if not good:return
		if q%4==0 or q%11==0:sea()
		if not good:return
		if q%4==1 or q%11==0:sound()
		if not good:return
		if q%4==2 or q%11==0:galley()
		if not good:return
		if q%4==3 or q%11==0:screen()
		if not good:return
		finale("take_table" if q>=60 else ["take_water","take_radio","take_lift","take_screen"][q%4])
		if not good:return
		if q%4==0:await a.get_tree().process_frame
	links()
	if job=="traces-all":
		expect(probes.size()==13,"Missing rescues "+str(probes))
		expect(endings.size()==16,"Missing outcomes "+str(endings))
	print("JOURNEYS ",rounds," lines=",steps," route outcomes=",probes.size()," curtain pairs=",endings.size()," custom enquiries=",ask_count," nodes=",scenes.size()," saves=",restored.keys())
