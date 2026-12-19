extends SceneTree
const Show=preload("res://scripts/showcase.gd")

func _initialize():
	var checks:=0
	var misses:=0
	var player=Show.new()
	for c in 8:
		for r in 8:
			for face in [1,-1]:
				for style in [false,true]:
					var choices:Array=[1] if r>=5 else ([1,3] if style else [0,1,2,3])
					for power in choices:
						player.start(c,r,style,face,power)
						var attempts:int=0
						while player.age<player.end_tick:
							player.advance()
							if player.sim.s.p[0].a==player.action: attempts+=1
						var p=player.sim.s.p[0]
						var q=player.sim.s.p[1]
						var success:bool=player.max_damage>0
						if c==1 and player.action=="trick":
							success=(p.x-q.x)*face>0
						checks+=1
						if not success or not player.began or attempts==0 or p.hp<p.max_hp:
							misses+=1
							if face==1:
								print("Miss c=",c," ",player.action," v",power," modern=",style," started=",player.began," last=",p.last_action," hp=",p.hp," damage=",player.max_damage," x=",p.x," vs ",q.x)
	print("Move viewer ",checks," demos, ",misses," misses")
	quit(int(misses>0))
