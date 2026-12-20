extends RefCounted
## Stage-facing coordinates expressed before camera and facing. The arms use
## inverse transforms, so body lean never pulls a hand away from its grip.
const R=preload("res://scripts/rules.gd")

static func envelope(t:float,m:Array) -> float:
	var start:=smoothstep(-0.5,minf(6,m[0]),t)
	var end:=1-smoothstep(float(R.end_active(m)),float(R.end_active(m)+mini(m[2],11)),t)
	return maxf(0.001,start*end)

static func place(r,torso:Transform2D,fore:Vector2,rear:Vector2,a:String,t:float,m:Array,k:float,wind:float,beat:float,opts:Dictionary)->Array:
	var to_arm:Transform2D=torso.affine_inverse()*r.base
	var grow:=envelope(t,m)
	var grip:=to_arm.affine_inverse()*fore
	var angle:=0.0
	var color_step:=cos(beat*PI)
	var age:float=t-m[0]
	var held:Transform2D
	match r.id:
		0:
			if a in ["skill","reply"]:
				angle=-4-9*wind
				if a=="reply": angle=-27
				grip=Vector2(65,-92).lerp(Vector2(25,-79),wind)
				grip=grip.lerp(Vector2(98,-110+19*beat),k)
				if a=="reply": grip.y-=17*k
				var len:float=clampf((m[4]/1.15-98)/145.0,0.72,1.09)
				held=r.prop("lance",grip,angle,grow*len,grow)
				r.trace(held,Vector2(144,0),Vector2(65,0))
				var knot:Vector2=r.base.affine_inverse()*(held*Vector2(75,1))
				r.prop("tassel",knot,angle-23+15*k+11*sin(t*0.69),grow,grow)
				fore=to_arm*grip
				rear=torso.affine_inverse()*(held*Vector2(-73,0))
			elif a=="sa2":
				var lift:=smoothstep(-4.0,2.0,age)
				var chop:=smoothstep(3.4,9.0,age)
				var rest:=smoothstep(11.0,19.0,age)
				var swing:=lift-chop
				angle=41-91*swing-23*rest
				grip=Vector2(76,-66).lerp(Vector2(112,-134-21*swing),k)
				grip.y+=52*chop
				grip.x+=10*chop
				held=r.prop("blackblade",grip,angle,grow*1.13,grow*1.29)
				r.trace(held,Vector2(143,0),Vector2(20,0))
				fore=to_arm*grip
			elif a=="rise":
				# Rotate about a closed fist. Avoid rotating a blade through the face.
				grip=Vector2(82,-78).lerp(Vector2(77,-47),wind).lerp(Vector2(94,-173),k)
				angle=3+21*wind-k*(60+clampf(age,0,9)*2.8)
				held=r.prop("jade",grip,angle,grow*0.91,grow)
				r.trace(held,Vector2(142,-20),Vector2(30,0))
				fore=to_arm*grip
			elif a=="super" or (a=="sa1" and age<0):
				var lane:=beat*0.5
				var u:=sin(PI*lane)
				var up:float=smoothstep(-7.0,0.0,age)
				var ball:=Vector2(85,-72).lerp(Vector2(104,-172),up)
				if a=="super":
					ball+=Vector2(25*lane,-136*u+82*lane*lane*lane)
				else:
					ball+=Vector2(47*k,-34*k)
				if a=="sa1": ball=ball.lerp(Vector2(97,-96),smoothstep(-3,0,age))
				ball=grip.lerp(ball,grow)
				var arm:=ball+Vector2(-14*grow,28*grow)
				if a=="super" and lane>0.5: arm.y-=58*smoothstep(0.5,1.0,lane)
				fore=to_arm*arm
				held=r.prop("ball",ball,t*14,grow,grow)
				r.trace(r.base,ball+Vector2(30,0),arm)
		1:
			if a=="skill":
				var handset:=Vector2(-63,-141).lerp(Vector2(-69,-169),wind)
				if beat>0: handset+=Vector2(64,-3)*beat
				held=r.prop("radio",handset,-15+11*color_step,grow,grow)
				r.markers.radio=held*Vector2(-9,-44)
				rear=to_arm*(handset+Vector2(-4,14))
				fore=to_arm*Vector2(74,-124).lerp(Vector2(155,-121+39*color_step),k)
			elif a=="sa2":
				var kneel:=smoothstep(4,11,age)
				var kick:=maxf(0,1-absf(age)/5)+maxf(0,1-absf(age-m[13])/5)
				var hold:=Vector2(66,-135+52*kneel)+Vector2(-18,-6)*kick
				held=r.prop("blaster",hold,12*wind-kick*7,grow,grow)
				fore=torso.affine_inverse()*(held*Vector2(44,15))
				rear=torso.affine_inverse()*(held*Vector2(-21,17))
				r.trace(held,Vector2(102,-5))
				r.markers.muzzle=held*Vector2(102,-5)
			elif a=="super":
				var right:=Vector2(59,-111).lerp(Vector2(158,-144+38*color_step),k*(0.76+0.24*color_step))
				var left:=Vector2(-74,-121).lerp(Vector2(125,-105-32*color_step),k*(0.5-0.5*color_step))
				fore=to_arm*right
				rear=to_arm*left
				r.trace(r.base,right if color_step>0 else left,Vector2(11,-99))
		2:
			if a=="rush":
				r.markers.axle=Vector2(grow,0)
			elif a=="rise":
				var recoil:=smoothstep(-1.0,1.0,age)*(1.0-smoothstep(1.0,7.0,age))
				grip=Vector2(89,-83).lerp(Vector2(101,-143),k)+Vector2(-16,23)*recoil
				angle=-17-38*k-11*recoil
				held=r.prop("nibcannon",grip,angle,grow*(1.0-0.15*recoil),grow)
				r.trace(held,Vector2(93,0))
				fore=to_arm*grip
				rear=torso.affine_inverse()*(held*Vector2(32,18))
			elif a=="sa2":
				for j in 3:
					if j<beat-0.5: continue
					var place:=Vector2(-73-38*j+15*sin(t*0.2+j),-225+17*j-13*cos(t*0.25+j))
					r.prop("draft",place,-16-15*j+11*beat,grow*0.75,grow*0.75)
			elif a=="trick" and age<0:
				r.prop("cloth",grip+Vector2(13,12),23+12*wind,grow*0.78,grow*0.78)
			elif a=="skill":
				fore=to_arm*Vector2(75,-104).lerp(Vector2(60,-192),wind).lerp(Vector2(73,-118),k)
		3:
			if a=="trick":
				var wide:=1+0.04*sin(t*1.3)
				r._sprite("puffer",torso*r.trans(0,29*(1-grow),0,grow*wide,grow))
			if a=="sa2":
				grip=Vector2(91,-141+6*sin(t*0.38))
				held=r.prop("phone",grip,-9+8*wind,grow*1.15,grow*1.15)
				fore=torso.affine_inverse()*(held*Vector2(11,32))
				rear=torso.affine_inverse()*(held*Vector2(-11,17-9*sin(t*0.65)))
				r.trace(held,Vector2(-3,-27))
			if a=="rise":
				r.trace(torso,Vector2(26,-40),Vector2(4,-37))
		4:
			if a=="skill":
				var corner:=Vector2(83,-132).lerp(Vector2(141,-112+22*color_step),k)
				for j in range(2,-1,-1):
					var spread:=float(j)-beat
					var gold:bool=opts.get("route",false) or opts.get("stock",0)>=3
					var where:=corner+Vector2(-absf(spread)*16,-27+spread*4)
					held=r.prop("goldcard" if gold else "card",where,20+spread*21+13*wind,grow*0.86,grow*0.86)
					if j==roundi(beat): r.trace(held,Vector2(18,-34),Vector2(0,28))
				fore=to_arm*corner
			elif a=="trick":
				grip=Vector2(66,-107).lerp(Vector2(57,-206),wind).lerp(Vector2(134,-113),k)
				held=r.prop("seal",grip+Vector2(9,13)*grow,-31*wind,grow*1.13,grow*1.13)
				fore=to_arm*grip
				r.trace(held,Vector2(19,36))
				r.prop("pass",Vector2(149,-63),8,grow,grow)
			elif a=="dive":
				held=r.prop("ring",Vector2(14,-69),32+9*wind,1.63*grow,0.64*grow)
				r.trace(held,Vector2(42,24))
			elif a=="sa1":
				r.trace(torso,fore if color_step>=0 else rear)
			elif a=="super":
				var after:=smoothstep(-1,6,age)
				var where:=Vector2(74,-142).lerp(Vector2(139,-130+41*color_step),k)
				held=r.prop("keyfob",where+Vector2(0,-67*after),18+140*after,grow*(1.0-after),grow*(1.0-after))
				if after>0:
					held=r.prop("pad",where,17*color_step,grow*after,grow*after)
				fore=torso.affine_inverse()*(held*Vector2(27,11))
				rear=torso.affine_inverse()*(held*Vector2(-39,11))
				r.trace(held,Vector2(49,2))
		5:
			if a in ["sa2","super"]:
				var left:Vector2=to_arm.affine_inverse()*rear
				r.prop("clapper",left+Vector2(-12,-13),-25*color_step,-grow*0.77,grow*0.77)
				r.prop("clapper",grip+Vector2(7,-13),27*color_step,grow*0.83,grow*0.83)
			if a in ["skill","trick"]:
				var spot:=Vector2(88,-118).lerp(Vector2(81,-72),k)
				fore=to_arm*spot
				if age<0:
					var size:=grow*(1.0-0.22*wind)
					held=r.prop("pivot",spot+Vector2(21,13),t*10,size,size)
					r.trace(held,Vector2(0,0))
		6:
			if a in ["skill","trick"]:
				var release:=smoothstep(-6,0,age)
				grip=Vector2(57,-95).lerp(Vector2(88,-181),wind).lerp(Vector2(82,-102 if a=="trick" else -119),release)
				grip=grip.lerp(Vector2(115,-92),smoothstep(0.0,5.0,age))
				fore=to_arm*grip.lerp(Vector2(84,-139),1-grow)
				if age<0:
					angle=-81*wind+(30 if a=="trick" else 0)*release
					held=r.prop("throwblade",grip,angle,grow,grow)
					r.trace(held,Vector2(107,0))
			elif a in ["rush","rise","super"]:
				angle=16*wind-k*(61 if a=="rise" else 9)
				if a=="super": angle-=sin(beat*PI*0.5)*39
				grip=Vector2(70,-101).lerp(Vector2(56,-70),wind)
				grip=grip.lerp(Vector2(94,-164 if a=="rise" else -87),k)
				fore=to_arm*grip
				held=r.prop("fork",grip,angle,grow,grow)
				r.trace(held,Vector2(109,0))
				if a!="rise":
					var snack:Vector2=r.base.affine_inverse()*(held*Vector2(103,-7))
					snack.y-=8*grow
					if a=="super": snack.y-=sin(PI*beat*0.5)*47
					var spin:float=beat*192 if a=="super" else 11*t
					var food:Transform2D=r.prop("grill",snack,spin,grow,grow)
					r.markers.grill=food.origin
					r.trace(r.base,snack,grip)
	return [fore,rear]
