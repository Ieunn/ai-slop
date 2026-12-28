extends "res://code/story.gd"

const CAST_CENTERS = [269,244,239,269,239,234]
const RUN_CENTERS = [222,200,178,154,224,202,176,155]
const RUN_GROUND = [482,482,482,482,483,482,483,480]
const FRAMES = {"you":0,"bride":1,"groom":2,"cook":3,"lu":4,"dir":5}
const FACES = [1,1,-1,1,-1,-1]
var target_x = -1.0
var manual_target=""
var stage_lens=Transform2D.IDENTITY
var desired = ""
var targets = {}
var art_points = {}
var drive = 0.0
var walk_beat = 0.0
var face_now = 1.0
var rot_t = 0.0
var anim_hold = 0.0
var pulse = 0.0
var pan = 0.0
var dot_pos = Vector2.ZERO
var dot_t = 0.0
var room_time = 0.0
var last_keydir = 0
var show_hot = false
var near_id = ""
var transition = 0.0
var screen_stamp = ""
var focus_line = ""
var focus_time = 0.0
var focus_hue = MILK
var focus_loc = Vector2.ZERO
var fade_t = 0.0
var room_requested = ""
var one_shots = []
var back_age = 0.0

func reset_motion():
	manual_target=""
	target_x=-1.0
	desired=""
	drive=0
	face_now=g.dir
	rot_t=0.0
	walk_beat=0.0
	anim_hold=0.0
	held=false
	dot_t=0.0
	pressed_id=""
	back_age=0
	focus_time=0
	if mode!="stage":
		show_hot=false
	if mode!="talk":
		says={}
		decisions=[]

func stage_back():
	if mode!="stage":
		return
	if g.act==2 and not test("+request"):
		save_to()
		return
	if g.act==2 and g.proof.size()>=1 and not flag("dinner_call"):
		g.flags.dinner_call=true
		talk("midcall","stage")
	elif g.act==2 and g.proof.size()>=2 and not flag("interference"):
		g.flags.interference=true
		talk("second_call","stage")
	elif g.act==2 and g.proof.size()>=3 and not flag("last_knock"):
		g.flags.last_knock=true
		talk("last_knock","stage")
	else:
		save_to()

func speak_float(s,pos=Vector2(800,270),dur=3.8,tone=MILK):
	focus_line=s
	focus_time=dur
	focus_hue=tone
	focus_loc=pos

func active_points(r):
	var res = {}
	var room = room_data[r]
	for a in room.spots:
		if check(a[4]):
			var z=a[2]
			res[a[0]]={"label":a[1],"area":Rect2(z[0],z[1],z[2],z[3]),"toe":a[3],"event":a[5],"live":false}
	for a in room.actors:
		if check(a[5]):
			var w = 148 if a[0] in ["cook","dir","bride"] else 116
			var subject = actor(a[0])
			if a[0]=="coat" and flag("met_he"):
				subject=actor("he")
			res[a[0]]={"label":subject,"area":Rect2(a[1]-w/2,a[2]-a[3],w,a[3]-15),"toe":a[1],"event":a[6],"live":true}
	return res

func prominent(id):
	if g.act!=2:return false
	match id:
		"guest":return not test("+request")
		"curtain":return test("+request") and not g.proof.is_empty()
		"silver":return test("+request") and g.proof.is_empty()
		"spool":return not test("^tape")
		"sea_line":return not test("^water")
		"cage":return not test("^lift")
		"bell":return not test("+mute")
		"sound_gate":return g.room=="deck" and not test("^tape")
		"deck_gate","galley_gate": return test("+request") and g.room=="hall" and g.proof.is_empty()
	return false

func start_walk(id,pos):
	if mode!="stage" or modal!="":
		return
	desired = id.trim_prefix("at.")
	var pts = active_points(g.room)
	if pts.has(desired):
		var t=pts[desired]
		target_x=t.toe
		if t.live:
			target_x += (-128 if g.x<t.toe else 128)
			if target_x>1490 or target_x<95:
				target_x = t.toe + (-128 if t.toe>800 else 128)
		elif not t.event.begins_with("walk:"):
			target_x+=(-95 if g.x<t.toe else 95)
		if t.live and absf(g.x-t.toe)<207 or (not t.live and absf(g.x-t.toe)<195):
			target_x=g.x
	else:
		desired=""
		target_x=pos.x
	target_x=clampf(target_x,75,1525)
	dot_pos=Vector2(target_x,room_data[g.room].base+3)
	dot_t=0.49
	focus_time=0.0
	if absf(g.x-target_x)<6.0:
		arrive()

func arrive():
	var id=desired
	var events=active_points(g.room)
	desired=""
	target_x=-1.0
	dot_t=0.0
	drive=0
	if id!="" and events.has(id):
		var loc=events[id]
		if absf(loc.toe-g.x)>45:
			g.dir=signf(loc.toe-g.x)
		if not loc.event.begins_with("walk:"):
			look_here=loc.area.get_center()
		fire(loc.event)
		look_here=Vector2(-1,-1)

func fire(event):
	focus_time=0
	if event.begins_with("walk:"):
		var destination = event.get_slice(":",1)
		change_room(destination)
	else:
		var follow=call("follow_pin",event)
		talk(follow if follow!="" else event,"stage")

func change_room(dest):
	var last=g.room
	g.came=last
	g.room=dest
	var start_left= (last=="deck" and dest in ["hall","sound"]) or (last=="hall" and dest=="galley") or (last=="sound" and dest=="deck")
	g.x=174 if start_left else 1426
	g.dir=1.0 if start_left else -1.0
	fx("thud",0.22,1.3)
	room_time=0
	reset_motion()
	pan=0.0
	transition=0.20 if quality.motion else 0.0
	save_to()
	if not flag("in_"+dest):
		g.flags["in_"+dest]=true
		if "enter_"+dest in nodes:
			talk("enter_"+dest,"stage")
			return
	if g.act==2 and not flag("after_"+dest):
		g.flags["after_"+dest]=true
		if "after_"+dest in nodes:
			talk("after_"+dest,"stage")

func world_time(d):
	room_time+=d
	back_age+=d
	focus_time-=d
	dot_t-=d
	anim_hold-=d
	rot_t-=d
	var keydir = 0
	if not debug_run:
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			keydir-=1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			keydir+=1
	if keydir!=0:
		desired=""
		manual_target=""
		target_x=-1.0
		dot_t=0
	var speed = 411.0
	var wanted = keydir*speed
	if target_x>=0:
		var dx = target_x-g.x
		wanted = signf(dx)*minf(speed,sqrt(2*2320*absf(dx)))
	drive=move_toward(drive,wanted,d*2450)
	if absf(drive)>6:
		var prev=g.x
		g.x=clampf(g.x+drive*d,66.0,1534.0)
		var dist=absf(prev-g.x)
		if dist>0.005:
			if anim_hold<=0.0:
				walk_beat=1.01
			var old=walk_beat
			walk_beat = fmod(walk_beat+dist/39.6,8.0)
			if (old<4 and walk_beat>=4) or old>walk_beat:
				fx("sole" if walk_beat>3 else "heel",0.36,1.02+0.045*sin(time))
			g.dir=signf(drive)
			anim_hold=0.078
	if face_now!=g.dir:
		face_now=g.dir
		rot_t=0.105
	if target_x>=0 and (absf(g.x-target_x)<2.8 or (target_x-g.x)*wanted<0):
		g.x=target_x
		arrive()
	if mode!="stage":
		return
	if g.room=="hall" and g.act==2 and back_age>18 and absf(drive)<1.0:
		var hint="ledger" if not test("+request") else ("miss" if g.proof.is_empty() else "wait")
		if not flag("whisper_"+hint):
			g.flags["whisper_"+hint]=true
			speak_float(house.pauses[hint],Vector2(735,233),4.0)

func on_ground(p,w=117.0):
	stage_position(p,0,Vector2(1.0,0.107))
	blob(Vector2.ZERO,w,Color(TAR,0.83))
	stage_position(Vector2.ZERO)
	pen(p-Vector2(w*1.23,0),p+Vector2(w*0.96,0),TAR,2)

func figure(key,x,y,h,side,shade=Color.WHITE):
	on_ground(Vector2(x,y-2),95 if key!="cook" else 109)
	var sc=h/495.0
	var idle_y=cos(1.67*tick+x/174.0)*1.32
	var turn=1.0
	if key=="you" and rot_t>0:
		turn=1.0-0.19*sin(PI*rot_t/0.105)
	var plate=plates.cast.get(key,"")
	var walking=key=="you" and anim_hold>0 and mode=="stage"
	if walking and private_walk:plate="w"+str(wrapi(int(walk_beat),0,8)+1)
	if has_plate(plate):
		var dip=0.
		var lean=0.
		if walking and quality.motion:
			dip=sin((walk_beat-.35)*PI*.5)*(1.2 if private_walk else 3.5)
			if not private_walk:lean=sin(walk_beat*PI*.25)*.024
		stage_position(Vector2(x,y),lean,Vector2(side*turn,1))
		private_person(plate,h+idle_y-dip,shade)
	elif key=="coat":
		stage_position(Vector2(x,y),0,Vector2(side,1))
		var ss=float(h)/1000.0
		sprite("keeper",Rect2(-360*ss,-1010*ss,680*ss,1024*ss),Rect2(856,0,680,1024),shade)
	elif key=="you" and anim_hold>0 and mode=="stage":
		var fr=wrapi(int(walk_beat),0,8)
		var ss=float(h)/471.0
		var bob=sin((walk_beat-0.35)*PI*0.5)*3.0 if quality.motion else 0.0
		stage_position(Vector2(x,y),0,Vector2(side*turn*ss,ss*(1.0-bob/h)))
		sprite("walk",Rect2(-RUN_CENTERS[fr],-RUN_GROUND[fr],384,512),Rect2((fr%4)*384,int(fr/4)*512,384,512),shade)
	else:
		var fr=FRAMES.get(key,0)
		stage_position(Vector2(x,y),0,Vector2(side*FACES[fr]*sc*turn,(h+idle_y)/495.0))
		sprite("cast",Rect2(-CAST_CENTERS[fr],-503,512,512),Rect2((fr%3)*512,int(fr/3)*512,512,512),shade)
	stage_position(Vector2.ZERO)

func inverted_cup(i,pos,w):
	var center_x=[265,767,1270][i]
	var h=w*1.1
	if lay("28",Rect2(pos-Vector2(w,h)*.5,Vector2(w,h))):
		if w>=34:call("draw_emblem",i,pos+Vector2(0,h*.11),w*.18)
		return
	sprite("wagers",Rect2(pos-Vector2(w/2,h/2),Vector2(w,h)),Rect2(center_x-245,260,490,539))

func world_shine():
	match g.room:
		"deck":
			for k in range(30):
				var x=217+fmod(k*69+tick*(-14 if k%2 else 15)+14000,1150.0)
				var y=502+fmod(9.17*k,65)
				var a=clampf(sin(tick*2+k*0.75),0,1)
				pen(Vector2(x,y),Vector2(x+8+a*21,y),Color(RICE,a*0.8),1.8)
			# Safety line, life ring, damp tracks.
			hair(Vector2(759,495),Vector2(807,712),Vector2(901,404),Vector2(693+4*sin(tick),698),TAR,11)
			hair(Vector2(759,495),Vector2(807,712),Vector2(901,404),Vector2(693+4*sin(tick),698),RED,7)
			hair(Vector2(806,712),Vector2(678,690),Vector2(852,754),Vector2(672,744),RED,6)
			hair(Vector2(680,690),Vector2(706,700),Vector2(709,639),Vector2(813,692),RED,6)
			if test("^water"):
				hair(Vector2(793,503),Vector2(654,499),Vector2(750,556),Vector2(623,450),RED,6)
				ring(Vector2(654,499),19,MILK,4)
			var p=Vector2(1280,550)
			ring(p,51,INK,27)
			ring(p,51,RED,22)
			for i in range(4):
				var a=PI*0.25+i*PI/2
				draw_arc(p,51,a-0.2,a+0.2,12,MILK,22,true)
			for k in range(4):
				var p1=Vector2(967+k*46,709+(k%2)*26-k*7)
				stage_position(p1,-0.07,Vector2(1,0.34))
				blob(Vector2.ZERO,20,Color(TAR,0.70))
				blob(Vector2(-28,2),7,Color(TAR,0.66))
			stage_position(Vector2.ZERO)
		"hall":
			call("draw_hall_set")
			if g.act>=2:
				if not flag("coin_played"):
					for i in range(3):
						inverted_cup(i,Vector2(761+i*47,620-i*2),42)
				skew(1015,555,80,54,TAR,8,5)
				skew(1018,551,76,47,RED,8,5)
				text_at(book_ui.on_set.double,1041,550,30,MILK,heavy)
				pen(Vector2(1045,606),Vector2(1102,595),TAR,4)
		"galley":
			lay("50",Rect2(1324,433,110,109))
			for i in range(3):
				var tt = fmod(tick*0.25+i*0.27,1)
				var a=Vector2(439+i*17,387-160*tt)
				hair(a,a+Vector2(13,-85),a+Vector2(29,-26),a-Vector2(21,48),Color(RICE,(1-tt)*0.70),4.0)
			if test("^lift"):
				star(Vector2(1370,520),16+sin(tick*2)*4,GOLD)
		"sound":
			ware(5,Vector2(1253,651),97)
			for k in range(21):
				var y=417+sin(k*0.62+tick)*10
				var h=6+cos(2.7*k)*10+sin(tick*2.5+k*0.7)*11
				pen(Vector2(1109+7*k,y-h),Vector2(1109+7*k,y+h),TAR,3)
			if test("^tape"):
				var p=Vector2(1428,525)
				draw_arc(p,34+fmod(tick*42,31),-2.2,-0.95,17,RED,4,true)

func bubble(text,pos,tone=MILK,above=true):
	var width=tw(text,23,heavy)+48
	var x=clampf(pos.x-width/2,20,1575-width)
	var y=clampf(pos.y,34,790)
	quad(Vector2(x-5,y-1),Vector2(x+width+5,y-5),Vector2(x+width,y+48),Vector2(x,y+52),TAR)
	center(text,Vector2(x+width/2,y+23),23,tone,heavy)
	if above:
		poly([Vector2(x+width*0.48,y+46),Vector2(x+width*0.52,y+60),Vector2(x+width*0.58,y+46)],TAR)

func stage_position(pos,turn=0.0,scale_by=Vector2.ONE):
	draw_set_transform_matrix(stage_lens*Transform2D(turn,scale_by,0.0,pos))

func prepare_lens():
	stage_lens=Transform2D.IDENTITY
	if close_scene():
		var k=1.0 if not quality.motion else 1.0-pow(1-clampf(beat_age/0.26,0.0,1.0),3)
		var z=1.0+0.09*k
		var c=Vector2(g.view[0],g.view[1])
		var desired_x=clampf(388.0-lerpf(c.x,g.x,0.35)*1.09,893.0-1600.0*1.09,0)
		var desired_y=clampf(449.0-c.y*1.09,-81,0)
		stage_lens=Transform2D(0.0,Vector2(z,z),0.0,Vector2(desired_x,desired_y)*k)
		draw_set_transform_matrix(stage_lens)

func world(hits=true):
	if g.room not in room_data:
		return
	var room=room_data[g.room]
	prepare_lens()
	blit(g.room,PAGE)
	world_shine()
	for a in room.actors:
		if check(a[5]):
			var direction=a[4]
			if close_scene() and absf(g.view[0]-a[1])<10 and absf(g.x-a[1])>25:
				direction=signf(g.x-a[1])
			figure(a[0],a[1],a[2],a[3],direction)
	if dot_t>0.0:
		stage_position(dot_pos,0,Vector2(1,0.28))
		ring(Vector2.ZERO,15+dot_t*31,Color(MILK,minf(dot_t*3,1)),3)
		stage_position(Vector2.ZERO)
	if mode=="talk" and g.face in ["hero","grin"] and not close_scene():
		on_ground(Vector2(g.x,room.base-2),92)
		double_body(g.x,room.base,room.hero,g.dir,true)
	else:
		figure("you",g.x,room.base,room.hero,g.dir)
		if mode=="stage" and g.act==2 and anim_hold<=0 and desired=="" and quality.motion and fmod(back_age,16.0)>14.10 and not g.stance.is_empty():
			var drift=sin(PI*(fmod(back_age,16.0)-14.10)/1.90)
			var ghost_x=g.x-g.dir*54*drift
			var shade=Color(1,1,1,0.58*drift)
			double_body(ghost_x,room.base,room.hero,g.dir,true,shade)
	stage_lens=Transform2D.IDENTITY
	draw_set_transform(Vector2.ZERO)
	if not hits:
		return
	targets=active_points(g.room)
	var hover = ""
	var near_distance=190.0
	near_id=""
	for k in targets:
		var t=targets[k]
		if hot("at."+k,t.area):
			hover=k
		var dis=absf(t.toe-g.x)+(0 if t.live else 20)
		if t.event.begins_with("walk:"):
			dis-=30
		if dis<near_distance:
			near_id=k
			near_distance=dis
	if not pad_help:
		manual_target=""
	elif targets.has(manual_target):
		near_id=manual_target
	for k in targets:
		var t=targets[k]
		var anchor=t.area.get_center()
		var is_exit=t.event.begins_with("walk:")
		if t.live:
			anchor.y=t.area.position.y-17
		var emphasis=prominent(k)
		var lit=hover==k or k==desired or (pad_help and k==near_id)
		if not is_exit and call("follow_pin",t.event)!="":
			var tint=ink(g.habits[0])
			var d=0.5+0.5*sin(tick*2.5+float(k.hash()%5))
			var at=anchor if t.live else anchor-Vector2(0,19)
			star(at,15+2*d,TAR)
			star(at,11+2*d,tint)
			if lit:
				waves(at-Vector2(41,9),at+Vector2(42,3),at+Vector2(-20,34),at-Vector2(26,23),tint,4,3)
			continue
		if is_exit and (lit or emphasis or show_hot or quality.hints or near_id==k):
			blob(anchor,20,Color(TAR,0.87))
			chevron(anchor+Vector2(2*sin(tick*3),0),anchor.x<750,Color(color_sheet[g.room]) if lit else MILK)
		elif lit or show_hot or emphasis or quality.hints:
			cue(anchor)
		elif not t.live and fmod(tick+float(k.hash()%57)/5.0,5.9)<0.84:
			star(anchor,9.5,MILK)
	if pad_help:
		hover=near_id
	if hover!="" and modal=="":
		var rect=targets[hover].area
		bubble(targets[hover].label,Vector2(rect.get_center().x,rect.position.y-80 if targets[hover].live else rect.get_center().y-95))
	elif focus_time>0:
		bubble(focus_line,focus_loc,focus_hue)
	if transition>0:
		box(0,0,1600,900,Color(TAR,clampf(transition*4.5,0,1)))

func cycle_near(dir):
	var items=targets.keys()
	items.sort_custom(func(a,b): return targets[a].toe<targets[b].toe)
	manual_target=items[wrapi(items.find(near_id)+dir,0,items.size())]
	near_id=manual_target

func stage_focus():
	if near_id!="":
		start_walk("at."+near_id,cursor)
