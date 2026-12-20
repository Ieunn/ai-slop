extends SceneTree
const Show=preload("res://scripts/showcase.gd")

func _initialize():
	var checks:=0
	var misses:=0
	var player=Show.new()
	for c in 8:
		for r in Show.count(c):
			for face in [1,-1]:
				for style in [false,true]:
					var choices:Array=[1] if r>=5 else ([1,3] if style else [0,1,2,3])
					for power in choices:
						player.start(c,r,style,face,power)
						var attempts:int=0
						var shown:=false
						while player.age<player.end_tick:
							player.advance()
							if player.sim.s.p[0].a==player.action: attempts+=1
							if r>=8 and player.sim.s.p[0].label==player.title(): shown=true
						var p=player.sim.s.p[0]
						var q=player.sim.s.p[1]
						var success:bool=player.max_damage>0
						if r>=8: success=success and shown and player.title() not in ["","投技","空投"]
						if r==9: success=success and (p.x-q.x)*face>0
						if c==3 and player.action=="sa2":
							success=success and p.mode>0 and p.last_action=="skill"
						if c==1 and player.action=="trick":
							success=(p.x-q.x)*face>0
						checks+=1
						if not success or not player.began or attempts==0 or p.hp<p.max_hp:
							misses+=1
							if face==1:
								print("Miss c=",c," ",player.action," v",power," modern=",style," started=",player.began," last=",p.last_action," hp=",p.hp," damage=",player.max_damage," x=",p.x," vs ",q.x)
						if player.condition()!="":
							var base_damage:int=player.max_damage
							player.toggle_condition()
							var ca_seen:=false
							var peak:=0
							while player.age<player.end_tick:
								player.advance()
								var live:Dictionary=player.sim.s.p[0]
								if live.ca: ca_seen=true
								peak=maxi(live.invest,peak)
							var changed:bool=player.max_damage>0 and player.powered and player.began
							if player.action=="super": changed=changed and ca_seen and player.max_damage>base_damage
							elif c==2:
								var total_hits:int=2 if power!=3 else (4 if r==0 else 3)
								changed=changed and peak>0 and player.hits==total_hits and player.max_damage>base_damage
							else: changed=changed and peak>0
							checks+=1
							if not changed:
								misses+=1
								print("Condition failed ",c," ",player.action," ",power," ",style," ",face," peak ",peak," damage ",player.max_damage," vs ",base_damage)
							var full:int=player.max_damage
							player.toggle_condition()
							if c==2 and power==3:
								while player.age<player.end_tick: player.advance()
								checks+=1
								if player.hits!=(3 if r==0 else 2) or player.max_damage<=base_damage or player.max_damage>=full or player.sim.s.p[0].stock!=0:
									misses+=1
									print("Single page failed ",player.action," ",style," ",face," ",base_damage,"/",player.max_damage,"/",full)
								player.toggle_condition()
	print("Move viewer ",checks," demos, ",misses," misses")
	quit(int(misses>0))
