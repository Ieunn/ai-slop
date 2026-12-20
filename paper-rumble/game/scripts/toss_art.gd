extends "res://scripts/trails.gd"
## Throw accents follow the grip and landing. The tech window stays clear.
## Expressions, symbols and paper props are presentation only.

func _toss_paper(key:String,at:Vector2,angle:float,z:float,alpha:float):
	var frame:=Puppet.trans(at.x,at.y,angle,z,z)
	_art(key+"!",frame,Color(WHITE,alpha))
	_art(key,frame,Color(WHITE,alpha))

func _heart(at:Vector2,size:float,tint:Color):
	if size<1: return
	for side in [-1,1]:
		circle(at.x+size*0.43*side,at.y,size*0.58,tint)
	quad([at.x-size,at.y,at.x+size,at.y,at.x,at.y+size*1.16],tint)
	shine(at.x-size*0.56,at.y-size*0.21,size*0.28,Color(WHITE,tint.a))

func _sweat(at:Vector2,dir:int,t:float):
	for j in 3:
		var away:=Vector2(-dir*(53+35*j),-84+14*j)
		var next:=at+away*(1+t*0.58)+Vector2(0,t*t*51-31)
		_bow(next-away*0.49,next,next,15,Color(PAPER,0.95))
		circle(next.x,next.y,8,Color("6ce4f6"))
		circle(next.x-1,next.y-3,3,WHITE)

func _duet(here:Vector2,other:Vector2,t:float,hue:Color,answer:bool):
	var a:=here+Vector2(0,-147)
	var b:=other+Vector2(0,-124)
	if answer:
		var from:=a
		a=b
		b=from
	var mid:=a.lerp(b,0.5)-Vector2(0,63)
	_bow(a,mid,b,8,Color(PAPER,0.91))
	for end in [a,b]:
		var lit:bool=t<0.55 or end==a
		ring(end.x,end.y,24,5,INK)
		circle(end.x,end.y,23,hue if lit else Color("473957"))
		if lit: shine(end.x,end.y,20,PAPER,t*2)
		else:
			line(end.x-11,end.y-11,end.x+11,end.y+11,RED,7)
			line(end.x-11,end.y+11,end.x+11,end.y-11,RED,7)

func _note(at:Vector2,alpha:float):
	for bg in [true,false]:
		var ink:=Color(INK if bg else MINT,alpha)
		circle(at.x,at.y,14 if bg else 10,ink)
		line(at.x+7,at.y,at.x+7,at.y-33,ink,12 if bg else 6)
		_bow(at+Vector2(7,-34),at+Vector2(32,-25),at+Vector2(16,-15),17 if bg else 10,ink)

func _season(here:Vector2,t:float,dir:int,alpha:float):
	# Four snack packets, each opening a fraction later in the spin.
	for j in 4:
		var u:=t-(j-1)*0.104
		var delta:=Vector2.from_angle(-1.72+u*2.74)
		var at:=here+Vector2(dir*delta.x,delta.y)*(165+11*sin(j*1.7))
		set_tf(world*Puppet.trans(at.x,at.y,dir*(121*u-38)))
		slant(-32,-12,63,24,Color(INK,alpha),4)
		slant(-29,-9,57,18,Color("f54f30",alpha),4)
		for i in [-1,1]:
			box(-19,-2+4*i,37,4,Color("ffb448",alpha))
			line(23*i,-8,24*i,7,Color(PAPER,alpha),4)
	set_tf(world)

func _normal_toss(h:Dictionary,c:int,d:Dictionary,target:Vector2):
	var t:float=h.tick/float(h.length)
	if t<=0.0: return
	var power:=sin(PI*t)
	var alpha:float=minf(1.0,0.39+power*1.25)
	var home:Vector2=d.torso
	var dir:int=h.dir
	var other:=target+Vector2(-dir*13,-21)
	var top:=other-Vector2(0,121)
	var where:=top+Vector2(dir*98,-14+32*cos(t*PI*2))
	match c:
		0:
			if h.back:
				if t<0.55: shine(top.x,top.y,34,GOLD,t)
				else: _sweat(d.head,-dir,(t-0.55)*2)
			else:
				# An alley-oop. The ball and rim counter-rotate as the grip rises.
				var ball:=other+Vector2(111*dir,-107+38*(2*t-1))
				_toss_paper("ball",ball,t*422*dir,0.94,alpha)
				var rim:=Vector2(ball.x,R.FLOOR-201)
				for j in 4:
					var x:=float(j*29-44)
					_bow(rim+Vector2(x,0),rim+Vector2(x+15,44),rim+Vector2(x*0.64,74),5,Color(PAPER,alpha))
				set_tf(world*Puppet.trans(rim.x,rim.y,0,1,0.27))
				ring(0,0,62,12,Color(RED,alpha))
		1:
			if h.back:
				for j in 4:
					var u:=fposmod(t+j*0.25,1.0)
					var pos:=other+Vector2(dir*(183-349*u),-131-56*sin(PI*u)+55*u)
					_note(pos,sin(PI*u))
			else:
				# A page unfurls into a long, breathless little essay.
				for j in 3:
					var pos:=where-Vector2(j*59*dir,(j-1)*19*sin(t*PI*2))
					set_tf(world*Puppet.trans(pos.x,pos.y,-10*dir+j*13))
					box(-29,-24,55,55,Color(PAPER,alpha))
					for i in 4: line(-23,-14+i*11,20-15*(i%2),-17+i*11,Color(INK,alpha),3)
		2:
			if h.back:
				for j in 4:
					var pos:=home.lerp(target,0.55)+Vector2(116*sin(j*7.76+t*6.1),-134-78*t-24*cos(j*2.3))
					_heart(pos,12+9*power,Color(PINK,alpha))
			else:
				_toss_paper("mail",where,dir*(44*t-26),1.08,alpha)
				_heart(where-Vector2(46*dir,39),12+8*power,Color(PINK,alpha))
		3:
			if h.back:
				# Feather-light wind-up, heavy finish.
				for j in 5:
					var pos:=other+Vector2(159*cos(j*2.21+t*3),123*sin(j*2.21+t*3))
					_heart(pos,14+7*power,Color(PINK,alpha))
			else: _dust_off(other,114+t*41,t,alpha)
		4:
			if h.back:
				_toss_paper("seal",top-Vector2(0,77*absf(cos(PI*t))),-17+17*t,1.23,alpha)
				if t>=0.45:
					var aside:=Vector2(102*dir,-71)
					_bow(top-aside,top,top+aside,17,RED)
			else:
				var tag:=where+Vector2(dir*(t*123-61),-32*power)
				set_tf(world*Puppet.trans(tag.x,tag.y,-26+71*t))
				circle(0,0,32,PAPER)
				circle(0,0,28,RED)
				head("P",-2,0,46,PAPER,0.5,0,INK,2)
		5:
			if h.back: _duet(home,other,t,CANDY[c],false)
			else:
				var bubble:=where+Vector2(-dir*28,0)
				circle(bubble.x,bubble.y,35,PAPER)
				quad([bubble.x-21,bubble.y+13,bubble.x+12,bubble.y+15,bubble.x-24,bubble.y+42],PAPER)
				for j in [-1,0,1]: circle(bubble.x+j*14,bubble.y,4.8,INK)
				line(bubble.x-21,bubble.y-21,bubble.x+22,bubble.y+21,RED,8)
		6:
			if h.air_toss:
				for side in [-1,1]:
					var star_:=other+Vector2(side*(180-118*power),-107-31*power)
					shine(star_.x,star_.y,37,GOLD,side*t)
					for j in 5:
						shine(star_.x+side*j*19,star_.y-2*j*j,12-j*2,WHITE,t)
			elif h.back:
				for i in 3:
					var pos:=other+Vector2(-dir*(153+9*i),-102+47*i-13*sin(t*TAU*3+i*1.3))
					var col:=MINT if t>i*0.24 else PAPER
					_bow(pos+Vector2(-19,0),pos+Vector2(-13,7),pos+Vector2(-5,13),8,col)
					_bow(pos+Vector2(-6,13),pos+Vector2(0,4),pos+Vector2(16,-20),9,col)
			else:
				var plate:=other+Vector2(151*dir,-33+47*sin(t*TAU))
				_toss_paper("grill",plate,dir*(51-97*t),1.22,alpha)
		7:
			if h.back: _duet(home,other,t,CANDY[c],true)
			else: _season(other,t,dir,alpha)
	set_tf(world)

func _dust_off(center:Vector2,radius:float,t:float,alpha:float):
	for j in 12:
		var u:=fposmod(j*0.318+t,1)
		var spot:=center+Vector2.from_angle(j*2.4)*(radius+43*u)-Vector2(0,41*u)
		for k in 3:
			circle(spot.x+k*9,spot.y+8*cos(k*3.5),11+8*u,Color("f2d09e" if k==0 else "fff1dd",alpha*0.68*(1-u)))
		if j%3==0: shine(spot.x,spot.y,17,Color(GOLD,alpha),t)

func _toss_end(ev:Dictionary,at:Vector2,phase:float):
	var alpha:=1.0-phase
	var back:bool=ev.grade=="back"
	match ev.c:
		0:
			if back: _sweat(Vector2(state.p[ev.i].x,R.FLOOR-187),ev.face,phase)
		1:
			if back:
				for j in 3: _note(at+Vector2(66*(j-1),-185+61*j-phase*136),alpha)
		2,3:
			if back:
				for j in 6:
					var pos:=Vector2((j-2.5)*(47+24*phase),-73-138*phase-52*absf(sin(j*4.7)))
					_heart(at+pos,22*alpha,Color(PINK,alpha))
			elif ev.c==3: _dust_off(at-Vector2(0,89),110+phase*155,phase,alpha)
		4:
			if back:
				var span:=Vector2(ev.face*91,-102)
				_bow(at-Vector2(0,105)-span,at-Vector2(0,105),at-Vector2(0,105)+span,31,Color(RED,alpha))
		6:
			if ev.grade=="air":
				for side in [-1,1]:
					var ray:=Vector2(side*(94+phase*82),-203*phase-67)
					shine(at.x+ray.x,at.y+ray.y,31*alpha,GOLD,phase)
		7:
			if not back: _season(at-Vector2(0,110),1.0+phase,ev.face,alpha)
	set_tf(world)
