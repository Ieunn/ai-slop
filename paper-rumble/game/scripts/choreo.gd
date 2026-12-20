extends RefCounted
## Separate action silhouettes. Local positions are expressed at the ribs.
## The same animated rig drives the match, move list and super cut-ins.
const R=preload("res://scripts/rules.gd")

static func take(name_:String,t:float,m:Array,k:float,prep:float,beat:float) -> Dictionary:
	var age:float=t-m[0]
	var last:float=(m[12]-1)*m[13]
	var turn:=cos(beat*PI)
	var swing:=sin(beat*PI)
	var release:=smoothstep(-4.0,0.0,age)
	var fade:=1.0-smoothstep(last+m[1],last+m[1]+minf(12,m[2]),age)
	var hold:=smoothstep(-1.0,minf(5,m[0]),t)*fade
	var open:=release*fade
	var push:=k*turn
	var x:=0.0
	var y:=-113.0
	var roll:=0.0
	var front:=Vector2(82,-51)
	var rear:=Vector2(-57,8)
	var heel:=Vector2(-49,102)
	var toe:=Vector2(50,103)
	var planted:=true
	var face:="fight"
	var scale:=Vector2.ONE
	var arm:=1.0
	match name_:
		"serve":
			# Squat and flick. Stay balanced as the basketball bounces away.
			y+=22*prep-13*open
			roll=-25*prep+13*open
			x=15*open-9*prep
			rear=Vector2(15,8).lerp(Vector2(-59,-49),release)
			toe=Vector2(36,103-51*open)
			scale.y=1-0.19*prep+0.08*open
		"farewell":
			# The first upswing opens the stance. The return cuts down.
			roll=-19*prep+open*(-13*turn+8)
			y+=15*prep+11*open-25*swing
			x=18*open+8*beat
			heel.x=-71-12*open
			toe.x+=27*open
			scale=Vector2(1.0+0.08*open,1.0-0.09*open+0.13*swing)
			rear=Vector2(-85,-11+42*turn)
		"dunk":
			var lift:=sin(PI*beat*0.5)
			roll=-23*prep-31*lift+25*maxf(beat-1,0)
			x=11*k
			y+=11*prep-127*lift+14*k
			heel=Vector2(-48,92-lift*43)
			toe=Vector2(65,96-50*lift)
			rear=Vector2(-65,20).lerp(Vector2(-96,-81),lift)
			planted=lift<0.03
			scale.y=1.0-0.15*prep+0.12*lift
		"spiral":
			# Rotate the whole skeleton. The boot changes radius on each kick.
			var spin:=smoothstep(-2.0,last+7.0,age)
			roll=27*prep-360*spin-12*push
			x=12*k
			y-=20*open
			front=Vector2(56,-54)
			rear=Vector2(-83,27)
			heel=Vector2(-39,69)
			var boot:=Vector2(164,-43-36*beat).rotated(deg_to_rad(-roll+20*swing))
			toe=Vector2(63,64).lerp(boot,k)
			planted=age < -2
		"scope":
			# Two independent recoil impulses, shot two is from one knee.
			var recoil:=maxf(0,1-absf(age)/5)+maxf(0,1-absf(age-last)/6)
			var kneel:=smoothstep(4,11,age)
			x=13-24*recoil
			y+=17+28*kneel
			roll=11-8*prep-15*recoil
			scale.y=0.89-0.18*kneel
			scale.x=1.08
			heel.x=-72
			toe.x=66
		"heartbeat":
			roll=21*push-8*prep
			x=21*k
			y+=5*swing-10*absf(push)
			toe=Vector2(60,102-54*maxf(0,-push))
			heel=Vector2(-61,102-58*maxf(0,push))
			arm=1+0.39*k
		"beam":
			x=17*k
			roll=16*prep-19*open
			y-=8*open
			rear=Vector2(-76,-63)
			toe.x=72
			front=Vector2(34,-153).lerp(Vector2(146,-20),release)
		"lights_out":
			var rise:=sin(clampf((age+6)/(last+14),0,1)*PI)
			roll=9*turn
			y-=rise*67
			front=Vector2(119,-130+125*k)
			rear=Vector2(-77,-91-28*turn)
			toe=Vector2(49,83)
			heel=Vector2(-54,89)
			planted=false
		"palette":
			roll=-14*prep+23*push
			x=8+23*push
			y-=23+25*absf(swing)
			front=Vector2(128,-61-74*turn)
			rear=Vector2(-104,-19+40*turn)
			toe=Vector2(55,76)
			heel=Vector2(-55,93)
			planted=false
		"wave":
			roll=-16*prep+23*k
			scale=Vector2(1+0.12*k,1-0.14*k)
			front=Vector2(49,-48).lerp(Vector2(142,-83),release)
			rear=Vector2(-18,21).lerp(Vector2(132,-31),release)
			arm=1.45
			y+=12*k
			x+=17*k
			heel.x=-72
		"browse":
			x=-5
			y+=15*hold
			roll=12*prep+4*sin(t*0.51)-9*open
			front=Vector2(103,-27)
			rear=Vector2(43,-12)
			toe.y=83
			face="happy"
			scale=Vector2(1.08,0.87)
		"collector":
			y+=15*prep
			roll=-18*prep+24*k
			heel.x=-70
			front=Vector2(134,-90)
			rear=Vector2(123,13)
			arm=1.38
			scale=Vector2(1+0.07*prep,1-0.13*prep)
		"flurry":
			roll=7+19*push
			x+=16*k
			front=Vector2(84,-25).lerp(Vector2(153,-78),maxf(0,push))
			rear=Vector2(-64,3).lerp(Vector2(137,-28),maxf(0,-push))
			y+=14*k
			scale.y=1-0.1*k
			arm=1.45
		"burst":
			x=18*k
			var height:=smoothstep(-3,last,age)
			y-=height*102
			roll=15*prep-23*height+12*push
			front=Vector2(66,-61).lerp(Vector2(130,-77-height*63),k)
			rear=Vector2(-107,15)
			toe=Vector2(51,79)
			heel=Vector2(-37,87)
			arm=1.42
			face="panic"
			planted=false
		"pardon":
			roll=-23*prep+16*open+12*push
			x=21*k
			y+=17*open-12*absf(swing)
			scale.y=0.92
			heel.x=-60
			toe.x=72
		"rail":
			scale=Vector2(1.18,0.76)
			roll=-12*prep+24*open
			x=13*k
			y+=35
			front=Vector2(125,2)
			rear=Vector2(-93,12)
			heel.x=-69
		"bind":
			roll=16*turn
			x=5
			y+=7*push
			front=Vector2(97,-86-39*turn)
			rear=Vector2(-92,-72+42*turn)
			toe.y=82
		"marionette":
			x=9*k
			y-=21*open+21*absf(swing)
			roll=-18*prep+21*push
			front=Vector2(95,-94+109*turn)
			rear=Vector2(-99,-43-76*turn)
			toe=Vector2(51,81+14*turn)
			heel=Vector2(-53,81-14*turn)
			planted=false
		"whirl":
			roll=23*prep+360*smoothstep(-3,12,age)
			front=Vector2(139,-51)
			rear=Vector2(-113,-49)
			planted=false
			y-=43
			toe=Vector2(46,75)
			heel=Vector2(-53,69)
		"twin":
			y-=19+32*absf(swing)
			roll=-19*prep+7-15*push
			rear=Vector2(-104,-83+34*turn)
			front=Vector2(114,-95-32*turn)
			toe=Vector2(33,88)
			heel=Vector2(-33,89)
			planted=false
			face="happy"
		"cook":
			roll=-19*prep+12*push
			y-=16+24*absf(swing)
			x=17*k
			rear=Vector2(-70,-71-34*turn)
			heel.x=-67
		"crosscut":
			roll=-17*prep+10*turn
			y+=17*maxf(0,-push)
			x=18*k
			toe.x+=23
			heel.x=-68
		"drift":
			roll=-32*open+9*turn
			x=11*k
			y+=38
			scale=Vector2(1.07,0.71)
			heel.x=-67
			toe.x=81
		"finishline":
			roll=22*open+9*push
			x=21*k
			y+=17*k
			scale=Vector2(1.12,0.92)
			heel.x=-68
			toe.x=69
	# Fade only the last few frames of recovery. A spin must end on a full
	# turn, otherwise a naïve interpolation would play it backwards.
	if age>last+m[1]: roll=wrapf(roll,-180.0,180.0)
	return {"w":hold,"x":x,"y":y,"angle":roll,"front":front,"rear":rear,
		"heel":heel,"toe":toe,"ground":planted or hold<0.03,"face":face,"s":scale,"arm":arm}
