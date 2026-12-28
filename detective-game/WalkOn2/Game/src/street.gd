extends "res://src/story.gd"
## A walk is a destination in the same sheet as the player, not a skip.
## Click to approach, or steer to interrupt. Reaching the border never sails.
var halt=.0
var nav_buffer=.0
var soft_dir=1
var heel_time=.0
var door_style=""
var gazing=""
var walk_at=.0
var rings=.0
var ripple_centres=[Vector2(384,707),Vector2(690,771),Vector2(1033,703),Vector2(1268,750),Vector2(1009,818),Vector2(899,844),Vector2(245,791)]

func spot_label(p):
	if p.has("first") and p.has("later"):return p.later if has("case") else p.first
	return p.label

func sprite_scale(y):
	return cfg.walk.actor*clampf(1.+(y-771.)*.0008,.88,1.1)

func spot_point(p):
	return Vector2(p.x,p.y)

func walk_point(p):
	return Vector2(clampf(float(p.get("walk",p.x)),66.,1534.),clampf(float(p.get("feet",maxf(767.,sets[room].ground+48.))),sets[room].ground,818.))

func point_zone(p):
	var r=point_array(p.get("reach",[82,90]))
	return Rect2(spot_point(p)-r,r*2.)

func wait_here():
	destination={}
	arrow_keys.clear()
	momentum=ZERO
	moving=.0
	request_go=""
	focus=""

func nav_go(which,thing="",open_on_arrival=true):
	if pane!="":panel_close(true)
	if not has("case") and which!=room:
		toast(ui("doorwait"))
		if not is_busy():go_to(spot_at("rain","phone"))
		return
	if room!=which:move_scene(which)
	if thing!="":
		var p=spot_at(which,thing)
		if not p.is_empty() and can(p.get("when","")):go_to(p,open_on_arrival)
	focus=""

func follow_note():
	if pane!="":panel_close(true)
	if mode!="play" or dialog() or act!="":return
	if table_mode:leave_table()
	nav_go(target_room(),target_id())

func go_to(p,open_on_arrival=true):
	if p.is_empty():return
	destination=p.duplicate() if open_on_arrival else {"act":""}
	target_pos=walk_point(p)
	alert_time=.0
	idle_for=.0
	nav_buffer=.12
	if keyboard_direction()==ZERO:arrow_keys.clear()
	empty_input()

func go_point(v):
	if v.y<115 or v.y>893:return
	target_pos=Vector2(clampf(v.x,58.,1542.),clampf(v.y if v.y>=sets[room].ground else feet.y,sets[room].ground,817.))
	destination={"act":""}
	empty_input()
	idle_for=.0
	alert_time=.0

func exit_door(direction):
	if not has("case"):
		toast(ui("doorwait"))
		nav_buffer=.7
		return
	move_scene(sets[room]["right" if direction>0 else "left"],direction)
	nav_buffer=.23

func nearest():
	var dist=9999.
	var result={}
	for p in present(room):
		var d=minf(absf(feet.x-float(p.x)),absf(feet.x-walk_point(p).x)+42.)
		if d>cfg.walk.near:continue
		var rank=d
		if agenda.at==room+"."+p.id:rank-=68.
		if p.has("actor"):rank-=24.
		if rank<dist:
			dist=rank
			result=p
	return result

func interact():
	if not destination.is_empty() and destination.act!="":return
	if not has("case"):
		go_to(spot_at(room,"phone"))
		return
	var p=nearest()
	if p.is_empty() and feet.x<134:exit_door(-1);return
	if p.is_empty() and feet.x>1466:exit_door(1);return
	if not p.is_empty():go_to(p)
	elif room==target_room() and opt.help>0:go_to(spot_at(room,target_id()))
	else:
		hold_list=3.5
		toast(ui("gohint") if opt.help>0 else ui("walkhelp"))

func keyboard_direction():
	return Vector2(int(arrow_keys.get("forward",false))-int(arrow_keys.get("previous",false)),int(arrow_keys.get("down",false))-int(arrow_keys.get("up",false))).limit_length()

func command_at(p):
	var a=p.act
	if a=="":return
	wait_here()
	alert_time=.0
	if a.begins_with("go:"):
		if not has("case"):
			start("bellTooSoon")
			return
		var next=a.get_slice(":",1)
		move_scene(next,1 if feet.x>800. else -1)
		return
	if absf(p.x-feet.x)>19.:face=1 if p.x>feet.x else -1
	gazing=p.id
	if not has("case") and a not in ["call","chung","printView"]:
		start("bellTooSoon")
		return
	var cmd=a
	for q in guide.actions.get(a,[]):
		if can(q[0]):
			cmd=q[1]
			break
	if a=="supper" and has("packed") and not has("dinner"):keep_point("chair")
	if a=="sail" and has("dinner"):keep_point("boat")
	if a=="call":
		using_phone=true
		sound("click",-13.)
	elif p.has("actor"):sound("snap",-29.)
	if cmd.begins_with("@"):launch(cmd.substr(1))
	else:start(cmd)
	if not dialog() and act=="":using_phone=false

func leave_table():
	empty_input(true)
	table_mode=false
	topic=""
	mix_room()
	idle_for=.0
	sound("paper",-17.)
	queue_save=true

func stride(dx,dy,dt,pitch=1.,test=false):
	var planar=Vector2(dx,dy*1.38).length()
	var mult=sprite_scale(feet.y)
	var active=clampf(planar/(dt*198.),0.,1.)
	if moving<=.0001 and active>.0:phase=.46
	moving=move_toward(moving,active,dt*(1./rigs.ease_in if active>moving else 1./rigs.ease_out))
	if planar>.005:
		var before=floori(2.*phase)
		var amount=planar/(2.*rigs.step*rigs.scale*mult)
		phase+=amount
		gait=lerpf(gait,clampf((planar/dt-270.)/210.,0.,1.),clampf(dt*8.,.0,1.))
		if before!=floori(phase*2.):
			scene_steps+=1
			stride_sound=(stride_sound+3)%4
			if heel_time<=0.:
				var ext=room in ["rain","pier"] and not test
				sound(("wet" if ext else "step")+str(1+stride_sound),float(score.wet if ext else score.step)+linear_to_db(maxf(.2,moving)),(.98+sin(scene_steps*3.4)*.065)*pitch)
				heel_time=.13
		phase=fposmod(phase,1.)
	else:gait=lerpf(gait,.0,minf(1.,dt*8.))

func motor(dt):
	if mode!="play" or pane!="" or editor_on:return
	heel_time-=dt
	turn_left=maxf(.0,turn_left-dt)
	hold_list=maxf(.0,hold_list-dt)
	walk_at+=dt
	nav_buffer=maxf(.0,nav_buffer-dt)
	if is_busy() or cut_clock>0.:return
	var pos=feet
	var distance=9999.
	var run=keyboard_direction()
	var pointing=not destination.is_empty()
	var speed=cfg.walk.get("speed",322.)
	var accel=cfg.walk.get("accel",2300.)
	if run!=ZERO and nav_buffer<.01:
		destination={}
		pointing=false
	if pointing:
		var dir=target_pos-feet
		distance=dir.length()
		run=dir.normalized()
		speed=minf(speed,sqrt(2.*accel*distance))
	var desired=run*speed
	if not pointing:desired.y*=.6
	momentum=momentum.move_toward(desired,dt*accel*(1.37 if run==ZERO else 1.))
	var delta=momentum*dt
	var arrived=pointing and (distance<1.8 or (delta.length()>=distance and delta.dot(run)>.0))
	if arrived:
		feet=target_pos
		momentum=ZERO
	else:feet+=delta
	feet.y=clampf(feet.y,sets[room].ground,820.)
	feet.x=clampf(feet.x,52.,1548.)
	var diff=feet-pos
	if absf(desired.x)>35. and desired.x*face<0 and momentum.x*face<140. and distance>29.:
		prior_face=face
		face=1 if desired.x>0. else -1
		turn_left=rigs.turn.seconds if not opt.motion and book.data.art.has("turn") else 0.
	elif absf(momentum.x)>33. and turn_left<=0:face=1 if momentum.x>0. else -1
	stride(diff.x,diff.y,dt)
	if arrived:
		var p=destination
		if p.act=="" or moving<.035:
			destination={}
			command_at(p)
		return
	if not pointing and ((feet.x==52. and run.x<-.5) or (feet.x==1548. and run.x>.5)):
		exit_time+=dt
		if exit_time>.21 and nav_buffer<=.0:
			exit_time=.0
			exit_door(1 if run.x>0 else -1)
	else:exit_time=.0

func crew_cut(person,p,h,dir,dim=WHITE,shadow=true):
	var k=int(cast[person].slot)
	var file="crew"
	var src=grid_rect(file,k,3,2,1.)
	if book.data.art.has("body."+person):
		file="body."+person
		src=area(pic(file))
	var nudge=sin(walk_at*1.68+2.73*k)*1.12
	var w=(h+nudge)*src.size.x/src.size.y
	if shadow:
		spot(p.x,p.y-2.,w*.37,9.,rgb(INK,.45))
		spot(p.x,p.y-4.,w*.24,5.,rgb(INK,.64))
	state(p,.0,Vector2(dir,1))
	art(file,Rect2(-w*.5,-h+3.-nudge,w,h+nudge),1.,src,dim,false)
	state()

func rain_lines(id):
	if opt.motion!=0 or not id in ["rain","pier"]:return
	var f=cfg.walk.rain
	for i in 59:
		var seed0=float(i)*521.117
		var u=wrapf(seed0+street_time*(728.+(i%11)*13.),.0,720.)
		var x=wrapf(seed0*6.81-u*.16,.0,1600.)
		if id=="rain" and (x>1390. or (x>506. and x<1050. and u>152.)):continue
		rule(Vector2(x,u),Vector2(x-2.7,u+14.+i%10),rgb(PAPER,(.1+(i%8)*.035)*f),.85)
	for i in ripple_centres.size():
		var u=fposmod(street_time*.71+i*.529,1.)
		var c=ripple_centres[i]
		state(c,.0,Vector2(1.,.21))
		hoop(ZERO,u*22.+1.,rgb(PAPER,.52*(1.-u)*f),2.1)
		state()

func poster_easel():
	var target=spot_at("rain","poster")
	if target.is_empty():return
	var c=spot_point(target)+Vector2(0,29)
	state(c,-.024)
	for x in [-1.,1.]:
		rule(Vector2(x*37,44),Vector2(x*88,225),INK,10)
		rule(Vector2(x*36,44),Vector2(x*87,225),PINK,2)
	slab(Rect2(-76,-113,152,226),PAPER,INK,7)
	art("cover",Rect2(-68,-105,136,210))
	rule(Vector2(-81,115),Vector2(81,115),INK,7.)
	state()

func scenery(id):
	art(sets[id].art,FULL)
	if id=="rain":poster_easel()
	rain_lines(id)
	if id=="wardrobe" and feet.x>961.:
		var k=smoothstep(970.,1338.,feet.x)
		var q=Vector2(1482.+(1315.-feet.x)*.54,716.)
		actor("rig" if has("wear") else "coat",q,-face,1.,phase,moving,walk_at,"",rgb(Color("d2dcff"),k*.91),gait,Rect2(1355,280,186,383),false,-.01)
	for p in present(id):
		if p.has("actor"):
			var low=Vector2(p.x,p.stand)
			crew_cut(p.actor,low,p.height,p.get("scale_x",1))
	if id==room:
		var sc=sprite_scale(feet.y)
		spot(feet.x,feet.y+1.,84.*sc,10.,rgb(INK,.39))
		spot(feet.x,feet.y,52.*sc,6.,rgb(INK,.47))
		var pose="phone" if using_phone else "think" if dialog() and gazing in ["glass","viewer","mirror","keys","ledger","slot","poster"] else ""
		var tilt=.017*sin(walk_at*2.55) if moving<.1 else .0
		var who="coat" if has("wear") else "rig"
		if turn_left>0. and not dialog() and not opt.motion and rigs.turn.seconds>0.:
			pivot_pose(who,feet,prior_face,1.-turn_left/rigs.turn.seconds,sc)
		else:actor(who,feet,face,sc,phase,moving,walk_at,pose,WHITE,gait,Rect2(),false,tilt)


func ticket(r):
	var f=zone("plan",r)
	var stressed=progress_flash>2.6
	var c=GOLD if f or stressed else PAPER
	slab(Rect2(r.position+Vector2(7.,7.),r.size),INK,INK,2.,20.)
	slab(r,c,INK,4.,20.)
	slab(Rect2(r.position+Vector2(4.,0.),Vector2(13.,r.size.y)),RED,null,0.,20.)
	var x=r.position.x+42.
	label(agenda.aim,x,r.position.y+33,21,INK,0,0.,r.size.x-74)
	label(agenda.todo,x-4,r.position.y+72,29,INK,1,.0,r.size.x-87)
	mark_arrow(Vector2(r.end.x-37,r.position.y+56),14.,1.,RED)

func tag_new(r,id):
	var p=Vector2(r.position.x+18,r.position.y+21)
	dot(p,12.,RED)
	label("!",p.x,p.y+6,18,PAPER,1,.5)
	if id!="":zone(id,r)

func strip_buttons():
	var labels=["map","notes","sit","pause"]
	var titles=[ui("map")+"  {map}",ui("notes")+"  {notes}",ui("sit")+"  {meet}",ui("pause")+"  {back}"]
	var starts=1562.
	for i in range(labels.size()-1,-1,-1):
		if not has("case") and i<3:continue
		var w=text_w(titles[i],21,2)+39.
		var r=Rect2(starts-w,30,w+9.,50.)
		var in_focus=zone(labels[i],r)
		slab(r,GOLD if in_focus else INK,PAPER,2.,11.)
		label(titles[i],r.get_center().x,62,21,INK if in_focus else PAPER,2,.5)
		starts-=w+4
	if not has("case"):
		word_button("tips",ui("tips")+"  {tips}",Rect2(1291,28,135,52),22,PAPER,GOLD)

func marker(p,highlight,selected,others):
	var id="touch:"+p.id
	var aim=spot_point(p)
	var goal=Vector2(p.x,p.y)
	if p.has("actor"):goal.y=p.stand-p.height-7
	elif p.act=="call":goal.y=p.y-81
	elif p.act.begins_with("go:"):goal.y=p.y-68.
	elif not others:goal.y-=54
	else:goal.y-=41
	var pointer=selected or focus==id
	if not others and not highlight and not pointer:
		if opt.help>0 and has("case") and not p.has("actor"):
			dot(aim,6.5,INK)
			dot(aim,4.3,PAPER)
		if opt.help>0 and has("case") and p.has("actor"):
			spot_title(cast[p.actor].name,Rect2(goal.x-51,goal.y-37,102,33),PAPER,INK,19)
		return
	var topic0=agenda.short if highlight and not others else spot_label(p)
	var px=25 if highlight or pointer else 21
	var w=text_w(topic0,px,1)+41.
	var h=47 if px==25 else 39
	var lift=sin(tick*3.4)*3.1 if opt.motion==0 and highlight else .0
	var c=Vector2(clampf(goal.x,40.+w*.5,1560.-w*.5),goal.y-17.+lift)
	if others and p.has("tag"):c=point_array(p.tag)
	var r=Rect2(c-Vector2(w*.5,h*.5),Vector2(w,h))
	var pale=GOLD if highlight else PAPER
	if pointer:pale=RED
	var ink0=PAPER if pointer else INK
	var node=c+Vector2(-2,h*.5+15)
	if p.has("tag") and others:
		rule(c,aim,INK,6.)
		rule(c,aim,pale,2.)
	slab(Rect2(r.position+Vector2(4,5),r.size),INK,null,0.,10.)
	panel([c+Vector2(-12,8),c+Vector2(11,8),node],pale,INK,6.)
	spot_title(topic0,r,ink0,pale,px)
	panel([c+Vector2(-11,9),c+Vector2(10,9),node-Vector2(0,3)],pale)
	zone(id,r,true)
	if highlight and not has("case"):
		for side in [-1.,1.]:
			for j in [-1.,.0,1.]:
				var s=c+Vector2(side*(w*.5+9.),j*13)
				var e=s+Vector2(side*(23.+(1.-absf(j))*9.),j*13.)
				rule(s,e,INK,8.)
				rule(s,e,GOLD,4.)

func closest_exit():
	# Follow the two signposted routes only. Extra interior doors are optional.
	var next_room=target_room()
	if next_room==room:return 0
	var best=sets.size()+1
	var dir=0
	for key in ["left","right"]:
		var here=room
		for n in sets.size():
			here=sets[here][key]
			if here==next_room:
				if n<best:
					best=n
					dir=-1 if key=="left" else 1
				break
	return dir

func street_hud():
	var intro=not has("case")
	var showall=hold_list>.0 or opt.help==2
	var objective=target_room()==room
	var show_next=opt.help>0 or intro or showall
	var targets=present(room)
	zone("walk",Rect2(0,100,1600,798),false)
	var closest=""
	var best=9e5
	for p in targets:
		var hitbox=point_zone(p)
		var id="touch:"+p.id
		zone(id,hitbox)
		if hitbox.has_point(mouse):
			var d=((mouse-spot_point(p))/hitbox.size).length()-(.09 if objective and p.id==target_id() else .0)
			if d<best:
				best=d
				closest=p.id
	if closest!="":zone("touch:"+closest,Rect2(mouse-Vector2(1,1),Vector2(2,2)),false)
	if not destination.is_empty():
		var pos=target_pos
		var a=16.+2.*sin(8.*tick)
		state(pos,.0,Vector2(1,.38))
		hoop(ZERO,a,INK,8.)
		hoop(ZERO,a,GOLD,4.)
		state()
	if intro and destination.is_empty() and not showall:
		var box0=Rect2(77,180,428,168)
		var tip=Vector2(267,443)
		ball(Rect2(box0.position+Vector2(5,6),box0.size),tip,INK,INK,4.,2.68)
		ball(box0,tip,PAPER,INK,5.,2.68)
		block(cfg.intro,box0.grow_individual(-25,-16,-25,-16),27,INK,2,1.35,true,true)
		zone("touch:phone",box0)
	for p in targets:
		if intro and not p.id in ["phone","chung"] and not showall and p.id!=closest:continue
		if p.id==closest:continue
		marker(p,objective and p.id==target_id() and show_next,false,showall)
	if closest!="":
		var q=spot_at(room,closest)
		marker(q,objective and q.id==target_id() and show_next,true,showall)
	if show_next:ticket(Rect2(23,24,499,91))
	strip_buttons()
	var top=sets[room].name
	if not intro:spot_title(top,Rect2(672,23,256,52),PAPER,INK,25)
	if not intro:
		var next_way=closest_exit() if show_next else 0
		for s in [-1,1]:
			var other=sets[room].left if s<0 else sets[room].right
			var title=sets[other].name
			var r=Rect2(17 if s<0 else 1374,826,209,56)
			var h=zone("door:"+str(s),r)
			var goal=next_way==s
			var ink0=INK if goal else PAPER
			var bg=RED if h else GOLD if goal else INK
			if h:ink0=PAPER
			slab(r,bg,INK if goal else PAPER,2.,13.)
			var c=r.get_center()
			mark_arrow(c+Vector2(72*s,0),17.,s,ink0)
			label(title,c.x-18*s,c.y+8,23,ink0,1,.5,141)
			if goal and other!=target_room() and not showall:
				var info=ui("direction").replace("%s",sets[target_room()].name)
				label(info,c.x,813,19,PAPER,2,.5,216,5,INK)
	var near=nearest()
	var line=""
	var want="tips"
	var bg=INK
	if intro:
		line=ui("firsthelp") if destination.is_empty() else ui("walkhelp")
		want="touch:phone"
	elif not near.is_empty() and destination.is_empty() and not showall and closest=="":
		line="{interact}     "+spot_label(near)
		want="touch:"+near.id
	elif showall:line=ui("walkhelp")
	elif opt.help>0:
		if idle_for>=float(cfg.walk.automatic_after):
			line=ui("gohint")+"   {travel}  "+ui("guide")
			want="plan"
		elif step_nr<=2 and destination.is_empty():line=ui("walkhelp")
		else:
			line="{nearby}   "+ui("peek")+"       {tips}   "+ui("tips")
	if line!="":
		var w=clampf(text_w(line,22,2)+61.,200.,1090.)
		var r=Rect2(800.-w*.5,829,w,49)
		var h=zone(want,r)
		slab(r,RED if h else bg,INK,2.,12.)
		label(line,800,862,22,GOLD if want.begins_with("touch") and not h else PAPER,2,.5,w-34.)
	if not intro and opt.help>0:
		var r=Rect2(26,115,198,46)
		var h=zone("travel",r)
		slab(r,RED if h else INK,INK,2.,11.)
		label("{travel}   "+ui("guide"),r.get_center().x,146,21,PAPER,1,.5,175)
