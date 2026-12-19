extends "res://scripts/trails.gd"
## World coordinates are identical to the simulation. Shake and camera zoom
## affect the stage only. HUD, input help and timer stay readable on impact.
var fight_time:=0.0

func fight(view=null):
	state=view.sim.s if view else g.sim.s
	fx=view.fx if view else g.fx
	fight_time=state.n/60.0
	var a:Dictionary=state.p[0]
	var b:Dictionary=state.p[1]
	var near:float=clampf((870-absf(a.x-b.x))/600.0,0,1)
	var center:=Vector2((a.x+b.x)*0.5,659)
	var z:float=1.015+near*0.075 if g.motion else 1.0
	var shake:Vector2=Vector2(sin(now*143),sin(now*117.2+0.5)*0.7)*fx.impact if g.motion else Vector2.ZERO
	if g.motion: shake.x+=fx.knock
	var vibrate:float=fx.zoom if g.motion else 0.0
	var offset:Vector2=center*(1.0-z)+shake-fx.pivot*vibrate
	z+=vibrate
	offset.x=clampf(offset.x,1600*(1.0-z),0.0)
	offset.y=clampf(offset.y,900*(1.0-z),0.0)
	world=Transform2D(0,Vector2(z,z),0,offset)
	set_tf(world)
	g.draw_texture_rect(BG[g.arena],FULL,false)
	_weather()
	var dim:float=0.09+fx.shock*0.22
	if a.a in R.ULTIMATES or b.a in R.ULTIMATES: dim+=0.24
	if a.a=="impact" or b.a=="impact": dim+=0.08
	box(0,0,1600,900,Color(DEEP,dim))
	_speed_lines()
	if view:
		# Keep hats, jump arcs and hit boxes inside the viewing area. Both
		# players use the same fixed scale across all strengths for comparison.
		var stage_scale:float=0.90 if R.airborne(view.cast,view.action) else 1.0
		var top:=Vector2(800*(1-stage_scale),726-R.FLOOR*stage_scale)
		world=Transform2D(0,Vector2(stage_scale,stage_scale),0,top+shake*0.35)
		set_tf(world)
	for p in state.p:
		var ratio:float=1.0-clampf(p.y/680.0,0.0,0.57)
		set_tf(world*Puppet.trans(p.x,R.FLOOR-1,0,ratio,0.14*ratio))
		circle(0,0,139,Color(DEEP,0.17))
		circle(0,0,101,Color(DEEP,0.22))
	set_tf(world)
	for ghost in fx.ghosts:
		var color:=Color(R.ROSTER[ghost.c].color)
		if ghost.a=="drive": color=Color("69ff56")
		if ghost.a=="impact": color=Color("ff3659")
		color.a=(0.59 if ghost.a=="drive" else 0.33)*(1.0-ghost.t/0.13)
		portrait(ghost.c,ghost.x,R.FLOOR-ghost.y,1.1,ghost.face,ghost.a,ghost.frame,{"tint":color,"outline":false,"low":ghost.low,"move":ghost.move})
	# Both rigs are solved before drawing, so broad trails can pass behind
	# the other fighter. Only the leading glint is painted over a live grip.
	var poses:=[_pose(a),_pose(b)]
	_light_contacts(poses)
	for p in state.p:
		_aura(p,p.x,R.FLOOR-p.y)
		_under(p,poses[p.i])
	for shot in state.shots:
		_projectile(shot)
	var order:Array=[b,a] if (a.a in R.ATTACK or a.a=="drive") and b.a not in R.ATTACK else [a,b]
	if a.a=="impact" and b.a=="impact" and a.t>b.t: order=[b,a]
	for p in order:
		_player(p,poses[p.i])
	for ev in fx.bursts:
		if not ev.has("done"): _particles(ev)
	if (view and view.boxes) or (not view and g.mode=="training" and g.boxes): _boxes()
	set_tf()
	if fx.white>0 and g.motion: g.draw_rect(FULL,Color(WHITE,fx.white))
	if state.cut>=0: _cinema(state.p[state.cut])
	if view: return
	_hud()
	if state.phase=="intro": _entrance()
	if state.phase=="outro": _knockout()
	if g.mode=="online" and g.sync and g.sync.stalling:
		cap("等待对方输入",680,188,240,INK,GOLD,45)

func _weather():
	var t:=fight_time
	match g.arena:
		0:
			for i in 91:
				var v:float=1.2+fmod(i*0.435,2.5)
				var x:float=fposmod(519*i-t*29+sin(i+t)*32.0,1640)-20
				var y:float=fposmod(37*i+t*v*26,910)
				circle(x,y,v,Color(WHITE,0.29+v*0.078))
			var ping:=fmod(t,3.4)
			if ping<1.12:
				for x in [645,950]:
					ring(x,514,ping*47,3,Color(MINT,0.58*(1.0-ping/1.12)))
			circle(1381,119,6,Color(RED,0.6+sin(t*4)*0.35))
		1:
			for i in 21:
				var x:float=fmod(t*41+491*i,1750.0)-66
				var y:float=117+fmod(67*i,547)+sin(t+i*0.42)*37
				var dx:float=12*sin(t*3+i)
				quad([x-6,y,x+dx,y+3,x+17,y-1,x+dx,y-3],Color(GOLD,0.74))
			for x in [207,670,929,1526]:
				shine(x,333+sin(x)*12,5+sin(t*2+x)*4,Color(WHITE,0.7),t*0.9)
		2:
			for i in 16:
				var k:=fmod(t*0.63+i*0.17,1)
				var x:float=(177 if i<8 else 1219)+20*sin(t*1.9+i*14.2)*k
				var y:float=522-k*96
				circle(x,y,3.5*(1.0-k),Color(GOLD,0.86))
			for i in 13:
				var x:float=fposmod(t*79+i*260,1700)-50
				var y:float=125+fposmod(t*15+132*i,552)+sin(t*1.1+i)*61
				set_tf(world*Puppet.trans(x,y,i*23+t*110))
				quad([-12,0,0,-5,12,0,-2,3],Color("cad954"))
			set_tf(world)

func _speed_lines():
	if fx.streak<=0 or not g.motion: return
	var f:float=fx.streak
	set_tf(world)
	for j in 37:
		var dir:=Vector2.from_angle((j+0.69*sin(42.0*j))*TAU/37)
		var normal:=dir.orthogonal()*(5+absf(sin(j*72.5))*18)
		var end:Vector2=fx.pivot+dir*1550
		var start:Vector2=fx.pivot+dir*(1100-minf(f,1)*(550+153*cos(j*44.9)))
		g.draw_colored_polygon(PackedVector2Array([start,end+normal*2,end-normal]),Color(fx.accent if j%3!=0 else WHITE,0.46*f))

func _aura(p:Dictionary,x:float,h:float):
	var di:bool=p.a=="impact" and p.t<=R.end_active(p.m)+3
	var dr:bool=p.a=="drive" or (p.boost and p.t<p.m[0]+4)
	var od:bool=p.od and p.t<p.m[0]+6
	if not (di or dr or od or p.a=="reversal" or p.armor>0 or (p.a=="trick" and p.c==0)): return
	var power:float=clampf((p.t+3)/10.0,0.33,1.0)
	var accent:Color=Color("ff3046") if di else (Color("4de679") if dr else (GOLD if od or p.armor else MINT))
	if di and p.counter_di: accent=Color("ff3a83")
	set_tf(world*Puppet.trans(x,h-114,0,p.face,1))
	var reach:float=142+power*42
	if di:
		reach*=0.91
		burst(-14,0,reach*1.28,14,Color(INK,0.78),p.t*0.044,0.55,1.07)
		burst(-11,0,reach*1.22,13,accent,p.t*0.044,0.65,1.04)
		_swoop(Vector2.ZERO,reach*1.11,1.25+p.t*0.18,5.2+p.t*0.18,29,Color(GOLD,0.93))
	elif dr:
		_swoop(Vector2(-18,-14),167,1.3,5.4,46,accent)
	elif p.a!="trick" or p.c!=0:
		burst(-10,2,192,11,Color(accent,0.85),-p.t*0.04,0.57,0.95)
	for j in (13 if di or dr else 8):
		var sy:float=sin(3.93*j)*137
		var sx:float=-31-absf(sin(j*55))*115
		var f:=fposmod(0.037*state.time+0.228*j,1.0)
		var col:Color=[accent,WHITE,accent,GOLD if di else MINT][j%4]
		var span:float=(148.0+120*f)*power if dr or di else 57.0
		var tilt:float=22*sin(j*2.0)+(-1 if di else 1)*sy*0.31
		quad([sx+25,sy-13,sx-span,sy+tilt,sx,sy+6],Color(col,(1-f)*0.87))
		circle(sx-span*0.78,sy+tilt+18,3+8*(1-f),Color(col,(1-f)*0.97))
	set_tf(world)

func _status(p:Dictionary,x:float,h:float):
	if p.a=="stun":
		for j in 3:
			var angle:float=p.t*0.16+j*TAU/3.0
			var pos:=Vector2(x+77*cos(angle),h-313+sin(angle)*20)
			burst(pos.x,pos.y,22,5,INK,angle*0.6)
			burst(pos.x,pos.y,16,5,GOLD,angle*0.6)
	elif p.burn>0:
		for j in 4:
			var phase:float=fposmod(0.017*state.time+0.25*j,1.0)
			var dx:float=87+13*sin(j*7.56+phase*7)
			circle(x-p.face*dx,h-56-201*phase,5+12*phase,Color(Color("764983"),0.7*(1-phase)))
	if p.a=="trick" and p.c==0:
		set_tf(world*Puppet.trans(x,h-126,0,p.face,1))
		_swoop(Vector2(-24,0),151,-1.24,1.32,21,Color(MINT,0.9))
		shine(120,-26,34,WHITE)
		set_tf(world)

func _pose(p:Dictionary) -> Dictionary:
	var action:String="win" if state.phase=="intro" and state.phase_t<39 else p.a
	var x:float=p.x
	if p.a=="hurt" and state.freeze>0 and g.motion: x+=sin(now*110)*3.0
	var same:bool=state.cast[0]==state.cast[1]
	var color:Color=Color("b7ecff") if same and p.i==1 else Color.WHITE
	if p.burn>0: color=color.lerp(Color("c7b1d5"),0.56)
	if p.flash>0 and p.a in ["hurt","launched","wall","crumple"]:
		color=color.lerp(Color("ffd5b7"),0.068*p.flash)
	if p.c==4 and p.a=="rush":
		color=color.lerp(Color("98dcff",0.66),sin(PI*clampf(p.t/float(R.end_active(p.m)),0,1)))
	if p.c==5 and p.a=="super":
		color=color.lerp([PAPER,MINT,PINK,GOLD][clampi((p.t-p.m[0])>>3,0,3)],0.35)
	var stamp:float=state.time/60.0 if state.phase=="fight" else fight_time
	var lift:=0
	var roll:=0.0
	if not state.grab.is_empty() and state.grab.a!="throw":
		if state.grab.i==p.i: lift=state.p[1-p.i].y
		else: roll=p.face*clampf(p.y*0.4,0,94)
	var root:=Puppet.trans(x,R.FLOOR-p.y,roll,p.face*1.105,1.105)
	return rig.show(g,p.c,root,action,p.t,stamp,{"low":p.low,"shadow":true,"tint":color,
		"boost":p.boost,"move":p.m,"stride":p.walk*p.face,"defer":true,"route":p.route,"lift":lift})

func _player(p:Dictionary,pose:Dictionary):
	var x:float=pose.base.x
	var h:float=pose.base.y
	var same:bool=state.cast[0]==state.cast[1]
	var ident:Color=SIDES[p.i]
	rig.render(g,pose,world)
	set_tf(world)
	_over(p,pose)
	_status(p,x,h)
	if p.a in ["parry","block"]:
		set_tf(world*Puppet.trans(x+37*p.face,h-(79 if p.low else 131),0,p.face,0.7 if p.low else 1.0))
		var parry:bool=p.perfect>0
		var shield:Color=GOLD if parry else (Color("4acbff") if p.a=="parry" else MINT)
		var pulse:float=0.26+0.13*sin(now*8)
		g.draw_arc(Vector2(-89,0),174,-0.73,0.73,28,Color(shield,0.16+pulse),21,true)
		g.draw_arc(Vector2(-89,0),184,-0.66,0.66,28,Color(WHITE,0.5+pulse),4,true)
		g.draw_arc(Vector2(-89,0),175,-0.66,0.66,28,shield,6,true)
		if parry: shine(87,-15,30,WHITE)
	set_tf(world)
	if not g.showcase and (state.phase=="intro" or same or (g.mode=="online" and g.net.seat==p.i)) and state.cut<0:
		var height:float=[282,256,346,333,322,282,310,335][p.c]
		var y:float=maxf(182,h-height-34)
		var label:String="你" if g.mode=="online" and g.net.seat==p.i else ("CPU" if p.i==1 and g.mode=="cpu" else str(p.i+1)+"P")
		cap(label,x-35,y,70,INK,ident,34)
		quad([x-10,y+14,x+10,y+14,x,y+25],ident)

func _boxes():
	set_tf(world)
	for p in state.p:
		var hh:int=R.hurt_height(p)
		var hurt:=Rect2(p.x-R.HURT_W,R.FLOOR-p.y-hh,2*R.HURT_W,hh)
		g.draw_rect(hurt,Color(SEA,0.23))
		g.draw_rect(hurt,MINT,false,3.0)
		if p.a not in R.ATTACK: continue
		var m:Array=p.m
		if R.ranged(p.c,p.a) or m[10] in ["slip","stance"]: continue
		if R.active_window(m,p.t)<0: continue
		var atk:=Rect2(p.x if p.face==1 else p.x-m[4],R.FLOOR-p.y-m[6],m[4],m[6]-m[5])
		g.draw_rect(atk,Color(RED,0.53))
		g.draw_rect(atk,GOLD,false,3)
	for shot in state.shots:
		if shot.wait>0 or shot.cool>0: continue
		var m:Array=shot.m
		var sy:int=shot.y if shot.dy!=0 else 0
		g.draw_rect(Rect2(shot.x-30-(m[4] if shot.face<0 else 0),R.FLOOR-sy-m[6],60+m[4],m[6]-m[5]),RED,false,3)

func _particles(ev:Dictionary):
	var k:String=ev.kind
	var at:Vector2=ev.at
	var u:float=ev.t/ev.life
	var a:float=1.0-u
	var v:=1-pow(a,3)
	var amount:float=ev.power
	var seed_value:float=ev.seed*4.39
	var block:bool=k in ["guard","clash","parry","tech","armor","grab"]
	var accent:Color=Color("42efff") if block else (CANDY[ev.c] if ev.a in R.SPECIALS else Color("ff6127"))
	var pale:Color=PAPER if block else GOLD
	if k=="armor": accent=Color("ffa64f")
	elif ev.grade in ["punish","return","crush"]: accent=Color("ff2f69"); pale=Color("ffec76")
	elif ev.grade=="counter": accent=Color("ff9724")
	elif ev.grade=="perfect": accent=Color("509cff"); pale=Color("c4fff6")
	set_tf(world*Puppet.trans(at.x,at.y))
	if k in ["drive","od","reversal","recover_drive","burn"]:
		var tint:Color={"drive":Color("4bf16c"),"od":GOLD,"reversal":MINT,"recover_drive":Color("9cea61"),"burn":Color("dfabff")}[k]
		set_tf(world*Puppet.trans(at.x,at.y-(111 if k=="drive" else 0),0,ev.face,1))
		for j in 3:
			_swoop(Vector2.ZERO,71+j*22+149*v,-2.71+j*2.1+u*3.8,-0.68+j*2.1+u*4,22*a+1,Color(tint if j!=1 else WHITE,a))
	elif k=="wall":
		for j in 22:
			var offset:=Vector2(-ev.face*(32+v*(52+fmod(j*198.6,263))),v*sin(j*67.4)*254+u*u*126)
			set_tf(world*Puppet.trans(at.x+offset.x,at.y+offset.y,u*740+j*18))
			var r:float=(7+9*cos(j*42.2))*a
			if r<1: continue
			quad([-r,0,r,-r,r*0.2,r*1.54],Color(WHITE if j%2 else GOLD,a))
	elif k=="ko":
		for i in 68:
			var x:float=sin(i*112.3)*881
			var y:float=-548+u*1100+sin(i)*161
			set_tf(world*Puppet.trans(at.x+x,y+210,360.0*u+i*77))
			box(-4,-11,9,23,[MINT,PINK,GOLD,WHITE][i%4])
	elif k in ["land","dash","slam","jump"]:
		for j in 7:
			var side:int=1 if j%2==0 else -1
			var x:float=side*(33+v*(31+j*14))
			var y:float=-4-absf(sin(j*1.5))*v*36
			if k=="dash": x=-absf(x)*ev.face
			circle(x,y,18*a,Color(PAPER,0.81*a))
			circle(x+side*14,y+6,11*a,Color(PAPER,0.76*a))
			line(x,y+8,x-side*a*72,y+11,Color(WHITE,a),maxf(0.1,5*a))
	elif k!="super":
		var size:float=(35+47*amount)*a*(1 if block else 1.0-0.41*v)
		if block:
			ring(0,0,(31+v*91)*amount,(1+8*a),Color(accent,a))
			if ev.grade=="perfect":
				ring(0,0,(19+v*122)*amount,4*a+1,Color(WHITE,a))
				shine(0,0,size,Color(accent,a),0.29)
		elif ev.grade in ["punish","return","crush"]:
			_swoop(Vector2.ZERO,62+144*v,-2.48+v,2.71+v,19*a,Color(pale,a))
			shine(0,0,size*1.55,Color(WHITE,a),0.68)
		if not block and u<0.59:
			var flash:float=1.0-smoothstep(0.1,0.59,u)
			_rim(Vector2.ZERO,size*1.65,accent,flash*1.1)
			burst(0,0,size*1.32,9,Color(accent,0.9*flash),seed_value,0.19,0.9)
			burst(0,0,size*1.07,8,Color(pale,flash),seed_value+0.11,0.29)
			shine(0,0,size*0.89,Color(WHITE,flash),seed_value)
		for j in (10 if block else 14):
			var angle:float=j*2.409+seed_value
			var length:float=(95+91*absf(sin(j*13.05)))*amount
			var outer:float=(0.4+v*0.84)*length
			var inner:float=maxf(4.0,outer-(61+48*sin(j+1))*a)
			var col:Color=[WHITE,accent,pale,accent][j%4]
			set_tf(world*Transform2D(angle,at))
			var w:float=(3+6*absf(sin(j+3)))*a
			if w<0.17: continue
			g.draw_primitive(PackedVector2Array([Vector2(inner,0),Vector2(outer-6,-w),Vector2(outer+13*a,0),Vector2(outer-7,w*0.56)]),PackedColorArray([Color(col,0.12*a),Color(col,a),Color(col,a*0.25),Color(col,a)]),PackedVector2Array())
			if j%3==0: shine(outer*1.12,13,10*a,Color(WHITE,a),now)
		set_tf(world*Puppet.trans(at.x,at.y))
		shine(0,0,size*0.77,Color(WHITE,a),seed_value*0.3)
		circle(0,0,16*a,Color(WHITE,a))
	set_tf(world)

func _hud():
	for i in 2:
		var p:Dictionary=state.p[i]
		var q:Dictionary=state.p[1-i]
		var left:bool=i==0
		var face:int=1 if left else -1
		var team:Color=SIDES[i]
		var hp:float=p.hp/float(p.max_hp)
		var start:float=0 if left else 1600
		# Draw both edge assemblies using one inward-facing coordinate system.
		set_tf(Puppet.trans(start,0,0,face,1))
		slant(18,27,679,85,INK,24)
		slant(72,24,636,45,INK,14)
		slant(82,65,616,39,PAPER,12)
		slant(82,69,612,31,Color("403146"),10)
		var hurt:float=clampf(fx.trail[i]/float(p.max_hp),hp,1.0)
		if hurt>0: slant(83+610*(1-hurt),69,610*hurt,31,GOLD,10)
		if hp>0:
			var main:Color=team if hp>0.2 else team.lerp(PAPER,0.32+0.2*sin(now*10))
			slant(83+610*(1-hp),69,610*hp,31,main,10)
			slant(83+610*(1-hp)+8,69,610*hp,8,Color(WHITE,0.37),2)
			slant(83+610*(1-hp),95,610*hp,5,Color(INK,0.18),2)
		for j in 1+9:
			var dx:float=84+61*j
			line(dx,99,dx+10,70,Color(INK,0.23),2)
		slant(105,29,87,34,team,10)
		circle(77,75,62,INK)
		circle(77,74,55,PAPER)
		circle(77,74,50,team)
		portrait(p.c,76,119,0.395 if p.c not in [2,3,4,7] else 0.33,1)
		for j in 2:
			var x:int=673-j*39
			quad([x-18,43,x,26,x+18,43,x,60],Color("544d6b"))
			quad([x-13,43,x,31,x+13,43,x,55],GOLD if state.wins[i]>j else DEEP)
			if state.wins[i]>j: shine(x,43,8,WHITE)
		# Six pips above the stage. The low end empties towards the clock.
		slant(141,103,545,28,INK,9)
		var burnt:bool=p.burn>0
		var gauge:float=(1.0-p.burn/540.0)*6.0 if burnt else p.drive/100.0
		var bar:Color=Color("afed4f") if gauge>2 else Color("ffd34a")
		if burnt: bar=Color("bfa1da")
		for j in 6:
			var sx:float=150+88*j
			var amount:float=clampf(gauge-5+j,0,1)
			slant(sx,109,84,16,Color("453253") if burnt else Color("344146"),5)
			if amount>0:
				slant(sx+(1-amount)*84,109,84*amount,16,bar,5)
				slant(sx+4+(1-amount)*84,109,84*amount,4,Color(WHITE,0.44),1)
		set_tf()
		if burnt: cap("力竭",start+195*face-46,118,92,Color("544069"),WHITE,31)
		var tag:String="1P" if left else ("CPU" if g.mode=="cpu" else ("训练" if g.mode=="training" else "2P"))
		if g.mode=="online" and i==g.net.seat: tag="你"
		txt(tag,start+160*face,44,20,INK,0.5)
		head(R.ROSTER[p.c].name,start+219*face,41,36,PAPER,0.0 if left else 1.0,0,INK,1,263)
		if g.mode in ["local","online"] or i==0:
			txt("现代" if g.styles[i] else "经典",start+542*face,42,19,SOFT,0.5)
		var power:float=p.meter/3000.0
		set_tf(Puppet.trans(start,0,0,face,1))
		slant(33,809,481,60,INK,20)
		slant(147,817,358,43,Color("514a62"),14)
		if power>0.0:
			var meter_color:Color=GOLD.lerp(PAPER,0.3+sin(now*9)*0.25) if power==1.0 else team
			slant(148,819,354*power,39,meter_color,13)
			slant(159,819,354*power,8,Color(WHITE,0.36),2)
		for j in [1,2]: slant(145+119*j,815,6,47,INK,16)
		for j in 3:
			if p.meter>=1000*(j+1):
				slant(148+119*j,852,113,6,GOLD,2)
				shine(246+119*j,826,8+sin(now*6+j)*2,WHITE)
		quad([43,803,95,803,71,835,97,835,43,882,55,848,27,848],INK)
		quad([48,810,81,810,58,840,83,840,51,868,63,842,36,842],GOLD if power>=0.3333 else PAPER)
		set_tf()
		head(str(floori(p.meter/1000.0)),start+114*face,837,59,GOLD if p.meter>=1000 else PAPER,0.5,0,INK,2)
		if state.phase=="fight" and state.cut<0:
			if p.label!="" and p.label_t>0:
				var u:float=minf(1.0,p.label_t/8.0)
				var w:float=maxf(181,text_width(p.label,26)+54)
				var xx:float=start+(38+w*0.5-(1-u)*(w+90))*face
				var bg:Color=GOLD if p.label in ["先手","确反","打康","反迸","精准招架","拆投","破势","撞墙"] else PAPER
				if p.label in ["绿冲","取消绿冲"]: bg=Color("8cf669")
				slash(xx-w*0.5+2,161,w,45,INK)
				slash(xx-w*0.5,157,w,43,bg)
				head(p.label,xx+4,177,30,INK,0.5)
			if q.combo>=2 and (q.clear>0 or q.a=="hurt"):
				var pop:float=maxf(0,(q.clear-48)/7.0)
				set_tf(Puppet.trans(start+143*face,277,-7*face,1+pop*0.12,1+pop*0.12))
				head(str(q.combo),-36,0,103,GOLD,0.5,13,INK,5)
				head("连击",49,14,39,PAPER,0.5,11,INK,2)
				txt("%d 伤害"%q.sum,6,69,20,PAPER,0.5,6,INK)
				set_tf()
	# Central clock and round number.
	quad([706,16,894,16,868,114,800,140,732,114],INK)
	quad([716,22,884,22,861,109,800,132,739,109],PAPER)
	quad([722,27,878,27,856,105,800,126,744,105],INK)
	var remaining:int=ceili(state.clock/60.0)
	if state.practice: txt("∞",800,69,74,PAPER,0.5)
	else: head("%02d"%remaining,797,66,83,RED if remaining<=10 else PAPER,0.5,0,INK,3)
	cap("练习" if state.practice else "第 %d 局"%state.round,745,131,110,INK,GOLD,33)
	if state.practice:
		_training()
	elif g.mode=="online":
		var latency:String=("%d ms"%g.net.ping) if g.net.ping>=0 else "连接中"
		cap("%dP   /   %s"%( [g.net.seat+1,latency] ),677,851,246,INK,MINT,38)
	elif state.phase=="fight" and state.cut<0:
		var help:String="Back   招式     Start   暂停" if g.input.pad_last else "F5  招式      Esc  暂停"
		cap(help,661,849,278,Color(INK,0.87),PAPER,38)
		hit(659,828,144,45,"guide")
		hit(805,828,144,45,"esc")

func _lesson_bar(p:Dictionary):
	var school=g.school
	var demo:bool=school.demo
	var fill:=GOLD if demo else MINT
	var badge:String="示范中" if demo else ["","基础连招","绿冲连招","专属技巧"][school.level]
	if school.finished: badge="示范结束" if demo else ("成功了" if school.level==3 else "连上了")
	var width:=199.0
	var labels:Array=[]
	var sizes:Array=[]
	for i in school.steps.size():
		var label_:String=school.label(i,p.face)
		var size:=maxf(112.0,text_width(label_,23)+47)
		labels.append(label_)
		sizes.append(size)
		width+=size+15
	var x:float=800-width*0.5
	var y:float=195
	slant(x-15,y-34,width,67,INK,13)
	cap(badge,x+1,y,153,fill,INK,45)
	x+=174
	for i in labels.size():
		var done:bool=i<school.pos
		var next:bool=i==school.pos
		var w:float=sizes[i]
		slant(x,y-22,w,45,Color("56d889") if done else (PAPER if next else Color("3a3055")),9)
		txt(labels[i],x+w*0.5+5,y,23,INK if done or next else SOFT,0.5)
		x+=w+15
	if not school.message.is_empty():
		cap(school.message,622,260,356,INK,GOLD,42)
	elif school.pos==0:
		var note:String="先按住斜后下半秒，出拳后再按前加脚" if school.cast==5 and not school.modern and school.level==1 else "打中时就输入下一招"
		if school.level==3: note=school.ADVICE[school.cast]
		cap(note,548,260,504,INK,PAPER,42)

func _training():
	var p:Dictionary=state.p[0]
	var q:Dictionary=state.p[1]
	var title:String=R.move_label(p.c,p.a)
	var log:Dictionary=state.review
	if title=="": title="自由训练"
	if g.school.level:
		_lesson_bar(p)
	elif not log.is_empty():
		var grade:String={"block":"防住","counter":"打康","punish":"确反","return":"反迸","tech":"拆投","parry":"招架","perfect":"精准招架","armor":"霸体","crush":"破势"}.get(log.status,"命中")
		var adv:String="…" if log.adv==999 else "%+d 帧"%log.adv
		var move:String=R.move_label(p.c,log.a)
		slant(486,170,617,50,Color(INK,0.93),12)
		txt(("OD " if log.od else "")+move,510,194,23,GOLD,0,0,INK,198)
		txt(grade,790,194,21,PAPER,0.5)
		txt(str(log.damage)+" 伤害",925,194,21,PAPER,0.5)
		txt(adv,1044,194,22,MINT if log.adv>=0 else Color("ff907d"),0.5)
	if g.show_history:
		var count:int=g.history.size()
		for i in count:
			var entry:Dictionary=g.history[count-1-i]
			var py:float=728-i*38
			var bg:=GOLD if i==0 else Color(INK,0.84)
			slant(20,py-17,194,34,bg,7)
			txt(entry.text,33,py,20,INK if i==0 else PAPER,0,0,INK,133)
			txt(str(mini(999,entry.t)) if entry.t>0 else "<1",201,py,17,INK if i==0 else MINT if entry.t==0 else SOFT,1)
	slant(548,796,496,85,INK,18)
	txt("F1  "+("招式陪练" if g.school.level==3 else ("中招后防御" if g.school.level else g.DUMMIES[g.dummy]))+"     F2  判定     F5  招式     R  复位",801,820,20,MINT,0.5,0,INK,474)
	txt("F4  "+("无限能量" if g.infinite else "实战能量")+"    F6  输入记录    "+title,801,855,19,PAPER,0.5,0,INK,448)
	for i in 4: hit(555+122*i,801,121,40,["dummy","boxes","guide","reset"][i])
	hit(565,839,136,39,"infinite")
	hit(707,839,145,39,"history")
	var tip:String="F9  换连招" if g.school.level else "F9  连招练习"
	slant(1099,755,358,39,Color(INK,0.94),10)
	txt(tip,1187,774,20,GOLD,0.5)
	txt("F8  看示范",1371,774,20,PAPER,0.5)
	hit(1099,751,178,44,"trial")
	hit(1279,751,183,44,"reset_bind")
	if g.boxes and log.is_empty() and not g.school.level:
		cap("蓝色  受击     红色  攻击",650,194,300,INK,WHITE,39)

func _entrance():
	var t:int=state.phase_t
	if t<55:
		var progress:=clampf(t/10.0,0,1)
		var off:=clampf((t-44)/11.0,0,1)
		set_tf(Puppet.trans(800+(progress-1)*600+off*548,377,-5))
		slash(-284,4,549,147,RED)
		slash(-298,-7,553,149,INK)
		var label:String="决胜局" if state.wins==[1,1] else "第 "+str(state.round)+" 局"
		head(label,-2,55,112,PAPER,0.5,0,INK,5)
		cap(R.STAGES[g.arena],-172,145,342,GOLD,INK,45)
		set_tf()
		if t>8 and t<49:
			if g.arena==0:
				cap("有人在这个频道上吗？",132,324,318,INK,PAPER,43)
				if t>26: cap("我在我在",1155,321,212,INK,MINT,48)
			elif g.arena==1:
				cap("大老爹拿球",148,344,239,INK,GOLD,49)
			else:
				for p in state.p:
					var px:float=282 if p.i==0 else 1318
					var quote:String=R.opening(p.c,state.p[1-p.i].c)
					cap(quote,px-200,318,400,INK,PAPER,44)
	else:
		var ratio:float=(t-55)/30.0
		var z:float=0.88+0.26*exp(-ratio*6)
		if ratio>0.78: z*=maxf(0.2,1.0-(ratio-0.78)*3.5)
		set_tf(Puppet.trans(800,423,-7,z,z))
		burst(0,0,349,13,INK,0.28,0.43,0.53)
		burst(0,0,324,13,RED,0.28,0.43,0.53)
		head("开打！",3,3,163,GOLD,0.5,19,INK,7)
		set_tf()

func _cinema(p:Dictionary):
	var v:float=1.0-state.freeze/maxf(1,state.cut_span)
	var x:float=0 if p.i==0 else 1600
	var face:int=p.face
	var hue:=Color(R.ROSTER[p.c].color)
	box(0,0,1600,900,Color(DEEP,0.53))
	set_tf(Puppet.trans(800,444,-5))
	box(-950,-181,1900,342,INK)
	box(-950,-164,1900,306,hue)
	dots(-900,-164,1800,304,Color(INK,0.17))
	for i in 34:
		var y:float=-154+fmod(93.0*i,280)
		var x0:float=fposmod(i*162.0+v*1250*face,1920)-991
		quad([x0,y,x0+340*face,y+5,x0-73*face,y+11],Color(WHITE,0.24))
	set_tf()
	var dir:int=1 if p.i==0 else -1
	portrait(p.c,x+(341+60*v)*dir,740,2.0,dir,p.a,p.m[0],{"shadow":true},-9*dir)
	set_tf(Puppet.trans(800+dir*(185-94*v),435,-5))
	head(R.move_label(p.c,p.a),33*dir,5,112,PAPER,0.5,24,INK,5,672)
	cap("SA"+str(R.ULTIMATES.find(p.a)+1)+"   /   "+R.ROSTER[p.c].name,-117,102,314,INK,GOLD,48)
	set_tf()

func _knockout():
	var t:int=state.phase_t
	if t<80:
		var z:float=1.0+0.25*exp(-t*0.23)
		set_tf(Puppet.trans(800,386,-7,z,z))
		slash(-302,-84,592,182,INK)
		head(state.finish,4,3,177,RED,0.5,15,INK,7)
		head(state.finish,-3,-8,177,GOLD,0.5,9,INK,6)
		set_tf()
	elif state.winner>=0:
		var p:Dictionary=state.p[state.winner]
		var msg:String=R.ROSTER[p.c].name+"  胜"
		slash(568,303,447,100,INK)
		head(msg,794,349,65,GOLD,0.5,0,INK,2,399)
		cap(R.ROSTER[p.c].win,600,435,400,PAPER,INK,46)
