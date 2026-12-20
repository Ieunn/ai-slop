extends "res://scripts/paint.gd"
## The simulation owns timing. Every stroke lives in stage space and follows
## the solved pose. Camera shake, pause and hitstop never add samples.
var world:=Transform2D.IDENTITY
var state:Dictionary
var fx
const CANDY:=[Color("ff693d"),Color("3eead7"),Color("b787ff"),Color("ffb02d"),
	Color("ff6551"),Color("48c5fa"),Color("b1ec59"),Color("ffcf40")]
const RIM:=[Color("ffcf72"),Color("85faff"),Color("ff8ec5"),Color("ffe7a0"),
	Color("ffde67"),Color("c9ffff"),Color("fff380"),Color("ff7156")]

func _swoop(center:Vector2,r:float,start:float,finish:float,w:float,col:Color):
	if w<=0.125 or col.a<0.01 or r<2 or absf(start-finish)<0.03: return
	w=minf(w,r*0.91)
	var pts:=PackedVector2Array()
	for k in 21:
		var u:=k/20.0
		pts.append(center+Vector2.from_angle(lerpf(start,finish,u))*r)
	for k in range(19,0,-1):
		var u:=k/20.0
		pts.append(center+Vector2.from_angle(lerpf(start,finish,u))*(r-w*sin(PI*u)))
	g.draw_colored_polygon(pts,col)

func _art(key:String,tf:Transform2D,shade:Color=Color.WHITE):
	var piece:Array=rig.parts.atlas[key]
	set_tf(world*tf)
	g.draw_texture_rect(piece[0],piece[1],false,shade)
	set_tf(world)

func _rim(at:Vector2,r:float,hue:Color,strong:float):
	# Soft pools of light leave the center for the drawn line.
	if r<1 or strong<0.01: return
	for j in 4:
		circle(at.x,at.y,r*(1-j*0.205),Color(hue,0.081*strong*(1+j*0.38)))

func _brush(path:PackedVector2Array,w:float,hue:Color,tip:float=0.14):
	# Draw the two halves of a pressure-sensitive ribbon separately. Small
	# quads tolerate reversals and curls that cannot be triangulated as a fan.
	if w<0.2 or hue.a<0.012 or path.size()<2: return
	var pair:=PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
	var colors:=PackedColorArray([hue,hue,hue,hue])
	var prev:=Vector2.ZERO
	var fade:=0.0
	var last:=path.size()-1
	for j in path.size():
		var u:=float(j)/last
		var tangent:=path[mini(last,j+1)]-path[maxi(j-1,0)]
		if tangent.length_squared()<0.0001: tangent=Vector2.RIGHT
		var normal:=tangent.normalized().orthogonal()
		var power:=maxf(0.0,sin(PI*pow(u,1.48)))
		var radius:float=w*(power*0.82+u*tip+0.019)
		var side:=radius*normal
		if j>0 and side.dot(prev)<0: side=-side
		var opacity:=hue.a*sqrt(u)
		if j>0:
			var p:=path[j-1]
			var q:=path[j]
			if p.distance_squared_to(q)>0.01:
				pair[0]=p+prev
				pair[1]=p-prev
				pair[2]=q-side
				pair[3]=q+side
				colors[0]=Color(hue,fade)
				colors[1]=Color(hue,fade*0.16)
				colors[2]=Color(hue,opacity*0.16)
				colors[3]=Color(hue,opacity)
				g.draw_primitive(pair,colors,PackedVector2Array())
		prev=side
		fade=opacity
	if w>2:
		var edge:=PackedColorArray()
		for j in path.size(): edge.append(Color(hue,hue.a*j/last*0.67))
		g.draw_polyline_colors(path,edge,minf(3.6,w*0.36),true)

func _bow(start:Vector2,control:Vector2,end:Vector2,w:float,hue:Color):
	var path:=PackedVector2Array()
	for i in 15:
		var u:=i/14.0
		path.append(start.lerp(control,u).lerp(control.lerp(end,u),u))
	_brush(path,w,hue,0.02)

func _ink(path:PackedVector2Array,w:float,accent:Color,rim:Color,weight:float):
	_brush(path,w*1.51,Color(accent,weight*0.32))
	_brush(path,w,Color(accent,weight))
	_brush(path,w*0.41,Color(rim,weight))
	_brush(path,w*0.115,Color(WHITE,weight*0.95))

func _track(p:Dictionary,d:Dictionary) -> PackedVector2Array:
	var buf:Array=fx.strokes[p.i]
	var start:int=state.time-p.t
	if not buf.is_empty() and (buf[-1][0]!=start or buf[-1][1]!=p.a or buf[-1][2]>p.t or buf[-1][4]!=p.face):
		buf.clear()
	if buf.is_empty() or buf[-1][2]!=p.t:
		buf.append([start,p.a,p.t,d.tip,p.face])
	else:
		buf[-1][3]=d.tip
	while not buf.is_empty() and buf[0][2]<p.t-6: buf.pop_front()
	var curve:=PackedVector2Array()
	for k in range(1,buf.size()):
		var a:Vector2=buf[maxi(0,k-2)][3]
		var b:Vector2=buf[k-1][3]
		var c:Vector2=buf[k][3]
		var e:Vector2=buf[mini(k+1,buf.size()-1)][3]
		if b.distance_squared_to(c)<2.25: continue
		# Discontinuities like switching hands start a fresh stroke.
		if b.distance_squared_to(c)>54000:
			curve.clear()
			continue
		if curve.is_empty(): curve.append(b)
		for n in 3:
			curve.append(b.cubic_interpolate(c,a,e,(n+1)/3.0))
	return curve

func _wake(p:Dictionary,d:Dictionary,hue:Color):
	var dir:int=p.face
	var speed:float=minf(1,absf(p.dx)/21.0+absf(p.dy)/48.0)
	if speed<0.18 or p.a not in ["dash","back","drive","dive","rise","rush","impact","super","sa1","sa2","trick"]: return
	var v:=Vector2(p.dx,-p.dy)
	if p.a=="drive": hue=Color("57f985")
	for k in 3:
		var joint:Vector2=[d.foot,d.torso,d.rear][k]
		var from:Vector2=joint-v*(5+k*0.83)+Vector2(-dir*14,(k-1)*30)
		_bow(from,from.lerp(joint,0.57)+Vector2(0,17-17*k),joint,(13+k*6)*speed,Color(hue if k!=2 else PAPER,0.64*speed))
	if p.y==0:
		var dust:Vector2=d.marks.get("axle",d.base+Vector2(-56*dir,-3))
		for j in 8:
			var u:=fposmod(state.time*0.093+0.63*j,1.0)
			var x:float=dust.x-dir*u*(90+87*speed)
			var y:float=R.FLOOR-4-absf(26*sin(u*PI))*absf(cos(4.4*j))
			circle(x,y,(4+9*sin(u*PI))*speed,Color(PAPER,0.76*(1-u)))

func _under(p:Dictionary,d:Dictionary):
	set_tf(world)
	var hue:Color=GOLD if p.od else CANDY[p.c]
	_wake(p,d,hue)
	if p.a not in R.ATTACK or state.phase!="fight":
		fx.strokes[p.i].clear()
		return
	var path:=_track(p,d)
	var special:bool=p.a in R.SPECIALS or p.a=="reply"
	var m:Array=p.m
	var age:float=p.t-m[0]
	var fade:float=(1.0-smoothstep(R.end_active(m)-1.0,R.end_active(m)+7.0,p.t))*smoothstep(-5.0,0.0,age)
	if p.c==0 and p.a=="sa2": hue=Color("574e89")
	if p.c==0 and p.a=="rise" and not p.od: hue=Color("28dca2")
	if p.c==3 and p.a=="sa1": hue=Color("48d8f2")
	if p.c==2 and p.a=="sa2" and p.marked_x>0:
		_dormitory(Vector2(p.marked_x,R.FLOOR-407),p.face,age,m[13],smoothstep(-7,0,age)*(1-smoothstep(31,42,age)))
	if fade<0.015: return
	var wide:float=clampf(9+m[3]*0.089,10,24)
	if p.od: wide+=11
	if p.a in R.ULTIMATES: wide+=12
	elif special: wide+=6
	if p.a=="impact": hue=RED
	if p.a=="drive" or p.boost: hue=Color("49ef79")
	if path.size()>1:
		_ink(path,wide,hue,RIM[p.c],fade*(0.99 if special or p.a in R.HEAVIES else 0.61))
	if not special: return
	_signature(p,d,fade,hue,age)
	set_tf(world)

func _over(p:Dictionary,d:Dictionary):
	if p.a not in R.ATTACK: return
	var m:Array=p.m
	var age:float=p.t-m[0]
	var active:float=(1-smoothstep(R.end_active(m)-1.0,R.end_active(m)+5.0,p.t))*smoothstep(-3.0,0.0,age)
	if active<0.025: return
	var hue:Color=GOLD if p.od else CANDY[p.c]
	var special:bool=p.a in R.SPECIALS or p.a=="reply"
	var energy:float=active*d.reach
	var tip:Vector2=d.tip
	var v:Vector2=tip-d.root
	if v.length()>2: v=v.normalized()
	if p.a=="throw" or m[10] in ["slip","stance","grab"]: return
	if p.c==6 and R.ranged(p.c,p.a) and age>=0: return
	if p.c==3 and p.a=="rise": return
	if p.c==0 and p.a=="sa1" and age>=0: return
	_rim(tip,40 if special else 21,hue,energy)
	if special or p.a in R.HEAVIES:
		var side:=v.orthogonal()
		var point:=tip+v*(29 if p.c==7 else 8)
		_bow(point-v*57+side*11,point-v*14+side*3,point,4.5,Color(PAPER,energy*0.9))
		var t:float=maxf(0,1-maxf(age,0)/8.0) if m[12]==1 else 0.38+0.62*absf(cos(d.beat*PI))
		shine(point.x,point.y,energy*(8+12*t),Color(WHITE,energy*0.98),0.4+age*0.07)
		for k in 3:
			var u:=fposmod(k*0.38+age*0.11,1.0)
			var at:=point-v*u*54+side*(7+u*27)*sin(k*3.9+1)
			circle(at.x,at.y,1+3*(1-u),Color(RIM[p.c],(1-u)*active))
	set_tf(world)

func _signature(p:Dictionary,d:Dictionary,f:float,hue:Color,age:float):
	var a:String=p.a
	var tip:Vector2=d.tip
	var home:Vector2=d.base
	var dir:int=p.face
	var m:Array=p.m
	var sa:bool=a in R.ULTIMATES
	var beat:float=d.beat
	var k:float=d.reach
	var shift:=Vector2(dir,0)
	var near:=tip-shift*86
	var strike:float=clampf(0.33+0.63*k,0,1)*f
	var rise:=a=="rise"
	var accent:Color=RIM[p.c]
	var end:=home+Vector2(m[4]*dir,-minf(m[6]-24,(m[6]+m[5])*0.48))
	match p.c:
		0:
			if a=="sa2":
				# A cooler return stroke cuts back through the lingering first arc.
				var from:Vector2=d.root
				for j in 2:
					var u:=smoothstep(-4,2,age-m[13]*j)
					var a1:=f*u*(1.0-smoothstep(4,12,age-m[13]*j))
					if a1<0.02: continue
					var sign_:int=1 if j==0 else -1
					var tail:=home+Vector2(dir*(46+33*j),-124+158*sign_)
					var mid:=from+shift*239
					var dest:=tip if j==1 or beat<0.5 else home+Vector2(232*dir,-294)
					var rim_color:=GOLD if j==0 else Color("b8c9ff")
					_bow(tail,mid,dest,81,Color(INK,a1*0.87))
					_bow(tail,mid,dest,58,Color("464464",a1))
					_bow(tail,mid+shift*30,dest,17,Color(rim_color,a1))
					_bow(tail,mid+shift*36,dest,6,Color(PAPER,a1))
			elif a in ["skill","rise","reply"]:
				var span:Vector2=tip-d.root
				var endcap:=span.normalized()
				var flip:=endcap.orthogonal()*dir
				for side in [-1,1]:
					var side_v:Vector2=flip*side
					_bow(tip-span*1.55+side_v*32,tip-span*0.75+side_v*11,tip+endcap*11,17*strike,Color(hue,0.86*f))
					_bow(tip-span*1.08+side_v*25,tip-span*0.3+side_v*14,tip+endcap*7,5*strike,Color(GOLD,f))
			elif a in ["sa1","super"]:
				var arc:Vector2=home+Vector2(-26*dir,-308-40*sin(PI*beat*0.5))
				_bow(home+Vector2(-165*dir,-45),arc,tip,21,Color(hue,0.74*strike))
				_bow(home+Vector2(-163*dir,-40),arc+Vector2(0,26),tip,10,Color(GOLD,0.94*strike))
			elif a=="dive": _plunge(tip,dir,hue,f)
		1:
			if d.marks.has("radio"):
				var antenna:Vector2=d.marks.radio
				for j in 3:
					var u:=fposmod(0.3*j+p.t*0.067,1.0)
					g.draw_arc(antenna,9+u*63,-2.59,-0.61,21,Color(hue,(1-u)*f),6,true)
			if a=="super":
				var prev:=home+Vector2(-224*dir,-121)
				for j in 35:
					var u:=j/34.0
					var phase:=fposmod(3.0*u-age/6.0,1.0)
					var amount:=maxf(0.0,1.0-absf(phase-0.6)*9.0)-0.43*maxf(0,1-absf(phase-0.45)*10)
					var point:=home+Vector2(dir*(-224+u*384),-121-amount*66)
					g.draw_line(prev,point,Color(PINK,0.76*strike),4,true)
					prev=point
			if a=="sa2" and d.marks.has("muzzle"):
				var pulse:=maxf(0.0,1.0-minf(absf(age),absf(age-m[13]))/5.0)
				var pos:Vector2=d.marks.muzzle
				if pulse>0.12:
					burst(pos.x,pos.y,48*pulse,7,GOLD,age*0.21)
					shine(pos.x,pos.y,37*pulse,WHITE)
				_reticle(Vector2(clampf(p.marked_x,65,1535),home.y-137+58*beat),44,Color("62fdee"),f)
			if a=="sa1":
				for j in 2:
					var at:=home+Vector2(0,-120)
					var start:=age*0.35+j*PI
					_swoop(at,157-24*j,start,start+2.87,35,Color(hue if j==0 else WHITE,f*0.86))
			if a=="dive": _plunge(tip,dir,hue,f)
			elif a in ["rush","trick","rise","skill","sa1"]:
				var control:=home+Vector2(94*dir,(19 if a=="rush" else -53))
				_bow(home+Vector2(-82*dir,-97),control,tip,22,Color(hue,0.73*strike))
				_bow(home+Vector2(-93*dir,-66),control+Vector2(0,30),tip,8,Color(accent,0.77*strike))
		2:
			if a=="rush":
				for j in 3:
					var pos:=tip+Vector2(-33*dir,-(j-1)*12)
					_bow(pos,pos+shift*38,pos+shift*66+Vector2(0,j*7-9),10,Color(GOLD,(1-j*0.19)*strike))
			elif a=="super":
				var n:=4
				for j in n:
					var elapsed:float=age-j*m[13]
					var alpha:float=smoothstep(-4.0,0.0,elapsed)*(1-smoothstep(3,13,elapsed))*f
					if alpha<=0.02: continue
					var col:Color=[hue,PINK,MINT,GOLD][j]
					var dest:Vector2=home+Vector2(m[4]*dir,-74-64*j)
					var center:=tip.lerp(dest,0.47)+Vector2(0,(-144 if j%2 else 92))
					var bridge:=PackedVector2Array()
					for i in 25:
						var u:=i/24.0*smoothstep(-4.0,0.0,elapsed)
						bridge.append(tip.lerp(center,u).lerp(center.lerp(dest,u),u))
					_ink(bridge,48,col,Color("fff4d6"),alpha)
					for i in 7:
						var spot:=bridge[3*i+3]+Vector2(cos(i*3.1)*13,sin(i*4.1+j)*44)
						circle(spot.x,spot.y,4+6*absf(cos(i*2.5)),Color(col,alpha))
			elif a=="rise":
				# The puff and stars originate at the barrel, never at the unused pen.
				var axis:Vector2=(tip-d.root).normalized()
				var u:=smoothstep(-1,6,age)
				var back:=1.0-smoothstep(4,13,age)
				_bow(d.root,tip+axis*91,tip+axis*158*u,47*u,Color(PINK,back*f))
				for i in 5:
					var ray:=axis.rotated((i-2)*0.39)
					var at:=tip+ray*u*(69+29*cos(i*4.4))
					var z:=0.64*u*back
					if z>0.01: _art("star",Puppet.trans(at.x,at.y,age*9+i*42,z,z),Color(WHITE,back*f))
			elif a=="dive":
				_bow(home+Vector2(-44*dir,-211),home+Vector2(209*dir,-19),tip,36,Color(PINK,0.8*strike))
				for i in 3:
					var r:=14+17*i+fposmod(age*3,17)
					var offset:=0.91 if dir>0 else PI-0.91
					g.draw_arc(tip,r,offset-0.61,offset+0.61,14,Color(MINT,0.87*strike),5,true)
		3:
			if a=="sa1":
				_current(tip,dir,age,strike*(1.0-smoothstep(0.0,5.0,age)))
			elif a=="rise":
				var source:Vector2=d.head
				var axis:=Vector2(0.54*dir,-0.83)
				for j in 4:
					var u:=fposmod(0.24*j+age*0.073,1.0)
					var center:=source+axis*(29+u*128)
					var spread:=axis.orthogonal()*(39+u*84)
					_bow(center-spread,center+axis*61,center+spread,9+8*u,Color(accent if j%2 else PAPER,(1-u)*strike))
			elif a=="dive": _plunge(tip,dir,hue,f)
			elif a=="sa2":
				for j in 4:
					var pink:=tip+Vector2(19*sin(j*3.9),-20-18*j+5*sin(age*0.65+j))
					shine(pink.x,pink.y,11+3*cos(j),PINK,j)
			elif a in ["trick","rush"]:
				for j in 3:
					var start:=home+Vector2(-160*dir,-39-56*j)
					_bow(start,near+Vector2(0,-40+30*j),tip,19,Color(accent,0.67*strike))
		4:
			if a=="skill" or a=="sa1":
				for j in 3:
					var u:=beat-j
					if absf(u)>0.92: continue
					var start:=home+Vector2(-40*dir,-211+41*j)
					_bow(start,start.lerp(tip,0.43)+Vector2(0,-54+54*j),tip,17,Color(GOLD,0.98*strike*(1-absf(u))))
			elif a in ["rise","dive","sa2","super"]:
				for j in [-1,1]:
					_bow(home+Vector2(-156*dir,48*j-129),near+Vector2(0,j*36),tip,13,Color(PAPER if j>0 else RED,0.87*strike))
				if a=="super":
					var span:=home+Vector2(-162*dir,-348)
					_bow(span,span+shift*241,end+Vector2(0,61*sin(beat*PI)),14,Color(GOLD,0.68*strike))
			elif a=="trick":
				var mark:Vector2=tip+Vector2(0,17)
				for j in 2:
					var r:=38+j*8+age*2
					g.draw_rect(Rect2(mark-Vector2.ONE*r,Vector2.ONE*2*r),Color(RED,0.82*strike),false,5,true)
		5:
			if a=="rise" or a=="dive": _plunge(tip,dir,hue,f)
			else:
				var count:int=4 if sa else 2
				for i in count:
					var start:Vector2=d.fore if i%2 else d.rear
					var at:Vector2=end if a in ["super","sa2"] else tip
					if a=="skill": at.y=home.y-45
					if a=="trick":
						at=home+Vector2([196,365,556][p.str]*dir,-43)
						at.x=clampf(at.x,76,1524)
					if a in ["super","sa2"]: at.y=home.y-50-53*i
					var node:=start.lerp(at,0.53)+Vector2(0,(22+36*sin(beat*PI+i))*(1 if i%2 else -1))
					var c:Color=[MINT,hue,GOLD,PINK][i]
					_bow(start,node,at,9,Color(c,strike))
					g.draw_line(start,node,Color(WHITE,strike*0.74),2,true)
					g.draw_line(node,at,Color(c,strike),3,true)
					circle(node.x,node.y,8,Color(c,strike))
					circle(node.x,node.y,4,Color(WHITE,strike))
		6:
			if a=="dive": _plunge(tip,dir,hue,f)
			if a=="sa2":
				var meet:=end+Vector2(0,-32-62*beat)
				for j in [-1,1]:
					var start:=meet+Vector2(155*j,150)
					_bow(start,meet+Vector2(113*j,-55),meet,26,Color(PINK if j==dir else accent,strike))
				# Converging paths, then a small heart on the second beat.
				if beat>0.6:
					var r:=38*smoothstep(0.60,1.0,beat)
					for j in [-1,1]:
						_bow(meet+Vector2(0,r*0.79),meet+Vector2(j*r*1.8,-r*1.1),meet,22,Color(PINK,strike))
			if d.marks.has("grill"):
				var hot:Vector2=d.marks.grill
				for j in 3:
					var stem:=hot+Vector2((j-1)*18,-13)
					_bow(stem+Vector2(0,-39-j*5),stem+Vector2(17*sin(p.t*0.37+j),-24),stem,4,Color(PAPER,0.77*strike))
		7:
			var speed:Vector2=(tip-d.root).normalized()
			var tangent:=speed.orthogonal()
			for j in [-1,1]:
				var start:Vector2=d.root-speed*91+tangent*j*49
				_bow(start,d.root.lerp(tip,0.34)+tangent*j*23,tip+speed*17,18,Color(RED if j>0 else GOLD,0.91*strike))
				_bow(start+tangent*5,d.root.lerp(tip,0.44)+tangent*j*43,tip,6,Color(PAPER,0.82*strike))
			if sa or a=="rush":
				for i in 16:
					var u:=fposmod(i/16.0+age*0.047,1.0)
					var x:float=home.x+dir*lerpf(-144,m[4],u)
					var width:float=(m[4]+144)/16.0
					var alpha:float=sin(u*PI)*strike
					quad([x,home.y-4,x+width,home.y-4,x+width+9,home.y+7,x+9,home.y+7],Color(PAPER if i%2 else RED,alpha))

func _plunge(tip:Vector2,dir:int,color:Color,f:float):
	for side in [-1,1]:
		var start:=tip+Vector2((-89+66*side)*dir,-162)
		_bow(start,tip+Vector2((-62+63*side)*dir,-93),tip,18,Color(color if side>0 else PAPER,0.84*f))

func _disc(pos:Vector2,r:float,dir:int,phase:float,hue:Color):
	for j in 3:
		var rot:=phase+TAU*j/3
		_swoop(pos,r,rot,rot+1.87,10,Color(hue,0.94))
		_swoop(pos,r*0.75,rot+0.32,rot+1.97,4,Color(PAPER,0.87))
		var pt:=pos+Vector2.from_angle(rot)*r
		shine(pt.x,pt.y,8,hue,phase*dir)

func _reticle(pos:Vector2,r:float,col:Color,alpha:float=1.0):
	for j in 4:
		var k:=PI*0.5*j
		var ray:=Vector2.from_angle(k)
		g.draw_line(pos+ray*r*0.6,pos+ray*r*1.22,Color(INK,alpha*0.69),7,true)
		g.draw_line(pos+ray*r*0.6,pos+ray*r*1.22,Color(PAPER,alpha),3,true)
		g.draw_arc(pos,r,k+0.18,k+1.39,15,Color(col,alpha),4,true)
	circle(pos.x,pos.y,4,Color(PAPER,alpha))

func _current(tip:Vector2,dir:int,age:float,alpha:float):
	# Spray follows the outside of the wave. The foam rolls back into it.
	var forward:=Vector2(dir,0)
	var blue:=Color("1e87ea",alpha)
	var foam:=Color("c0fbff",alpha)
	var cyan:=Color("2ed6ec",alpha)
	var length:=minf(181,67+age*16)
	_rim(tip,101,cyan,alpha)
	for j in range(-2,3):
		var off:=Vector2(0,27*j)
		var tail:=tip+off*0.74-forward*(length-24*absf(j))
		var bend:=tip+off*1.67-forward*length*0.43
		var front:=tip+off+forward*(33-17*absf(j))
		_bow(tail,bend,front,47,blue)
		_bow(tail+Vector2(9*dir,0),bend,front,31,cyan)
		_bow(tail,bend+Vector2(0,-8+8*sin(age*0.58+j)),front,12,foam)
	for side in [-1,1]:
		var crest:=tip+Vector2(-15*dir,side*54)
		var angle:=0.0 if dir>0 else PI
		_swoop(crest,48,angle-side*dir*1.0,angle+side*dir*2.36,27,foam)
		_swoop(crest,37,angle-side*dir*0.7,angle+side*dir*2.75,16,cyan)
		for i in 6:
			var u:=fposmod(age*0.066+0.351*i,1.0)
			var point:=crest-forward*(u*134-14)+Vector2(0,side*(24+sin(PI*u)*(22+16*sin(i*7))))
			circle(point.x,point.y,9-7*u,foam if i%2 else cyan)
	_bow(tip+Vector2(-20*dir,-78),tip+forward*94,tip+Vector2(-20*dir,78),23,foam)

func _night_lamp(at:Vector2,lit:bool,tint:Color,opacity:float):
	var glow:=Color(GOLD if lit else Color("493365"),opacity)
	var line:=Color(PAPER,opacity)
	g.draw_line(at-Vector2(0,75),at-Vector2(0,18),line,3.5,true)
	if lit:
		_rim(at,58,GOLD,opacity)
		quad([at.x-16,at.y,at.x+16,at.y,at.x+54,at.y+91,at.x-54,at.y+91],Color(GOLD,opacity*0.21))
	circle(at.x,at.y+5,15,line)
	circle(at.x,at.y+5,12,glow)
	var hood:=PackedVector2Array([at+Vector2(-29,3),at+Vector2(-11,-19),at+Vector2(10,-19),at+Vector2(29,3),at+Vector2(-29,3)])
	g.draw_colored_polygon(hood,Color(tint if lit else Color("53426c"),opacity))
	g.draw_polyline(hood,line,3,true)

func _dormitory(here:Vector2,dir:int,age:float,duration:float,f:float):
	# The lamps hang at the locked target even when the defender moves.
	var moon:=here+Vector2(108*dir,-95)
	circle(moon.x,moon.y,34,Color(GOLD,f))
	circle(moon.x+12*dir,moon.y-11,29,Color("392957",f))
	for i in 11:
		var star_:=here+Vector2(sin(7.51*i)*163,-44-91*absf(cos(i*0.98)))
		shine(star_.x,star_.y,5.0+3.2*sin(age*0.11+i),Color(PAPER,f),i)
	for i in 3:
		var x:float=here.x+[-48,64,0][i]*dir
		var y:float=here.y-[12,42,99][i]
		var warm:=age<duration*i+5
		_night_lamp(Vector2(x,y),warm,[PINK,MINT,GOLD][i],f)

func _projectile(shot:Dictionary):
	var c:int=state.p[shot.owner].c
	var hue:Color=GOLD if shot.od else CANDY[c]
	var age:float=shot.age
	var dir:int=shot.face
	var kind:String=shot.kind
	var shadow:=Vector2(shot.x,R.FLOOR-3)
	var pos:=Vector2(shot.x,R.FLOOR-shot.y)
	var waiting:bool=shot.wait>0
	var progress:float=age/maxf(1,age+shot.wait)
	var alt:Color=[PINK,Color("73ebe6"),GOLD][shot.fan]
	set_tf(world*Puppet.trans(shadow.x,shadow.y,0,1,0.20))
	circle(0,0,56,Color(DEEP,0.26))
	if waiting:
		ring(0,0,73,7,Color(hue,0.7))
		g.draw_arc(Vector2.ZERO,63,-PI*0.5,TAU*progress-PI*0.5,39,Color(PAPER,0.93),10,true)
	set_tf(world)
	var size:=1.0
	if kind=="column":
		var crown:=shadow-Vector2(0,424)
		if waiting:
			_bow(crown,crown.lerp(shadow,0.5),shadow,9,Color(alt,0.64))
			shine(crown.x,crown.y+progress*105,15+12*progress,Color(GOLD,0.9),age*0.11)
			return
		# Three page colours arrive on successive beats over the locked position.
		var amp:=0.51+0.49*sin(PI*clampf(shot.ttl/8.0,0,1))
		_bow(crown,crown.lerp(shadow,0.52),shadow,103*amp,Color(hue,0.9))
		for j in [-1,1]:
			var arc:=crown.lerp(shadow,0.39)+Vector2(83*j,0)
			_bow(crown-Vector2(j*31,14),arc,shadow+Vector2(j*31,-16),40*amp,Color(alt,0.98))
			_bow(crown,arc,shadow,12*amp,WHITE)
		for j in 8:
			var u:=fposmod(age*0.087+j*0.521,1)
			var at:=crown.lerp(shadow,u)+Vector2(sin(j*3.78)*79,0)
			shine(at.x,at.y,5+16*u,WHITE,age*0.14)
		sharp_splash(shadow,105,alt,age)
		return
	if waiting:
		pos.y=R.FLOOR-38-5*sin(age*0.23)
		size=smoothstep(0,4,age)*0.75
	elif kind=="drop":
		_bow(shadow,shadow+Vector2(dir*48,-104),pos-Vector2(0,64),69,Color(hue,0.92))
		_disc(pos,88,dir,age*0.16,hue)
		size=1.34+0.15*absf(sin(age*0.29))
	var vel:=Vector2(shot.speed*dir,-shot.dy)
	if kind=="burst":
		var from:=Vector2(shot.source+dir*120,pos.y+5)
		var track:=pos-Vector2(dir*minf(386,absf(from.x-pos.x)),0)
		_bow(track,track.lerp(pos,0.5),pos,21,Color(hue,0.94))
		_bow(track,track.lerp(pos,0.5),pos,9,PAPER)
		_reticle(pos,32,alt)
		shine(pos.x,pos.y,22,WHITE)
		return
	if kind=="line" or kind=="wire":
		var length:float=minf(452,absf(pos.x-shot.origin)+58)
		for j in [-1,0,1]:
			var trail:=pos+Vector2(-length*dir,55*j)
			var arc:=pos.lerp(trail,0.56)+Vector2(0,52*sin(j*2.4+age*0.3))
			_bow(trail,arc,pos,26 if kind=="line" else 13,Color([PINK,hue,MINT][j+1],0.95))
			_bow(trail,arc,pos,4,WHITE)
		_disc(pos,64 if kind=="line" else 47,dir,dir*age*0.23,hue)
		shine(pos.x,pos.y,45 if kind=="line" else 25,PAPER,age*0.26)
		if kind=="line": return
	if kind=="boom":
		# Keep the leading edge on the live projectile, even after a cross-up.
		_current(pos,dir,age,1.0)
		return
	if shot.speed>0 and not waiting:
		var tail:=pos-vel*minf(6,age)
		if kind=="hoop": tail.y+=18
		for j in [-1,1]:
			var side:Vector2=vel.orthogonal().normalized()*(23*j)
			var r:float=22.0 if shot.od or shot.cost>0 else 14.0
			_bow(tail+side,pos.lerp(tail,0.44)+side*0.8,pos,r,Color(hue if j<0 else PAPER,0.85))
	_rim(pos,62,hue,1.14)
	var angle:float=age*9.0
	var key:="star"
	match kind:
		"gate","wire","slicer":
			key="pivot"
			angle*=1.65
			if not waiting: _disc(pos,49,dir,age*0.21,hue)
		"blade":
			key="throwblade"
			angle=(30 if shot.dy!=0 else 0)+maxf(0,age-1)*17
			size=1.12
			_swoop(pos,66,age*0.3,age*0.3+3.25,15,Color(hue,0.81))
		"hoop":
			key="ball"
			angle*=1.62
			size=1.39
			if shot.y<63: sharp_splash(shadow,68,GOLD,age)
		"drop":
			if waiting:
				key="cloth"
				angle=9*sin(age*0.23)-12
				size*=1.28
		"ink","airink","folio":
			if kind=="airink":
				# Night radio travels down the diagonal with the shot.
				key="radio"
				angle=24+9*sin(age*0.21)
				size=1.23 if shot.cost==0 else 1.44
				for j in 3:
					var phase:=fposmod(j/3.0+age*0.043,1.0)
					var offset:=0.72 if dir>0 else PI-0.72
					g.draw_arc(pos,51+36*phase,offset-0.7,offset+0.7,17,Color(MINT,1-phase),6.0,true)
			else:
				key="draft"
				angle=17*sin(age*0.24)+11
				size=0.79 if shot.cost==0 else 1.04
				if shot.cost>1: _art(key,Puppet.trans(pos.x-24*dir,pos.y,-24,0.93,0.93))
			if shot.hold>0 and age>=8:
				_disc(pos,66,dir,age*0.11,Color("d5adff"))
			if shot.cost>0: _disc(pos,68,dir,age*0.14,PINK)
			if shot.alt==0: size*=0.87
	var frame:=Puppet.trans(pos.x,pos.y,0,dir*size,size)*Puppet.trans(0,0,angle)
	if kind=="blade": frame*=Puppet.trans(-40,0)
	_art(key+"!",frame)
	_art(key,frame)
	if shot.od: _disc(pos,69+3*sin(age*0.45),dir,-age*0.31,GOLD)
	var glint:Vector2=frame*(Vector2(92,-7) if c==6 else Vector2(-13,-16))
	shine(glint.x,glint.y,11,WHITE,age*0.11)
	set_tf(world)

func sharp_splash(foot:Vector2,r:float,color:Color,age:float):
	for j in 7:
		var u:=fposmod(0.33*j+age*0.071,1.0)
		var dx:float=0.33*(j-3)
		var tail:=foot+Vector2(r*dx*0.36,0)
		var head_:Vector2=foot+Vector2(r*dx*1.4,-r*(1.15-absf(dx)*0.82)*u)
		_bow(tail,tail.lerp(head_,0.5),head_,r*0.15,Color(color,1-u))

func _light_contacts(poses:Array):
	# Contact is resolved in the simulation. For a local strike, place the
	# painted spark along the visible striking surface inside the hurt box.
	# Pin it once, before either fighter starts to recoil.
	set_tf(world)
	for ev in fx.bursts:
		if ev.has("done") or ev.kind not in ["hit","guard","parry","armor"]: continue
		var source:int=ev.i if ev.kind=="hit" else 1-ev.i
		var p:Dictionary=state.p[source]
		var q:Dictionary=state.p[1-source]
		if not ev.has("locked"):
			ev.locked=true
			if ev.t<0.06 and p.a==ev.a and not R.ranged(p.c,p.a) and p.m[10]!="grab":
				var d:Dictionary=poses[source]
				var edge:Vector2=d.tip-d.root
				var ratio:float=clampf((ev.at.x-d.root.x)/edge.x,0,1) if absf(edge.x)>2 else 0.83
				var on:Vector2=d.root+edge*ratio
				if absf(ev.at.x-d.tip.x)>88 and absf(on.x-ev.at.x)>74: on=ev.at
				on.x=clampf(on.x,q.x-(78.0 if p.face>0 else 46.0),q.x+(46.0 if p.face>0 else 78.0))
				on.y=clampf(on.y,poses[1-source].base.y-R.hurt_height(q),poses[1-source].base.y-23.0)
				ev.at=ev.at.lerp(on,0.93)
		var t:float=ev.t/ev.life
		if t>0.66: continue
		var alpha:float=1.0-smoothstep(0.02,0.66,t)
		var col:Color=CANDY[p.c] if ev.kind=="hit" else MINT
		var radius:float=86+ev.power*73+30*t
		_rim(ev.at,radius,col,1.6*alpha)
		for side in [-1,1]:
			var center:Vector2=ev.at+Vector2(p.face*27,0)
			var offset:=Vector2(0,side*radius)
			_bow(center-offset*0.69,center+Vector2(p.face*radius,0),center+offset,17*alpha,Color(col,0.63*alpha))
