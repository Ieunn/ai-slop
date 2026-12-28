extends RefCounted
var app
var facing=1
var guide=false
func paint():
	var a=app
	a.mode="stage"
	a.box(0,0,1600,900,a.MILK)
	for i in range(8):
		var x=191+(i%4)*400
		var y=420+int(i/4)*438
		a.pen(Vector2(x-191,y),Vector2(x+208,y),a.RED,1.0)
		a.pen(Vector2(x,y),Vector2(x,y-400),Color(a.BLUE,0.43),1.3)
		a.anim_hold=1.0
		a.walk_beat=i
		a.figure("you",x,y,372,facing)
		a.text_at(str(i),x-144,y-386,25,a.INK,a.heavy)
	a.mode="poses"
func run(ctx,_request):
	app=ctx.game
	ctx.ready_state()
	app.mode="poses"
	await ctx.snap("strides")
	facing=-1
	await ctx.snap("reverse")
	ctx.ready_state()
	var passed=0
	for step in [1./165,1./85,1./60,1./30,0.046]:
		for point in [142.0,1461.0,802.0,340.0]:
			app.start_walk("",Vector2(point,558))
			for i in range(640):
				if i==15:
					app.start_walk("",Vector2(1600-point,577))
				if i==30:
					app.start_walk("",Vector2(point,577))
				app.world_time(step)
			if absf(point-app.g.x)>0.6:
				ctx.failed+=1
				print("Position off by ",(point-app.g.x))
			else:passed+=1
	print("Walk and cancel tests ",passed," / 20")
