extends SceneTree
const Link=preload("res://scripts/link.gd")
const Roll=preload("res://scripts/rollback.gd")
const Duel=preload("res://scripts/duel.gd")
const R=preload("res://scripts/rules.gd")
const Bot=preload("res://scripts/bot.gd")
var problems:=0

func check(ok:bool,detail:String):
	if not ok:
		print("FAIL ",detail)
		problems+=1

func _initialize():
	start.call_deferred()

func start():
	var sim=Duel.new()
	sim.new_match(0,2,false)
	var base:=Roll.checkpoint(sim.s)
	var copy:Dictionary=sim.s.duplicate(true)
	copy.p[0].label="对空"
	copy.p[0].label_t=12
	copy.p[1].alert="命中"
	copy.p[1].alert_t=25
	check(Roll.checkpoint(copy)==base and copy.p[0].label=="对空","display strings must not affect checks or rollback snapshots")
	copy.p[1].hp-=1
	check(Roll.checkpoint(copy)!=base,"health still participates in sync checks")
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or "jitter" in args: jitter()
	if "lan" in args:
		await online(false)
	if "relay" in args:
		await online(true)
	print("Network failures ",problems)
	quit(int(problems>0))

func stalled_motion():
	var sim=Duel.new()
	sim.new_match(0,1,true)
	var sync=Roll.new(sim,0)
	for t in Roll.WINDOW+Roll.DELAY: sync.tick(0)
	var stop:int=sim.s.n
	for bits in [R.DOWN,R.DOWN|R.RIGHT,R.RIGHT|R.LP,0]:
		sync.tick(bits)
		check(sync.stalling and sim.s.n==stop and sync.output.is_empty(),"prediction stops at its limit")
	for t in range(Roll.DELAY,Roll.DELAY+6): sync.receive(t,0)
	for t in Roll.DELAY+1: sync.tick(0)
	check(sim.s.p[0].a=="skill","quarter circle preserved across a network stall")
	check(sync.own[stop+Roll.DELAY+1]==0,"stalled button released on next frame")
	print("Stall recovery ",sim.s.p[0].a)

func jitter():
	stalled_motion()
	# Both sides play exactly the same input once known, with bursty,
	# asymmetric delivery and TCP head-of-line stalls up to 240 ms.
	var rng=RandomNumberGenerator.new()
	rng.seed=345
	for pair in [[0,3],[2,6],[7,4],[1,5]]:
		var truth=Duel.new()
		truth.new_match(pair[0],pair[1],true)
		var syncs:Array=[]
		var brains=[Bot.new(2,rng.randi()), Bot.new(1,rng.randi())]
		var packets:Array=[[],[]]
		var stream:Array=[]
		for side in 2:
			var sim=Duel.new()
			sim.new_match(pair[0],pair[1],true)
			syncs.append(Roll.new(sim,side))
		for t in 2650:
			stream.append([brains[0].think(truth,0),brains[1].think(truth,1)])
			truth.step(stream[t][0],stream[t][1])
		for t in 2800:
			var latency:int=15 if t%311==4 else rng.randi_range(0,6)
			for f in 2:
				var sync=syncs[f]
				while not packets[f].is_empty() and packets[f][0][0]<=t:
					var msg=packets[f].pop_front()[1].split(" ")
					if msg[0]=="F":
						check(sync.receive(int(msg[1]),int(msg[2])),"frame rejected")
					else: sync.verify(int(msg[1]),int(msg[2]))
				if sync.game.s.n>=2652: continue
				var n:int=sync.game.s.n
				var entry:int=stream[n][f] if n<stream.size() else 0
				sync.tick(entry)
				for line in sync.output:
					packets[1-f].append([t+latency+(2 if f==0 else 0),line])
		for sync in syncs:
			sync.reconcile()
			check(not sync.mismatch and sync.game.s.n==2652 and sync.rollbacks>0, "rollback hash failure")
		check(syncs[0].game.s==syncs[1].game.s,"end state mismatch")
		print("Jitter pair ",pair," rewinds ",syncs[0].rollbacks," / ",syncs[1].rollbacks," equal=",syncs[0].game.s==syncs[1].game.s)

func online(relay:bool):
	var links=[Link.new(),Link.new()]
	if relay:
		links[0].join("127.0.0.1:38176","3614")
		links[1].join("localhost:38176","3614")
	else:
		links[0].host()
		links[1].join("127.0.0.1")
	for tick in 350:
		for link in links: link.poll()
		if links[0].state=="paired" and links[1].state=="paired": break
		if links[0].state=="error" or links[1].state=="error": break
		await create_timer(0.012).timeout
	print("Relay" if relay else "Direct"," states ",links[0].state," ",links[1].state," ",links[0].why," ",links[1].why)
	if links[0].state!="paired" or links[1].state!="paired":
		check(false,"no pair")
		return
	links.sort_custom(func(a,b): return a.seat<b.seat)
	check(links[0].seat==0 and links[1].seat==1,"seats")
	var syncs:Array=[]
	for i in 2:
		var sim=Duel.new()
		sim.new_match(2,4)
		syncs.append(Roll.new(sim,i))
	var brains=[Bot.new(1,19), Bot.new(2,52)]
	var rounds:=0
	for frame in 14000:
		for i in 2:
			var link=links[i]
			var sync=syncs[i]
			link.poll()
			while not link.queue.is_empty():
				var msg=link.queue.pop_front()
				if msg[0]=="F" and not sync.receive(int(msg[1]),int(msg[2])):
					check(false,"order seat %d confirmed %d frame %d msg %s"%[i,sync.confirmed,frame,str(msg)])
					for peer in links: peer.close()
					return
				if msg[0]=="HASH": sync.verify(int(msg[1]),int(msg[2]))
			if sync.game.s.phase=="result": continue
			sync.tick(brains[i].think(sync.game,i))
			for line in sync.output: link.send(line)
		if frame%4==0: await process_frame
		if syncs[0].game.s.phase=="result" and syncs[1].game.s.phase=="result":
			rounds=syncs[0].game.s.round
			break
	check(rounds>=2,"real match not completed")
	check(not syncs[0].mismatch and not syncs[1].mismatch,"sync hash")
	check(syncs[0].game.s==syncs[1].game.s,"real matches differ")
	print("Rounds ",rounds," ticks ",syncs[0].game.s.n," / ",syncs[1].game.s.n," winner ",syncs[0].game.s.victor)
	links[1].close()
	for tick in 70:
		links[0].poll()
		if links[0].state=="error": break
		await process_frame
	check(links[0].state=="error","peer disconnect")
	links[0].close()
