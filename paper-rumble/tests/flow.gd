extends SceneTree
## Runs the actual scene with scripted keyboard, pointer and gamepad events.
## Two simultaneous clients share no game state. All agreement goes over TCP.
const Game=preload("res://main.tscn")
const R=preload("res://scripts/rules.gd")
const Bot=preload("res://scripts/bot.gd")
var total:=0
var failed:=0

func check(pass_:bool,detail:String):
	total+=1
	if not pass_:
		print("FAIL ",detail)
		failed+=1

func _initialize():
	begin.call_deferred()

func client():
	var g=Game.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.set_process_input(false)
	g.rumble=false
	g.cursor=0
	g.difficulty=1
	g.input.modern=[false,false]
	for side in 2:
		g.input.keys[side]=g.input.DEFAULT[side].duplicate()
		g.input.pads[side]=g.input.PAD.duplicate()
	g.input.compact=true
	return g

func button(g,k:int,is_down:bool):
	var e:=InputEventKey.new()
	e.pressed=is_down
	e.keycode=k
	e.physical_keycode=k
	g._input(e)

func tap(g,k:int):
	button(g,k,true)
	button(g,k,false)

func gamepad(g,id:int):
	var e:=InputEventJoypadButton.new()
	e.device=0
	e.pressed=true
	e.button_index=id
	g._input(e)

func frame(g):
	g._physics_process(1.0/60)
	g._process(1.0/60)

func begin():
	var g=client()
	check(g.screen=="menu","cold start menu")
	tap(g,KEY_ENTER)
	tap(g,KEY_D)
	tap(g,KEY_D)
	tap(g,KEY_E)
	tap(g,KEY_J)
	check(g.chosen[0]==2 and g.focus==1 and g.ready_flags[0] and g.arena==0,"single fighter locked")
	tap(g,KEY_ESCAPE)
	check(g.focus==0 and g.ready_flags==[false,false],"unlock when choosing CPU")
	tap(g,KEY_ENTER)
	tap(g,KEY_LEFT)
	tap(g,KEY_ENTER)
	check(g.screen=="fight" and g.sim.s.cast==[2,0],"single fights chosen CPU")
	for i in R.INTRO: frame(g)
	tap(g,KEY_F5)
	check(g.screen=="guide" and g.paused and g.guide_index==2 and g.guide_tab==1,"command list pauses")
	var saved=g.sim.s.duplicate(true)
	tap(g,KEY_DOWN)
	tap(g,KEY_ENTER)
	check(g.showcase!=null and g.showcase.action=="rush" and g.showcase.power==1,"start move preview")
	tap(g,KEY_DOWN)
	tap(g,KEY_TAB)
	tap(g,KEY_F2)
	tap(g,KEY_F7)
	for t in 96: frame(g)
	check(g.showcase.power==2 and g.showcase.age==48 and g.showcase.face==-1 and g.showcase.boxes,"slow mirrored heavy with boxes")
	check(g.showcase.max_damage>0 and g.sim.s==saved,"independent preview over a live fight")
	tap(g,KEY_F7)
	tap(g,KEY_ESCAPE)
	g._click("show_move",7)
	check(g.showcase.action=="super","click super preview")
	tap(g,KEY_C)
	check(g.showcase.modern and not g.input.modern[0],"preview style only")
	tap(g,KEY_C)
	tap(g,KEY_ESCAPE)
	check(not g.showcase and g.guide_move==7 and g.screen=="guide","back to selected move")
	tap(g,KEY_RIGHT)
	tap(g,KEY_TAB)
	check(g.guide_tab==2 and g.guide_index==3,"navigate guide")
	tap(g,KEY_ESCAPE)
	check(g.paused and g.screen=="fight","return to pause")
	tap(g,KEY_ESCAPE)
	button(g,KEY_S,true)
	button(g,KEY_D,true)
	button(g,KEY_S,false)
	tap(g,KEY_U)
	button(g,KEY_D,false)
	frame(g)
	check(g.sim.s.p[0].a=="skill","one-frame tap captured")
	tap(g,KEY_ESCAPE)
	g._click("pause",5)
	check(g.screen=="menu","pause exit")
	g._click("home",1)
	tap(g,KEY_RIGHT)
	tap(g,KEY_RIGHT)
	tap(g,KEY_COMMA)
	tap(g,KEY_A)
	tap(g,KEY_J)
	check(g.screen=="fight" and g.mode=="local" and g.sim.s.cast==[1,2],"2P can lock first")
	for i in R.INTRO: frame(g)
	button(g,KEY_D,true)
	button(g,KEY_LEFT,true)
	for i in 12: frame(g)
	button(g,KEY_D,false)
	button(g,KEY_LEFT,false)
	check(g.sim.s.p[0].x>500 and g.sim.s.p[1].x<1100,"two keyboard movements")
	tap(g,KEY_BACKSLASH)
	tap(g,KEY_U)
	frame(g)
	check(g.sim.s.p[1].a=="heavy" and g.sim.s.p[0].a=="jab","simultaneous keyboard attacks")
	tap(g,KEY_ESCAPE)
	g._click("pause",2)
	check(g.sim.s.n==0 and g.screen=="fight" and not g.paused,"restart round")
	tap(g,KEY_ESCAPE)
	g._click("pause",3)
	check(g.screen=="select" and not g.ready_flags.has(true),"reselect offline")
	g._click("stage",-1)
	g._click("choose",7)
	g._click("choose",7)
	check(g.sim.s.cast==[7,7] and g.arena==2,"mouse mirror match")
	g._menu()
	g._click("home",3)
	g._click("choose",6)
	g._click("choose",4)
	check(g.screen=="fight" and g.sim.s.practice,"training")
	button(g,KEY_S,true)
	button(g,KEY_D,true)
	button(g,KEY_S,false)
	tap(g,KEY_U)
	frame(g)
	check(g.history.size()==3 and g.history[0].text=="↓" and g.history[1].text=="↘" and g.history[1].t==0 and g.sim.s.p[0].a=="skill","leverless subframe input history")
	button(g,KEY_D,false)
	tap(g,KEY_R)
	gamepad(g,JOY_BUTTON_RIGHT_SHOULDER)
	frame(g)
	check(g.sim.s.p[0].a=="heavy" and g.dummy==0,"pad heavy unaffected by dummy hotkey")
	tap(g,KEY_F1)
	tap(g,KEY_F2)
	tap(g,KEY_R)
	frame(g)
	check(g.sim.s.n==1 and g.dummy==1 and g.boxes and g.sim.s.p[1].held==R.RIGHT,"reset training")
	tap(g,KEY_F9)
	tap(g,KEY_F9)
	tap(g,KEY_F8)
	for t in 192: frame(g)
	check(g.school.finished and g.school.demo,"playback with the real scene")
	tap(g,KEY_R)
	check(not g.school.demo and g.school.level==2 and g.school.pos==0,"retry trial manually")
	tap(g,KEY_F9)
	check(g.school.level==3,"signature trial selectable")
	tap(g,KEY_F9)
	check(g.school.level==0,"exit trials")
	for i in 9: tap(g,KEY_F1)
	check(g.dummy==10,"random guard selectable")
	for defend in [true,false]:
		g._start()
		g.sim.s.p[0].x=711
		g.sim.s.p[1].x=889
		button(g,KEY_S,true)
		tap(g,KEY_J)
		frame(g)
		frame(g)
		g.guard_coin=defend
		button(g,KEY_S,false)
		for t in 10: frame(g)
		check(g.sim.s.p[0].contact==("block" if defend else "hit"),"confirm drill low "+str(defend))
	tap(g,KEY_F1)
	g.dummy=5
	for c in 8:
		g.chosen[1]=c
		g._start()
		for t in 42: frame(g)
		var defender:Dictionary=g.sim.s.p[1]
		g.sim._act(defender,"down",21)
		for t in 23: frame(g)
		check(defender.a=="rise" and defender.od,"dummy OD reversal "+str(c))
	g.chosen[1]=5
	g._start()
	g.sim._act(g.sim.s.p[1],"down",21)
	for t in 23: frame(g)
	check(g.sim.s.p[1].a=="crouch","no uncharged reversal")
	g.chosen[1]=4
	g.dummy=0
	g._start()
	tap(g,KEY_F6)
	tap(g,KEY_F4)
	check(not g.show_history and not g.sim.s.infinite,"training display options")
	button(g,KEY_D,true)
	frame(g)
	tap(g,KEY_R)
	button(g,KEY_D,false)
	check(g.sim.s.p[1].x==R.RIGHT_WALL,"reset on right wall")
	tap(g,KEY_F3)
	check(g.screen=="bindings" and g.paused,"training bindings")
	if g.bind_pad: tap(g,KEY_TAB)
	g._click("binding",4)
	tap(g,KEY_R)
	check(g.bind_wait,"reserved hotkey not bound")
	tap(g,KEY_Z)
	check(g.input.keys[0][4]==KEY_Z and not g.bind_wait,"keyboard remap")
	check(g.ui._key_string(R.LP|R.RIGHT,false,false)=="D + Z","move demo uses real bindings")
	g._click("binding",4)
	var mouse=InputEventMouseButton.new()
	mouse.pressed=true
	mouse.button_index=MOUSE_BUTTON_LEFT
	g._input(mouse)
	check(g.input.keys[0][4]==g.input.MOUSE_BASE+1,"mouse remap")
	g.nav("esc")
	g.nav("esc")
	g._input(mouse)
	frame(g)
	check(g.sim.s.p[0].a=="jab","mouse can attack")
	mouse.pressed=false
	g._input(mouse)
	tap(g,KEY_F3)
	if g.bind_pad: tap(g,KEY_TAB)
	tap(g,KEY_F8)
	check(g.input.keys[0][4]==KEY_U,"restore keyboard")
	tap(g,KEY_F9)
	check(g.input.keys[0]==g.input.LEVERLESS,"leverless preset")
	var loaded=g.input.get_script().new()
	loaded.load_keys()
	check(loaded.keys[0]==g.input.LEVERLESS,"preset survives restart")
	tap(g,KEY_F8)
	tap(g,KEY_E)
	tap(g,KEY_F9)
	check(g.input.keys[1]==g.input.COMPACT,"compact second keyboard")
	tap(g,KEY_F8)
	tap(g,KEY_Q)
	check(g.input.compact and g.input.keys==g.input.DEFAULT,"both defaults restored")
	g.input.bind(0,false,4,KEY_COMMA)
	g.input.restore(1,false)
	var shortcut=InputEventKey.new()
	shortcut.keycode=KEY_COMMA
	shortcut.pressed=true
	g.input.feed(shortcut,true)
	check(not g.input.compact and g.input.sample(0,true)&R.LP and not g.input.sample(1,true)&R.LK,"restoring 2P never duplicates a leverless key")
	shortcut.pressed=false
	g.input.feed(shortcut,true)
	g.input.restore(0,false)
	check(g.input.compact,"fallback punctuation enabled once free")
	tap(g,KEY_TAB)
	g._click("binding",4)
	gamepad(g,JOY_BUTTON_Y)
	check(g.input.pads[0][4]==JOY_BUTTON_Y and g.input.pads[0][5]==JOY_BUTTON_X,"controller swap")
	tap(g,KEY_F8)
	tap(g,KEY_ESCAPE)
	g._menu()
	g._select("training")
	tap(g,KEY_C)
	tap(g,KEY_F5)
	check(g.guide_modern and g.guide_tab==1,"guide shows actual mode")
	tap(g,KEY_F7)
	tap(g,KEY_C)
	check(g.guide_face==-1 and not g.guide_modern and g.styles[0],"lookup only")
	tap(g,KEY_ESCAPE)
	g._click("choose",1)
	g._click("choose",3)
	tap(g,KEY_U)
	frame(g)
	check(g.sim.s.p[0].a=="skill" and g.sim.s.p[0].easy,"modern skill mapping")
	g._select("local")
	tap(g,KEY_V)
	check(g.styles==[true,true],"independent styles")
	tap(g,KEY_C)
	tap(g,KEY_V)
	g._menu()
	g._home_action(5)
	var before:int=g.music
	tap(g,KEY_LEFT if before>0 else KEY_RIGHT)
	check(g.music!=before,"music volume")
	var choice:int=g.playlist
	g._pref(5,-1)
	check(g.playlist==posmod(choice-1,g.Sound.OPTIONS.size()),"music selection")
	g._pref(5,1)
	check(g.playlist==choice and g.Sound.song_for(0,1,true)=="tie" and g.Sound.song_for(1,1,true)=="fight1","decider song")
	check(g.Sound.song_for(0,2,false,true)=="last" and g.Sound.song_for(1,2,false,true)=="fight2","victory song")
	for i in g.Sound.SCORE.size():
		check(g.Sound.song_for(i+2,2)==g.Sound.SCORE[i] and g.Sound.song_for(i+2,1,true)==g.Sound.SCORE[i] and g.Sound.song_for(i+2,2,false,true)==g.Sound.SCORE[i],"fixed track")
	tap(g,KEY_RIGHT if before>0 else KEY_LEFT)
	tap(g,KEY_ESCAPE)
	tap(g,KEY_ESCAPE)
	tap(g,KEY_ENTER)
	check(g.screen=="menu","quit defaults to stay")
	g._home_action(2)
	g._change_net(0)
	g.fields[0].text="127.0.0.1:0"
	g._join_action()
	check(g.net.state=="error" and not g.net_note.is_empty(),"bad room input")
	g._menu()
	var other=client()
	var players=[g,other]
	var through_relay:bool="relay" in OS.get_cmdline_user_args()
	for i in 2:
		var p=players[i]
		p._home_action(2)
		p._click("net",0 if through_relay else i+1)
		p.fields[0].text="127.0.0.1:38176" if through_relay else "127.0.0.1"
		p._click("connect",0)
	if through_relay:
		await wait_state(players,["lobby","lobby"])
		check(g.fields[1].visible and not g.fields[0].visible,"server to lobby")
		g._click("lobby",2)
		await wait_state(players,["wait","lobby"])
		check(not g.net.open_room and g.net.room.length()==6 and other.net.public_rooms.is_empty(),"private room")
		other.fields[1].text=g.net.invite()
		other._click("lobby",3)
	for n in 400:
		for p in players: p._net_poll()
		if players[0].screen=="select" and players[1].screen=="select": break
		await process_frame
	players.sort_custom(func(a,b): return a.net.seat<b.net.seat)
	check(players[0].net.seat==0 and players[1].net.seat==1,"online seats")
	if players[0].screen=="select" and players[1].screen=="select":
		await net_play(players)
	else:
		print("Connection diagnostics ",g.net.state,g.net_note,other.net.state,other.net_note)
		check(false,"enter online character select")
	for p in players:
		p.net.close()
		p.queue_free()
	await process_frame
	print("Flow ",total," checks, ",failed," failures")
	quit(int(failed>0))

func wait_state(pair:Array,want:Array):
	for t in 500:
		for p in pair: p._net_poll()
		if [pair[0].net.state,pair[1].net.state]==want: return
		await process_frame
	check(false,"Expected "+str(want)+" got "+pair[0].net.state+" / "+pair[1].net.state)

func pick(pair:Array,b:int):
	pair[0]._stage(1)
	pair[1]._stage(-1)
	pair[1]._click("choose",b)
	pair[0]._click("choose",7)
	await settle(pair,"fight")
	for p in pair:
		check(p.screen=="fight" and p.sim.s.cast==[7,b] and p.arena==pair[0].arena,"same online match")

func settle(pair:Array,want:String):
	for j in 300:
		for p in pair: p._net_poll()
		if pair[0].screen==want and pair[1].screen==want: return
		await process_frame
	check(false,"sync timed out "+want+" - "+pair[0].screen+" vs "+pair[1].screen)

func net_play(pair:Array):
	await pick(pair,5)
	if pair[0].screen!="fight" or pair[1].screen!="fight": return
	for series in 2:
		var brains=[Bot.new(2,42+series),Bot.new(2,522+series)]
		for t in 22000:
			for i in 2:
				var p=pair[i]
				if p.screen=="fight": p.input.pulse[0]=brains[i].think(p.sim,i)
				frame(p)
			if pair[0].screen=="result" and pair[1].screen=="result": break
			if pair[0].screen=="menu" or pair[1].screen=="menu": break
			if t%12==0: await process_frame
		if pair[0].screen!="result" or pair[1].screen!="result":
			check(false,"online ended early "+pair[0].status+" / "+pair[1].status)
			return
		check(pair[0].sim.s==pair[1].sim.s,"online match identical")
		print("Real scenes #",series+1," cast ",pair[0].sim.s.cast," wins ",pair[0].sim.s.wins," frames ",pair[0].sim.s.n)
		pair[0]._click("end",0)
		check(pair[0].screen=="result","wait for both votes")
		pair[1]._click("end",series)
		if series==0:
			await settle(pair,"fight")
			check(pair[1].sim.s.n==0 and pair[0].sim.s.n==0,"fresh rematch")
		else:
			await settle(pair,"select")
			check(pair[1].mode=="online" and pair[0].mode=="online","reselect with same peer")
	await pick(pair,6)
	tap(pair[0],KEY_ESCAPE)
	check(pair[0].screen=="fight" and not pair[0].paused,"online accidental Esc")
	tap(pair[0],KEY_ESCAPE)
	if "relay" in OS.get_cmdline_user_args():
		await wait_state(pair,["lobby","lobby"])
		check(pair[0].screen=="join" and pair[1].screen=="join" and pair[1].net.notice!="","return to same lobby")
		pair[1].nav("accept")
		await wait_state(pair,["lobby","wait"])
		pair[0].nav("accept")
		await settle(pair,"select")
		check(pair[0].net.seat==1 and pair[1].net.seat==0,"quick queue reverses seats")
		pair[0].nav("bindings")
		pair[0].nav("stage+")
		pair[0].nav("style")
		check(pair[0].styles==[false,false] and pair[0].input.modern==[false,true],"online ignores couch 2P style")
		pair[0].nav("style")
		pair[0].nav("esc")
		pair[0].nav("style")
		pair[1]._click("choose",5)
		pair[0]._click("choose",1)
		await settle(pair,"fight")
		check(pair[0].styles==[false,true] and pair[1].styles==[false,true],"remote styles agree")
		pair[0].input.modern[0]=false
		pair[0].input.save_keys()
		pair[0]._leave_match()
		await wait_state(pair,["lobby","lobby"])
		pair[1]._lobby_action(1)
		await wait_state(pair,["lobby","wait"])
		for t in 100:
			pair[0]._net_poll()
			if pair[0].net.public_rooms.size(): break
			await process_frame
		check(pair[0].net.public_rooms==[pair[1].net.room],"public list updates")
		pair[1].nav("esc")
		await wait_state(pair,["lobby","lobby"])
		for p in pair: p.nav("esc")
	else:
		await settle(pair,"menu")
	check(pair[1].net.state=="off" and pair[0].net.state=="off","online clean leave")
