extends "res://src/calls.gd"
func launch(command):
	empty_input(true)
	if command=="table":room_enter();return
	if command=="calls":calls_start();return
	if command=="findChung":
		nav_go("rain","chung")
		return
	if command=="foley":foley_enter();return
	if command=="walktest":walking_test();return
	supper_enter(command)

func draw_bench():
	if act=="calls":call_stage();return
	if table_mode:draw_room203();return
	match act:
		"poster":poster_display()
		"film":draw_film()
		"drawer":draw_tray()
		"seats":draw_turntable()
		"foley":draw_reels()
		"walktest":draw_walk()

func tick_bench(dt):
	meter+=dt
	if act=="calls":calls_tick(dt);return
	supper_tick(dt)
	if act=="foley":tick_foley(dt)
	if act=="walktest":run_test(dt)
	if table_mode:table_blend=minf(1.,table_blend+dt*3.)
	booth_light=maxf(.0,booth_light-dt)

func handle_bench(id):
	if act=="calls":return call_command(id)
	if table_mode:return meet_actions(id)
	if act=="walktest":return walk_actions(id)
	if act=="foley":return tap_reels(id)
	if act in ["drawer","seats"]:return meal_key(id)
	return cut_command(id)

func drag_act(pos,stage):
	if act=="calls":drag_calls(pos,stage);return
	if table_mode:meet_pull(pos,stage);return
	if act=="film":film_drag(pos,stage)
	if act=="drawer":drawer_drag(pos,stage)
	if act=="seats":seat_drag(pos,stage)


# Keep the old room behind the next balloon just long enough for the eye
# to follow a gesture. No second set of letters, camera pan or full-screen flash.
var last_space={}
var trace_space={}
var fade_time=.0
var fade_span=.32

func record_space():
	if mode!="play" or opt.motion or act!="":
		last_space={}
		trace_space={}
		fade_time=.0
		return
	var setname="panel" if vignette!="" else "round" if table_mode else "street"
	var sheet=vignette if vignette!="" else nav.art if table_mode else sets[room].art
	var token=setname+"/"+sheet
	if last_space.get("token","")!=token:
		trace_space=last_space
		fade_span=maxf(.0,cfg.walk.get("overlap",.33)) if not trace_space.is_empty() else .0
		if not trace_space.is_empty() and trace_space.kind=="street" and setname=="street":
			fade_span=cut_duration
		fade_time=fade_span
		last_space={"token":token,"kind":setname,"sheet":sheet,"where":room,"guests":[]}
	if setname=="street":
		last_space.feet=feet
		last_space.dir=face
		last_space.time=walk_at
		last_space.phase=phase
		last_space.motion=moving
		last_space.cloth="coat" if has("wear") else "rig"
		last_space.phone=using_phone
	elif setname=="round":
		last_space.guests=active_members()
		last_space.speak=dialog()

func soft_change():
	if fade_time<=0. or trace_space.is_empty() or opt.motion or fade_span<=0.:return
	var a=smoothstep(.0,1.,fade_time/fade_span)
	var t=trace_space
	if not book.data.art.has(t.sheet):return
	art(t.sheet,FULL,a)
	if t.kind=="street" and sets.has(t.where):
		# The previous pose has no interaction targets. Its lettering has gone.
		for p in present(t.where):
			if p.has("actor"):crew_cut(p.actor,Vector2(p.x,p.stand),p.height,p.get("scale_x",1),rgb(WHITE,a),false)
		actor(t.cloth,t.feet,t.dir,sprite_scale(t.feet.y),t.phase,t.motion,t.time,"phone" if t.phone else "",rgb(WHITE,a))
	elif t.kind=="round":
		var o=Rect2(-162,425,1915,613)
		cutout("wood",oval_points(o.grow(-17),2.,90),o.grow(-17),Rect2(),rgb(WHITE,a))
		var n=t.guests.size()
		if n<1 or not nav.places.has(str(n)):return
		for i in n:
			var guest=t.guests[i]
			var p=nav.places[str(n)][i]
			var k=int(cast[guest].slot)
			var side=-1 if (i==0 and n==2 and k in [1,2,3,5]) or (p[0]>900 and k in [0,4]) else 1
			sitter(guest,Vector2(p[0],p[1]-(11 if t.speak else 0)),p[2],side,rgb(WHITE,a))
	state()
