extends SceneTree
## Optional seeded 224-match roster survey. A bot run cannot predict human win rates.
const R=preload("res://scripts/rules.gd")
const Duel=preload("res://scripts/duel.gd")
const Brain=preload("res://scripts/bot.gd")

func _initialize():
	var wins:=[0,0,0,0,0,0,0,0]
	var full:=[0,0,0,0,0,0,0,0]
	var best:=[0,0,0,0,0,0,0,0]
	var sums:=[0,0,0,0,0,0,0,0]
	var causes:={}
	var names:={}
	var time:=0
	var games:=0
	for level in [1,2]:
		var row:=[0,0,0,0,0,0,0,0]
		for a in 8:
			for b in 8:
				if a==b: continue
				for k in 2:
					var sim=Duel.new()
					sim.new_match(a,b)
					var p1=Brain.new(level,433+a*8+b+k*99)
					var p2=Brain.new(level,195+a*8+b+k*161)
					for frame in 22000:
						sim.step(p1.think(sim,0),p2.think(sim,1))
						for ev in sim.events:
							var e:String=ev.grade if ev.grade!="" else ev.kind
							causes[e]=causes.get(e,0)+1
							if ev.kind=="hit":
								sums[ev.c]+=ev.value
								if ev.a in R.SPECIALS:
									var key:String=str(ev.c)+"/"+ev.a
									names[key]=names.get(key,0)+1
						if sim.s.phase=="result": break
					if sim.s.phase!="result":
						push_error("Timeout at pair %d vs %d"%[a,b])
						quit(1)
						return
					var c:int=sim.s.cast[sim.s.victor]
					wins[c]+=1
					time+=sim.s.n
					games+=1
					row[c]+=1
					for p in sim.s.p:
						best[p.c]=maxi(p.best,best[p.c])
						full[p.c]+=p.best
			print("D",level," ",a," ",row)
	print("Games ",games," time ",time/float(games*60)," wins=",wins," damage=",sums," best=",best," sum combo=",full)
	print("EVENTS ",causes)
	print("SKILLS ",names)
	quit()
