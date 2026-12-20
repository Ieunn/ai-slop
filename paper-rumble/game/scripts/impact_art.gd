extends "res://scripts/toss_art.gd"
## World-space cues. Freeze frames are sampled from the simulation so the
## counter-impact, throw and parry poses remain pinned in rollback play.
const SKY:=Color("59edff")
const RETURN:=Color("ed2363")
const GUARD:=Color("4293ff")
const LIME:=Color("77ff67")

func _shard(origin:Vector2,end:Vector2,half_width:float,col:Color):
	var side:Vector2=(end-origin).normalized().orthogonal()*half_width
	if half_width<=0.2 or (end-origin).length_squared()<2: return
	var mid:=origin.lerp(end,0.44)
	g.draw_primitive(PackedVector2Array([origin,mid-side,end,mid+side*0.54]),
		PackedColorArray([Color(col,0.1*col.a),col,col,Color(col,0.53*col.a)]),PackedVector2Array())

func _spray(at:Vector2,dir:int,strength:float,alt:Color,age:float):
	# Broad strokes hug the striking arm. Individual drops have a ballistic tail.
	for j in 21:
		var a:=sin(12.511*j+3.2)
		var b:=cos(62.28*j+0.77)
		var extent:=strength*(149+93*b+9*j)
		var end:=at+Vector2(-dir*extent,a*(57+extent*0.51)+30*age)
		var mid:=at.lerp(end,0.48)+Vector2(-dir*24,-51+17*a)
		var h:Color=alt if j%4!=1 else (GOLD if j%3 else PAPER)
		if j%3!=2:
			_bow(end,mid,at,(18+j%4*9)*strength,Color(h,0.92))
		circle(end.x,end.y,(5+9*absf(b))*strength,Color(h,0.83))
		circle(end.x-dir*25,end.y+a*15,4*strength,Color(h,0.98))

func _impact_ink(p:Dictionary,d:Dictionary):
	if p.a!="impact": return
	var f:=1-smoothstep(28,38,p.t)
	if f<0.04: return
	var dir:int=p.face
	var heat:=smoothstep(0,14,p.t)*0.66+0.34
	var contact:=smoothstep(19,26,p.t)
	var origin:Vector2=d.torso.lerp(d.tip,0.18+0.73*contact)
	var tone:Color=RETURN if p.counter_di else Color("ff4525")
	var trim:Color=SKY if p.counter_di else GOLD
	var pct:float=f*heat
	var spine:=origin+Vector2(28*dir,-23)
	# Ragged diagonal underpainting and two different forward slashes.
	for sign_ in [-1,1]:
		var curve:=Vector2(-dir*262,-166*sign_)*pct
		var from:=spine+curve*1.5
		var elbow:=spine+Vector2(-dir*150,sign_*46)
		_bow(from,elbow,spine,151*pct,Color(DEEP,f))
		_bow(from-Vector2(0,15*sign_),elbow,spine,117*pct,Color(tone,f))
	_spray(origin,dir,pct,tone,p.t*0.015)
	for j in 4:
		var start:=Vector2(-dir*(428-j*26),(-234+j*86))*pct+spine
		var control:=spine+Vector2(-dir*206,121-j*69)
		_bow(start,control,spine,11+j*3,Color([trim,PAPER,INK,tone][j],f))
	if contact>0.04:
		_spray(d.tip,-dir,contact*pct*0.82,trim,0.46)
	if p.counter_di:
		_swoop(d.torso,223*heat,0.3+p.t*0.093,3.19+p.t*0.093,36*pct,Color(trim,f))
		_swoop(d.torso,237*heat,3.53+p.t*0.093,6.5+p.t*0.093,19*pct,Color(PAPER,f))

func _od_light(p:Dictionary,d:Dictionary):
	if not p.od: return
	var f:float=(1-smoothstep(R.end_active(p.m),R.end_active(p.m)+7,p.t))*minf(1,0.39+p.t*0.28)
	if f<0.04: return
	var home:Vector2=d.torso
	_rim(home,194,GOLD,f*1.4)
	for j in 3:
		var from:float=p.t*0.11*p.face+2.1*j
		var radius:float=150+21*j+11*cos(p.t*0.28+j)
		_swoop(home,radius,from,from+1.86,(23-j*5)*f,Color(PAPER if j==1 else GOLD,0.94*f))
	for j in 11:
		var u:=fposmod(j*0.53+p.t*0.041,1.0)
		var x:float=home.x+sin(j*4.79)*142
		var y:float=home.y+94-u*280
		_shard(Vector2(x,y+48),Vector2(x+p.face*9,y-15),f*(1+7*(1-u)),Color(GOLD,f))
		if j%3==0: shine(x,y,7+7*f,Color(PAPER,f),u)
	if p.t>=p.m[0]-1 and p.m[10] not in ["stance","grab"]:
		var v:Vector2=d.tip-d.root
		_bow(d.tip-v*1.7-Vector2(0,17),d.tip-v*0.57+Vector2(0,63),d.tip,37*f,Color(GOLD,f))
		_bow(d.tip-v*1.9,d.tip-v+Vector2(0,53),d.tip,12*f,Color(WHITE,f))

func _wall_damage(p:Dictionary):
	if p.a not in ["wall","stun"]: return
	var f:float=minf(1.0,p.left/11.0)
	var origin:=Vector2(p.x+19*p.face,R.FLOOR-163)
	var col:Color=Color("ffad25") if p.a=="stun" else Color("96d9ff")
	var extent:=0.84+0.2*smoothstep(0,6,p.t)
	_rim(origin,196,col,0.88*f)
	for j in 14:
		var dir:=Vector2.from_angle(0.24+TAU*j/14.0)
		if dir.y>0.22: dir.y*=0.51
		var tangent:=dir.orthogonal()
		var reach:float=extent*(215+196*absf(sin(j*223.31)))
		var stem:=origin+dir*reach*0.36+tangent*sin(j*4.21)*32
		var elbow:=origin+dir*reach*0.64+tangent*cos(j*4.23)*37
		var edge:=origin+dir*reach
		if dir.y>0: edge.y=minf(edge.y,R.FLOOR+11)
		var v:=PackedVector2Array([origin,stem,elbow,edge])
		g.draw_polyline(v,Color(DEEP,0.93*f),11,true)
		g.draw_polyline(v,Color(col,0.94*f),6,true)
		g.draw_line(elbow,elbow+dir*34+tangent*61,Color(PAPER,f),3.5,true)
		g.draw_line(elbow,edge,Color(WHITE,f),2.4,true)
		if j%2: _shard(stem,edge+tangent*38,19*f,Color(col,0.56*f))

func _toss(poses:Array):
	var h:Dictionary=state.grab
	if h.is_empty(): return
	var start:Vector2=poses[h.i].fore
	var other:Vector2=poses[1-h.i].torso
	var attacker:Dictionary=state.p[h.i]
	var shade:Color=CANDY[attacker.c]
	var elapsed:int=h.tick
	var power:=sin(PI*clampf(float(elapsed)/h.length,0,1))
	var spin:float=deg_to_rad(h.roll)
	if h.window>0:
		ring(start.x,start.y,21+h.window*2,4,Color(WHITE,0.72))
		return
	var at:Vector2=poses[h.i].torso
	var dir:int=h.dir*(-1 if h.back else 1)
	var blend:float=power*0.93
	if attacker.c==5:
		for hook in [poses[h.i].fore,poses[h.i].rear]:
			g.draw_line(hook,other,SKY,6,true)
			g.draw_line(hook,other,WHITE,2,true)
	var radius:float=at.distance_to(other)
	if radius>38:
		for j in 3:
			var end:float=(other-at).angle()
			var from:float=end+dir*(1.72-0.22*j)
			_swoop(at,radius+29*j,from,end,(26-6*j)*blend,Color([shade,PAPER,shade][j],blend))
	for side in [-1,1]:
		var origin:Vector2=other+Vector2.from_angle(spin+PI*0.5)*side*109
		_shard(origin-Vector2(71*dir,43),origin,10*power,Color(PAPER,0.8))
	if h.a=="throw": _normal_toss(h,attacker.c,poses[h.i],other)
	if attacker.c==3 and h.a!="throw" and elapsed>9:
		var floor_:Vector2=Vector2(other.x,R.FLOOR)
		set_tf(world*Puppet.trans(floor_.x,floor_.y,0,1,0.18))
		ring(0,0,124+9*sin(elapsed*0.71),10,GOLD)
		set_tf(world)

func _focus_stage():
	var grade:String=state.pause_fx
	var dramatic:bool=grade in ["perfect","return","answer","tech","wall","dizzy","clash","crush","slam"]
	if state.freeze<=0 or not dramatic or state.cut>=0: return
	var pp:=grade=="perfect"
	var tech:=grade in ["tech","clash"]
	var wall:=grade in ["wall","dizzy"]
	var col:Color=SKY if pp else (MINT if tech else (GOLD if wall else RETURN))
	var delta:float=1-clampf(state.freeze/(23.0 if grade in ["perfect","return"] else (13 if tech else 16)),0,1)
	var value:=0.72+0.28*cos(delta*2.14)
	if not g.motion: value*=0.47
	var focus_id:int=maxi(state.focus,0)
	var who:Dictionary=state.p[focus_id]
	var target:=Vector2(who.x+who.face*73,R.FLOOR-who.y-128)
	if tech: target=Vector2((state.p[0].x+state.p[1].x)*0.5,623)
	if wall: target.x=state.p[1-focus_id].x
	box(0,0,1600,900,Color(Color("041634") if pp else DEEP,value*(0.77 if not tech else 0.44)))
	if pp:
		_rim(target,401,SKY,value*1.22)
		for j in 4:
			var radius:float=114+74*j+delta*60
			var turn:float=j*1.41+delta*1.45
			_swoop(target,radius,turn,turn+3.7,13+10*j,Color(GUARD if j%2 else SKY,value*0.65))
		for j in 32:
			var ray:=Vector2.from_angle(j*0.19635-0.6)
			var foot:=target+ray*(241+49*sin(j*1.25))
			g.draw_line(foot,foot+ray*(37 if j%4==0 else 14),Color(WHITE,value*0.9),5,true)
	elif not tech and not wall:
		_spray(target,who.face,1.71*value,col,delta)
		_spray(target,-who.face,1.21*value,Color("d33355"),delta)
	for j in 34:
		var dir:=Vector2.from_angle(0.183*j+0.37*sin(j*9.61))
		_shard(target+dir*1310,target+dir*(180+267*absf(cos(j*8.2))+110*delta),18+16*absf(cos(j*5.8)),Color(WHITE if j%5==1 else col,0.49*value))

func _shield(p:Dictionary):
	if p.a not in ["parry","block"]: return
	var blue:bool=p.a=="parry"
	var perfect:bool=state.focus==p.i and state.pause_fx in ["perfect","deflect"]
	var x:float=p.x+36*p.face
	var h:float=R.FLOOR-p.y-(79 if p.low else 131)
	set_tf(world*Puppet.trans(x,h,0,p.face,0.7 if p.low else 1))
	if blue or perfect:
		var pulse:=0.48+0.18*sin(p.t*0.31)
		var center:=Vector2(-58,0)
		_swoop(center,173,-1.43,1.43,51,Color(GUARD,pulse+0.18))
		_swoop(center,167,-1.31,1.31,26,Color(SKY,pulse+0.21))
		g.draw_arc(center,175,-1.14,1.14,33,Color(WHITE,0.91),4,true)
		for j in 4:
			var f:=fposmod(state.n*0.013+0.25*j,1.0)
			var spark:=center+Vector2.from_angle(f*2.22-1.11)*168
			shine(spark.x,spark.y,6+11*sin(PI*f),PAPER,f)
	else:
		# Ordinary guard is an opaque forearm brace, with no blue aura.
		var brace:=minf(1.0,0.32+p.left/12.0)
		_swoop(Vector2(-30,0),122,-0.72,0.72,19,Color(PAPER,brace))
		_swoop(Vector2(-30,0),134,-0.42,0.42,5,Color(WHITE,brace))
	set_tf(world)

func _event_art(ev:Dictionary):
	var u:float=clampf(ev.t/ev.life,0,1)
	var a:=1.0-u
	var v:=1.0-pow(a,3)
	var pos:Vector2=ev.at
	var sign_:int=ev.face
	var tech:bool=ev.kind=="tech"
	if tech or ev.kind=="grab":
		# Two facing links close to grab, snap apart to escape.
		set_tf(world*Puppet.trans(pos.x,pos.y,-24 if tech else 9))
		for j in [-1,1]:
			var offset:float=(23+126*v if tech else 54-33*v)*j
			var tone:Color=MINT if tech else (GOLD if ev.grade!="command" else RED)
			g.draw_arc(Vector2(offset,0),34,0.72 if j<0 else -2.42,5.55 if j<0 else 2.42,25,Color(INK,a),17,true)
			g.draw_arc(Vector2(offset,0),34,0.72 if j<0 else -2.42,5.55 if j<0 else 2.42,25,Color(tone,a),10,true)
			if tech:
				line(offset,0,offset+j*82,0,Color(PAPER,a),5)
		if tech:
			_shard(Vector2(-22,102),Vector2(17,-113),24*a,Color(WHITE,a))
			shine(0,0,54*a,Color(SKY,a))
		set_tf(world)
	if ev.kind=="parry":
		var pp:bool=ev.grade=="perfect"
		var radius:float=(34+124*v)*(1.08 if pp else 0.64)
		if pp:
			_shard(pos-Vector2(119,144),pos+Vector2(139,179),31*a,Color(SKY,a))
			_shard(pos-Vector2(181,-110),pos+Vector2(165,-101),20*a,Color(WHITE,a))
			for j in 12:
				var l:=Vector2.from_angle(TAU*j/12.0+0.2)
				_shard(pos+l*radius,pos+l*(radius+46),10*a,Color(SKY,a))
		_disc(pos,radius,sign_,u*2.4,Color(SKY,a))
	if ev.kind=="slam":
		if ev.a=="throw" and ev.value: _toss_end(ev,pos,u)
		sharp_splash(pos,147*a+16,GOLD,ev.t*41)
		set_tf(world*Puppet.trans(pos.x,pos.y,0,1,0.23))
		ring(0,0,88+224*v,16*a+1,Color(PAPER,a))
		set_tf(world)
	if ev.kind=="hit" and ev.a=="impact":
		var grade:bool=ev.grade=="return"
		for j in 24:
			var angle:float=j*2.38
			var r:float=(94+178*absf(cos(j*4.37)))*(1.3 if grade else 1.0)
			var l:=Vector2.from_angle(angle)*r
			var col:Color=[PAPER,GOLD,RETURN if grade else RED][j%3]
			_shard(pos+l*(0.12+0.42*v),pos+l*(0.58+v),a*(13+14*(j%2)),Color(col,a))
		if grade:
			_swoop(pos,112+169*v,-2.69+u,2+u,22*a+0.1,Color(RETURN,a))
	if ev.kind=="hit" and ev.a in R.ULTIMATES:
		var hue:Color=CANDY[ev.c]
		var amp:float=1.25 if ev.a=="super" else 0.95
		for j in 3:
			var arc:=TAU*j/3.0+v
			_swoop(pos,(62+112*v)*amp,arc,arc+1.94,24*a+0.1,Color(hue if j else GOLD,a))
