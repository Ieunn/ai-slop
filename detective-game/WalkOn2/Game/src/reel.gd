extends "res://src/room203.gd"
## Actual two-channel foley, accompanied by the same timeline visually.
## Each pass stops rather than looping while a reader is thinking.
var replay_bars=[]
var fx_voice
var watch_c=0
var scuff_t=-.5
var last_clip=""
var raw_tapes=[]
var note_segments=[]
var foley_hold=false

func count_tapes():
	raw_tapes=[]
	for track in art_steps.foley.voices:
		if can(track.get("when","")):raw_tapes.append(track)
	if act=="foley" and task.has("play") and (task.play<0 or task.play>=raw_tapes.size()):
		task.merge({"play":0,"time":.0,"event":0,"label":"","spin":false},true)
	return raw_tapes.size()

func play_tape(n):
	var total=count_tapes()
	if n>=total:return
	task.play=int(n)
	task.spin=true
	task.time=.0
	task.label=""
	task.event=0
	if not task.has("tries"):task.tries=0
	task.tries+=1
	sound("click",-15.,.82)
	scuff_t=-1.
	watch_c=0

func foley_enter():
	act="foley"
	task={"play":0,"done":[false,false,false],"spin":false,"time":.0,"event":0,"label":"","tries":0}
	count_tapes()
	play_tape(0)

func foley_next():
	count_tapes()
	if task.spin:return
	if task.done[2] and not has("blankHeard"):
		mark("blankHeard")
		if task.done[1] and task.done[0]:mark("step")
		close_action("clicks")
	elif task.done[1] and task.done[0]:
		close_action("heardIt")
	elif not task.done[0]:play_tape(0)
	elif not task.done[1]:play_tape(1)

func event_image(clip,i):
	var row=clip.track[i]
	task.label=row[2]
	if row[1]!="":
		var db=-7. if row[1].begins_with("step") or row[1].begins_with("shoe") else -9.
		if row[1] in ["wind","spoon"]:db=-19.
		sound(row[1],row[3] if row.size()>3 else db,1.)
	watch_c=i+1
	scuff_t=task.time

func tick_foley(dt):
	if not task.spin:return
	if raw_tapes.is_empty():count_tapes()
	var clip=raw_tapes[int(task.play)]
	var t=task.time
	task.time=minf(art_steps.foley.length,t+dt)
	while task.event<clip.track.size() and task.time>=clip.track[int(task.event)][0]:
		event_image(clip,int(task.event))
		task.event+=1
	if task.time>=art_steps.foley.length:
		task.spin=false
		task.done[int(task.play)]=true
		meter=.0
		sound("click",-19.)

func tap_reels(id):
	match id:
		"key:accept","key:interact","action":foley_next()
		"key:forward","key:down":play_tape(wrapi(int(task.play)+1,0,count_tapes()))
		"key:previous","key:up":play_tape(wrapi(int(task.play)-1,0,count_tapes()))
		"close":close_action()
		_:
			if not id.begins_with("hear:"):return false
			if not task.spin or int(task.play)!=int(id[-1]):play_tape(int(id[-1]))
	return true

func spool(p,r,turns):
	dot(p,r+7.,INK)
	dot(p,r,Color("b9acc6"))
	hoop(p,r-5.,PAPER,2.5)
	dot(p,r*.88,Color("8b7d9e"))
	hoop(p,r*.51,INK,3.)
	for i in 5:
		var q=p+Vector2.RIGHT.rotated(1.25664*i+turns)*r*.58
		dot(q,r*.22,INK)
		hoop(q,r*.19,NIGHT,3.)
	dot(p,r*.21,GOLD)
	hoop(p,r*.21,INK,3.)
	dot(p,r*.084,INK)

func draw_reels():
	var c=art_steps.foley
	var n=count_tapes()
	var i=int(task.play)
	var clip=raw_tapes[i]
	var u=task.time
	var reading=task.spin
	var strength=u/c.length
	var media=clip.key
	art("sound",FULL)
	slab(FULL,rgb(INK,.63))
	btitle(c.title)
	print_slant(ui("录音间"),1173,66,26,MINT,.5,-.04,.05)
	var paper=Rect2(51,128,922,565)
	slab(paper.grow(6),INK,INK,7.,20.)
	slab(paper,PAPER,INK,5.,20.)
	var fr=Rect2(90,151,838,282)
	var src=rect_array(art_steps.film.cells[0])
	wedge(art_steps.film.art,fr,10.,src,WHITE,INK,4.)
	spot_title(c.timeline[0 if u<2.48 else 1 if u<3.85 else 2],Rect2(117,369,331,51),INK,GOLD,23)
	var rail=Rect2(99,502,817,57)
	var x=rail.position.x+rail.size.x*strength
	var pulse=smoothstep(0.,1.,clampf((u-scuff_t)*3.,.0,1.))
	slab(rail,INK)
	for j in 145:
		var q=j/144.
		var rise=4.+absf(sin(j*5.73)*2.9+cos(j*.301))
		for d in clip.track:
			var tt=absf(q*c.length-d[0])
			rise+=smoothstep(.21,.0,tt)*(21.+8.*sin(1.4*j))
		var xx=rail.position.x+q*rail.size.x
		rule(Vector2(xx,531-rise*.71),Vector2(xx,531+rise*.71),MINT if q>strength else PINK,3.)
	var mid=rail.position.x+rail.size.x*2.48/c.length
	rule(Vector2(mid,476),Vector2(mid,579),INK,5.)
	spot_title(ui("她停在这里"),Rect2(mid-105,443,212,49),PAPER,INK,22)
	rule(Vector2(x,488),Vector2(x,575),RED,4.)
	for ev in clip.track:
		var xx=rail.position.x+rail.size.x*ev[0]/c.length
		var old=u>=ev[0]
		dot(Vector2(xx,582),9.,RED if old else NIGHT)
		if old and u-ev[0]<.35:
			hoop(Vector2(xx,582),11.+10.*pulse,RED,2.)
	label(task.label if task.label!="" else ui("开始放了。"),508,643,29,INK,2,.5,745)
	slab(Rect2(1006,131,536,560),Color("c83b47"),INK,6.,19.)
	var turns=0. if opt.motion else u*1.78
	spool(Vector2(1152,247),87.,turns)
	spool(Vector2(1394,247),87.,turns)
	rule(Vector2(1151,335),Vector2(1395,335),INK,5.)
	for j in n:
		var song=raw_tapes[j]
		var r=Rect2(1056-j*5,365+98*j,446,78)
		var active=j==i
		key_button("hear:"+str(j),song.title+("    ✓" if task.done[j] else ""),r,GOLD if active else PAPER,24,true,12.)
		if active and reading:
			var pos0=r.position+Vector2(30,39)
			panel([pos0+Vector2(-6,-13),pos0+Vector2(12,0),pos0+Vector2(-6,13)],INK)
	if n<3:obj(7,Rect2(1168,543,214,126),.08)
	slab(Rect2(0,715,1600,185),INK)
	block(clip.hint,Rect2(60,749,934,63),26,PAPER,2,1.37,false,true)
	label(c.guide,62,853,21,SMOKE,2,.0,948)
	var target=task.done[2] and not has("blankHeard")
	var done=task.done[1] and task.done[0]
	if reading:
		var space=Rect2(1037,766,477,75)
		slab(space,NIGHT,PAPER,3.,12.)
		label(ui("正在播放")+"   %.1f / %.1f"%[u,c.length],1274,815,24,GOLD,1,.5)
	else:
		var txt=c.hush if target else c.next if done else c.another
		key_button("action",txt+"   {interact}",Rect2(1037,766,477,75),GOLD,26)


func walking_test():
	var c=art_steps.rehearsal
	act="walktest"
	phase=.46
	gait=.0
	task={"x":float(c.start),"y":743.,"walking":false,"to":float(c.start),"dir":1,"state":0,"pause":.0,"speed":.0,"steps":[],"spin":.0,"weight":.0,"turned":false,"stamp":.0,"quiet":.0}
	moving=.0
	meter=.0
	task.steps.append([.0,task.x,phase,.0,1])
	sound("shutter",-18.)

func start_go(x):
	var r=art_steps.rehearsal
	var s=task.state
	if s>=3:return
	if s==1:
		task.turned=x<task.x
		task.state=2
		task.pause=.0
		task.quiet=.0
		task.dir=-1 if task.turned else 1
		task.to=r.end if not task.turned else task.x
	else:task.to=clampf(x,r.start,r.mark if s==0 else r.end)
	task.walking=true
	task.quiet=.0

func run_test(dt):
	var c=art_steps.rehearsal
	var state0=int(task.state)
	if state0 in [1,3]:task.pause+=dt
	task.quiet+=dt
	if state0==3:return
	if state0==2 and task.turned and task.dir==-1 and task.to==task.x:
		if task.quiet>.7:task.to=c.end
	if state0==1 and task.quiet>1.:
		return
	var last=task.x
	var delta=task.to-task.x
	if absf(delta)>.15:
		var way=signf(delta)
		var velocity=minf(312.,sqrt(2.*2100.*absf(delta)))
		task.speed=move_toward(task.speed,way*velocity,dt*2100.)
		task.x=move_toward(last,task.to,absf(task.speed*dt))
		task.dir=way
	else:
		task.walking=false
		task.speed=.0
	if task.x>=c.mark-1. and state0==0:
		task.state=1
		task.speed=.0
		task.quiet=.0
		task.x=c.mark
		task.to=task.x
		sound("knock",-17.)
	if task.x>=c.end-1. and state0==2:
		task.x=c.end
		task.to=c.end
		task.state=3
		task.pause=0.
		task.speed=.0
		sound("shutter",-15.)
		sound("step1",-13.)
	stride(task.x-last,0.,dt,1.,true)
	task.spin=phase
	task.weight=moving
	if task.state==3:
		task.stamp+=dt
		task.steps.append([task.stamp,task.x,phase,moving,task.dir])
		task.stamp+=.135
		task.steps.append([task.stamp,task.x,phase,0.,task.dir])
		moving=.0
		task.weight=.0
	if task.state!=3 and (absf(task.x-last)>.001 or moving>.001 or task.quiet<.78):
		task.stamp+=dt
		var v=task.steps
		if task.stamp-float(v[-1][0])>=.024 or v[-1][4]!=task.dir:
			v.append([task.stamp,task.x,task.spin,task.weight,task.dir])
			if v.size()>4800:v.pop_front()

func walk_actions(id):
	var r=art_steps.rehearsal
	match id:
		"close":close_action()
		"walkfield":start_go(mouse.x)
		"key:previous","look":start_go(r.start)
		"key:forward","ahead":start_go(r.end)
		"key:rehearse","take2":walking_test()
		"key:accept","key:interact","goBack":
			if task.state>=3:
				mark("looked" if task.turned else "walked")
				close_action("trialDone")
			elif task.state==1:start_go(r.start)
			else:start_go(r.end)
		_:return false
	return true

func played_path(t):
	var steps=task.steps
	var i=0
	var j=steps.size()-1
	if t>steps[j][0]:return steps[j]
	if t<=steps[i][0]:return steps[i]
	while i+1<j:
		var m=int((i+j)*.5)
		if steps[m][0]<t:i=m
		else:j=m
	var from=steps[i]
	var to=steps[j]
	var a=inverse_lerp(float(from[0]),float(to[0]),t)
	return [t,lerpf(from[1],to[1],a),fposmod(from[2]+wrapf(to[2]-from[2],-.5,.5)*a,1.),lerpf(from[3],to[3],a),from[4] if a<.5 else to[4]]

func draw_walk():
	var c=art_steps.rehearsal
	art(c.room,FULL)
	slab(FULL,rgb(INK,.16))
	var state0=int(task.state)
	var mid=float(c.mark)
	btitle(c.title)
	var q=Vector2(task.x,task.y)
	var stage_end=state0==3
	if not stage_end:
		zone("walkfield",Rect2(0,123,1600,656),false)
		for x in [c.start,mid,c.end]:
			var y=task.y+6.
			var amber=GOLD if (state0<=1 and x==mid) or (state0==2 and x==c.end) else PAPER
			rule(Vector2(x-56,y+13),Vector2(x+49,y-10),amber,11.)
			rule(Vector2(x-33,y-15),Vector2(x+30,y+9),amber,11.)
		spot(q.x,q.y,76,9.,rgb(INK,.72))
		actor("rig",q,task.dir,1.09,task.spin,task.weight,walk_at)
		if state0==1:
			ball(Rect2(960,173,496,163),Vector2(1441,380),PAPER,INK,5.)
			label(ui("小祝！"),1205,275,50,INK,1,.5)
			key_button("look",c.ask,Rect2(217,521,321,73),GOLD,29)
			key_button("ahead",c.ignore,Rect2(1085,512,457,73),PAPER,26)
		else:
			key_button("ahead",ui("往前走")+"  →",Rect2(1181,624,289,59),GOLD,24)
			if state0==2:spot_title(ui("到这里"),Rect2(1263,689,206,38),INK,GOLD,20)
	else:
		var t=clampf(task.pause,0.,task.stamp)
		if opt.motion:t=task.stamp
		var a=played_path(t)
		var floor0=Vector2(a[1],task.y)
		if int(task.dir)!=0:
			actor("coat",floor0,a[4],1.08,a[2],a[3],walk_at,"",WHITE)
		var r=Rect2(87,115,414,212)
		slab(r.grow(7),INK,PAPER,3.)
		var src=Rect2(clampf(a[1]-302.,.0,1041.),374.,604.,309.)
		art(c.room,r,1.,src)
		var v=Vector2(r.position.x+(a[1]-src.position.x)*.684,r.end.y+7.)
		actor("rig",v,a[4],.66,a[2],a[3],walk_at,"",WHITE,.0,r)
		spot_title(ui("刚才那一遍"),Rect2(75,311,187,41),PAPER,INK,21)
	slab(Rect2(0,774,1600,126),INK)
	var sentence=[c.guide,c.heard,c.next,ui("我记得拍的时候穿的是红外套。")][state0]
	label(sentence,71,842,29,PAPER,2,.0,1230)
	if not stage_end:label(c.hint,1517,874,21,SMOKE,0,1.,724)
	else:
		key_button("take2",ui("再走一次")+"   {rehearse}",Rect2(876,798,274,62),PAPER,25)
		key_button("goBack",c.finish+"   {interact}",Rect2(1187,798,362,62),GOLD,25)
		rule(Vector2(69,872),Vector2(68+1460.*minf(1.,task.pause/maxf(.01,task.stamp)),872),GOLD,4.)
