extends RefCounted
## Pose solver. Each joint is expressed in the torso's moving local frame.
## Limb and weapon arcs have independent easing, anticipation and follow-through.
const R=preload("res://scripts/rules.gd")
const Parts=preload("res://scripts/props.gd")
const Choreo=preload("res://scripts/choreo.gd")
const Hands=preload("res://scripts/handles.gd")
const INK=Color("#171425")
const PAPER=Color("#fff9e7")
const SCALE=[1.04,1.0,0.94,1.04,1.02,1.04,1.03,0.97]
var parts=Parts.new()
var pen:CanvasItem
var list:Array=[]
var base:=Transform2D.IDENTITY
var tint:=Color.WHITE
var flash:=false
var outline:=true
var shadow:=false
var id:int
var ink:=INK
var fill:Color
var focus:Vector2
var edge:Vector2
var focus_set:bool
var markers:Dictionary

static func trans(x:float=0.0,y:float=0.0,angle:float=0.0,sx:float=1.0,sy:float=1.0) -> Transform2D:
	return Transform2D(deg_to_rad(angle),Vector2(sx,sy),0.0,Vector2(x,y))

static func punch_value(c:int,a:String,t:int,actual:Array=[]) -> float:
	if a not in R.ATTACK:
		return 0.0
	var m=actual if not actual.is_empty() else R.move(c,a)
	var u:float=t-m[0]
	if u<0:
		return clampf((u+3)/3.0,0.0,1.0)**3
	var last:int=(m[12]-1)*m[13]
	if m[12]>1 and u<last:
		return 0.46+0.54*pow(0.5+0.5*cos(TAU*u/m[13]),1.5)
	if u<last+m[1]-1: return 1.0
	var v:=clampf((u-last-m[1]+1)/minf(15.0,m[2]),0.0,1.0)
	return (1.0-v)*(1.0-v)

func _sprite(key:String,tf:Transform2D):
	list.append([key,tf])

func prop(key:String,at:Vector2,angle:float=0.0,sx:float=1.0,sy:float=1.0) -> Transform2D:
	var tf:=base*trans(at.x,at.y,angle,sx,sy)
	_sprite(key,tf)
	return tf

func trace(tf:Transform2D,tip:Vector2,root:Vector2=Vector2.ZERO):
	focus=tf*tip
	edge=tf*root
	focus_set=true

func _arm(tf:Transform2D, start:Vector2, end:Vector2, bend:float, size:float, color:Color):
	var delta:=end-start
	var dist:=delta.length()
	var elbow:Vector2=(start+end)*0.5+Vector2(0,clampf(bend,-dist*0.42,dist*0.42))
	if dist<70 and end.y>start.y:
		elbow=Vector2(start.x+signf(start.x)*17,end.y+12)
	elif dist<65:
		elbow=Vector2(end.x+signf(end.x)*7,start.y+4)
	var points:=PackedVector2Array()
	for j in 9:
		var u:float=j/8.0
		points.push_back(start.lerp(elbow,u).lerp(elbow.lerp(end,u),u))
	list.append(["arm",tf,points,size,color,start])

func _stroke(points:PackedVector2Array,radius:float,color:Color):
	if points.size()<4 or radius<6 or points[0].distance_squared_to(points[-1])>6000:
		pen.draw_polyline(points,color,radius*2.0,true)
		pen.draw_circle(points[0],radius,color,true,-1.0,true)
		pen.draw_circle(points[-1],radius,color,true,-1.0,true)
	else:
		# Round joints remain smooth when the elbow folds almost completely.
		for v in points: pen.draw_circle(v,radius,color,true,-1.0,true)

func _render(back:int,frame:Transform2D):
	var silhouette:bool=back>0
	var under:Color=PAPER if back==1 else Color("221931")
	var offset:=Transform2D(0,Vector2(4,7)) if back==2 else Transform2D.IDENTITY
	for item in list:
		var where:Transform2D=offset*frame*item[1]
		var k:String=item[0]
		if k=="face":
			if not silhouette and not flash:
				pen.draw_set_transform_matrix(where)
				_face(item[2],item[3],item[4],item[5])
			continue
		pen.draw_set_transform_matrix(where)
		if k=="arm":
			var radius:float=item[3]
			if silhouette:
				_stroke(item[2],radius+10.2,under*tint)
			else:
				_stroke(item[2],radius+5.2,ink)
				_stroke(item[2],radius,PAPER*tint if flash else item[4]*tint)
				if id not in [0,6] and not flash:
					var shoulder:Vector2=item[5]
					pen.draw_circle(shoulder-Vector2(signf(shoulder.x)*5,5),radius+2.1,item[4]*tint,true,-1.0,true)
				if id==4:
					var at:Vector2=item[2][-1]
					var delta:Vector2=(at-item[2][2]).normalized()
					for l in [-1.0,0.0,1.0]:
						var vec:Vector2=delta.rotated(l*0.74)
						pen.draw_circle(at+vec*(radius+1),7,ink,true,-1.0,true)
					for l in [-1.0,0.0,1.0]:
						var vec:Vector2=delta.rotated(l*0.74)
						pen.draw_circle(at+vec*(radius-2),5.6,Color.WHITE*tint,true,-1.0,true)
					pen.draw_circle(at,radius-1,Color.WHITE*tint,true,-1.0,true)
		else:
			var piece:Array=parts.atlas[k+"!" if silhouette or flash else k]
			var mod:Color=(Color(0.135,0.10,0.19) if back==2 else Color.WHITE)*tint
			pen.draw_texture_rect(piece[0],piece[1],false,mod)

func _dot(x:float,y:float,r:float,col:Color=INK):
	pen.draw_circle(Vector2(x,y),r,col*tint,true,-1.0,true)

func _line(coords:Array, width:float=4,col:Color=INK):
	var pts:=PackedVector2Array()
	for i in range(0,coords.size(),2):
		pts.push_back(Vector2(coords[i],coords[i+1]))
	_stroke(pts,width*0.5,col*tint)

func _poly(coords:Array, color:Color, thickness:float=3.5):
	var pts:=PackedVector2Array()
	for i in range(0,coords.size(),2):
		pts.push_back(Vector2(coords[i],coords[i+1]))
	pen.draw_colored_polygon(pts,color*tint)
	pts.push_back(pts[0])
	pen.draw_polyline(pts,ink,thickness,true)

func _face(mood:String,blink:bool,phase:float,victory_tick:int):
	var gap:float=16 if id!=6 else 17
	if id==6:
		_dot(gap,1,16.3,Color("c33e36"))
		_dot(gap,1,12,Color("fff5de"))
	for side in [-1,1]:
		var x:float=gap*side
		if mood=="ko":
			_line([x-5,-4,x+4,5],3.7)
			_line([x+5,-4,x-4,5],3.7)
		elif mood=="pain":
			_line([x+5*side,-6,x-4*side,0,x+6*side,4],4.3)
		elif mood=="happy":
			_line([x-6,1,x-2,-4,x+2,-4,x+6,1],4.2)
		elif mood=="panic":
			_dot(x,-1,8.4)
			_dot(x,-1,5.1,PAPER)
			_dot(x,-2,2.8)
		elif blink or id==7:
			_line([x-4,-0.6*side,x+3,0.6*side],5)
		else:
			_dot(x,0,4.8 if id!=2 else 4.0)
		if mood=="fight":
			_line([x+6*side,-10,x-6*side,-6],3.5)
	if id in [0,1,2,3]:
		_dot(-3,9,5.7)
		_dot(3,9,5.7)
		_dot(0,12,5.2)
		if mood=="panic":
			_dot(0,27,13)
			_dot(0,27,9,Color("813752"))
			_line([-5,31,2,31,5,32],3.6,Color("ff9c91"))
		if mood in ["fight","happy","pain"]:
			_poly([-9,17,0,16,10,17,8,24,5,28,-4,28,-8,24],Color("773448"),3.3)
			_line([-4,24,2,23,5,24],3.1,Color("ff998d"))
		_line([-16,15,-13,18,-6,18,0,14,6,18,12,18,16,15],4.6 if id!=2 else 3.6)
	elif id==7:
		_poly([-7,8,5,8,10,11,17,12,23,16,20,24,11,26,-9,25,-18,21,-19,16,-14,11],Color("ffedbb"),3.9)
		_dot(4,13,1.6)
		_dot(-3,13,1.5)
		if victory_tick>=9:
			# Keep his neutral expression from the group picture. Only after
			# winning does he slide his own pair of shades into place.
			var u:=clampf((victory_tick-9.0)/12.0,0,1)
			var y:float=-36.0*pow(1-u,2.0)+sin(u*TAU*1.25)*1.5
			_line([-38,y-8,38,y-8],4.7)
			_line([-5,y-4,5,y-4],3.9)
			for x in [-18,18]:
				_poly([x-15,y-8,x+15,y-8,x+12,y+5,x+6,y+9,x-7,y+9,x-12,y+5],Color("25203d"),3)
				_line([x-7,y+3,x+1,y-5],2.6,PAPER)
				_line([x-1,y+4,x+5,y-2],1.8,Color("93d9e9"))
	else:
		var open:bool=mood in ["happy","fight","pain"]
		var orange:=Color("f6ae36")
		_poly([-20,13,-6,9,0,7,6,8,13,12,23,14,14,19,2,21,-8,19],orange,4.0)
		if open:
			_poly([-16,15,0,19,21,14,5,29,-3,29],Color("a84242"),3.7)
		_line([-19,13,-8,13,3,15,20,14],3.6)
	if mood=="pain":
		_dot(-22,10,3.5,Color("50d9ff"))
		_dot(-26,17+sin(phase)*1.5,2.6,Color("50d9ff"))

func show(canvas:CanvasItem, c:int, root:Transform2D, action:String="idle", tick:int=0, seconds:float=0.0, options:Dictionary={}):
	pen=canvas
	id=c
	fill=Color(Parts.PELT[c])
	tint=options.get("tint",Color.WHITE)
	outline=options.get("outline",true)
	shadow=options.get("shadow",false)
	flash=options.get("flash",false)
	ink=INK*tint
	var sc:float=SCALE[c]
	base=root*trans(0,0,0,sc,sc)
	list=[]
	markers={}
	focus_set=false
	var raw:String=action
	action=R.anim(c,raw)
	var time:float=seconds+0.33*c
	var t:float=tick
	var rhythm:=sin(time*5.5)
	var follow:=sin(time*5.5-0.7)
	var stride:float=(t*0.40+0.14)*signf(float(options.get("stride",1)))
	var walk:=sin(stride if action=="walk" else time*15.0)
	var blink:bool=fmod(time+0.95*c,3.37)<0.105
	var x:=0.0
	var y:float=-114.0+rhythm*3.0
	var angle:float=2.0+0.9*follow
	var sx:float=1.0-rhythm*0.009
	var sy:float=1.0-rhythm*0.022
	var body_y:float=0
	var mood:="normal"
	var fore:=Vector2(93,-35+rhythm*6)
	var rear:=Vector2(-35,25+follow*6)
	var far_foot:=Vector2(35,103)
	var near_foot:=Vector2(-33,103)
	var fore_bend:=14.0
	var rear_bend:=31.0
	var hand_size:float=13.2 if c!=3 else 16.2
	var tail_angle:float=7*follow
	var prop_angle:float=0
	var reach:float=0
	var lean:=0.0
	var is_jump:bool=raw=="jump" or R.airborne(c,raw) or (raw=="rise" and t>6)
	var low:bool=options.get("low",false) or action in ["crouch","sweep","low"] or action=="rush" and c in [1,7]
	var ground:bool=not is_jump
	if low:
		sx=1.11
		sy=0.68
		y=-79+rhythm*1.9
		angle=7
		near_foot.x=-47
		far_foot.x=46
		tail_angle=12
	match action:
		"walk":
			x=3*walk
			angle=(9.0 if stride>0 else -6.0)+walk*3.1
			y-=absf(walk)*8.4
			fore+=Vector2(walk*19,-walk*14)
			rear+=Vector2(-walk*20,walk*11)
			far_foot+=Vector2(walk*25,-maxf(0,cos(stride))*24)
			near_foot+=Vector2(-walk*25,minf(0,cos(stride))*24)
			tail_angle+=walk*18
		"guard","block":
			mood="fight"
			var push:float=clampf(1-t/9,0,1) if action=="block" else 0
			angle=-7-push*9
			x=-7-push*9
			fore=Vector2(69,-62)
			rear=Vector2(45,-38)
			fore_bend=10
			rear_bend=14
			near_foot.x=-48
			far_foot.x=49
			prop_angle=-15
		"dash","back":
			var toward:bool=action=="dash"
			x=19 if toward else -19
			angle=35 if toward else -26
			sx=0.9
			sy=1.1
			y=-113
			rear=Vector2(-107,21)
			fore=Vector2(65,-49)
			far_foot+=Vector2(17*walk,0)
			near_foot+=Vector2(-21*walk,-6)
			tail_angle=25
			mood="fight"
		"jump":
			y=-107
			angle=7*sin(t*0.19)
			fore=Vector2(90,-66)
			rear=Vector2(-84,-29)
			near_foot=Vector2(-46,81)
			far_foot=Vector2(47,66)
			tail_angle=-25+12*sin(t*0.2)
		"recover":
			y=-93
			sy=0.79
			sx=1.17
			angle=11
			rear=Vector2(-73,43)
			fore=Vector2(78,38)
		"hurt","break":
			var pain:=0.45+0.55*maxf(0,1-t/10)
			x=-13*pain
			angle=-24*pain
			fore=Vector2(99,27)
			rear=Vector2(-96,-35)
			y=-106
			mood="pain"
			prop_angle=-21
			sy=0.95
		"launched":
			angle=-26-minf(t*5.0,80)
			y=-96
			fore=Vector2(90,-45)
			rear=Vector2(-99,-55)
			far_foot=Vector2(52,96)
			near_foot=Vector2(-51,97)
			mood="pain"
			ground=false
		"down":
			angle=-87
			y=-75+minf(1,t/4)*4
			sx=0.89
			fore=Vector2(59,32)
			rear=Vector2(-51,28)
			mood="ko"
			ground=false
		"win":
			var cheer:float=maxf(0,sin(time*7.4))
			angle=follow*9-4
			y-=cheer*22
			ground=false
			mood="happy"
			fore=Vector2(91,-78+16*follow)
			rear=Vector2(-88,-75+15*rhythm)
			tail_angle=32*rhythm
		"loss":
			angle=11
			fore=Vector2(66,43)
			rear=Vector2(-51,43)
			mood="pain"
			y=-95
			sy=0.81
	if raw=="drive":
		angle=29+sin(t*0.4)*3
		x=8
		sx=0.95
		sy=1.05
		fore=Vector2(47,-82)
		rear=Vector2(-116,34)
		tail_angle+=25
		far_foot.x+=17
		near_foot.x-=28
	elif raw=="crumple":
		var sag:float=smoothstep(2,31,t)
		angle=lerpf(-18.0,32.0,sag)
		y+=sag*37
		sy-=sag*0.27
		fore=fore.lerp(Vector2(87,66),sag)
		rear=rear.lerp(Vector2(-68,65),sag)
	elif raw in ["stun","wall"]:
		angle=-15*maxf(0,1-t/13)+13*sin(t*0.3)
		fore=Vector2(73,41)
		rear=Vector2(-65,33)
		y+=9+sin(t*0.3)*4
	elif raw=="caught":
		angle=19
		fore=Vector2(71,-61)
		rear=Vector2(-75,-84)
	var m:Array=options.get("move",[])
	var prep:=0.0
	var personal:bool=raw in R.SPECIALS or raw=="reply"
	var beat:=0.0
	if raw in R.ATTACK:
		if m.is_empty(): m=R.move(c,raw)
		reach=punch_value(c,raw,tick,m)
		prep=sin(PI*clampf(t/maxf(1,m[0]),0,1))
		beat=clampf((t-m[0])/maxf(1,m[13]),0,m[12]-1)
		mood="fight" if prep>0.1 or reach>0.1 else "normal"
		x+=-12*prep+17*reach
		angle+=-12*prep+15*reach
		sy*=1.0-0.06*prep
		sx*=1.0+0.05*prep
		rear=rear.lerp(Vector2(-75,26),reach)
		fore_bend=lerpf(23,1,reach)
		fore=fore.lerp(Vector2(42,3),prep).lerp(Vector2(143,-38),reach)
		near_foot.x-=12*reach
		tail_angle+=29*reach
		prop_angle=reach*43-prep*25
		match action:
			"jab":
				if raw in ["palm","lift"]:
					angle-=12*reach
					fore=Vector2(73,-28).lerp(Vector2(49,-65),prep).lerp(Vector2(142,-9 if low else -39),reach)
					rear=Vector2(-56,20).lerp(Vector2(12,-22),reach)
					hand_size+=4*reach
				elif raw=="dip":
					fore=Vector2(60,-9).lerp(Vector2(114,-21),reach)
				else:
					fore=fore.lerp(Vector2(118,-49),reach)
			"foot":
				var air_kick:bool=raw in R.JUMP
				var strength:int=["check","kick","round","j_lk","j_mk","j_hk"].find(raw)%3
				var pivot:float=([12,23,37] as Array)[strength]
				angle=10*prep-pivot*reach
				y-=prep*5
				x-=reach*15
				var boot:Vector2=Vector2(47,13).lerp(Vector2(55,-6),prep)
				if air_kick:
					angle-=reach*15
					boot=boot.lerp([Vector2(62,130),Vector2(91,172),Vector2(69,194)][strength],reach)
					near_foot=Vector2(-54,69)
				else:
					boot=boot.lerp([Vector2(132,46),Vector2(174,69),Vector2(191,75)][strength],reach)
					near_foot.x-=reach*9
				far_foot=far_foot.lerp(boot,clampf(prep+reach*2.3,0,1))
				fore=Vector2(68,-39).lerp(Vector2(78,-89),reach)
				rear=Vector2(-54,9).lerp(Vector2(-93,-31),reach)
				tail_angle-=reach*59
				prop_angle=-13*prep-34*reach
			"impact":
				angle=-31*prep+15*reach
				x+=-18*prep+7*reach
				y+=14*prep
				sy*=1.0-prep*0.12
				fore=Vector2(41,-36).lerp(Vector2(-8,-124),prep).lerp(Vector2(117,-96),reach)
				rear=Vector2(-98,24).lerp(Vector2(-51,2),reach)
				hand_size+=12*reach
				near_foot.x-=18*reach
				far_foot.x+=20*reach
			"over":
				angle-=17*prep
				angle+=23*reach
				y-=23*prep+10*reach
				fore=Vector2(65,-61).lerp(Vector2(7,-138),prep).lerp(Vector2(141,-47),reach)
				rear=Vector2(-89,-23)
				far_foot.y-=prep*57
				hand_size+=6*reach
			"low","sweep":
				var kick:=Vector2(179,83) if raw=="sweep" else (Vector2(155,82) if raw=="midlow" else Vector2(112,68))
				angle=-8*prep-(14 if raw=="sweep" else 8)*reach
				y+=12*reach
				fore=Vector2(63,-11)
				rear=Vector2(-73,69)
				far_foot=far_foot.lerp(kick,reach)
			"heavy","jump_h":
				fore=Vector2(70,-32).lerp(Vector2(-10,-109),prep).lerp(Vector2(156,-18),reach)
				hand_size+=8*reach
				angle+=10*reach-7*prep
				if action=="jump_h":
					fore=Vector2(90,-77).lerp(Vector2(148,42),reach)
					angle-=9*reach
					rear=Vector2(-96,-69)
					far_foot=Vector2(39,66)
					near_foot=Vector2(-44,70)
			"throw":
				fore=fore.lerp(Vector2(104,-60),reach)
				rear=rear.lerp(Vector2(103,17),reach)
				angle+=9*reach
			"rise":
				angle=-14*reach+14*prep
				y+=12*prep
				fore=fore.lerp(Vector2(103,-158),reach)
				near_foot=near_foot.lerp(Vector2(-39,116),reach)
				hand_size+=6*reach
				x+=20*reach
			"air":
				angle+=10*reach
				fore=fore.lerp(Vector2(142,59) if raw=="air_m" else Vector2(116,32),reach)
				far_foot.y=65
				near_foot=Vector2(-54,80)
			"dive":
				angle=-30*reach
				fore=Vector2(74,-69)
				rear=Vector2(-91,-68)
				far_foot=far_foot.lerp(Vector2(91,150),reach)
				near_foot=Vector2(-27,83)
				tail_angle=75
			"skill","rush":
				if action=="rush" and low:
					angle=(-51 if c==1 else -8)*reach
					y=-71
					fore=Vector2(69,-62)
					far_foot=far_foot.lerp(Vector2(50,126),reach)
					near_foot=near_foot.lerp(Vector2(-24,115),reach)
				elif c==3:
					fore=fore.lerp(Vector2(119,-41),reach)
					rear=rear.lerp(Vector2(110,21),reach)
					hand_size+=6*reach
					angle=reach*22-prep*24
				elif c==4:
					angle=reach*41-prep*22
					x+=28*reach
					rear=Vector2(-111,-7)
					fore=Vector2(69,19)
				elif c in [2,5,6] and action!="rush":
					angle=-prep*17+reach*10
					fore=Vector2(51,-28).lerp(Vector2(12,-133),prep).lerp(Vector2(125,-34),reach)
					rear=Vector2(-60,15)
					if c==2: prop_angle=reach*70-prep*48
				elif c==7:
					fore=Vector2(86,-49)
					rear=Vector2(59,11)
					angle=-12*prep+9*reach
				else:
					angle+=reach*(17 if action=="rush" else 5)
					rear=Vector2(-86,23)
					hand_size+=6*reach
					if c==1:
						fore=fore.lerp(Vector2(137,8),reach)
						rear=rear.lerp(Vector2(119,-35),1-reach if t>m[0] and t<m[0]+m[13] else 0)
						rear_bend=7
		# Poses for the eight artists' or players' personal techniques.
		if raw=="trick":
			match c:
				0:
					angle=-13*reach
					fore=Vector2(74,-71)
					rear=Vector2(55,8)
					fore_bend=6
					rear_bend=26
				1:
					angle=-24*reach
					fore=Vector2(67,-43)
					y=-71
					near_foot.x+=reach*5
					tail_angle=-34*reach
				2,5:
					angle+=26*reach
					fore=Vector2(69,-58).lerp(Vector2(126,31),reach)
					prop_angle=-5+13*reach
				3:
					angle-=10*reach
					fore=fore.lerp(Vector2(136,-62),reach)
					rear=rear.lerp(Vector2(139,-4),reach)
					rear_bend=9
				4:
					x+=33*reach
					angle+=8*reach
					fore=Vector2(43,22)
					rear=Vector2(-87,-4)
				6:
					angle+=13*reach
					fore=Vector2(-12,-102).lerp(Vector2(138,9),reach)
				7:
					angle-=20*reach
		if raw=="rise" and c==5:
			ground=false
			angle=-90*reach
			fore=Vector2(69,-62)
			far_foot=Vector2(46,91).lerp(Vector2(162,59),reach)
		if raw=="anti":
			angle=-12*reach
			sy+=reach*0.26
			y-=reach*19
		# The body anticipates and transfers weight before the hand catches up.
		if personal and raw not in R.ULTIMATES:
			match c:
				0:
					if raw=="skill":
						angle=-13*prep+12*reach
						x+=9*reach
						near_foot.x-=17*reach
				1:
					if raw=="rush":
						angle=-33*reach-16*prep
						y-=15*reach
						far_foot=far_foot.lerp(Vector2(104,150),reach)
						rear=Vector2(-85,31)
					elif raw=="rise":
						ground=false
						angle=-18*reach+11*prep
						far_foot=far_foot.lerp(Vector2(159,-54),reach)
						fore=Vector2(71,-27)
						rear=Vector2(-86,-41)
					elif raw=="skill":
						var turn:=cos(beat*PI)
						angle=-12*prep+14*reach*turn
						y+=reach*(7+10*sin(beat*PI))
						x+=10*reach
						near_foot.x-=25*reach*maxf(0,-turn)
						far_foot.x+=19*reach*maxf(0,turn)
						far_foot.y-=15*reach*maxf(0,-turn)
						tail_angle+=32*turn
						rear_bend=8
					else: tail_angle+=27*sin(t*0.42)
					if raw=="dive":
						angle=-33*reach+14*prep
						near_foot=Vector2(-66,31)
						rear=Vector2(-118,-13)
						fore=Vector2(116,-34)
				2:
					if raw=="dive":
						fore=Vector2(124,17)
						far_foot=Vector2(47,88)
						angle=11*reach
					if raw=="rush":
						angle=3+prep*12-11*reach
						y-=24+4*sin(t*1.3)
						x=0
						ground=false
						near_foot=Vector2(-60,81)
						far_foot=Vector2(49,83)
						fore=Vector2(66,-1)
						rear=Vector2(-64,31)
					else:
						angle+=reach*sin(beat*PI+0.1)*16
						
				3:
					if raw=="rise":
						angle=13*prep-23*reach
						fore=Vector2(60,-18).lerp(Vector2(86,-92),reach)
						rear=Vector2(-35,19).lerp(Vector2(-89,-68),reach)
						mood="panic" if reach>0.3 else "fight"
					elif raw in ["trick","rush"]:
						angle=prep*(-17)+22*reach
						x+=reach*12
						sy*=1.0-prep*0.12
						rear=Vector2(-42,16).lerp(Vector2(18,12),reach)
						if raw=="rush" and t>m[0]*0.48:
							mood="panic"
							angle+=5*sin(t*1.3)
					elif raw=="dive": angle+=18*reach
				4:
					if raw=="skill":
						angle=6-prep*15+reach*(4+7*cos(PI*beat))
						rear=Vector2(-62,12)
						x=12*reach
					if raw=="trick":
						y+=15*reach
						angle=-12*prep+18*reach
					
				5:
					if raw in ["skill","trick"]: fore.x=maxf(90,fore.x)
					if raw=="dive":
						sx*=1+reach*0.27
						sy*=1+reach*0.25
				6:
					if raw=="trick": fore=Vector2(87,-77).lerp(Vector2(127,13),reach)
					if raw in ["rush","rise","super"]: angle=-21*prep+11*reach+8*sin(beat*PI)
		if raw in R.ULTIMATES:
			var shot:=Choreo.take(action,t,m,reach,prep,beat)
			var amount:float=shot.w
			x=lerpf(x,shot.x,amount)
			y=lerpf(y,shot.y,amount)
			angle=lerpf(angle,shot.angle,amount)
			sx=lerpf(sx,shot.s.x,amount)
			sy=lerpf(sy,shot.s.y,amount)
			fore=fore.lerp(shot.front,amount)
			rear=rear.lerp(shot.rear,amount)
			near_foot=near_foot.lerp(shot.heel,amount)
			far_foot=far_foot.lerp(shot.toe,amount)
			ground=shot.ground
			if amount>0.09: mood=shot.face
			hand_size*=lerpf(1.0,shot.arm,amount)
		if raw=="heavy":
			match c:
				0: fore=fore.lerp(Vector2(166,-63),reach)
				1:
					angle-=19*reach
					rear=Vector2(-74,-42)
				2:
					angle-=19*reach
					fore=fore.lerp(Vector2(155,-37),reach)
					prop_angle=-118*reach+41*prep
				3:
					angle=-23*prep+11*reach
					rear=Vector2(-69,-79).lerp(Vector2(139,-7),reach)
					hand_size+=6*reach
				4: angle+=12*reach
				5: y-=26*reach
				6:
					rear=Vector2(-105,-62)
					fore=fore.lerp(Vector2(121,-93),reach)
		if raw=="round" and c==4:
			near_foot.y-=52*maxf(0,-cos(beat*PI))
			far_foot.y+=39*cos(beat*PI)*reach
		if raw=="rush" and c==3:
			angle=27*prep+17*reach
			fore=Vector2(108,-51)
			rear=Vector2(-89,17).lerp(Vector2(103,18),reach)
			far_foot.x+=37*sin(t*0.68)
			near_foot.x-=37*sin(t*0.68)
		if raw=="rise" and c in [2,3]: ground=true
		if raw=="rise" and c==4:
			mood="panic"
			angle=-22*reach
			fore=Vector2(85,-170)
			rear=Vector2(-82,-118)
		if raw=="dive" and c==4:
			angle=18*prep-6*reach
			fore=Vector2(94,-25)
			rear=Vector2(-99,-38)
			mood="panic"
			far_foot=Vector2(37,105)
		if raw=="rush" and c==4:
			angle=32*reach-12*prep
			fore=Vector2(107,-63)
			rear=Vector2(-101,16)
		if raw=="dive" and c==6:
			angle=41*reach
			fore=Vector2(111,-61)
			rear=Vector2(-115,-45)
			far_foot=Vector2(121,109)
		if options.get("od",false):
			hand_size+=3*reach
			sx+=0.06*reach
			angle-=6*prep
		if options.get("boost",false): x+=14*reach
	if raw=="parry":
		angle=-4
		x=2
		fore=Vector2(91,-73+4*rhythm)
		rear=Vector2(77,-2-3*rhythm)
		y-=5
		near_foot.x=-59
		far_foot.x=47
	if raw=="wall":
		var slump:=smoothstep(8,33,t)
		angle=lerpf(-6,27,slump)
		y+=41*slump
		sy=1.05-0.4*slump
		sx=0.93+0.2*slump
		fore=Vector2(119,-82).lerp(Vector2(77,55),slump)
		rear=Vector2(-91,-109).lerp(Vector2(-77,64),slump)
		far_foot=Vector2(73,83+19*slump)
		near_foot=Vector2(-55,76+27*slump)
	if raw=="caught":
		ground=false
		near_foot=Vector2(-45,68)
		far_foot=Vector2(43,71)
	var clasp:Dictionary=options.get("clasp",{})
	if not clasp.is_empty():
		var bend:float=clasp.bend*0.01
		angle=clasp.lean*clasp.facing
		y=-104-17*bend
		x=10
		sy=0.87+0.21*bend
		sx=1.09-0.13*bend
		near_foot.x=-63
		far_foot.x=67
		hand_size=17 if c==3 else 14
		ground=not clasp.air
		mood="fight"
		if clasp.get("toss",false):
			var phase:float=clasp.phase
			var peak:=sin(PI*phase)
			match c:
				0:
					if clasp.back and phase>0.55:
						mood="panic"
						angle-=25.0*peak
					elif not clasp.back: y-=21*peak
				1:
					mood="happy"
					angle+=10*sin(phase*TAU*2)
				2:
					if clasp.back:
						mood="happy"
						angle+=11*peak
				3:
					if clasp.back:
						mood="happy" if phase<0.76 else "fight"
						sy+=0.07*peak
					else: angle-=12*peak
				4:
					if not clasp.back: mood="panic"
				6:
					if clasp.back and not clasp.air:
						angle+=13*sin(phase*TAU*3)
						y+=8*sin(phase*TAU*3)
				7:
					if clasp.back: mood="happy"
	if c==7:
		lean=-7
		if raw=="dive": far_foot=Vector2(44,83)
	if c==6 and ground: y-=13
	var torso:=base*trans(x,y,angle+lean,sx,sy)
	_sprite("tail"+str(c),torso*trans(-46,69,tail_angle if c!=6 else -13+follow*4))
	# Separate feet use inverse transforms to keep weight on the floor.
	if ground:
		var grounded:Transform2D=torso.affine_inverse()*base
		var fy:float=-15 if c not in [2,3,6] else -20
		var stance:float=absf(walk)*6 if action=="walk" else 0.0
		var near_y:float=fy+minf(0,near_foot.y-102)-stance
		var far_y:float=fy+minf(0,far_foot.y-104)
		near_foot=grounded*Vector2(near_foot.x,near_y)
		if action not in ["low","sweep","foot"] and not (action=="rush" and low):
			far_foot=grounded*Vector2(far_foot.x,far_y)
	var arm_col:Color=fill
	var arm_start:=Vector2(55,1)
	if id==3 and action in ["walk","idle","crouch"]:
		fore=Vector2(43,29+rhythm*7)
	if c==7 and raw not in R.ATTACK and action in ["walk","idle","jump","crouch","back","dash"]:
		fore=Vector2(77,-43+rhythm*2)
		rear=Vector2(62,13+rhythm*2)
	if c==6: arm_col=Color("794d43")
	if c==2 and raw not in R.ATTACK and action not in ["down","win","block","guard","hurt","launched"]:
		rear=Vector2(-65,22+rhythm)
		fore=Vector2(83,-38+follow*6)
	# Props in the hand pass behind fingers and in front of the torso.
	# Keep a consistent layer for the whole motion, including anticipation.
	var hands:bool=personal and c!=7 and clasp.is_empty()
	# The far arm emerges from behind the body, except for grabs and guard.
	var over:bool=action in ["guard","block","throw"] or c in [3,7] or hands
	if not over: _arm(torso,arm_start,fore,fore_bend,hand_size,arm_col)
	_sprite("body"+str(c),torso)
	if c==0:
		_sprite("scarf",torso*trans(0,7,follow*2-0.08*angle,1,1+rhythm*0.035))
	elif c==3:
		_sprite("hood",torso*trans(0,-76,3*follow-0.09*angle))
	elif c==4:
		_sprite("ribbon",torso*trans(0,-103,6*follow-0.26*angle,0.9,1+rhythm*0.08))
	elif c==6:
		_sprite("crest",torso*trans(6,-80,follow*2-0.1*angle))
	elif c==7:
		_sprite("tuft",torso*trans(1,-104,-0.15*angle))
	var face_y:float=[-62,-60,-59,-64,-60,-57,-61,-58][c]
	var face_x:float=11.0 if c!=6 else 6.0
	list.append(["face",torso*trans(face_x+reach*3,face_y+body_y+rhythm*0.7),mood,blink,time,tick if action=="win" else -1])
	if c==2:
		_sprite("hat",torso*trans(0,-101,follow*2.5-0.13*angle+3))
	if c==7:
		# Aim in stage axes. A crouched or rolled torso must not steer a
		# ground-level sweep into the air. Both grips follow the same shaft.
		var eel_angle:float=7+follow*4-0.8*angle
		var eel_pos:=Vector2(81,-67+follow*3)
		var eel:Transform2D=torso*trans(eel_pos.x,eel_pos.y,eel_angle)
		if raw in R.ATTACK and action not in ["foot","throw"]:
			var real:Array=options.get("move",[])
			if real.is_empty(): real=R.move(c,raw)
			var extent:float=clampf(real[4]/1.072,129,456)
			var stretch:float=clampf(extent/271.0,0.94,1.65)
			var degrees:float=89.0
			var target:=Vector2(extent-107*stretch,-116)
			var anchor:Transform2D=base.affine_inverse()*eel
			var origin:Vector2=anchor.origin
			var initial:=rad_to_deg(anchor.get_rotation())
			var amount:=reach
			if options.get("closeup",false):
				amount=minf(0.47,amount)
				target=Vector2(minf(119,target.x),-144)
				degrees=53
				stretch=0.98
			if real[10]=="low":
				degrees=92
				target.y=-46
				if raw=="sa2": target.y=-52+sin(t*0.4)*9
			elif action=="rise":
				target=Vector2(73,-173)
				degrees=31
				stretch=1.07
			elif action=="dive":
				target=Vector2(107,-52)
				degrees=123
				stretch=1.13
			elif raw in ["trick","over"]:
				target.y=-116
				degrees=96
				target.x=maxf(target.x,159)
				var raise:float=sin(PI*clampf(t/maxf(1,real[0]),0,1))
				initial=lerpf(initial,41,raise)
				origin=origin.lerp(Vector2(144,-211),raise)
			elif raw in ["dip","lift"]: target.y=-69
			elif raw in ["air","air_m","jump_h"]: target.y=-34; degrees=112
			if raw=="impact": degrees=101; target.y=-101
			if raw=="sa1":
				target.y=-118-42*cos(beat*PI)
				degrees=89-12*cos(beat*PI)
			if raw=="super":
				target.y=-121+43*cos(beat*PI)
				degrees=87+11*cos(beat*PI)
			var pos:Vector2=origin.lerp(target,amount)
			eel=base*trans(pos.x,pos.y,lerpf(initial,degrees,amount),1,lerpf(1,stretch,amount))
			var grip:Transform2D=torso.affine_inverse()*eel
			fore=grip*Vector2(0,lerpf(22,50,amount))
			rear=grip*Vector2(0,lerpf(77,111,amount))
		_sprite("eel",eel)
		if raw in R.ATTACK and action not in ["foot","throw"]: trace(eel,Vector2(0,-105),Vector2(0,48))
	if not clasp.is_empty():
		var grip_space:=torso.affine_inverse()*base
		var toward:Vector2=clasp.target
		toward.x=maxf(5,toward.x)
		var perp:=Vector2(-toward.y-95,toward.x).normalized()
		var palm:Vector2=toward+Vector2(0,96)
		palm=palm.normalized()*maxf(56,palm.length()-54)-Vector2(0,96)
		fore=grip_space*(palm+perp*48)
		rear=grip_space*(palm-perp*51)
		fore_bend=12
		rear_bend=17
	if hands:
		var grip_points:Array=Hands.place(self,torso,fore,rear,raw,t,m,reach,prep,beat,options)
		fore=grip_points[0]
		rear=grip_points[1]
	if c==7 and raw in ["super","sa1","sa2"]:
		var appear:float=Hands.envelope(t,m)
		_sprite("phones",torso*trans(-15,-59,-6,appear,appear))
		if raw=="super" or raw=="sa2":
			_sprite("flag",torso*trans(-65,1,-13+18*sin(t*0.48),-appear,appear))
	if c==2:
		if raw!="rush": _sprite("board",torso*trans(1,36+follow*2,6-prop_angle*0.23,0.95,0.95))
		var stylus:=torso*trans(fore.x+5,fore.y-4,29+prop_angle)
		if hands:
			var aim:float=145 if raw=="rush" else (-88+prep*109+15*reach)
			if raw in ["dive","trick"]: aim=-41+prep*77
			if raw=="sa1": aim=-90-33*prep
			if raw=="sa2": aim=-25+17*sin(beat*PI)
			if raw=="super": aim=-86+59*cos(beat*PI)-32*prep
			stylus=torso*trans(fore.x,fore.y,aim-angle)
		if raw!="rise":
			_sprite("stylus",stylus)
			if raw!="rush" and action not in ["foot","low","sweep"]: trace(stylus,Vector2(0,49),Vector2(0,0))
	if over: _arm(torso,arm_start,fore,fore_bend,hand_size,arm_col)
	_arm(torso,Vector2(-59,4),rear,rear_bend,hand_size,arm_col)
	# A sweep extends the leg. Short boots cover the ankle joint.
	# In deep leans a pinned foot can otherwise disconnect from the pelt.
	if near_foot.distance_to(Vector2(-31,64))>61 and action not in ["down","launched"]:
		_arm(torso,Vector2(-29,59),near_foot,10,14.2,fill)
	if far_foot.x>82 or far_foot.y>127 or (action=="foot" and reach>0.13) or (ground and far_foot.distance_to(Vector2(30,64))>64):
		_arm(torso,Vector2(30,64),far_foot,-16 if action=="foot" else 3,16.5,fill)
	_sprite("foot"+str(c),torso*trans(near_foot.x,near_foot.y,-angle-9+4*follow))
	_sprite("foot"+str(c),torso*trans(far_foot.x,far_foot.y,-angle+9+25*reach))
	if markers.has("axle"):
		var unfold:float=markers.axle.x
		var scale:float=clampf(m[4]/184.0,0.88,1.18)*unfold
		var bed:=Vector2(0,-11-1.8*sin(t*1.6))
		var truck:=prop("tipper",bed,-1.6*reach+1.6*prep,scale,unfold)
		for wheel in [-71,-21,116]:
			prop("wheel",Vector2(wheel*scale,-22),t*27+wheel,unfold,unfold)
		trace(truck,Vector2(174,-43),Vector2(66,-51))
		markers.axle=base*Vector2(-71*scale,-22)
	if not focus_set:
		if action in ["foot","low","sweep","dive","spiral"] or (raw=="rise" and c in [1,5]) or (action=="rush" and low):
			trace(torso,far_foot,Vector2(30,64))
		else: trace(torso,fore,arm_start)
	var frame:Dictionary={"list":list,"id":id,"tint":tint,"flash":flash,"outline":outline,"shadow":shadow,
		"tip":focus,"root":edge,"torso":torso.origin,"fore":torso*fore,"rear":torso*rear,
		"foot":torso*far_foot,"head":torso*Vector2(face_x,face_y),"base":base.origin,
		"reach":reach,"prep":prep,"beat":beat,"marks":markers}
	if not options.get("defer",false): render(canvas,frame)
	return frame

func render(canvas:CanvasItem,pose:Dictionary,camera:Transform2D=Transform2D.IDENTITY):
	pen=canvas
	list=pose.list
	id=pose.id
	tint=pose.tint
	ink=INK*tint
	flash=pose.flash
	if pose.shadow: _render(2,camera)
	if pose.outline: _render(1,camera)
	_render(0,camera)
	pen.draw_set_transform_matrix(Transform2D.IDENTITY)
