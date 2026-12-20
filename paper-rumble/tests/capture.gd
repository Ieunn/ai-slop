extends SceneTree
## Off-screen window readback. This script is outside res:// and never ships.
const R=preload("res://scripts/rules.gd")
const Showcase=preload("res://scripts/showcase.gd")
const Paint=preload("res://scripts/paint.gd")
var ink
var canvas:Node2D
var images_dir:String
var match_scene
var request:String=""

func _initialize():
	images_dir=ProjectSettings.globalize_path("res://../.work/evidence").simplify_path()
	var args:=OS.get_cmdline_user_args()
	request=args[0] if not args.is_empty() else "audit"
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	begin.call_deferred()

func snap(label:String):
	if match_scene: match_scene.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var frame=root.get_texture().get_image()
	if not frame:
		print("No frame")
		quit(2)
		return
	var err=frame.save_png(images_dir.path_join(label+".png"))
	print("Saved ",label," ",frame.get_size()," error ",err)

func begin():
	if request=="chart":
		canvas=Node2D.new()
		canvas.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		root.add_child(canvas)
		ink=Paint.new(canvas)
		canvas.draw.connect(command_sheet)
		await snap(request)
	else:
		await capture_game()
		await match_scene._quit_game()
		return
	quit()

func command_sheet():
	ink.now=1.17
	ink.paper(Paint.DEEP)
	ink.dots(0,0,1600,900,Color(Paint.WHITE,0.045))
	ink.slash(-17,10,331,68,Paint.RED)
	ink.head("猛男寨",24,42,52,Paint.PAPER,0,6,Paint.INK,2)
	ink.head("开打！",189,43,52,Paint.GOLD,0,5,Paint.INK,2)
	ink.head("经典出招表",363,42,51,Paint.PAPER,0,0,Paint.INK,2)
	ink.txt("CLASSIC   /   1.0",602,46,19,Paint.GOLD)
	ink.txt("面朝右",848,44,23,Paint.MINT)
	ink.arrows(943,44,1,Paint.MINT,10)
	ink.txt("拳",1001,45,24,Paint.PAPER)
	ink.txt("脚",1210,45,24,Paint.PAPER)
	for j in 3:
		ink.keycap(["U","I","O"][j],1045+43*j,45,36,36,Paint.PAPER,Paint.INK)
		ink.keycap(["J","K","L"][j],1254+43*j,45,36,36,Paint.PAPER,Paint.INK)
	ink.txt("轻   中   重",1430,45,21,Paint.GOLD)
	var names:=["奎恩","獭耳","三三老师","韦天","老吴","机皇","肯尼","贾诩 & JK"]
	for c in 8:
		var x:=19+(c%4)*393
		var y:=96+(c>>2)*369
		var hue:=Color(R.ROSTER[c].color)
		ink.box(x,y,381,355,Color("26213e"))
		ink.box(x,y,381,70,hue)
		ink.dots(x,y,381,70,Color(Paint.INK,0.09))
		ink.quad([x,y+56,x+119,y,x+149,y,x,y+69],Color(Paint.WHITE,0.26))
		ink.shine(x+24,y+24,9,Paint.PAPER)
		var size:float=[0.31,0.32,0.258,0.265,0.273,0.304,0.282,0.27][c]
		ink.portrait(c,x+62,y+70,size*0.92,1,"idle",0,{"shadow":true},-4)
		ink.head(names[c],x+119,y+34,36,Paint.INK,0,0,Paint.INK,2,133)
		ink.cap(R.ROSTER[c].style,x+260,y+34,104,Paint.INK,Paint.PAPER,36)
		for j in 8:
			var action:String=Showcase.LIST[j]
			var top:=y+70+j*31
			var sa:bool=j>=5
			var base:=Color("372d4c") if sa else Color("292340")
			ink.box(x,top,381,31,base.lightened(0.052) if j%2 else base)
			if sa:
				ink.slant(x+10,top+5,39,21,Paint.GOLD,6)
				ink.head("SA"+str(j-4),x+32,top+15,16,Paint.INK,0.5)
			else: ink.slant(x+15,top+8,4,15,hue,3)
			ink.head(R.move_label(c,action),x+(63 if sa else 32),top+15,22,Paint.WHITE,0,0,Paint.INK,0,143 if sa else 161)
			ink.txt(R.command_text(c,action,false,1),x+366,top+15,20,Paint.GOLD if sa else hue,1.0,0,Paint.INK,151 if sa else 167)
		ink.box(x,y+318,381,34,Color("1f1c36"))
		var throws:Array=Paint.Throws.NAMES[c]
		var step:float=375.0/throws.size()
		for j in throws.size():
			var left:float=x+8+step*j
			ink.txt(["前投","后投","空投"][j],left,y+335,15,hue)
			ink.head(throws[j],left+37,y+335,19,Paint.PAPER,0,0,Paint.INK,0,step-45)
		ink.box(x,y+352,381,3,hue)
	ink.cap("F5   看演示",25,862,151,Paint.GOLD,Paint.INK,42)
	ink.txt("换边时左右反过来",200,862,21,Paint.WHITE)
	ink.txt("蓄力约半秒",405,862,21,Paint.MINT)
	ink.txt("双拳或双脚强化必杀",560,862,21,Paint.WHITE)
	ink.txt("轻拳轻脚投，按住后可换边",792,862,21,Paint.GOLD)
	ink.txt("SA 数字为消耗格数",1098,862,21,Paint.WHITE)
	ink.txt("C   切换现代",1547,862,22,Paint.PAPER,1.0)

func capture_game():
	match_scene=load("res://main.tscn").instantiate()
	root.add_child(match_scene)
	match_scene.set_physics_process(false)
	match_scene.clock=1.73
	match_scene.set_process(false)
	var m=match_scene
	await snap("menu")
	if request=="title": return
	if request in ["cinema","throws","systems","finish","signatures"]:
		await new_photos(m)
		return
	if request=="guide":
		m.input.modern[0]=false
		m._select("training")
		m._guide(0)
		await snap("move_list")
		for detail in [[2,0],[4,1],[7,0],[6,3],[3,0],[1,7]]:
			m.guide_index=detail[0]
			m._show_move(detail[1])
			if detail[1]<5:
				m.nav("up")
				m.nav("up")
			m.nav("infinite")
			for tick in 47:
				m._physics_process(1.0/60)
				m._process(1.0/60)
			await snap("condition"+str(detail[0]))
			m.nav("esc")
		for item in [[5,0,30],[0,7,53],[3,7,38],[6,4,37],[7,0,39],[2,1,30],[1,4,39],[4,0,29]]:
			m.guide_index=item[0]
			m.guide_face=-1 if item[0] in [3,6] else 1
			m.guide_modern=item[0]==6
			m._show_move(item[1])
			if item[0]==7: m.nav("down")
			if item[0]==2: m.nav("boxes")
			if item[0]==4: m.nav("up")
			for t in item[2]:
				m._physics_process(1.0/60)
				m._process(1.0/60)
			if item[0]==6: m.input.pad_last=true
			await snap("show"+str(item[0]))
			m.input.pad_last=false
			m.nav("esc")
		return
	if request=="timing":
		await motion_test(m)
		return
	if request in ["audit","game"]:
		await catalogue(m)
		return
	if request in ["effects","all"]:
		await feature_shots(m)
		if request=="effects": return
		m._menu()
		m.chosen=[0,1]
		m.cursor=0
	if request in ["all","online","controls"]:
		m._home_action(2)
		m.fields[0].text="play.example.org"
		await snap("server")
		m.net.lobby_server=true
		m.net.state="lobby"
		m.net.addr="play.example.org"
		m.net.online=7
		m.net.ping=38
		m._refresh_fields()
		await snap("lobby")
		m.net.public_rooms=["513894","831246","567983","306187","996113"]
		m.cursor=4
		await snap("lobby2")
		m.net.state="wait"
		m.net.room="654321"
		m._refresh_fields()
		await snap("private")
		m._menu()
		m._bindings()
		await snap("controls")
		m.bind_pad=true
		m.bind_wait=true
		await snap("controls2")
		m.bind_wait=false
		m.nav("esc")
		m._guide()
		await snap("guide")
		m.guide_index=5
		m.guide_tab=1
		await snap("gear")
		m.guide_face=-1
		m.guide_index=3
		await snap("bear")
		m.guide_index=6
		m.guide_modern=true
		await snap("modern")
		m.guide_tab=2
		await snap("tips")
		m._menu()
		m._home_action(5)
		await snap("settings")
		m._menu()
		m.cursor=0
		if request!="all": return
	m.nav("accept")
	await snap("select")
	m.nav("accept")
	await snap("select2")
	m.nav("accept")
	m.sim.s.phase="fight"
	m.sim.s.phase_t=180
	m.sim.s.p[0].x=551
	m.sim.s.p[1].x=1049
	await snap("fort")
	if request=="menu": return
	if request in ["all","fight","effects"]:
		await snapshots(m)
		if request!="all": return
	m.paused=true
	await snap("pause")
	m._guide()
	await snap("moves")
	m.nav("option")
	await snap("guide2")
	m._menu()
	m._home_action(5)
	await snap("settings")
	m._home_action(2)
	await snap("lanmenu")
	m._change_net(2)
	await snap("rooms")
	m._menu()
	m.sim.s.wins=[2,1]
	m.sim.s.victor=0
	m.sim.s.round=3
	m._screen("result")
	await snap("result")
	m.chosen=[7,6]
	await snap("duowin")

func _new_scene(m,a:int,b:int,d:int=207):
	m._select("local")
	m.chosen=[a,b]
	m.arena=(a+b)%3
	m._start()
	m.boxes=false
	m.motion=true
	m.fx.reset()
	var s=m.sim.s
	s.phase="fight"
	s.phase_t=163
	s.p[0].x=800-(d>>1)
	s.p[1].x=s.p[0].x+d
	for p in s.p:
		p.meter=3000
	return s

func _live(m,x:int=0,y:int=0):
	m.sim.step(x,y)
	for ev in m.sim.events: m.fx.cue(ev,m.sim.s,true)
	m.fx.update(1.0/60,m.sim.s)
	m.clock+=1.0/60

func new_photos(m):
	if request=="signatures":
		for c in [0,2,3,6,7]:
			m._guide(0)
			m.guide_index=c
			m.guide_tab=1
			m.guide_move=9
			await snap("list"+str(c))
			m.nav("esc")
		for take in [[0,"sa2",2,330],[0,"sa2",8,330],[0,"rise",2,202],[2,"rise",2,201],[2,"sa2",3,597],[2,"sa2",17,578],[2,"super",15,681],[2,"skill",10,605],[3,"sa1",6,512],[3,"rush",-2,458]]:
			var name_:String=take[1]
			var s:Dictionary=_new_scene(m,take[0],1,take[3])
			var p:Dictionary=s.p[0]
			m.sim._attack(p,name_)
			var caught:=false
			for t in 110:
				_live(m)
				if s.cut<0 and p.t>=p.m[0]+take[2] and p.a==name_:
					await snap("play"+str(take[0])+name_+str(take[2]))
					caught=true
					break
			if not caught: push_error("Missed "+str(take))
		for c in [0,2]:
			var s:Dictionary=_new_scene(m,c,5)
			m.sim._attack(s.p[0],"sa2")
			for t in floori(s.cut_span*0.58): _live(m)
			await snap("left"+str(c))
		return
	if request=="finish":
		for c in 8:
			var d:int=[197,194,596,166,230,368,312,451][c]
			var s:Dictionary=_new_scene(m,c,(c+2)%8,d)
			if c%2: s.p[0].hp=204
			_live(m,R.SUPER|R.DOWN)
			for n in 187:
				_live(m)
				if s.pause_fx=="finisher":
					for k in 5: _live(m)
					await snap("finish"+str(c))
					break
				if n==186: print("Missed finale ",c)
		m._select("training")
		m.chosen=[4,5]
		m._start()
		m.nav("guide_flip")
		for j in 26:
			m._physics_process(1.0/60)
			m._process(1.0/60)
		await snap("coach")
		m.nav("guide_flip")
		m.nav("guide_flip")
		await snap("coach3")
		m._guide(0)
		m.guide_index=6
		m.guide_tab=1
		m.guide_move=10
		await snap("toss_list")
		m._show_move(10)
		for j in 38:
			m._physics_process(1.0/60)
			m._process(1.0/60)
		await snap("toss_demo")
		return
	if request=="cinema":
		for c in 8:
			for k in 4:
				var side:int=(c+k)%2
				var s:Dictionary=_new_scene(m,c if side==0 else (c+1)%8,c if side==1 else (c+1)%8)
				var p:Dictionary=s.p[side]
				if k==3: p.hp=210
				m.sim._attack(p,["sa1","sa2","super","super"][k])
				for t in floori(s.cut_span*(0.64 if k!=3 else 0.43)): _live(m)
				await snap("cin"+str(c)+str(k))
		return
	if request=="throws":
		for c in 8:
			var sheet:=Image.create(4*389,2*345,false,Image.FORMAT_RGB8)
			for side in 2:
				var s:Dictionary=_new_scene(m,c,(c+3)%8,177)
				_live(m,R.GRAB|(R.LEFT if side else 0))
				var slot:=0
				for t in 48:
					_live(m)
					if not s.grab.is_empty() and s.grab.window==0 and float(s.grab.tick)/s.grab.length>=[0.05,0.36,0.66,0.89][slot]:
						await collect(sheet,side*4+slot,389,345,Vector2(831,467))
						if slot==2: await snap("grip"+str(c)+str(side))
						slot+=1
						if slot==4: break
			sheet.save_png(images_dir.path_join("throws"+str(c)+".png"))
		return
	if request=="systems":
		for key in ["impact","counter","wall","stun","tech","blue","perfect","guard","OD","rush","grab","air","ink","scope","growth","charge","sword","battery","hype"]:
			var s:Dictionary=_new_scene(m,0,3,193)
			var l:=0
			var r:=0
			var when:=8
			var target:=""
			match key:
				"impact","counter","wall","stun":
					s=_new_scene(m,2,7,330)
					if key in ["wall","stun"]:
						s.p[1].x=R.RIGHT_WALL
						s.p[0].x=s.p[1].x-289
						if key=="stun": s.p[1].burn=474
						target="dizzy" if key=="stun" else "wall"
					else: target="return" if key=="counter" else ""
					l=R.IMPACT
					when=16
				"tech":
					l=R.GRAB
					target="tech"
				"guard","blue","perfect":
					l=R.HP
					target={"blue":"blue","perfect":"perfect","guard":""}[key]
					when=11
				"OD":
					l=R.ASSIST|R.DOWN|R.SPECIAL
					when=4
				"rush":
					l=R.PARRY|R.DASH|R.RIGHT
					when=5
				"grab":
					s=_new_scene(m,3,0,179)
					l=R.DOWN|R.SUPER
					when=89
				"air":
					s=_new_scene(m,6,1,183)
					for p in s.p:
						p.y=177
						p.a="jump"
					l=R.GRAB
					when=14
				"ink":
					s=_new_scene(m,2,5,524)
					s.p[0].stock=3
					l=R.SPECIAL|R.ASSIST
					when=22
				"scope":
					s=_new_scene(m,1,2,736)
					l=R.SUPER|R.LEFT
					when=41
				"growth":
					s=_new_scene(m,4,3,412)
					s.p[0].stock=1
					l=R.SPECIAL|R.LEFT|R.ASSIST
					when=24
				"charge":
					s=_new_scene(m,5,0,517)
					when=40
				"sword":
					s=_new_scene(m,6,4,639)
					l=R.SPECIAL
					when=21
				"battery":
					s=_new_scene(m,7,3,406)
					s.p[0].stock=86
					s.p[1].gray=60
					s.p[1].hp=932
					when=12
				"hype":
					s=_new_scene(m,3,7,387)
					l=R.SUPER|R.LEFT
					when=35
			for t in 160:
				var lhs:int=l if t==0 else 0
				var rhs:int=r
				if key=="charge": lhs=R.DOWN|R.LEFT
				if key=="counter" and t==13: rhs=R.IMPACT
				if key=="tech" and t==10: rhs=R.GRAB
				if key=="blue" and t>=3: rhs=R.PARRY
				if key=="perfect" and t>=9: rhs=R.PARRY|R.RIGHT
				if key in ["wall","guard"]: rhs=R.RIGHT
				_live(m,lhs,rhs)
				if (target!="" and s.pause_fx==target) or (target=="" and when==t):
					for e in (3 if target!="" else 0): _live(m)
					await snap("sys_"+key)
					break
				if t==159: print("MISSED ",key)
		return

func snapshots(m):
	m.fx.reset()
	m.mode="local"
	for idx in 4:
		m.chosen=[idx*2,idx*2+1]
		m._select("local")
		m.arena=(2+idx)%3
		await snap("pair"+str(idx))
		m._start()
		m.sim.s.phase_t=43
		await snap("entrance"+str(idx))
		m.sim.s.phase="fight"
		m.sim.s.p[0].meter=3000
		m.sim.s.p[1].meter=648
		m.sim.s.p[1].hp=572
		m.fx.trail[1]=701
		m.sim.s.clock=59*60
		await snap("arena"+str(idx))
		m.sim.s.p[0].x=670
		m.sim.s.p[1].x=884
		m.sim.step(R.SUPER|R.DOWN,0)
		for j in 15: m.sim.step(0,0)
		await snap("super"+str(idx))
		var saved:=false
		for j in 66:
			m.sim.step(0,0)
			for ev in m.sim.events: m.fx.cue(ev,m.sim.s,true)
			m.fx.update(1.0/60,m.sim.s)
			if not saved and m.sim.s.p[1].combo>=2:
				await snap("combo"+str(idx))
				saved=true
		m._start()
		m.sim.s.phase="fight"
		m.sim.s.p[0].x=718
		m.sim.s.p[1].x=882
		m.sim.step(R.HP,0)
		for j in 13:
			m.sim.step(0,0)
			for ev in m.sim.events: m.fx.cue(ev,m.sim.s,true)
			m.fx.update(1.0/60,m.sim.s)
		await snap("strike"+str(idx))
	m._select("training")
	m.boxes=true
	m._start()
	await snap("training")
	m.nav("trial")
	m.nav("trial")
	m.nav("reset_bind")
	m.boxes=false
	for t in 47: m._physics_process(1.0/60); m._process(1.0/60)
	await snap("challenge")
	for t in 83: m._physics_process(1.0/60); m._process(1.0/60)
	await snap("challenge2")
	m.school.level=0
	m.mode="cpu"
	m.chosen=[0,1]
	m._start()

func feature_shots(m):
	for a in ["jab","palm","heavy","round","low","midlow","sweep","over","anti","jump_h","j_hk","drive","impact","trick","sa1","sa2","super","dive","rise","rush"]:
		m._select("training")
		m.chosen=[0,1]
		m._start()
		m.sim.s.p[0].x=650
		m.sim.s.p[1].x=1026
		for player in m.sim.s.p:
			if a=="drive": m.sim._drive(player,false)
			else:
				if a in R.JUMP: player.y=136
				m.sim._attack(player,a)
			player.t=player.m[0] if player.m else 3
			if a=="impact": player.t=14+player.i*10
		m.sim.s.cut=-1
		m.sim.s.freeze=0
		m.boxes=true
		await snap("pose_"+a)
	for pair in [[0,4,R.IMPACT,0,"di"],[1,5,R.IMPACT,1,"counterdi"],[3,7,R.HP,2,"perfect"],[4,0,R.HP,3,"punish"],[2,6,R.PARRY|R.DASH|R.RIGHT,4,"rushing"],[5,3,R.HK,5,"block"],[2,5,R.LEFT|R.SPECIAL,6,"delayed"]]:
		m._select("training")
		m.chosen=[pair[0],pair[1]]
		m._start()
		m.sim.s.p[0].x=676
		m.sim.s.p[1].x=907
		m.boxes=false
		for k in 73:
			var a:int=pair[2] if k==0 else 0
			var b:int=0
			if pair[3]==1 and k==13: b=R.IMPACT
			if pair[3]==2 and k>=13: b=R.PARRY|R.RIGHT
			if pair[3]==3: 
				if k==0: m.sim.s.p[1].a="parry_end"; m.sim.s.p[1].left=15
			if pair[3]==5: b=R.RIGHT|R.DOWN
			if pair[3]==5 and k==0:a=R.DOWN|R.HK
			m._record_input(a)
			m.last_inputs=[a,b]
			m.sim.step(a,b)
			for ev in m.sim.events:
				m.fx.cue(ev,m.sim.s,true)
			m.fx.update(1.0/60.0,m.sim.s)
			if k==8: await snap(pair[4]+"_start")
			if (pair[3]==1 and m.sim.s.pause_fx=="return") or (pair[3]!=1 and m.sim.s.freeze>0) or k==31:
				await snap(pair[4]+"_hit")
				break
		for t in 49: m.sim.step(0,0);m.fx.update(1.0/60.0,m.sim.s)
		await snap(pair[4]+"_after")
	m.boxes=false

# Collect contact sheets directly from the test viewport. No video or assets
# are needed to inspect the transitions. The player build never loads this.
func collect(sheet:Image,slot:int,width:int,height:int,center:Vector2):
	match_scene.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	var scale:=frame.get_width()/1600.0
	var size:=Vector2i((Vector2(width,height)*2.0*scale).round())
	var corner:=Vector2i((center*scale).round())-Vector2i(size.x>>1,size.y>>1)
	corner=corner.clamp(Vector2i.ZERO,frame.get_size()-size)
	var crop:=frame.get_region(Rect2i(corner,size))
	crop.resize(width,height,Image.INTERPOLATE_LANCZOS)
	crop.convert(sheet.get_format())
	var cols:=floori(float(sheet.get_width())/width)
	sheet.blit_rect(crop,Rect2i(0,0,width,height),Vector2i((slot%cols)*width,floori(float(slot)/cols)*height))

func motion_test(m):
	m._select("training")
	m.chosen=[0,1]
	m._guide(0)
	m.arena=1
	m.input.modern[0]=false
	for c in 8:
		var sheet:=Image.create(4*378,3*230,false,Image.FORMAT_RGB8)
		for j in 3:
			var action:int=[[0,2,7],[0,1,7],[1,4,7],[2,4,7],[0,4,7],[0,4,7],[4,6,7],[0,4,7]][c][j]
			m.guide_index=c
			m.guide_face=1 if j%2==0 else -1
			m.guide_modern=false
			m._show_move(action)
			var demo=m.showcase
			var s:Dictionary=demo.sim.s
			var p:Dictionary=s.p[0]
			var idx:=0
			for step in 168:
				m._physics_process(1.0/60)
				m._process(1.0/60)
				if p.a!=demo.action or s.cut>=0: continue
				var offset:int=p.t-p.m[0]
				var target:int=[-3,0,4,mini(23,R.end_active(p.m)-p.m[0]+3)][idx]
				if offset>=target:
					var mid:float=(p.x+s.p[1].x)*0.5
					await collect(sheet,j*4+idx,378,230,Vector2(mid,551-p.y*0.75))
					idx+=1
					if idx>=4: break
				elif offset>=-6 and s.freeze==0:
					m.queue_redraw()
					await process_frame
					await RenderingServer.frame_post_draw
			m.nav("esc")
		var err:=sheet.save_png(images_dir.path_join("timing"+str(c)+".png"))
		print("Timing ",c," result ",err)

func catalogue(m):
	m._select("local")
	for i in 8:
		m.chosen=[i,(i+1)%8]
		m.arena=2
		var sheet:=Image.create(4*340,2*240,false,Image.FORMAT_RGB8)
		var row:=0
		for a in ["skill","rush","rise","dive","trick","sa1","sa2","super"]:
			m._start()
			var s:Dictionary=m.sim.s
			s.phase="fight"
			var p:Dictionary=s.p[0]
			var q:Dictionary=s.p[1]
			p.x=621
			q.x=1134
			p.meter=3000
			if R.airborne(i,a): p.y=171
			m.sim._attack(p,a)
			p.t=p.m[0]+1
			s.cut=-1
			s.freeze=0
			if R.ranged(i,a):
				m.sim.Shots.create(p,s.p[1],s.shots)
				var shot=s.shots[0]
				shot.age=10
				shot.x=921
			if request=="audit":
				await collect(sheet,row,340,240,Vector2(721,568-p.y))
				row+=1
			else: await snap("act_"+str(i)+"_"+a)
		if request=="audit":
			var err:=sheet.save_png(images_dir.path_join("audit"+str(i)+".png"))
			print("Sheet ",i," result ",err)
	m._menu()
