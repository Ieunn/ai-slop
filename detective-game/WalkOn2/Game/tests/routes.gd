extends RefCounted
# Non-rendered dialogue and state checks. The mouse, packaged and complete
# rehearsals cover input and layout separately. No production saves touched.
var g
var parent
var visits={}
var decisions={}
var options={}
var packs=0
var interrupts=0
var phase=0
var bad=[]
var targets=[]
var seen={}
var notices={}
var main_jobs=["jobLights","jobDress","jobSound"]
var attitudes=["howBook","howWait","howTrick"]
var who=["钟叔","谢蔓","阿曲"]
var affect=["兰姨","石榴","甘导"]
var party=0
var again=0
var replaying=false

func expect(ok,msg):
	if not ok:
		bad.append(str(phase)+" "+msg+"  "+g.room+"/"+g.segment+" "+g.act+" #"+str(g.step_nr))
		if bad.size()<5:printerr("ERROR: TEST ",bad[-1])

func io():
	var text=JSON.stringify(g.export_state())
	var d=JSON.parse_string(text)
	expect(g.validate_save(d),"bad save")
	var old=[g.segment,g.act,g.say.get("text",""),g.picks.size(),g.room,g.step_nr,g.table_mode,g.topic]
	g.restore(d)
	var newv=[g.segment,g.act,g.say.get("text",""),g.picks.size(),g.room,g.step_nr,g.table_mode,g.topic]
	expect(old==newv,"load lost place "+str(old)+" "+str(newv))
	interrupts+=1

func speak(choose=[]):
	for x in 180:
		if not g.dialog():return
		visits[g.segment]=true
		if parent.type_proof:parent.type_proof.collect(g)
		if not g.say.is_empty():
			expect(not "$" in g.say.text,"missing substitution")
			expect(g.say.text.strip_edges()!="","blank talk")
			seen[g.say.block+"/"+str(g.say.index)]=true
		if (x==0 and phase%4==2) or x+3==phase%13:io()
		if g.picks.is_empty():
			g.forward_line()
			continue
		var pick=-1
		var acts=choose+targets
		for a in acts:
			for j in g.picks.size():
				if g.picks[j].to==a:
					pick=j
					break
			if pick>=0:break
		if pick<0:pick=0
		var p=g.picks[pick]
		decisions[p.to]=true
		var key=g.segment+"/"+str(p.at)
		options[key]=true
		if phase%3==0:io()
		g.pick_one(pick)
	expect(false,"dialog loop")

func reach(room,spot,choose=[]):
	expect(g.mode=="play" and g.act=="" and not g.table_mode and not g.dialog(),"busy when approaching "+room+"."+spot)
	if g.room!=room:g.move_scene(room,0,true)
	var p=g.spot_at(room,spot)
	expect(not p.is_empty() and g.can(p.get("when","")),"no spot "+room+"."+spot)
	g.feet=g.walk_point(p)
	g.command_at(p)
	speak(choose)

func film():
	expect(g.act=="film","film")
	if g.act!="film":return
	if phase%2==0:
		g.cut_command("close")
		reach("cut","viewer")
		expect(g.act=="film","film resume")
	io()
	var extra=[4,3] if phase%2 else [3]
	for idx in [phase%3]+extra:
		var item=g.film_items()[idx]
		g.task.x=item.pos[0]
		g.task.y=item.pos[1]
		g.film_take()
		expect(g.has(item.id),"could not choose "+item.id)
	io()
	expect(g.film_done()==3,"no pair")
	g.film_commit()
	speak(["missingKey" if phase%2 else "fruit"])
	expect(g.has("strip") and not g.table_mode,"film could not exit")

func drawer():
	expect(g.act=="drawer","drawer")
	if g.act!="drawer":return
	if phase%2:
		g.tray_push()
		g.tick_bench(.13)
		io()
		g.close_action()
		reach("meal","slot")
		expect(g.act=="drawer","drawer resume")
	for i in 2:
		g.tray_push()
		g.tick_bench(.16)
		io()
		for j in 97:g.tick_bench(1./60.)
		expect(g.task.stage==i+1,"tray jammed")
	g.tray_push()
	speak()
	expect(g.has("drawer"),"drawer finish")

func chairs():
	expect(g.act=="seats","dinner")
	if g.act!="seats":return
	g.set_plate(1)
	io()
	g.set_plate(1)
	g.set_party(party)
	io()
	g.commit_plate()
	speak([["askTomorrow","quietTomorrow","detectiveMeal"][phase%3],"timeOut" if phase%2 else "timeOwn","groupLeave" if phase%2 else "groupAsk","menuMine" if phase%3 else "menuMaybe"])
	expect(g.has(["threeEat","pairEat","allEat"][party]),"meal outcome")

func foley():
	reach("sound","reel")
	if g.act!="foley":
		expect(false,"no audio")
		return
	for k in [0,1]:
		g.play_tape(k)
		g.tick_foley(1.)
		io()
		g.tick_foley(g.art_steps.foley.length)
	g.foley_next()
	speak(["stepBehind"])
	expect(g.has("step"),"steps")
	reach("sound","qu",["listenDoor"])
	if g.act=="foley":
		g.play_tape(2)
		io()
		g.tick_foley(g.art_steps.foley.length)
		g.foley_next()
		speak(["sayKnock"])
		expect(g.has("quTruth"),"knock reply")

func route(job,person,dinner):
	phase+=1
	g.new_game()
	party=dinner
	targets=[main_jobs[job],attitudes[person],["askSign","askMovie","leadIn"][dinner],["coverHer","eatAtDesk","plant"][person],
		"roomKey" if dinner==2 else "askDinnerFirst",["outOfTown","clause","ferryJob"][dinner],"refuseJob" if phase%2 else "acceptJob",
		["byDate","byDress","byEar","byTrick"][phase%4],["secondCall","rememberMeal","foundEgg"][dinner],
		["lanMoney","lanSoft","lanLie"][person] if phase%2 else "lanAct",["satWith","satAlone","satWait","satTest"][phase%4],
		["plainNext","workshop","thirdCase"][person] if phase%2 else "borrowTin",
		"returnKey",["roomOne","roomMany","roomTell"][job],"boarded",["waveHotel","waveRoom","waveOther"][dinner]]
	reach("rain","phone")
	expect(g.has("case") and g.active_members()==[who[job],affect[person]],"wrong initial guests")
	if phase%3==1:
		g.launch("table")
		speak()
		g.list_talk()
		g.discuss(0,1)
		speak(["otherSpeaks"])
		g.leave_table()
	if phase%4==0:foley()
	if phase%3==0:
		reach("meal","slot")
		drawer()
	if phase%5==0:reach("cut","papers")
	if phase%3!=0:reach("lobby","lan")
	if phase%4==1:reach("lobby","glass")
	if phase%5 in [1,4]:reach("rain","chung",["askPay"])
	reach("cut","viewer")
	film()
	if not g.has("front"):reach("lobby","lan")
	if not g.has("dated"):
		if phase%2:reach("lobby","glass")
		else:reach("rain","chung",["glassChung"])
	if not g.has("rule"):reach("cut","gam")
	expect(g.has("front") and g.has("rule") and g.has("dated"),"cannot call")
	if phase%3==1:reach("wardrobe","mirror",["borrowCoat"])
	reach("rain","phone")
	expect(g.has("money"),"bill")
	if not g.has("drawer"):
		reach("meal","slot")
		drawer()
	if phase%4==1:
		reach("meal","slot",["knockMeal"])
	if phase%4==2:reach("pier","liu")
	reach("lobby","lan")
	expect(g.has("asked"),"second debt")
	reach("pier","liu")
	expect(g.has("metLiu"),"not at pier")
	if phase%5==0:reach("pier","liu",["daughter"])
	reach("meal","boxes")
	reach("meal","seats")
	chairs()
	expect(g.has("dinner"),"dinner")
	reach("pier","sail")
	expect(g.mode=="end" and g.has("finished"),"did not finish")
	packs+=1

func table():
	g.new_game()
	g.mark("case front light kind money drawer asked metLiu strip rule receipt qu man dress gam overtime_offer")
	g.launch("table")
	speak()
	g.list_talk()
	expect(g.guest_list.size()==6 and g.meet_items.size()==6,"chairs")
	var looks=0
	for k in g.meet_items.size():
		for j in g.guest_list.size():
			g.discuss(j,k)
			io()
			var title=g.meet_items[k].first[int(g.cast[g.guest_list[j]].slot)]
			expect(g.segment==title,"bad respondent")
			speak(["otherSpeaks"])
			expect(g.has(title),"didn't meet "+title)
			looks+=1
	g.start("corridor")
	speak(["towel"])
	g.start("whoElse")
	speak(["honestDoor"])
	g.start("whoElse")
	speak(["youFirst"])
	g.leave_table()
	print("TABLE ",looks," perspectives, 6 comparisons")


func slips():
	var p=[[0,1,2],[1,2,0],[2,0,1],[1,0,2],[0,2,1],[2,1,0]]
	var variants=0
	var matches=0
	var reasons={}
	for a in p:
		for b in p:
			for c in p:
				var seq=a+b+c
				var why=g.incorrect(JSON.parse_string(JSON.stringify(seq)))
				if why<0:matches+=1
				else:reasons[why]=true
				variants+=1
	expect(matches==1 and reasons.size()==6,"timeline variants")
	print("SLIPS ",variants," arrangements / ",matches," fully consistent / ",reasons.size()," observations")

func walk_extra(with_turn,ask):
	reach("rain","mark")
	expect(g.act=="walktest","walk not ready")
	g.walk_actions("ahead")
	for j in 90:g.tick_bench(1./30.)
	io()
	expect(int(g.task.state)==1,"missed strip")
	g.walk_actions("look" if with_turn else "ahead")
	for j in 140:g.tick_bench(1./30.)
	expect(int(g.task.state)==3,"second mark")
	g.walk_actions("goBack")
	speak([ask])
	expect(g.has("tried") and g.act=="","no replay")

func solve_calls(ending_choice):
	g.meet_actions("phonePuzzle")
	speak(["resort"])
	expect(g.act=="calls","no calls")
	if g.act!="calls":return
	g.call_command("callTip")
	for r in 3:
		for v in 2:
			var k=r*3+v
			if int(g.task.layout[k])==v:continue
			for j in range(k+1,r*3+3):
				if int(g.task.layout[j])==v:
					g.paper_key(k)
					g.paper_key(j)
					break
	io()
	for op in ["startCall","advance","advance","advance"]:g.call_command(op)
	speak([ending_choice])
	expect(g.table_mode and g.has("groupCall") and g.has("paperReceiver"),"no way out of slips")
	expect(g.has("girlLine")==(ending_choice=="letGirl") and g.has("stayedLine")==(ending_choice=="listenWith") and g.has("setDown")==(ending_choice=="callSoft"),"phone responses overlapped on replay")

func talk_to(person,k):
	g.list_talk()
	var s=g.guest_list.find(person)
	if s<0 or g.meet_items.size()<=k:
		expect(false,"missing "+person+" for item "+str(k))
		return
	g.discuss(s,k)
	speak(["."])

func side_day(i):
	phase+=1
	g.new_game()
	targets=[]
	reach("rain","chung")
	reach("rain","phone",[main_jobs[i],attitudes[(i+2)%3]])
	reach("rain","case",["loan" if i==0 else "lookTwice"])
	reach("rain","harbor",["waitWind"])
	reach("rain","poster")
	g.cut_command("ask")
	speak(["seePoster"])
	expect(g.act=="poster","poster revisit")
	g.cut_command("close")
	reach("rain","chung",["signLater"])
	reach("rain","phone",["afraid"])
	reach("sound","qu",["quWhen","."])
	reach("sound","shell",["oneShell"])
	reach("sound","heels")
	reach("sound","booth")
	foley()
	reach("rain","phone",["guessQu"])
	reach("lobby","keys",["comeIn"])
	expect(g.table_mode,"no table from key")
	talk_to("石榴",1)
	talk_to("钟叔",1)
	if i==1:talk_to("兰姨",0)
	g.leave_table()
	reach("lobby","bell")
	reach("lobby","bell")
	if i==0:reach("lobby","ledger")
	else:reach("lobby","lan",["teaseHer","roomKey"])
	reach("lobby","lan",["lookFor"])
	reach("lobby","lan",["helpLan"])
	reach("lobby","ledger",["photoNames"])
	reach("lobby","ledger",["hotelGuest"])
	reach("lobby","lan",["lanGlass"])
	reach("lobby","glass",["twoLamps"])
	reach("lobby","glass",["boatGlass"])
	reach("rain","phone",["guessMe"])
	reach("meal","soup",["stir"])
	reach("meal","soup",["readSoup"])
	reach("meal","green")
	reach("meal","boxes")
	reach("meal","seats")
	reach("meal","slot")
	drawer()
	reach("meal","slot",["againDrawer"])
	g.close_action()
	reach("lobby","lan",["almost"])
	reach("wardrobe","dress")
	reach("wardrobe","man",["blackVisitor"])
	reach("wardrobe","iron")
	reach("wardrobe","wash")
	reach("wardrobe","man",["shears","."])
	g.launch("table")
	speak()
	talk_to("谢蔓",0)
	talk_to("兰姨",1)
	g.start("whoElse")
	speak(["cheatDoor" if i==0 else "faceDoor"])
	g.start("whoElse")
	speak(["sayYes" if i else "saySleep"])
	g.leave_table()
	reach("wardrobe","dress",["threadTag"])
	reach("wardrobe","dress",["innerDress"])
	reach("wardrobe","man",["blackSeam","whoMirror","watchBack"])
	reach("wardrobe","mirror",["thread","borrowCoat"])
	reach("wardrobe","mirror",["returnCoat"])
	walk_extra(false,"coatSleeve")
	walk_extra(true,"whoCalled")
	reach("cut","tins",["belowTin"])
	reach("cut","shade",["gamCoat"])
	reach("cut","papers")
	reach("cut","papers",["redNote"])
	reach("cut","gam",["outOfTown"])
	reach("cut","gam",["ferryJob","extraJob"])
	reach("cut","viewer")
	film()
	if not g.has("fruit"):reach("cut","gam",["fruit"])
	reach("lobby","lan",["callReady"])
	g.launch("table")
	speak()
	talk_to("钟叔",3)
	talk_to("甘导",2)
	talk_to("谢蔓",2)
	talk_to("阿曲",4)
	g.leave_table()
	if i!=0:
		reach("rain","chung")
		reach("rain","chung")
		reach("rain","chung",["restLight"])
	reach("pier","bench")
	reach("pier","boat")
	reach("pier","sail")
	reach("pier","phone",["byEar","foundEgg"])
	reach("rain","phone",["ticketCall"])
	reach("lobby","lan",["lanTime"])
	reach("lobby","lan",["billLast"])
	reach("lobby","lan",["lastPhoto"])
	reach("pier","liu",["satWith","thirdCase","plainNext"])
	reach("pier","liu",["whisper"])
	g.launch("table")
	speak()
	talk_to("谢蔓",5)
	var posts=["listenWith","letGirl","callSoft"]
	solve_calls(posts[(i+1)%3])
	solve_calls(posts[i])
	g.leave_table()
	reach("meal","boxes")
	reach("meal","boxes")
	reach("meal","seats")
	party=[0,2,0][i]
	# Choose the matching dinner in this pass, including the optional investigation.
	g.set_party(party)
	g.commit_plate()
	speak(["detectiveMeal","askTomorrow","groupLeave","menuMine"])
	expect(g.has("dinner"),"side dinner")
	reach("meal","seats")
	reach("lobby","lan")
	reach("pier","liu",["."])
	if i==0:
		reach("pier","sail",["waitChung"])
		g.wait_here()
	reach("pier","sail",["boarded","waveWait" if i==1 else "waveOther"])
	expect(g.mode=="end" and g.has("finished"),"side trip unfinished")
	packs+=1

func run(g0,p0):
	parent=p0
	g=g0
	g.opt.sound=0
	g.opt.music=0
	for job in 3:
		for person in 3:
			for seating in 3:
				route(job,person,seating)
				if not bad.is_empty():break
			if not bad.is_empty():break
		if not bad.is_empty():break
	for i in 3:
		if bad.is_empty():side_day(i)
	table()
	slips()
	expect(g.report.is_empty(),"script reported "+str(g.report))
	var unseen=[]
	for key in g.book.text:
		if not visits.has(key) and not decisions.has(key) and g.book.text[key].any(func(o):return o.part[0] not in ["@","+","-","~","*"]):unseen.append(key)
	print("ROUTES ",packs," complete simulations / ",interrupts," JSON round trips / ",visits.size()," unique dialogue blocks / ",seen.size()," lines / ",options.size()," answers")
	print("UNTESTED SPOKEN SECTIONS ",str(unseen))
	expect(unseen.size()==0,"missing "+str(unseen))
	parent.ok(bad.is_empty(),str(bad.slice(0,2)))
