extends "res://scripts/impact_art.gd"
## Super cut-ins use the same joint poses and paper props as the live
## attack. The game is paused for exactly the simulation's cut_span.
const LENS:=[
	[1.03,0.96,0.88,0.92,0.94,1.06,1.00,0.84],
	[0.92,1.13,0.82,1.07,0.97,0.94,1.00,0.85],
	[0.96,1.05,0.85,0.98,0.94,1.04,1.04,0.86]]
const BANK:=[
	[-14,9,-9,6,4,-11,-6,-10],
	[-9,-4,8,6,-12,5,3,-15],
	[-12,5,-6,9,-5,-9,6,-15]]
const OBJECT:=[
	["ball","radio","stylus","puffer","goldcard","pivot","throwblade","flag"],
	["blackblade","blaster","draft","phone","pass","clapper","crest","phones"],
	["ball","radio","draft","hood","pad","pivot","grill","flag"]]

func _stamp_prop(key:String,tf:Transform2D,col:Color):
	var piece:Array=rig.parts.atlas[key]
	set_tf(tf)
	g.draw_texture_rect(piece[0],piece[1],false,col)
	set_tf()

func _signature_panel(p:Dictionary,rank:int,v:float,anchor:Transform2D,hue:Color):
	# Silhouettes, line work and props live behind the title and the puppet.
	var c:int=p.c
	var rhythm:=v*TAU
	var obj:String=OBJECT[rank][c]
	var pen_:Color=Color(PAPER,0.59)
	set_tf(anchor)
	match c:
		0:
			if rank==1:
				for j in [-1,1]:
					var tip:=Vector2(664,-174*j)
					_shard(Vector2(-315,221*j),tip,64,Color(INK,0.88))
					_shard(Vector2(-341,214*j),tip,20,Color(GOLD if j==-1 else WHITE,0.92))
				set_tf(anchor)
			else:
				ring(0,0,273,11,pen_)
				ring(0,0,305,5,pen_)
				box(-335,-6,672,12,pen_)
				for j in [-1,1]:
					_bow(Vector2(-232,j*128),Vector2(0,-97*j),Vector2(232,j*128),18,pen_)
		1:
			if rank==0:
				for j in 3:
					_swoop(Vector2.ZERO,282+j*24,rhythm+2*j,rhythm+2*j+1.72,38,pen_)
			elif rank==1:
				_reticle(Vector2.ZERO,256+v*38,WHITE,0.85)
				_reticle(Vector2.ZERO,192,hue,1)
				for j in 32:
					var ray:=Vector2.from_angle(TAU*j/32)
					g.draw_line(ray*326,ray*(337+13*(j%2)),pen_,5,true)
			else:
				for j in 4:
					var x:float=356*j-412+v*154
					var amp:float=1.38 if j==2 else 0.79
					var path:=PackedVector2Array([Vector2(x,0),Vector2(x+93,0),Vector2(x+128,-38),Vector2(x+166,66),Vector2(x+208,-154*amp),Vector2(x+246,112*amp),Vector2(x+282,0),Vector2(x+356,0)])
					g.draw_polyline(path,Color(PINK,0.68),31,true)
					g.draw_polyline(path,PAPER,7,true)
		2:
			if rank==1:
				for j in 21:
					var mark:=Vector2(267+328*sin(j*2.27),181*cos(j*3.5))
					shine(mark.x,mark.y,6+8*absf(sin(j+rhythm)),PAPER,float(j))
			elif rank==2:
				# Echo the four colours of the live strokes.
				for j in 4:
					var u:=smoothstep(j*0.12,0.27+j*0.12,v)
					var tint:Color=[hue,PINK,MINT,GOLD][j]
					_bow(Vector2(-518,33+59*j),Vector2(94,-656+169*j),Vector2(349+420*u,79*j-269),82,Color(tint,0.89))
					for i in 3:
						var pos:=Vector2(416+117*i+23*j,-298+79*j-42*cos(i*4.92+j))
						circle(pos.x,pos.y,21-5*i,Color(tint,u))
			else:
				for j in 4:
					var stem:=Vector2(-544,58*j+15)
					_bow(stem,Vector2(110+190*v,-609+160*j),Vector2(748,69*j-291),86,Color([PINK,MINT,GOLD,PAPER][j],0.84))
		3:
			if rank==1:
				for j in 7:
					var x:=271*cos(j*8.51)
					var y:=304-fposmod(j*172+226*v,628)
					var r:=39+16*cos(j*4.4)
					for l in [-1,1]:
						circle(x+l*r*0.43,y,r*0.55,PINK)
					quad([x-r*0.94,y+8,x+r*0.94,y+8,x,y+1.12*r],PINK)
			elif rank==0:
				for j in 4:
					var knot:=anchor*Puppet.trans(239+j*91,-119+j*86,-19,1.8+j*0.21,1.8)
					set_tf(knot)
					_current(Vector2.ZERO,1,9+v*7+j,0.98-j*0.13)
			else:
				for j in 6:
					var phase:=fposmod(j/6.0+v*0.44,1)
					ring(0,0,59+341*phase,12+24*phase,Color(PAPER,0.86*(1-phase)))
		4:
			if rank==0:
				for j in 4:
					_stamp_prop("goldcard",anchor*Puppet.trans(-75+86*j,17+43*cos(j*2),-54+33*j+v*15,3.3,3.3),Color(WHITE,0.79))
			else:
				for j in 4:
					var tf:=anchor*Puppet.trans(-243+158*j,207*cos(j*3.6+v),-17+27*sin(j*3.7+v),1.97,1.97)
					_stamp_prop("keyfob" if rank==2 and j%2 else "pass",tf,Color(PAPER,0.7))
		5:
			for j in 9:
				var at:=Vector2(-515+146*j,-354)
				var pt:=Vector2(264*sin(j*6.72+v),-162+142*cos(j*1.4+v))
				var col:Color=[PAPER,MINT,PINK,GOLD][j%4]
				g.draw_polyline(PackedVector2Array([at,pt,Vector2(pt.x*2.6,342)]),Color(col,0.83),6,true)
				circle(pt.x,pt.y,21,INK)
				circle(pt.x,pt.y,14,col)
				circle(pt.x,pt.y,5,INK)
		6:
			if rank==1:
				for side in [-1,1]:
					_bow(Vector2(0,204),Vector2(542*side,-343),Vector2(0,-104),104,Color(PINK,0.97))
					_bow(Vector2(0,183),Vector2(505*side,-316),Vector2(0,-101),23,PAPER)
			else:
				for side in [-1,1]:
					for j in 5:
						var at:=Vector2(0,96-j*51)
						var pt:=Vector2(side*(242+23*j),141-j*81-46*v)
						_bow(at,pt+Vector2(-side*83,106),pt,35,pen_)
		7:
			if rank==1:
				for j in 8:
					slant(-266+j*66,-124,54,248,Color(GOLD if j<4+int(v*4) else PAPER,0.72),54)
			else:
				for j in 9:
					for k in 4:
						var top:=Vector2(-301+j*94,81*(k-1.5)-54*cos(v*3+j*0.57))
						box(top.x,top.y,94,82,Color(PAPER if (j+k)%2==0 else INK,0.62))
	set_tf()
	if rank!=0 and not (rank==1 and c in [1,2,3,6,7]) and not (rank==2 and c in [1,2,5,7]):
		var size:float=1.79 if c in [3,7] else (2.4 if rank==1 else 3.33)
		var tf:=anchor*Puppet.trans(15,-137,-19+12*v,size,size)
		_stamp_prop(obj,tf,Color(WHITE,0.96))

func _title_motif(c:int,rank:int,phase:float,title:Transform2D):
	# Lettering and small details share the title's upright coordinate system.
	if c==0 and rank==1:
		var reveal:=smoothstep(0.32,0.49,phase)
		set_tf(title*Puppet.trans(225,-158,-11,1.0,0.88+absf(2*reveal-1)*0.12))
		slant(-81,-60,145,117,INK,8)
		for side in [-1,1]:
			for dot in 5: box(-56+27*dot,46*side-4,12,8,PAPER)
		head("21" if reveal<0.5 else "22",0,0,96,PAPER if reveal<0.5 else GOLD,0.5,0,INK,3)
		if reveal>0.5: shine(69,-42,13,GOLD,phase)
	elif c==2 and rank==1:
		# A row of dorm lights above the name extinguishes from left to right.
		set_tf(title)
		circle(241,-174,50,GOLD)
		circle(259,-189,42,Color("352451"))
		shine(259,-184,13,PAPER,phase)
		for j in 3:
			set_tf(title*Puppet.trans(-73+92*j,-164+20*cos(j*3.1),-3,1.26,1.26))
			_night_lamp(Vector2.ZERO,phase<0.32+0.237*j,[PINK,MINT,GOLD][j],1)
	set_tf(title)

func _cinema(p:Dictionary):
	if p.a not in R.ULTIMATES: return
	var rank:=R.ULTIMATES.find(p.a)
	var v:float=1-state.freeze/maxf(1,state.cut_span)
	var phase:=v if g.motion else 0.52
	var accent:Color=CANDY[p.c]
	var hue:Color=GOLD if p.ca else accent
	var deep:Color=Color("391329") if p.ca else INK.lerp(accent,0.22)
	var dir:=1 if p.i==0 else -1
	var edge:=0.0 if dir==1 else 1600.0
	var slide:=pow(1.0-minf(phase*4.2,1.0),3)
	var exit_:float=smoothstep(0.85,1.0,phase)
	var bank:float=BANK[rank][p.c]
	var frame:=Puppet.trans(800,449,(-5 if rank==0 else (4 if rank==1 else -2))*dir,dir,1)
	var half:float=[152,229,344][rank]
	if rank==2:
		paper(DEEP)
	else: box(0,0,1600,900,Color(DEEP,0.46+rank*0.19))
	set_tf(frame)
	box(-1024,-half-28,2048,half*2+56,DEEP)
	box(-1024,-half-17,2048,half*2+34,hue)
	box(-1024,-half+1,2048,half*2-2,deep)
	dots(-1010,-half,2020,half*2,Color(PAPER,0.057))
	quad([-998,-half,148,-half,-107,half,-998,half],hue)
	quad([57,-half,108,-half,-139,half,-182,half],PAPER)
	quad([159,-half,187,-half,-71,half,-97,half],INK)
	if rank==2:
		for j in 36:
			var ray:=Vector2.from_angle(j*TAU/36.0)
			var start:=Vector2(-338,-66)+ray*136
			_shard(start,start+ray*998,42+23*sin(j*8.7),Color(PAPER if j%4==0 else hue,0.51))
	else:
		for j in 31:
			var y:=float(j)/31*(2*half-30)-half
			var x:=fposmod(913.7*j+phase*972,2048)-1174
			quad([x,y,x+543,y-4,x+69,y+11],Color(WHITE,0.17))
	set_tf()
	var center:=Vector2(edge+dir*(425-133*slide+44*phase),435)
	var motif:=Puppet.trans(center.x,center.y,bank*dir*0.6,dir,1.0)
	_signature_panel(p,rank,phase,motif,hue)
	var z:float=LENS[rank][p.c]*[1.72,2.08,2.47][rank]*(1.0+0.079*phase-0.056*exit_)
	var snap:=smoothstep(0.19,0.68,phase)
	var tick:int=maxi(1,p.m[0]-3+roundi(3*snap))
	if rank==0 and p.c==0: tick=mini(tick,p.m[0]-1)
	if rank==2 and p.c==0: tick+=roundi(5*phase)
	if rank==2 and p.c==4: tick+=roundi(9*phase)
	if rank==1 and p.c==1: tick=mini(tick,p.m[0]-1)
	if rank==0 and p.c==1: tick=mini(tick,p.m[0])
	if rank==1 and p.c==4: tick+=roundi(7*phase)
	var angle:float=dir*(bank-6+10*snap)
	var aim:=center+Vector2(0,26+(42 if p.c in [2,3,4,6] else 0))
	var origin:=aim+Vector2(0,110*z).rotated(deg_to_rad(angle))
	var opts:Dictionary={"shadow":true,"move":p.m,"stock":p.stock,"route":p.route,"defer":true,"closeup":true}
	# Reframe on the moving torso, otherwise the dunk jumps above the shot.
	var pose:Dictionary=rig.show(g,p.c,Puppet.trans(origin.x,origin.y,angle,z*dir,z),p.a,tick,now,opts)
	var adjust:Vector2=aim-pose.torso
	var head_y:float=pose.head.y+adjust.y
	adjust.y+=maxf(0,245-head_y)
	if p.c==0 and rank==2: adjust.y+=maxf(0,216-pose.tip.y-adjust.y)
	var forward:float=minf(0.0,790-(pose.tip.x+adjust.x-edge)*dir)
	adjust.x+=dir*maxf(-129,forward)
	rig.render(g,pose,Puppet.trans(adjust.x,adjust.y))
	set_tf()
	# Type stays upright for both players. No mirrored letters in a right-side cut.
	var anchor:=Vector2(edge+dir*(1143+143*slide+66*exit_),460)
	var title:=Puppet.trans(anchor.x,anchor.y,(-6 if rank!=1 else 4)*dir)
	_title_motif(p.c,rank,phase,title)
	var msg:=R.move_label(p.c,p.a)
	var size:int=[104,117,134][rank]
	var tone:=GOLD if p.ca else hue
	slash(-359,-89,704,181,Color(DEEP,0.93))
	slant(-313,74,584,14,tone,12)
	slant(-303,-128,193,52,tone,15)
	head("CA" if p.ca else "SA "+str(rank+1),-199,-105,48,INK,0.5,0,INK,2)
	head(R.ROSTER[p.c].name,-73,-108,35,PAPER,0,6,INK,1,351)
	head(msg,4,6,size,Color("af273b") if p.ca else deep,0.5,19,INK,4,667)
	head(msg,0,-3,size,GOLD if p.ca else PAPER,0.5,9,INK,4,667)
	for j in 3:
		slant(181+j*41,107,29,15,tone if j<=rank else Color("635677"),8)
	for j in 3:
		var k:=19+12*sin(phase*4.9+j*2)
		shine([-333,325,285][j],[-46,24,-97][j],k,GOLD if j else WHITE,phase)
	set_tf()
	if rank==2:
		box(0,0,1600,35,DEEP)
		box(0,865,1600,35,DEEP)
		if p.ca:
			for j in 2:
				var x:=572+280*j
				slant(x,795,157,36,GOLD,18)
				head("CRITICAL ART",x+88,812,24,INK,0.5,0,INK,1,148)
	if g.motion and v<0.1:
		box(0,0,1600,900,Color(PAPER,0.31-v*3))

func _payoff(poses:Array):
	# A confirmed third level gets its own live two-character panel. Whiffs
	# and blocked finishers never play it and no extra input frames are lost.
	if state.pause_fx!="finisher" or state.freeze<=0 or state.focus<0: return
	var p:Dictionary=state.p[state.focus]
	var q:Dictionary=state.p[1-state.focus]
	var at:Vector2=poses[q.i].torso
	var u:=clampf(1.0-state.freeze/(27.0 if p.ca else 19.0),0,1)
	var alpha:=1.0-smoothstep(0.71,1.0,u)
	var v:=u if g.motion else 0.47
	var dir:int=p.face
	var hue:Color=GOLD if p.ca else CANDY[p.c]
	var bg:=Color("510e2d") if p.ca else DEEP.lerp(hue,0.22)
	box(-20,-20,1640,940,Color(bg,alpha*0.91))
	# The horizon, paint, strings or track converge on the actual defender.
	for j in 31:
		var r:=Vector2.from_angle(0.2027*j+0.26*sin(j*7.2))
		var tail:=at+r*(173+81*sin(j*7.99)+v*85)
		var c:Color=(PAPER if j%4==1 else hue)
		_shard(tail,at+r*1812,52+31*sin(j*4.81),Color(c,alpha*0.69))
	var axis:=Vector2(dir,0)
	set_tf(world*Puppet.trans(at.x,at.y,0,dir,1))
	match p.c:
		0:
			var target:=Vector2(53,-82+17*v)
			for j in 6:
				var x:float=-103+40*j
				_bow(target+Vector2(x,0),target+Vector2(-x,65),target+Vector2(x*0.71,171),8,Color(PAPER,alpha))
			set_tf(world*Puppet.trans(at.x+dir*53,at.y-82+17*v,0,1,0.29))
			ring(0,0,117,18,Color(RED,alpha))
		1:
			var wave:=PackedVector2Array()
			for j in 128:
				var x:float=j*15-960
				var delta:=absf(fposmod(x-220*v,317)-147)
				var y:float=-(204*maxf(0,1-delta/36)-74*maxf(0.0,1-absf(delta-45)/20))
				wave.append(Vector2(x,y-76))
			g.draw_polyline(wave,Color(PINK,alpha),32,true)
			g.draw_polyline(wave,Color(WHITE,alpha),7,true)
			set_tf(world*Puppet.trans(at.x-336*dir,at.y-221,-7*dir))
			head("174",0,0,186,Color(PAPER,0.65*alpha),0.5,0,INK,4)
		2:
			for j in 3:
				var start:=Vector2(-1082,-335+351*j)
				var bend:=Vector2(-313+110*v,402-433*j)
				_bow(start,bend,Vector2(136,89*j-113),123,Color([MINT,PINK,GOLD][j],alpha))
			for j in 24:
				var t:=Vector2.from_angle(j*2.75)
				var pos:=t*(119+131*v+66*cos(j*11.88))
				circle(pos.x,pos.y,8+16*absf(sin(j)),Color([MINT,PINK,GOLD][j%3],alpha))
			var offset:float=clampf(at.x-233*dir,215,1385)
			set_tf(world*Puppet.trans(offset,clampf(at.y-230,225,493),-9*dir,0.91+v*0.2,0.91+v*0.2))
			head("nya!",0,0,164,Color(INK,alpha),0.5,0,INK,18)
			head("nya!",0,-8,164,Color(GOLD if p.ca else PINK,alpha),0.5,0,INK,4)
		3:
			for j in 9:
				var x:=float(j-4)
				_shard(Vector2(111*x,-690+88*absf(x)),Vector2(25*x,99),32+11*sin(j),Color([PAPER,hue,RED][j%3],alpha))
			sharp_splash(Vector2(0,97),256*alpha+1,GOLD,v*6)
		4:
			for j in 11:
				var at_:float=j*0.571+v*0.54
				var offset:=Vector2.from_angle(at_)*(134+189*v)
				_art("pass",Puppet.trans(at.x+offset.x,at.y+offset.y,31*j+v*69,1.18,1.18),Color(WHITE,alpha))
		5:
			for j in 8:
				var start:=Vector2(-724+111*j,-610)
				var tip:=Vector2(182-39*j,144)
				var color:Color=[MINT,hue,PINK,GOLD][j%4]
				g.draw_line(start,tip,Color(color,alpha),8,true)
				var pivot:=start.lerp(tip,0.32+0.11*(j%3)+0.21*v)
				circle(pivot.x,pivot.y,24,Color(INK,alpha))
				ring(pivot.x,pivot.y,19,7,Color(color,alpha))
		6:
			for j in 15:
				var off:=Vector2(44*(j-7),92)
				var size:=211+189*cos(j*31.04+v*4)
				_bow(off+Vector2(-114,-size),off+Vector2(146,-size*0.68),off,75,Color([RED,GOLD,hue][j%3],alpha))
		7:
			for j in 14:
				var x:float=-868+84*j+v*97
				for k in 3:
					var y:float=-373+64*k+0.19*x
					quad([x,y,x+84,y+16,x+84,y+80,x,y+64],Color(WHITE if (j+k)%2 else INK,alpha*0.88))
	set_tf(world)
	for j in 3:
		var start:=at-axis*781+Vector2(0,184*j-102)
		_bow(start,start.lerp(at,0.47),at,24,Color(GOLD if j==1 else PAPER,0.81*alpha))
