extends "res://scripts/arena.gd"

func paint():
	now=g.clock
	targets.clear()
	set_tf()
	match g.screen:
		"menu": home()
		"select": selection()
		"guide": manual()
		"join": rooms()
		"bindings": bindings()
		"fight":
			fight()
			if g.paused: pause()
		"result": outcome()
		"settings","quit":
			home()
			targets.clear()
			if g.screen=="settings": settings()
			else: confirm_quit()
	tipbar()
	set_tf()

func home():
	g.draw_texture_rect(POSTER,FULL,false)
	for star in [[1052,119,22],[1392,258,13],[833,812,18],[525,390,11],[1344,335,10],[1490,231,17],[630,522,11]]:
		var wave:float=0.5+0.5*sin(now*3.4+star[0])
		shine(star[0],star[1],star[2]*(0.6+wave),Color(WHITE,0.38+wave*0.58),wave*0.12)
	# Hand-set title, ink trap and cut-paper extrusion.
	set_tf(Puppet.trans(67,80,-5))
	slant(7,-13,290,36,INK,10)
	txt("P A P E R   R U M B L E",31,4,20,GOLD)
	for i in [1,0]:
		head("猛男寨",i*8.0,113+i*11,163,INK if i else PAPER,0,13,INK,6,470)
	set_tf(Puppet.trans(185,267,-9))
	slash(-9,6,321,91,INK)
	slash(-5,0,321,89,RED)
	head("开打！",160,43,84,PAPER,0.5,7,INK,4,255)
	for i in 3:
		slant(275+16*i,36-7*i,8,31+5*i,GOLD,9)
	set_tf()
	for i in 5:
		var active:bool=g.cursor==i
		var y:float=376+72*i
		var style_x:float=64-i*3
		var x:float=style_x+(9+4*sin(now*4.6) if active else 0)
		if active:
			slash(x-13,y+5,399,66,RED)
			slash(x-12,y,396,64,INK)
			quad([x+4,y+19,x+22,y+32,x+4,y+45],GOLD)
			for j in 3:
				slant(x+319+19*j,y+10,10,41,GOLD,12)
		else:
			line(x+12,y+63,x+292,y+63,Color(INK,0.23),2)
		head("0"+str(i+1),x+44,y+32,27,GOLD if active else INK,0.5)
		head((g.MODES[i] if i<4 else "操作指南"),x+80,y+30,44 if active else 39,PAPER if active else INK,0,0,INK,2)
		hit(45,y,433,67,"home",i)
	for i in 2:
		var selected:bool=g.cursor==5+i
		var x:float=60+i*173
		slant(x,760,151,51,INK if selected else Color(INK,0.14))
		var color:=GOLD if selected else INK
		if i==0:
			ring(x+39,785,10,4,color)
			for j in 8:
				var v:=Vector2.from_angle(j*PI/4)
				g.draw_line(Vector2(x+39,785)+v*9,Vector2(x+39,785)+v*15,color,5,true)
		else:
			g.draw_arc(Vector2(x+40,786),12,-1.0,4.16,20,color,4,true)
			line(x+40,769,x+40,788,color,4)
		txt("设置" if i==0 else "退出",x+95,784,25,color,0.5)
		hit(x,751,160,67,"home",i+5)
	var pad:bool=g.input.pad_last
	slant(-19,843,494,60,INK,19)
	var x:=pad_hint("十字键" if pad else "↑ ↓","选择",42,871,PAPER,INK,19)
	x=pad_hint("A" if pad else "Enter","确定",x,871,PAPER,INK,19)
	if not pad: pad_hint("M","开声音" if g.muted else "静音",x,871,GOLD,INK,19)
	slant(1358,853,256,48,INK,17)
	txt("同好版   /   V 1.0",1480,875,21,PAPER,0.5)

func selection():
	var mode_name:String={"cpu":"单人对战","local":"同屏双人","training":"自由训练","online":"好友联机"}[g.mode]
	paper(RED)
	quad([889,0,1600,0,1600,893,664,893],MINT)
	for i in 2:
		var left:=i==0
		var c:int=g.chosen[i]
		var data=R.ROSTER[c]
		var side:Color=SIDES[i]
		var x:=333.0 if left else 1267.0
		var flip:=1 if left else -1
		var locked:bool=g.ready_flags[i]
		var player:String="1P" if left else ("CPU" if g.mode=="cpu" else ("训练" if g.mode=="training" else "2P"))
		if g.mode=="online" and g.net.seat==i: player+="  你"
		var active:bool=i==g.focus or g.mode=="local"
		dots(-32 if left else 1290,0,320,640,Color(INK,0.13))
		burst(x,353,448,20,Color(WHITE,0.19),now*0.015*flip,0.51,0.84)
		burst(x,350,313,17,Color(WHITE,0.17),-now*0.02*flip,0.61,0.9)
		head("0"+str(c+1),x-123*flip,280,318,Color(INK,0.081),0.5,0,INK,10)
		var amount:float=[1.53,1.6,1.33,1.24,1.38,1.51,1.48,1.29][c]
		var popped:float=maxf(0,1-(now-g.ready_time[i])/0.28) if locked else 0.0
		amount*=1.0-popped*0.045-(0.05 if locked else 0.0)
		portrait(c,x,510,amount,flip,"win" if locked else "idle",0,{"shadow":true},-6*flip if not locked else 0.0)
		var bfill:=GOLD if locked else INK
		set_tf(Puppet.trans(x-5,514,-3 if left else 3))
		slash(-247,1,476,78,WHITE)
		slash(-252,-7,477,79,bfill)
		head(data.name,-9,33,60,INK if locked else PAPER,0.5,0,INK,2,363)
		cap(player,-239,-22,112 if player.length()>3 else 83,INK if locked else GOLD,PAPER if locked else INK,39)
		if locked:
			cap("就绪",139,61,100,INK,GOLD,40)
		set_tf()
		var info:String=data.tag+"  /  "+data.style
		var person:bool=i==0 or g.mode in ["local","online"]
		txt(info,x-92 if person else x,614,23,INK,0.5)
		if person:
			var control:String="现代" if g.styles[i] else "经典"
			var allow:bool=not locked and (g.mode!="online" or g.net.seat==i)
			if allow:
				control+="    "+("RS" if g.input.pad_last else ("V" if i==1 and g.mode=="local" else "C"))
			var bright:bool=allow and hot("style_side",i)
			slant(x+30,594,157,39,GOLD if bright else INK,10)
			txt(control,x+111,613,22,INK if bright else GOLD,0.5)
			if allow: hit(x+29,593,178,44,"style_side",i)
		hit(x-259,453,518,139,"slot",i)
		if active and not locked:
			shine(x+205*flip,449,24,WHITE,now*0.32)
			shine(x+234*flip,418,11,GOLD)
			shine(x-191*flip,224,18,WHITE)
	# Center marquee and stage selector.
	slant(619,0,360,47,INK,16)
	txt(mode_name,805,23,22,PAPER,0.5)
	banner("选择角色","FIGHTERS",false)
	back_button("离开" if g.mode=="online" else "返回")
	set_tf(Puppet.trans(800,185,-9))
	head("VS",2,10,158,RED,0.5,12,INK,6)
	head("VS",0,0,158,GOLD,0.5,7,INK,6)
	set_tf()
	if g.mode=="cpu":
		button("难度   "+g.LEVELS[g.difficulty]+"   ›",668,286,249,48,hot("level"),"level",0,false)
		keycap("Y" if g.input.pad_last else "Tab",911,284,51,27,INK,GOLD)
	elif g.mode=="online":
		cap("由 1P 选场地",694,301,215,INK,PAPER,42)
	elif g.mode=="local":
		cap("双方各自锁定",694,301,215,INK,PAPER,42)
	else:
		cap("F1  切换对手动作",682,301,236,INK,PAPER,42)
	var off:bool=g.mode=="online" and (g.net.seat==1 or g.ready_flags[0])
	g.draw_rect(Rect2(662,359,276,199),INK)
	g.draw_texture_rect(BG[g.arena],Rect2(668,365,264,144),false)
	txt(R.STAGES[g.arena],800,532,22,PAPER,0.5)
	if not off:
		for dir in [-1,1]:
			var x:float=800+dir*163
			slant(x-24,406,40,61,GOLD if hot("stage",dir) else INK,8)
			arrows(x,437,dir,INK if hot("stage",dir) else WHITE,12)
			hit(x-27,383,55,111,"stage",dir)
		txt("LB   切换场地   RB" if g.input.pad_last else "Q   切换场地   E",800,581,21,INK,0.5)
	box(0,642,1600,270,INK)
	slant(-8,642,1616,7,PAPER)
	for j in 8:
		var x:float=49+190*j
		var active:bool=j in g.chosen
		var both:bool=j==g.chosen[0] and j==g.chosen[1]
		var who:int=0 if j==g.chosen[0] else 1
		var y:float=663 if active else 674
		var style:Color=Color(R.ROSTER[j].color)
		var w:=166.0
		if active:
			slant(x-6,y-6,w+12,155,WHITE,12)
		slant(x,y,w,144,style if active else style.lerp(INK,0.32),12)
		portrait(j,x+89,y+109,0.41 if j not in [2,3,4,7] else 0.363,1,"idle",0,{"outline":true})
		slant(x-2,y+108,w+2,36,GOLD if active else DEEP,4)
		head(R.ROSTER[j].name,x+80,y+125,28,INK if active else PAPER,0.5,0,INK,1,153)
		if active:
			var right_tag:String="CPU" if g.mode=="cpu" else ("训练" if g.mode=="training" else "2P")
			cap("1P" if who==0 else right_tag,x+2,y-4,60,SIDES[who],INK,33)
			if both: cap(right_tag,x+107,y-4,60,MINT,INK,33)
		hit(x,y-7,w+11,162,"choose",j)
	var focus:String="1P 选人" if g.focus==0 else ("选择对手" if g.mode in ["cpu","training"] else "2P 选人")
	if g.mode=="online" and g.ready_flags[g.net.seat]: focus="等待对方"
	if g.mode=="local": focus="同屏对战"
	cap(focus,46,859,205,GOLD,INK,44)
	if g.mode=="local":
		pad_hint("A D  /  J","1P 选择与锁定",295,861)
		pad_hint("← →  /  Num 1","2P 选择与锁定",624,861)
		var connected:=Input.get_connected_joypads().size()
		txt(["F3   改键       F5   招式","手柄控制  "+str(g.input.single_pad+1)+"P","两边按 A 锁定"][mini(2,connected)],1529,860,22,MINT,1)
	else:
		var x:=pad_hint("十字键" if g.input.pad_last else "← →","切换",305,861)
		x=pad_hint("A" if g.input.pad_last else "Enter","锁定",x,861)
		if g.mode!="online" or not g.ready_flags[g.net.seat]:
			x=pad_hint("Back" if g.input.pad_last else "F5","招式",x,861)
			if not g.input.pad_last: pad_hint("F3","改键",x,861)
		txt("点击头像即可锁定" if g.mode!="online" else "双方锁定后开打",1546,861,22,GOLD,1)

func _backdrop():
	paper(INK)
	slant(-315,0,740,900,Color("312754"),356)
	dots(0,0,410,900,Color(DEEP,0.54))
	slant(1340,0,580,900,Color("332749"),304)
	dots(1344,0,256,900,Color(DEEP,0.47))
	for i in 4: slant(1143+i*42,0,21,900,Color(WHITE,0.03),245)

func _key_row(slot:int,n:int,pad:bool,modern:bool)->String:
	var idx:int=n
	if slot==1 and g.input.compact and not pad and idx>=4:
		return g.input.key_name(slot,idx)+"  /  "+g.input.SHORT_KEY.get(g.input.COMPACT[idx],OS.get_keycode_string(g.input.COMPACT[idx]))
	return g.input.key_name(slot,idx,pad)

func _control_page():
	var x:=[106,359,610,884]
	slant(60,135,916,53,GOLD)
	for j in 4: txt(["动作","1P / 联机","同屏 2P","手柄"][j],x[j],160,24,INK,0.0 if j==0 else 0.5)
	var names:Array=g.input.MODERN_NAMES if g.guide_modern else g.input.NAMES
	for i in 14:
		var y:=193+i*44
		box(62,y,923,42,Color("322b4a") if i%2==0 else Color("26203c"))
		txt(names[i],x[0],y+21,22,PAPER)
		for j in 3:
			var slot:int=g.guide_side if j==2 else j
			txt(_key_row(slot,i,j==2,g.guide_modern),x[j+1],y+21,22,[GOLD,WHITE,MINT][j],0.5,0,INK,245 if j==1 else 182)
	var modern:bool=g.guide_modern
	var notes:Array=[
		["防御","站着按后挡跳攻和中段，斜下后挡下段"],
		["冲刺","快速按两次前或后，或按冲刺键"],
		["普通技" if not modern else "辅助连招","站着、蹲下、跳起都有六种拳脚" if not modern else "按住辅助，连续按轻、中或重攻击"],
		["强化必杀","搓完方向，同时按两拳或两脚" if not modern else "辅助和必杀一起按"],
		["组合键" if not modern else "切换打法","同力度的拳脚一起按" if not modern else "后加攻击出脚，前加中打中段"]]
	for i in notes.size():
		var y:=243+112*i
		shine(1043,y,12,RED)
		head(notes[i][0],1070,y,33,GOLD)
		txt(notes[i][1],1033,y+44,23,PAPER,0,0,INK,496)
	if not modern: txt("轻拳轻脚投，中拳中脚蓝防，重拳重脚迸发",1033,773,22,MINT)
	else: txt("也能用方向指令手动搓招",1033,773,22,MINT)
	button("现代操作" if modern else "经典操作",1032,135,232,52,true,"style",0,false)
	txt("C   切换显示",1313,162,22,MINT)

func _command_page():
	var c:int=g.guide_index
	var data=R.ROSTER[c]
	var hue:=Color(data.color)
	var side:int=g.guide_face
	burst(271,379,278,14,Color(hue,0.17),0.08*now,0.53)
	portrait(c,269,498,1.12,side,"idle",0,{"shadow":true},-6*side)
	head(data.name,269,568,66,PAPER,0.5,0,INK,2,425)
	cap(data.style,91,634,194,hue,INK,43)
	txt("体力  "+str(R.HEALTH[c]),369,633,23,PAPER,0.5)
	txt(data.tip,271,678,21,PAPER,0.5,0,INK,464)
	button("现代操作" if g.guide_modern else "经典操作",66,752,192,51,true,"style",0,false)
	button("面朝右" if side>0 else "面朝左",280,752,168,51,hot("guide_flip"),"guide_flip",0,false)
	for j in 8:
		var x:int=519+j*127
		slant(x,127,108,50,hue if j==c else Color("45375f"))
		head(["奎恩","獭耳","三三","韦天","老吴","机皇","肯尼","贾诩"][j],x+59,151,28,INK if j==c else PAPER,0.5)
		hit(x,119,123,66,"guidecast",j)
	var list:Array=g.Showcase.LIST
	for i in 8:
		var y:=204+i*71+(11 if i>=5 else 0)
		var j:=R.SPECIALS.find(list[i])
		var sa:=i>=5
		var action:String=list[i]
		var command:=R.command_text(c,action,g.guide_modern,side)
		var selected:bool=g.guide_move==i
		slant(516,y,1005,65,Color("554571") if selected else (Color("453552") if sa else Color("322b4a")),10)
		if selected:
			quad([496,y+21,511,y+32,496,y+44],GOLD)
			slant(516,y,7,65,GOLD,10)
			quad([1490,y+22,1505,y+32,1490,y+43],GOLD)
		hit(510,y,1019,67,"show_move",i)
		if sa: cap("SA"+str(i-4),532,y+32,70,GOLD,INK,36)
		else: slant(539,y+21,6,23,hue,5)
		var cmd_x:float=823
		if sa: cmd_x+=minf(maxf(0,text_width(data.moves[j],25,TITLE)-183),maxf(0,291-text_width(command,26)))
		head(data.moves[j],616 if sa else 564,y+31,33,WHITE,0,0,INK,1,cmd_x-640 if sa else 236)
		txt(command,cmd_x,y+31,26,GOLD if sa else hue,0.0,0,INK,1114-cmd_x)
		txt(R.NOTES[c][j],1127,y+31,22,PAPER,0,0,INK,350)
	var tail:String="辅助和必杀一起按出 OD。手搓指令能打出完整伤害。" if g.guide_modern else "两拳或两脚一起按出 OD，消耗两格斗气。"
	if c==3 and not g.guide_modern: tail="也能摇一圈加拳出激健，摇两圈加拳出三级超杀。"
	if c==5: tail="蓄力要按住约半秒。斜后下同时蓄两种方向，现代操作也要蓄。"
	if c==2: tail="轻波掩护前进，中波浮起封跳。重波花一张稿，OD 最多花两张。"
	if c==7: tail="重版和 OD 耗半管电。停步、蹲下或后退能回电。"
	var n:int=Throws.NAMES[c].size()
	for i in n:
		var x:float=57+i*(438.0/n)
		var w:float=438.0/n-12
		var active:bool=g.guide_move==8+i or hot("show_move",8+i)
		slant(x-5,701,w,41,GOLD if active else Color("463961"),9)
		txt(["前投","后投","空投"][i],x+18,721,16,INK if active else hue,0.5)
		head(Throws.NAMES[c][i],x+(w+38)*0.5,721,22,INK if active else PAPER,0.5,0,INK,1,w-55)
		hit(x-5,701,w,41,"show_move",8+i)
	txt(tail,522,810,21,MINT)

func _tactics():
	var rows:=[
		["立回","站在对方刚好够不到的位置。","等他打空，用中拳或中脚摸回来。"],
		["确认和取消","轻攻击点中后接中拳，再接必杀。","被挡住就收手，别把破绽送出去。"],
		["打康和确反","抢在出招前打中，对方硬直更长。","挡住大招或抓到收招，马上反击。"],
		["投和拆投","贴近按投，按住后可把人摔到身后。","被抓时也按投能拆，指令投要跳开。"],
		["蓝防和精防","按住蓝防可挡各段，怕投。","命中前两帧按蓝防，方向也要防对。"],
		["迸发和反迸","迸发能扛两下。看见红光也按迸发。","墙边挡住也会撞墙，力竭时还会晕。"],
		["绿冲","按住蓝防连点两次前，花一格冲近。","可取消的拳脚碰到人，按蓝防或前前花三格。"],
		["凹招和反击","起身用无敌招。被防住就要挨打。","防御中或起身时按前加迸发，花两格推开。"],
		["力竭","强化必杀花两格，迸发花一格。","耗尽后不能用这些招，防住必杀也会掉血。"]]
	for i in rows.size():
		@warning_ignore("integer_division")
		var row:int=i/3
		var x:int=63+(i%3)*503
		var y:int=142+row*222
		slant(x,y,461,200,Color("302948"),15)
		slant(x+24,y+22,57,40,[RED,MINT,GOLD][row],8)
		head("0"+str(i+1),x+55,y+41,24,INK,0.5)
		head(rows[i][0],x+100,y+39,36,GOLD)
		for l in 2: txt(rows[i][l+1],x+24,y+101+l*45,22,PAPER,0,0,INK,418)

func _key_string(mask:int,modern:bool,pad:bool) -> String:
	var layout:Array=g.input.MOD_BITS if modern else g.input.BITS
	var keys:=PackedStringArray()
	for i in layout.size():
		if mask&layout[i]: keys.append(g.input.key_name(g.guide_side,i,pad))
	return " + ".join(keys) if keys.size() else "松开"

func _show_input(show,pad:bool):
	# Physical keys shown here follow the requesting player's actual bindings.
	var size:int=show.marks.size()
	var w:float=minf(174,900.0/size)
	var origin:=800.0-size*w/2.0
	for j in size:
		var mark:Dictionary=show.marks[j]
		var x:float=origin+j*w
		var live:bool=show.age>mark.start
		var cur:bool=live and show.age<=(show.marks[j+1].start if j+1<size else show.attack_tick+17)
		var bg:Color=GOLD if cur else (MINT if live else Color("332b4e"))
		var text:Color=INK if live else SOFT
		slant(x+2,775,w-12,49,bg,9)
		var name_:=_key_string(mark.input,show.modern,pad)
		if mark.duration>=30: name_+="  蓄"
		txt(name_,x+w/2,798,24,text,0.5,0,INK,w-24)
		if mark.duration>=30:
			var t:float=clampf((show.age-mark.start)/float(mark.duration),0.0,1.0)
			box(x+2,819,w-13,5,DEEP)
			box(x+2,819,(w-13)*t,5,RED)

func _demonstration():
	var demo=g.showcase
	fight(demo)
	var c:int=demo.cast
	var hue:=Color(R.ROSTER[c].color)
	var pad:bool=g.input.pad_last
	var name_:String=demo.title()
	box(0,0,1600,115,Color(DEEP,0.95))
	slant(-38,0,390,115,hue,31)
	dots(0,0,321,115,Color(INK,0.16))
	txt(R.CAST_NAMES[c]+"    /    %02d"%(demo.row+1),45,24,21,INK)
	head(name_,45,72,46,INK,0.0,0,INK,2,263)
	for direction in [-1,1]:
		var x:int=632+direction*244
		var button_idx:int=0 if direction<0 else 1
		arrows(x,56,direction,GOLD if hot("watch",button_idx) else PAPER,15)
		hit(x-30,13,60,86,"watch",button_idx)
	head(demo.command(),632,39,35,GOLD,0.5,0,INK,1,411)
	txt(demo.note(),632,83,22,WHITE,0.5,0,INK,419)
	var labels:=["现代" if demo.modern else "经典","面朝右" if demo.face==1 else "面朝左",demo.variant(),"慢放" if demo.slow else "原速"]
	for j in 4:
		var which:int=[5,4,3,6][j]
		var x:int=928+j%2*199
		var y:int=32+(j>>1)*51
		var fixed:bool=j==2 and demo.row>=5
		var hue_:Color=GOLD if not fixed and hot("watch",which) else (PAPER if fixed else Color("463963"))
		cap(labels[j],x,y,176,hue_,INK if fixed or hue_==GOLD else PAPER,40)
		if not fixed: hit(x-4,y-22,185,45,"watch",which)
	back_button("招式表")
	var condition:String=demo.condition()
	if condition!="" and state.cut<0:
		var active:bool=demo.powered or hot("watch",9)
		slant(49,144,330,53,GOLD if active else INK)
		cap("LS" if pad else "F4",64,170,56,INK if active else PAPER,PAPER if active else INK,34)
		txt("切换   "+condition,136,170,22,INK if active else GOLD,0,0,INK,218)
		hit(41,139,347,63,"watch",9)
	if demo.max_damage>0 and state.cut<0:
		slant(1201,144,326,55,INK)
		head(str(demo.hits)+" 连击",1264,171,31,PAPER,0.5)
		txt(str(demo.max_damage)+" 伤害",1441,171,25,GOLD,0.5)
	box(0,766,1600,134,Color(DEEP,0.96))
	box(0,766,1600,3,Color(DEEP,0.8))
	box(0,766,1600.0*demo.age/demo.end_tick,3,hue)
	head("招式演示",53,799,35,PAPER)
	txt("手柄" if pad else "键鼠",220,799,22,SOFT)
	_show_input(demo,pad)
	cap("再看一次",1353,799,174,GOLD if hot("watch",7) else Color("443662"),INK if hot("watch",7) else PAPER,42)
	hit(1345,774,195,55,"watch",7)
	var x:=pad_hint("← →","换招",54,863)
	if demo.row<5: x=pad_hint("↑ ↓","力度",x,863)
	x=pad_hint("LB  RB" if pad else "Q  E","换人",x,863)
	x=pad_hint("Y" if pad else "Tab","速度",x,863)
	x=pad_hint("RS" if pad else "C","操作方式",x,863)
	if not pad:
		x=pad_hint("F2","判定",x,863)
		x=pad_hint("F7","换边",x,863)
	x=pad_hint("A" if pad else "Enter","重放",x,863)
	pad_hint("B" if pad else "Esc","返回",x,863)

func manual():
	if g.showcase:
		_demonstration()
		return
	_backdrop()
	banner("操作指南","HOW TO PLAY")
	for i in 3:
		button(["基础操作","角色招式","对战技巧"][i],503+i*229,25,207,57,i==g.guide_tab,"tab",i,false)
	match g.guide_tab:
		0: _control_page()
		1: _command_page()
		2: _tactics()
	var pad:bool=g.input.pad_last
	var x:=pad_hint("Y" if pad else "Tab","换页",62,858)
	if g.guide_tab==1:
		x=pad_hint("LB  RB" if pad else "← →","换人",x,858)
		x=pad_hint("↑ ↓","选招",x,858)
		x=pad_hint("A" if pad else "Enter","看演示",x,858,GOLD)
		x=pad_hint("RS" if pad else "C","操作方式",x,858)
		if not pad: x=pad_hint("F7","换边",x,858)
	pad_hint("B" if pad else "Esc","返回",x,858)
	if g.guide_tab!=1: txt("F11  全屏      M  静音      F10  震屏",1538,859,21,SOFT,1)
	else: txt("SA  后的数字是消耗的超杀格数",1538,859,21,SOFT,1)

func bindings():
	_backdrop()
	banner("按键设置","CONTROLS")
	var k=g.input
	var s:int=g.bind_side
	for i in 4:
		button(["1P 键鼠","2P 键鼠","1P 手柄","2P 手柄"][i],491+206*i,26,185,55,i==s+(2 if g.bind_pad else 0),"bind_tab",i,false)
	var names:Array=k.MODERN_NAMES if k.modern[s] else k.NAMES
	button("现代操作" if k.modern[s] else "经典操作",73,133,237,51,true,"style",0,false)
	txt("C   切换操作",346,158,22,MINT)
	if g.bind_pad:
		button("同屏单手柄控制  "+str(k.single_pad+1)+"P",955,131,351,51,hot("pad_seat"),"pad_seat",0,false)
	else:
		button("Hit Box   空格跳跃" if s==0 else "2P   主键区",952,131,351,51,hot("preset"),"preset",0,false)
	button("恢复默认",1333,131,177,51,hot("reset_bind"),"reset_bind",0,false)
	for i in 14:
		var x:int=76 if i<7 else 815
		var y:=220+(i%7)*77
		var sel:bool=i==g.bind_cursor
		slant(x,y,692,65,GOLD if sel else Color("332a4d"))
		txt(names[i],x+41,y+32,26,INK if sel else PAPER)
		var code:String=k.key_name(s,i,g.bind_pad)
		slant(x+395,y+10,258,45,INK if sel else Color("51446d"),10)
		txt(code,x+530,y+32,24,GOLD if sel else WHITE,0.5,0,INK,235)
		hit(x,y,708,67,"binding",i)
	txt("改键时按 Esc 取消，选到已用的键会交换两个动作",76,792,22,SOFT)
	var pad:bool=k.pad_last
	var x:=pad_hint("LB  RB" if pad else "Q  E","切换玩家",75,859)
	x=pad_hint("Y" if pad else "Tab","切换设备",x,859)
	x=pad_hint("A" if pad else "Enter","改键",x,859)
	pad_hint("B" if pad else "Esc","返回",x,859)
	txt("F9  单手柄分配" if g.bind_pad else "F9  换预设",1510,859,21,MINT,1)
	if g.bind_wait:
		targets.clear()
		_veil(names[g.bind_cursor],672,274)
		head("请按手柄按键" if g.bind_pad else "请按键盘或鼠标按键",800,452,43,PAPER,0.5)
		txt("Start 取消" if g.bind_pad else "Esc 取消",800,533,23,MINT,0.5)

func _lobby():
	var net=g.net
	var wait:bool=net.state in ["wait","leaving"]
	banner("联机大厅","ONLINE",false)
	back_button("取消" if wait else "断开")
	txt(net.addr,518,53,24,SOFT,0,0,INK,442)
	if net.ping>=0: txt(str(net.ping)+" ms",1056,53,23,MINT,0.5)
	if net.state=="leaving":
		head("正在返回大厅",800,435,61,PAPER,0.5)
		return
	if wait:
		burst(797,452,443,31,Color(MINT,0.07),now*0.023,0.68)
		portrait(g.chosen[0],353,567,1.2,1,"idle",0,{"shadow":true},-6)
		portrait(g.chosen[1],1247,567,1.2,-1,"idle",0,{"shadow":true},5)
		head("公开房间" if net.open_room else "私人房间",800,234,58,PAPER,0.5)
		slash(488,293,612,153,GOLD)
		head(net.room,800,365,123,INK,0.5,0,INK,4)
		txt("正在等人加入" if net.open_room else "把邀请发给好友",800,506,29,MINT,0.5)
		for i in 3: circle(772+i*28,562,5+3*sin(now*5-i),MINT)
		button("复制邀请",600,621,382,72,true,"copy")
		txt("好友在联机大厅粘贴邀请，就能直接进房",800,758,23,SOFT,0.5)
		pad_hint("Esc","回大厅",76,858)
		return
	cap("%d 人在线"%net.online,1158,54,178,MINT,INK)
	slant(82,148,655,609,Color("2b2347"),56)
	slant(110,142,616,8,RED,4)
	head("找人切磋",181,216,52,PAPER)
	for i in 3:
		var y:int=278+92*i
		button(["快速匹配","开公开房","开私人房"][i],172,y,481,70,g.cursor==i,"lobby",i)
	button("加入",501,572,149,65,g.cursor==3,"lobby",3,false)
	if not net.notice.is_empty():
		txt(net.notice,179,699,24,GOLD,0,0,INK,484)
	else:
		var explain:=["先找空位，没人就开房等一会儿","大厅里的人都能加入","只有拿到房间号的好友能加入","输入好友发来的房间号"]
		txt(explain[clampi(g.cursor,0,3)] if g.cursor<4 else "按确定加入所选房间",178,699,22,SOFT)
	head("公开房间",851,186,49,PAPER)
	txt("等人中   "+str(net.public_rooms.size()),1507,189,23,MINT,1)
	line(854,239,1513,239,Color(SOFT,0.38),3)
	if net.public_rooms.is_empty():
		burst(1177,458,196,19,Color(WHITE,0.06),now*0.03,0.66)
		portrait(1,1180,547,0.85,1,"idle",0,{"shadow":true},9)
		txt("还没有空房，来开第一间吧",1180,626,26,SOFT,0.5)
	else:
		for j in net.public_rooms.size():
			@warning_ignore("integer_division")
			var y:int=271+80*(j/2)
			var x:int=845+336*(j%2)
			var sel:bool=g.cursor==4+j
			slant(x,y,309,63,GOLD if sel else Color("3a3157"))
			head(net.public_rooms[j],x+35,y+30,37,INK if sel else WHITE)
			txt("1 / 2",x+206,y+30,22,INK if sel else MINT)
			arrows(x+286,y+30,1,INK if sel else MINT)
			hit(x,y,323,64,"lobby",4+j)
	var k:=pad_hint("↑ ↓","选择",74,856)
	k=pad_hint("Enter","确定",k,856)
	pad_hint("Tab","输入房间号",k,856)

func rooms():
	_backdrop()
	var mode:int=g.net_mode
	var link=g.net
	if link.lobby_server and link.state in ["lobby","wait","leaving"]:
		_lobby()
		return
	banner("好友联机","ONLINE")
	var waiting:bool=link.state not in ["off","error"]
	slant(72,146,428,563,RED,53)
	dots(112,146,385,562,Color(INK,0.17))
	for i in 3:
		var y:=206+98*i
		button(g.NET_MODES[i],129-(i*9),y,320,74,i==mode,"net",i)
	head("1  VS  1",266,584,75,INK,0.5,0,INK,3)
	txt("线上约战" if mode==0 else "局域网对战",269,657,23,PAPER,0.5)
	head(["去大厅找人玩","在这台电脑上开房","和房主直连"][mode],662,190,56,WHITE,0,0,INK,2)
	txt(["可以快速匹配，也可以开房等好友","两台电脑连着同一个局域网就能玩","输入同一局域网内的房主地址"][mode],669,254,25,SOFT)
	if mode==1:
		txt("把这个地址发给好友",671,325,23,GOLD)
		box(669,355,633,69,PAPER)
		txt(g.local_ips[g.invitation]+":"+str(link.PORT),688,388,29,INK)
		button("复制",1323,357,132,62,hot("copy"),"copy",0,false)
		if g.local_ips.size()>1:
			button("换一个地址",669,453,202,45,hot("ip"),"ip",0,false)
	elif not waiting:
		txt("服务器地址" if mode==0 else "房主地址",669,319,23,GOLD)
		if mode==0: txt("收到邀请了？直接粘贴到上面就行",669,473,23,SOFT)
	else:
		txt("正在连接",669,321,22,SOFT)
		txt(link.addr+":"+str(link.port),669,388,31,WHITE,0,0,INK,700)
	if waiting:
		var note:String="等好友加入" if link.state in ["hosting","wait"] else "马上就好"
		head(note+".".repeat(1+int(now*2)%3),668,568,38,MINT)
	elif g.net_note!="":
		txt(g.net_note,670,566,23,Color("ff947b"),0,0,INK,790)
	button("取消" if waiting else ["进入大厅","创建房间","加入房间"][mode],669,622,306,71,true,"connect")
	var x:=pad_hint("↑ ↓","选择方式",74,856)
	if mode!=1: x=pad_hint("Tab","输入地址",x,856)
	pad_hint("Enter","确定",x,856)

func _veil(title:String,w:float,h:float):
	g.draw_rect(FULL,Color(DEEP,0.74))
	var x:=800-w*0.5
	var y:=450-h*0.5
	slant(x+5,y+8,w,h,RED,23)
	slant(x-2,y,w,h,INK,23)
	slash(619,y-21,349,78,GOLD)
	head(title,800,y+13,51,INK,0.5,0,INK,2)

func pause():
	targets.clear()
	_veil("暂停",640,636)
	for i in g.PAUSE.size():
		button(g.PAUSE[i],578,225+76*i,431,60,g.pause_cursor==i,"pause",i)
	txt("Esc   继续",800,734,20,SOFT,0.5)

func settings():
	_veil("游戏设置",760,754)
	var items:=["音乐音量","音效音量","打击震屏","手柄振动","全屏","对战音乐"]
	var values:=[str(g.music)+" / 10",str(g.sfx)+" / 10","开" if g.motion else "关","开" if g.rumble else "关","开" if g.get_window().mode==Window.MODE_FULLSCREEN else "关",g.Sound.OPTIONS[g.playlist]]
	for i in 6: setting_row(items[i],values[i],167+i*67,i)
	var note:String="随擂台换曲，一比一打决胜局，赛后听《续摊》" if g.playlist==0 else ("每个擂台有自己的配乐" if g.playlist==1 else "所有擂台都播放这首歌")
	txt(note,800,562,21,MINT,0.5)
	button("按键设置",592,600,400,56,g.cursor==6,"pref",6)
	button("返回主菜单",592,670,400,56,g.cursor==7,"pref",7)
	txt("← →  调节和试听      M  静音      F11  全屏",800,773,20,SOFT,0.5)

func confirm_quit():
	_veil("退出游戏？",640,260)
	button("继续玩",561,431,220,65,g.cursor==0,"quit",0)
	button("退出",811,431,220,65,g.cursor==1,"quit",1)

func outcome():
	var s:Dictionary=g.sim.s
	var side:int=s.victor
	var c:int=g.chosen[side]
	var data=R.ROSTER[c]
	var color:Color=SIDES[side]
	paper(color)
	dots(0,0,812,900,Color(INK,0.18))
	quad([917,0,1600,0,1600,900,725,900],INK)
	burst(389,510,468,23,Color(WHITE,0.4),0.11*now,0.53)
	burst(389,510,387,18,Color(GOLD,0.98),-0.09*now,0.58)
	portrait(c,386,733,1.81,1,"win",60,{"shadow":true},-5)
	set_tf(Puppet.trans(393,128,-7))
	head("WINNER",0,11,145,INK,0.5,10,INK,5)
	head("WINNER",0,0,145,GOLD,0.5,9,INK,5)
	set_tf()
	slash(113,706,511,90,INK)
	head(data.name,370,748,71,WHITE,0.5,0,INK,2,475)
	txt(data.win,380,841,27,INK,0.5)
	var who:String=["1P","CPU" if g.mode=="cpu" else "2P"][side]
	head(who+"  获胜",1190,135,69,PAPER,0.5,0,INK,2)
	head(str(s.wins[0])+"   :   "+str(s.wins[1]),1190,263,123,GOLD,0.5,0,INK,5)
	txt("共 %d 回合     /     最高 %d 连击"%[s.round,s.p[side].best],1195,367,25,PAPER,0.5)
	for j in 3:
		button("回到大厅" if j==2 and g.mode=="online" and g.net.lobby_server else g.END[j],963,443+j*94,438,71,g.cursor==j,"end",j)
	if g.mode=="online":
		var msg:String="双方确认后开始"
		if g.votes[g.net.seat]>=0: msg="等待对方确认"
		elif g.votes[1-g.net.seat]>=0: msg="对方想"+g.END[g.votes[1-g.net.seat]]
		txt(msg,1188,766,26,MINT,0.5)
	else:
		txt("↑ ↓  选择      Enter  确认",1188,773,21,SOFT,0.5)
	for i in 57:
		var x:float=fposmod(i*261.2+sin(now*2+i)*32,856)
		var y:float=fposmod(i*51.2+now*(92+i%7*13),1000)-55
		set_tf(Puppet.trans(x,y,now*124+i*126))
		box(-3,-9,8,19,[GOLD,MINT,WHITE,RED][i%4])
	set_tf()
