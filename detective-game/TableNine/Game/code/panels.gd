extends "res://code/stubs.gd"

const CARMINE=Color("#e63224")
const PLUM=Color("#361638")
const SWIM=Color("#2645d4")
const PINK=Color("#ff7f8f")
const SODIUM=Color("#ffd843")
const TEAL_INK=Color("#045462")

# Stage architecture. Bright marks remain in the world when the house lights come up.
func draw_hall_set():
	if not has_plate("59"):
		quad(Vector2(201,0),Vector2(442,0),Vector2(365,258),Vector2(205,483),TAR)
		quad(Vector2(207,0),Vector2(428,0),Vector2(317,332),Vector2(215,457),CARMINE)
		poly([Vector2(306,0),Vector2(390,0),Vector2(257,346)],TAR)
		poly([Vector2(227,0),Vector2(254,0),Vector2(219,391)],TAR)
		hair(Vector2(204,286),Vector2(346,213),Vector2(282,249),Vector2(290,291),TAR,14)
		hair(Vector2(204,286),Vector2(340,218),Vector2(282,249),Vector2(290,291),MILK,6)
		hair(Vector2(216,298),Vector2(215,661),Vector2(254,450),Vector2(109,520),RED,6)
	else:lay("59",Rect2(190,-51,225,546),Color.WHITE,true)
	stage_position(Vector2(783,541),0,Vector2(1,0.21))
	blob(Vector2.ZERO,119,TAR)
	blob(Vector2(0,-9),107,RED)
	stage_position(Vector2.ZERO)
	silver_pot(Vector2(778,489),.43)
	if test("+pan"):
		stage_position(Vector2(932,564),-0.13,Vector2(1,0.34))
		blob(Vector2.ZERO,59,TAR)
		blob(Vector2.ZERO,54,GOLD)
		ring(Vector2.ZERO,43,TAR,4)
		stage_position(Vector2.ZERO)
	if flag("seated"):
		hair(Vector2(1190,774),Vector2(12,770),Vector2(1128,893),Vector2(309,680),TAR,10)
		hair(Vector2(1190,774),Vector2(12,770),Vector2(1128,893),Vector2(309,680),RED,5)

func print_dots(origin,cols,rows,step,c,r=2.0):
	for j in rows:
		for k in cols:
			var q=minf(1,(cols-k)*0.14)
			blob(origin+Vector2((k+(j%2)*0.5)*step,j*step),r*q,c)

func ellipse(p,r,w,color):
	draw_set_transform(p,0,Vector2(1,w))
	blob(Vector2.ZERO,r,color)
	draw_set_transform(Vector2.ZERO)

func loose_circle(p,r,c,w=3):
	draw_arc(p,r,-0.65,5.98,64,c,w,true)
	draw_arc(p+Vector2(2,4),r*0.96,2.2,5.6,40,c,maxf(1,w*0.31),true)

func scratched_ink(p,l,cols,c,step=8):
	for j in cols:
		var s=p+Vector2(j*step,j%3*2)
		pen(s,s+Vector2(-l*.42,l*(.76+.22*sin(j*.72))),c,1.4)

func curtain_side(p,side=1,tone=CARMINE):
	draw_set_transform(p,0,Vector2(side,1))
	if lay("59",Rect2(0,0,247,930),Color.WHITE,true):
		draw_set_transform(Vector2.ZERO)
		return
	poly([Vector2(0,0),Vector2(245,0),Vector2(61,551),Vector2(157,932),Vector2(0,932)],TAR)
	poly([Vector2(0,0),Vector2(220,0),Vector2(47,540),Vector2(125,930),Vector2(0,930)],tone)
	poly([Vector2(6,0),Vector2(74,0),Vector2(31,485)],TAR)
	poly([Vector2(143,0),Vector2(178,0),Vector2(54,402)],TAR)
	poly([Vector2(38,588),Vector2(60,948),Vector2(106,919)],TAR)
	hair(Vector2(-25,572),Vector2(67,529),Vector2(30,595),Vector2(42,544),MILK,9)
	draw_set_transform(Vector2.ZERO)

func guest_seat(p,h=1.0,shade=TAR,details=0,reverse=false):
	draw_set_transform(p,0,Vector2(-h if reverse else h,h))
	# Curls, narrow crown or parting, collar and shoulder silhouettes.
	match posmod(details,5):
		0:
			blob(Vector2(-5,-10),37,shade)
			quad(Vector2(-35,-22),Vector2(39,-26),Vector2(46,56),Vector2(-46,48),shade)
			pen(Vector2(-25,-34),Vector2(-19,-24),MILK,2)
		1:
			blob(Vector2(0,3),34,shade)
			poly([Vector2(-27,-33),Vector2(21,-48),Vector2(5,-33),Vector2(42,-40),Vector2(26,4),Vector2(-41,4),Vector2(-53,-26)],shade)
			pen(Vector2(18,-40),Vector2(10,-36),MILK,2)
		2:
			blob(Vector2(-3,1),40,shade)
			blob(Vector2(8,-36),19,shade)
			pen(Vector2(-18,-24),Vector2(29,-31),RED,4)
		3:
			blob(Vector2(0,0),32,shade)
			blob(Vector2(-30,2),8,shade)
			blob(Vector2(31,2),8,shade)
			draw_arc(Vector2.ZERO,26,3.55,4.71,14,MILK,1.5,true)
		_:
			blob(Vector2(0,0),33,shade)
			for j in 6:
				blob(Vector2(-34*cos(j*PI/5.0),-32*sin(j*PI/5.0)),13+(j%2)*3,shade)
	box(-20,4,40,55,shade)
	quad(Vector2(-63,57),Vector2(0,26),Vector2(58,54),Vector2(74,99),shade)
	quad(Vector2(-63,57),Vector2(43,56),Vector2(65,106),Vector2(-75,106),shade)
	draw_set_transform(Vector2.ZERO)

func house_rows(y,levels,zoom=1.0,shift=0):
	for j in levels:
		var sc=(0.64+0.20*j)*zoom
		var width=125*sc
		var a=y+75*j*zoom
		for k in range(int(1650/width)+3):
			var x=(k-0.55+(j%2)*0.4)*width+shift
			var p=Vector2(x,a+(sin(k*14.562+j*44)*6+absf(x-848)*0.061)*sc)
			guest_seat(p,sc,INK if j%2==0 else TAR,7*j+k*3,k%3==0)
			hair(p+Vector2(-54,73)*sc,p+Vector2(54,73)*sc,p+Vector2(-53,60)*sc,p+Vector2(43,57)*sc,Color("#9e2c39"),6*sc)
	quad(Vector2(0,y+levels*75*zoom),Vector2(1640,y+(levels+0.75)*75*zoom),Vector2(1640,1300),Vector2(0,1300),TAR)

func cine_band(y,clr=TAR,light=MILK):
	box(0,y,1610,37,clr)
	if has_plate("56"):
		box(0,y+1,1610,34,light)
		for i in 5:lay("56",Rect2(i*324-4,y-1,329,39),clr,true)
		return
	for k in 47:
		box(-31+38*k,y+10,19,14,light)

func stage_chair(at,sc=1.0,tint=TAR):
	draw_set_transform(at,0.038,Vector2(sc,sc))
	if lay("25",Rect2(-146,-243,344,396),Color.WHITE,true):
		draw_set_transform(Vector2.ZERO)
		return
	for i in [0,1]:
		var b=Vector2(-112+i*182,-22+i*6)
		pen(b,b+Vector2(i*32-17,170),tint,15)
		pen(b+Vector2(46,-11),b+Vector2(55,124),tint,10)
	hair(Vector2(66,-9),Vector2(167,-19),Vector2(27,-342),Vector2(220,-292),tint,14)
	hair(Vector2(105,-11),Vector2(140,-19),Vector2(61,-251),Vector2(182,-266),tint,5)
	skew(-134,-31,292,38,tint,53,-8)
	skew(-146,-39,299,21,tint,62,-5)
	pen(Vector2(-112,-32),Vector2(71,-33),Color(MILK,.76),4)
	pen(Vector2(61,-23),Vector2(157,-49),tint,14)
	draw_set_transform(Vector2.ZERO)

func falling_groom(sat=true):
	# When the projection stops only the actor remains above the boards.
	var p=Vector2(420,570)
	var k=clampf(beat_age*3,0,1) if quality.motion else 1.0
	var slide=groom_misses()
	var tilt=0.46*slide
	p+=Vector2(42,103)*slide
	draw_set_transform(p,tilt)
	if lay("29",Rect2(-239,-371,391,456)):
		draw_set_transform(Vector2.ZERO)
		hair(p-Vector2(180,-74),Vector2(-72,605),Vector2(112,720),Vector2(167,590),RED,4)
		return p
	var shift=14*(1-k) if sat else 0.0
	var angle_factor=5*sin(tick*1.9)
	poly([Vector2(0,-255),Vector2(119,-232),Vector2(145,-68),Vector2(130,-15),Vector2(0,-28),Vector2(-58,-87)],TAR)
	quad(Vector2(32,-241),Vector2(81,-236),Vector2(21,-115),Vector2(11,-183),MILK)
	pen(Vector2(43,-212),Vector2(24,-161),RED,9)
	poly([Vector2(26,-210),Vector2(-12,-114),Vector2(7,-97)],MILK)
	poly([Vector2(5,-229),Vector2(-6,-301),Vector2(99,-319),Vector2(72,-224)],TAR)
	poly([Vector2(-27,-305),Vector2(13,-309),Vector2(8,-339),Vector2(64,-318),Vector2(110,-339),Vector2(90,-312),Vector2(134,-311),Vector2(103,-269),Vector2(76,-279),Vector2(37,-248),Vector2(52,-283),Vector2(-6,-264)],MILK)
	poly([Vector2(64,-278),Vector2(92,-285),Vector2(45,-246)],TAR)
	pen(Vector2(9,-263),Vector2(31,-270),GOLD,4)
	pen(Vector2(6,-245),Vector2(24,-241),MILK,2)
	quad(Vector2(-20,-206),Vector2(21,-203),Vector2(-55,-102),Vector2(-92,-122),TAR)
	quad(Vector2(-104,-117),Vector2(-89,-159),Vector2(-25,-126),Vector2(-51,-102),TAR)
	hair(Vector2(-86,-127),Vector2(-97,-161),Vector2(-109,-141),Vector2(-109,-144),TAR,20)
	poly([Vector2(99,-208),Vector2(127,-197),Vector2(113,-89),Vector2(-45,-113),Vector2(-48,-143),Vector2(65,-135)],TAR)
	pen(Vector2(65,-139),Vector2(81,-199),MILK,2.5)
	pen(Vector2(65,-138),Vector2(-59,-147),MILK,2.5)
	pen(Vector2(-45,-150),Vector2(-50,-110),MILK,8)
	star(Vector2(71,-182),17,RED)
	poly([Vector2(115,-39),Vector2(88,-13),Vector2(-131,-24),Vector2(-169,40),Vector2(-197,30),Vector2(-167,-86),Vector2(-9,-80)],TAR)
	poly([Vector2(95,-59),Vector2(93,-12),Vector2(-79,-18),Vector2(-137,64),Vector2(-168,44),Vector2(-113,-63),Vector2(-38,-85)],TAR)
	pen(Vector2(-145,-72),Vector2(-21,-83),MILK,2.7)
	pen(Vector2(-151,25),Vector2(-107,-62),MILK,2.7)
	pen(Vector2(-207,38),Vector2(-167,53),TAR,16)
	poly([Vector2(-167,49),Vector2(-136,61),Vector2(-155,79),Vector2(-207,74+angle_factor+shift),Vector2(-205,62+angle_factor),Vector2(-180,62)],TAR)
	pen(Vector2(-206,75+angle_factor),Vector2(-165,79),MILK,3)
	pen(Vector2(-147,66),Vector2(-139,69),RED,4)
	draw_set_transform(Vector2.ZERO)
	hair(p-Vector2(180,-74),Vector2(-72,605),Vector2(112,720),Vector2(167,590),RED,4)
	return p

func groom_misses():
	if not flag("reverse") or g.talk!="look_back" or g.index<3:return 0.
	if not quality.motion or g.index>3:return 1.
	var f=clampf((beat_age-.17)/.42,0.,1.)
	return f*f*(1.16-.16*f)

func show_chair(rewind=0.):
	box(0,0,1620,911,SWIM)
	quad(Vector2(-10,156),Vector2(990,50),Vector2(977,728),Vector2(-4,810),PINK)
	quad(Vector2(-11,189),Vector2(927,85),Vector2(952,698),Vector2(-30,763),MILK)
	blob(Vector2(433,426),306,SODIUM)
	print_dots(Vector2(9,213),11,36,13,Color(TEAL_INK,0.35),2.8)
	cine_band(85,TAR,MILK)
	cine_band(728,TAR,MILK)
	var slip=0.
	if flag("reverse") and g.talk=="look_back" and g.index>=3:
		slip=smoothstep(.01,.34,beat_age) if quality.motion and g.index==3 else 1.
	if slip<1.:
		stage_chair(Vector2(423-rewind*290-693*slip,591-48*rewind-91*slip),1.14,SWIM)
	falling_groom()
	ellipse(Vector2(386,701),149,.045,Color(INK,.52))
	for i in 5:
		guest_seat(Vector2(57+i*192,841+16*sin(i*3.1)),1.7,TAR,i)
	star(Vector2(639,211),29,RED)
	pen(Vector2(625,240),Vector2(586,289),RED,7)
	pen(Vector2(654,276),Vector2(610,310),RED,4)

var house_photo=null

func mourning_print():
	if house_photo==null:
		var source=use_plate("05") if has_plate("05") else pic("keeper")
		var pixels=source.get_image()
		if pixels==null or pixels.is_empty():return
		pixels.clear_mipmaps()
		# The resident double portrait contains a second full figure on the right.
		if not has_plate("05"):
			pixels=pixels.get_region(Rect2i(0,0,845,1024))
		pixels.convert(Image.FORMAT_RGBA8)
		pixels.adjust_bcs(1.12,1.32,0.)
		pixels.generate_mipmaps()
		house_photo=ImageTexture.create_from_image(pixels)
	var sz=house_photo.get_size()
	var s=minf(554./sz.x,663./sz.y)
	var height=minf(sz.y,395./s)
	var r=Rect2(407-sz.x*s*.5,73,sz.x*s,height*s)
	draw_texture_rect_region(house_photo,r,Rect2(0,0,sz.x,height),Color("#e3defa"))
	for k in [0,1]:
		var hand=-1 if k==0 else 1
		var center_=Vector2(412+hand*207,403-8*k)
		pen(center_+Vector2(0,4),center_+Vector2(hand*68,110),TAR,34)
		for j in 14:
			var radial=Vector2(24+3*sin(j*7),0).rotated(j*PI/7)
			pen(center_+radial*.68,center_+radial*1.65,MILK,9)
		blob(center_,19,MILK)
		blob(center_,11,GOLD)
		star(center_,7,TAR)
	# Mourning sash across the studio photograph.
	quad(Vector2(441,53),Vector2(493,57),Vector2(665,226),Vector2(670,285),TAR)
	pen(Vector2(462,57),Vector2(666,258),Color("#393556"),3)

func front_house():
	box(0,0,1600,900,PLUM)
	if not lay("43",PAGE,Color.WHITE,true):
		quad(Vector2(-30,608),Vector2(926,311),Vector2(924,827),Vector2(-55,986),CARMINE)
		quad(Vector2(343,0),Vector2(422,0),Vector2(785,784),Vector2(139,752),MILK)
		ellipse(Vector2(447,748),333,0.128,MILK)
	blob(Vector2(411,314),262,TAR)
	blob(Vector2(411,314),253,GOLD)
	print_dots(Vector2(56,44),17,26,14,Color("#761b40"),3.5)
	if not lay("42",Rect2(166,59,487,487)):mourning_print()
	quad(Vector2(124,464),Vector2(677,422),Vector2(739,673),Vector2(16,734),TAR)
	quad(Vector2(124,464),Vector2(677,422),Vector2(698,429),Vector2(128,472),CARMINE)
	text_at(house.curtain.opening[0],393,475,48,MILK,BRUSH,1)
	curtain_side(Vector2.ZERO,1,CARMINE)
	curtain_side(Vector2(946,0),-1,CARMINE)
	house_rows(643,3,1.16,-48)
	guest_seat(Vector2(326,739),2.23,GOLD,0)
	guest_seat(Vector2(607,778),2.34,TAR,1)
	hair(Vector2(287,836),Vector2(555,883),Vector2(522,731),Vector2(461,1042),RED,12)

func two_rows():
	box(0,0,1611,903,TAR)
	quad(Vector2(32,0),Vector2(390,0),Vector2(657,865),Vector2(202,900),GOLD)
	quad(Vector2(390,0),Vector2(884,0),Vector2(832,900),Vector2(649,900),CARMINE)
	print_dots(Vector2(566,32),19,42,13,Color(TAR,.46),2.8)
	stage_chair(Vector2(562,558),1.47,PLUM)
	ellipse(Vector2(486,759),280,.112,TAR)
	guest_seat(Vector2(128,741),2.73,TAR,4)
	guest_seat(Vector2(740,744),2.77,TAR,3,true)
	hair(Vector2(-10,755),Vector2(786,614),Vector2(188,1004),Vector2(597,429),RED,7)

func wall_of_eyes():
	box(0,0,1600,900,Color("#7f1720"))
	if not lay("44",PAGE,Color.WHITE,true):
		house_rows(35,4,0.72,-8)
		quad(Vector2(0,252),Vector2(1027,194),Vector2(960,315),Vector2(-12,358),CARMINE)
		pen(Vector2(0,251),Vector2(952,195),GOLD,8)
		scratched_ink(Vector2(116,276),53,35,TAR)
		house_rows(374,6,0.89,-55)
	quad(Vector2(165,904),Vector2(507,213),Vector2(515,212),Vector2(647,916),Color("#fdebb9",0.26))
	ellipse(Vector2(385,756),181,0.216,MILK)
	guest_seat(Vector2(359,651),1.94,GOLD,0)
	guest_seat(Vector2(154,714),1.84,INK,1)
	guest_seat(Vector2(597,720),2.04,INK,2)
	curtain_side(Vector2(-53,0))
	hair(Vector2(-83,711),Vector2(951,831),Vector2(285,361),Vector2(507,1106),RED,5)

func tank_frame():
	box(0,0,1600,900,Color("#080829"))
	quad(Vector2(88,-24),Vector2(715,93),Vector2(834,843),Vector2(110,755),MILK)
	quad(Vector2(111,-16),Vector2(691,105),Vector2(806,819),Vector2(134,735),SWIM)
	blob(Vector2(391,353),209,Color("#f76c62"))
	if g.talk.begins_with("gown_") or (g.talk=="take_table" and g.index>4):
		empty_gown(Vector2(410,448))
	elif not lay("45",Rect2(147,129+sin(tick*1.1)*8,558,741)):
		portrait("bride",422,134+sin(tick*1.1)*8,769,true)
	quad(Vector2(0,396),Vector2(895,299),Vector2(937,889),Vector2(43,824),Color("#163cb7",.75))
	for i in range(3):
		hair(Vector2(2,398+i*5),Vector2(909,304+i*22),Vector2(316,299+i*8),Vector2(553,423+i*4),[AQUA,BLUE,MILK][i],8.0-i*3.0)
	for i in 29:
		var y=364-fmod(tick*62+i*15.87,231)
		ring(Vector2(392+18*sin(i*3.9+tick*1.1)+(364-y)*0.23,y),2+posmod(i*67,12),AQUA,1.7)
	quad(Vector2(168,0),Vector2(195,0),Vector2(445,776),Vector2(386,774),Color(MILK,0.13))
	quad(Vector2(32,778),Vector2(999,849),Vector2(1000,943),Vector2(0,935),TAR)
	hair(Vector2(396,558),Vector2(791,946),Vector2(-348,393),Vector2(215,1023),CARMINE,11)
	guest_seat(Vector2(25,753),2.7,TAR,3)
	guest_seat(Vector2(778,749),2.4,TAR,1)
	star(Vector2(682,117),31,MILK)

func book_ledger():
	var u=house.ticket
	box(0,0,1600,910,Color("#073839"))
	print_dots(Vector2(45,40),47,22,15,Color(TEAL_INK,.88),3.5)
	draw_set_transform(Vector2(58,122),-0.046)
	box(-24,-19,798,682,RED)
	box(0,0,754,638,MILK)
	lay("53",Rect2(-13,-10,780,655),Color.WHITE,true)
	for j in 13:
		blob(Vector2(26,27+j*49),7.0,TAR)
		pen(Vector2(-34,28+j*49),Vector2(27,27+j*49),TAR,4)
	text_at(u.ledger,84,48,59,TAR,BRUSH)
	text_at(house.date,679,90,22,TEAL_INK,serif,2)
	for i in 5:
		pen(Vector2(72,158+108*i),Vector2(689,158+108*i),Color("#a25e43"),1.8)
	pen(Vector2(459,159),Vector2(460,591),Color("#a25e43"),1.5)
	for i in 4:
		if i==3 and not flag("guest_written"):continue
		var words_=u.people[i]
		var c=INK if i<3 else Color("#612871")
		center(expand(words_[0]),Vector2(270,213+108*i),42,c,BRUSH)
		center(words_[1],Vector2(558,205+108*i),44,c,BRUSH)
	if flag("guest_written"):
		loose_circle(Vector2(663,533),48,RED,4)
		center(u.returning,Vector2(663,530),41,RED,BRUSH)
	draw_set_transform(Vector2.ZERO)
	hair(Vector2(-48,720),Vector2(970,847),Vector2(357,880),Vector2(385,616),CARMINE,6)

func ripped_scene(id):
	box(0,0,1600,900,TAR)
	quad(Vector2(0,460),Vector2(999,113),Vector2(1009,990),Vector2(0,921),TEAL_INK if id=="fit" else RED)
	if id=="torn":
		half_ticket(Vector2(647,88),true,MILK,false,0.074,.91)
		half_ticket(Vector2(397,495),false,MILK,false,-.149,.89)
	else:
		var p=Vector2(507,255)
		var whole=g.talk in ["stub_match","end_ticket"]
		half_ticket(p,true,Color("#edbf8d"),true,0,.756)
		half_ticket(p+(Vector2.ZERO if whole else Vector2(59,56)),false,MILK,false,0 if whole else -.035,.756)
		draw_set_transform(p,0,Vector2(.756,.756))
		var pts=paper_edge(Vector2.ZERO)
		draw_polyline(pts,RED,3.5,true)
		if whole:
			for j in [2,13,18,30]:star(pts[j],16,RED)
		draw_set_transform(Vector2.ZERO)
	if g.talk=="end_ticket" and g.index>=2:
		half_ticket(Vector2(490,101),true,MILK,false,-.16,.69)
		if g.index>=5:
			for i in 8:
				half_ticket(Vector2(81+i*123,820+33*sin(i*9)),true,GOLD if i%2 else MILK,false,.21*sin(i*2.73),.24)
	star(Vector2(112,658),34,GOLD)
	scratched_ink(Vector2(102,780),46,42,RED)

func photo_relative(x,y,k,kind):
	# The pair at the front are seated, the other two stand on each side.
	var id="55-"+str([3,1,4,2].find(kind)+1)
	if lay(id,Rect2(x-64*k,y-51*k,128*k,157*k)):return
	guest_seat(Vector2(x,y),k,TAR,kind)
	draw_set_transform(Vector2(x,y),0,Vector2(k,k))
	match kind:
		3:
			pen(Vector2(-26,0),Vector2(19,-2),MILK,2.1)
			ring(Vector2(-8,2),8,MILK,1.8)
			ring(Vector2(12,1),8,MILK,1.8)
			quad(Vector2(-19,43),Vector2(0,68),Vector2(19,42),Vector2(0,51),GOLD)
		1:
			pen(Vector2(-13,8),Vector2(-4,7),MILK,2)
			pen(Vector2(7,6),Vector2(12,6),MILK,2)
			pen(Vector2(-9,20),Vector2(5,22),GOLD,1.7)
			poly([Vector2(-25,44),Vector2(-5,55),Vector2(3,77)],MILK)
			poly([Vector2(23,46),Vector2(9,54),Vector2(5,75)],RED)
		2:
			for j in 11:
				var angle=float(j)*PI/10
				blob(Vector2(28*cos(angle),44+14*sin(angle)),2.6,MILK)
			for s in [-1,1]:
				blob(Vector2(34*s,23),4,MILK)
				pen(Vector2(s*8,6),Vector2(s*15,4),MILK,1.9)
			pen(Vector2(-6,22),Vector2(5,23),ROSE,2.6)
			star(Vector2(37,63),10,RED)
		_:
			pen(Vector2(-22,-2),Vector2(-8,1),GOLD,2)
			pen(Vector2(7,0),Vector2(16,-4),GOLD,2)
			pen(Vector2(-7,19),Vector2(7,16),MILK,2)
			quad(Vector2(-23,42),Vector2(20,42),Vector2(0,73),Vector2(-9,60),MILK)
			pen(Vector2(-2,57),Vector2(2,94),RED,6)
	draw_set_transform(Vector2.ZERO)

func souvenir(id):
	var couple=id=="selfie"
	var experiment=id=="second_print"
	var left_seat=experiment and (flag("stood_up") or g.pulls==3)
	var added=(g.talk=="story_photo" and not couple) or (experiment and not left_seat and g.pulls!=4)
	box(0,0,1600,900,TAR)
	quad(Vector2(-10,390),Vector2(1060,12),Vector2(911,901),Vector2(-19,908),BLUE if couple else CARMINE)
	draw_set_transform(Vector2(61,96),-0.046)
	box(0,0,746,705,MILK)
	box(20,20,704,544,PINK if couple else GOLD)
	draw_set_transform(Vector2.ZERO)
	blob(Vector2(463,313),202,RED)
	if couple:
		portrait("you",312,142,678,false)
		portrait("he",593,152,656,true)
		hair(Vector2(944,291),Vector2(714,76),Vector2(908,103),Vector2(820,19),TAR,122)
		pen(Vector2(783,58),Vector2(814,25),RED,6)
	else:
		photo_relative(185,321,1.28,3)
		photo_relative(702,294,1.31,1)
		portrait("bride",316 if added else 353,141,433,false)
		if left_seat:
			hair(Vector2(478,377),Vector2(629,381),Vector2(401,144),Vector2(670,162),TAR,12)
			for r in range(6):pen(Vector2(480+r*22,275-47*sin(r*PI/5)),Vector2(485+r*25,400),TAR,4)
		else:
			portrait("you" if experiment else "groom",550 if added else 530,123,439,true)
		quad(Vector2(108,393),Vector2(790,362),Vector2(804,650),Vector2(120,674),PLUM)
		pen(Vector2(142,414),Vector2(751,387),GOLD,4)
		if added:
			var h=324 if g.index<6 else 300
			poly([Vector2(348,665),Vector2(322,427),Vector2(402,303),Vector2(521,304),Vector2(587,459),Vector2(532,640)],MILK)
			portrait("he",458,315,h,false)
			quad(Vector2(364,317),Vector2(450,312),Vector2(449,329),Vector2(360,336),Color(MILK,.75))
		photo_relative(213,490,1.51,4)
		photo_relative(671,476,1.58,2)
		if left_seat and flag("stood_up"):
			hair(Vector2(691,559),Vector2(605,277),Vector2(596,539),Vector2(725,327),TAR,34)
			hair(Vector2(686,539),Vector2(600,278),Vector2(605,514),Vector2(729,377),RICE,4)
			pen(Vector2(616,294),Vector2(598,260),Color("#eda877"),19)
			for i in 4:
				pen(Vector2(609+3*i,274+i),Vector2(581+6*i,269-6*i),MILK,5)
		if added and not experiment and test("+mother") and g.index>=6:
			hair(Vector2(479,532),Vector2(615,595),Vector2(514,518),Vector2(538,603),GOLD,25)
			pen(Vector2(604,592),Vector2(572,575),MILK,14)
			hair(Vector2(722,558),Vector2(562,578),Vector2(701,652),Vector2(580,594),TAR,28)
			pen(Vector2(550,578),Vector2(579,581),ROSE,17)
	quad(Vector2(86,661),Vector2(841,625),Vector2(840,765),Vector2(90,802),MILK)
	quad(Vector2(0,804),Vector2(965,759),Vector2(960,906),Vector2(0,910),TAR)
	if not couple:
		text_at(house.seat.label if experiment else house.curtain.shot,150,669,62,TAR,BRUSH)
		text_at((house.seat.stand.replace("{等了}",str(int(g.chair_seconds))) if flag("stood_up") else house.seat.finish_label) if experiment else house.date,772,678,25,TAR,serif,2)

func printed_bill():
	var u=house.curtain
	box(0,0,1600,900,CARMINE)
	draw_set_transform(Vector2(133,34),0.045)
	box(-12,-12,675,831,TAR)
	box(0,0,654,807,MILK)
	lay("32",Rect2(0,0,654,807),TAR,true)
	for j in 16:blob(Vector2(650,24+j*51),9,TAR)
	text_at(u.group,45,30,26,TAR,heavy)
	text_at(u.location,588,33,24,TAR,serif,2)
	box(43,100,551,173,TAR)
	center(u.billtitle,Vector2(318,171),117,MILK,BRUSH)
	text_at(u.credit,44,317,29,TAR,serif)
	for j in 3:
		var y=420+100*j
		pen(Vector2(45,y-3),Vector2(588,y-3),TAR,2)
		text_at(expand(u.cast[j]),55,y+12,39,TAR,BRUSH)
		if j==2:pen(Vector2(42,y+76),Vector2(548,y+64),CARMINE,6)
	draw_set_transform(Vector2.ZERO)
	scratched_ink(Vector2(47,651),132,13,TAR)

func draw_tableau(id):
	match id:
		"prologue":front_house()
		"borrowed_voice":borrowed_mouth()
		"old_trick":wedding_trick()
		"price":house_price()
		"chairfall":show_chair()
		"ledger":book_ledger()
		"fit","torn":ripped_scene(id)
		"selfie","family","second_print":souvenir(id)
		"glassbox":tank_frame()
		"below_table":beneath_the_cloth()
		"seats","aisle":two_rows()
		"projection":call("draw_statement")
		"balcony":wall_of_eyes()
		"playbill":printed_bill()

func panel_face(person,c,phantom,v):
	var sp=says.get("id","n")
	if phantom:
		if sp=="n" or display_base=="abyss":return
		witness_frame(person,c,true,v)
		return
	if sp in ["n","record","wire","call","sea","press","prompt","docket"] or ink_face(sp)=="":return
	if display_base in ["playbill","ledger","projector","fit","torn","chairfall","projection","family","second_print","selfie","below_table","cord","cross","splice","returning"]:return
	if display_base=="glassbox" and person!="bride":return
	var k=0.0 if not quality.motion else (1-v)*14
	var fl=person in ["you","hero","grin","lu","groom","dir","pale"]
	var x=270 if fl else 585
	if display_base=="balcony":
		x=254 if person=="he" else 553
	var visiting=display_base=="prologue" and person in ["coat","he"]
	if visiting:
		x=632
	var h=806 if display_base=="prologue" else 702
	if display_base=="glassbox":
		x=236
		h=528
	quad(Vector2(x-308,914),Vector2(x-137,938-h+k),Vector2(x+207,863-h+k),Vector2(x+329,921),TAR)
	quad(Vector2(x-293,900),Vector2(x-124,943-h+k),Vector2(x+200,889-h+k),Vector2(x+312,900),c)
	if visiting:
		portrait(person,x+8,120+k,1062,false)
	else:
		portrait(person,x,932-h+k,h,fl)
	if person in ["hero","grin"]:
		hair(Vector2(76,869),Vector2(971,704),Vector2(615,751),Vector2(414,969),RED,13)

func silver_pot(p,k):
	if lay("48",Rect2(p+Vector2(-209,-191)*k,Vector2(418,313)*k),Color.WHITE,true):return
	var metal=Color("#c1dbe1")
	draw_set_transform(p,0,Vector2(k,k))
	hair(Vector2(-91,-76),Vector2(-108,42),Vector2(-226,-171),Vector2(-211,89),TAR,26)
	hair(Vector2(-91,-76),Vector2(-108,42),Vector2(-226,-171),Vector2(-211,89),metal,12)
	poly([Vector2(75,39),Vector2(166,5),Vector2(188,-61),Vector2(226,-76),Vector2(207,-94),Vector2(165,-99),Vector2(124,-42),Vector2(67,-28)],TAR)
	poly([Vector2(82,29),Vector2(159,-1),Vector2(181,-67),Vector2(202,-77),Vector2(172,-87),Vector2(129,-36),Vector2(89,-19)],metal)
	pen(Vector2(173,-94),Vector2(214,-81),MILK,5)
	hair(Vector2(-61,-74),Vector2(57,-74),Vector2(-92,-258),Vector2(109,-281),TAR,21)
	hair(Vector2(-61,-74),Vector2(57,-74),Vector2(-92,-258),Vector2(109,-281),metal,8)
	pen(Vector2(-85,94),Vector2(89,94),TAR,17)
	pen(Vector2(-76,91),Vector2(79,91),MILK,4)
	pen(Vector2(-54,-97),Vector2(51,-97),TAR,21)
	blob(Vector2(0,-126),18,TAR)
	blob(Vector2(-3,-131),10,MILK)
	draw_set_transform(Vector2.ZERO)
	ellipse(p,k*148,.706,TAR)
	ellipse(p-Vector2(2,3)*k,k*139,.687,metal)
	ellipse(p-Vector2(0,88)*k,k*81,.32,TAR)
	ellipse(p-Vector2(0,93)*k,k*68,.23,MILK)
	draw_set_transform(p,0,Vector2(k,k))
	hair(Vector2(-111,26),Vector2(-65,-63),Vector2(-129,-20),Vector2(-79,-57),RICE,17.)
	hair(Vector2(-81,58),Vector2(131,2),Vector2(-34,80),Vector2(128,88),TEAL_INK,13)
	hair(Vector2(65,-69),Vector2(123,-21),Vector2(125,-62),Vector2(128,-27),MILK,6.)
	star(Vector2(91,-42),19,MILK,0.3)
	draw_set_transform(Vector2.ZERO)

func empty_gown(p):
	draw_set_transform(p,sin(tick*2.05)*.023)
	if lay("46",Rect2(-255,-283,526,619)):
		star(Vector2(26,-102),23+8*sin(tick*12),RED,.31)
		draw_set_transform(Vector2.ZERO)
		return
	var rim=PackedVector2Array([Vector2(-152,-213),Vector2(-73,-251),Vector2(0,-203),Vector2(66,-241),Vector2(141,-227),Vector2(92,-114),Vector2(63,-14),Vector2(185,89),Vector2(294,290),Vector2(-260,322),Vector2(-171,109),Vector2(-79,10)])
	poly(rim,RICE)
	hair(Vector2(-147,-209),Vector2(141,-223),Vector2(-82,-157),Vector2(78,-105),Color("#ac8cc5"),8)
	for i in 10:
		var k=-1.0+i*.22
		pen(Vector2(k*64.,26),Vector2(k*245.,266),PINK if i%3 else Color("#ac8cc5"),4)
	draw_polyline(rim,TAR,7,true)
	pen(rim[-1],rim[0],TAR,8)
	star(Vector2(26,-102),23+8*sin(tick*12),RED,.31)
	draw_set_transform(Vector2.ZERO)

func he_in_white():
	# Up close under the table the veil folds into the neckline. The bundle
	# of her raincoat is left outside the wedding.
	poly([Vector2(128,668),Vector2(233,423),Vector2(251,293),Vector2(406,232),Vector2(565,290),Vector2(735,652),Vector2(773,773),Vector2(569,732)],Color("#daa5e6"))
	pen(Vector2(427,259),Vector2(731,682),MILK,13)
	if has_plate("05"):portrait("he",444,233,749)
	else:
		sprite("keeper",Rect2(135,227,632,431),Rect2(0,0,845,576),Color("#fff4ec"))
	# A low, uneven contour leaves her braid in front of the veil.
	poly([Vector2(120,661),Vector2(216,531),Vector2(305,478),Vector2(379,487),Vector2(452,549),Vector2(571,493),Vector2(616,487),Vector2(700,598),Vector2(809,773),Vector2(317,708)],MILK)
	hair(Vector2(262,513),Vector2(590,503),Vector2(386,534),Vector2(469,670),Color("#e58b97"),5)
	hair(Vector2(400,544),Vector2(522,564),Vector2(527,520),Vector2(568,620),TAR,9)
	pen(Vector2(379,487),Vector2(453,550),TAR,5)
	pen(Vector2(452,550),Vector2(570,495),TAR,5)
	for i in 6:blob(Vector2(286,349)+Vector2(24,0).rotated(i*PI/3),15,MILK)
	blob(Vector2(286,349),13,TAR)
	star(Vector2(286,349),10,GOLD)

func beneath_the_cloth():
	var ice=Color("#699ee7")
	box(0,0,1600,900,TEAL_INK)
	quad(Vector2(105,127),Vector2(977,29),Vector2(978,598),Vector2(0,750),GOLD)
	quad(Vector2(-11,635),Vector2(982,572),Vector2(1091,1010),Vector2(-27,912),Color("#12437c"))
	lay("51",PAGE,Color.WHITE,true)
	for i in [0,1,2,3,4]:
		var p=Vector2(45+i*193,622-22*sin(i))
		var c=TAR if i in [0,1,3] else Color("#ed9175")
		var tone=ice if i==4 else (MILK if i==2 else TAR)
		draw_set_transform(p,-.1+.04*i)
		quad(Vector2(-59,-544),Vector2(93,-512),Vector2(44,-62),Vector2(-24,-32),c)
		poly([Vector2(-29,-98),Vector2(55,-82),Vector2(44,1),Vector2(-140,8),Vector2(-153,-17),Vector2(-129,-33),Vector2(-38,-44)],tone)
		pen(Vector2(-158,6),Vector2(44,-1),MILK,4.)
		if i==4:
			hair(Vector2(-34,-84),Vector2(51,-103),Vector2(-14,-116),Vector2(30,-65),RICE,5)
		if i==1:
			pen(Vector2(4,-99),Vector2(-42,-52),RED,9)
			loose_circle(Vector2(9,-89),27,RED,6)
		draw_set_transform(Vector2.ZERO)
	if g.index>=3:
		if not lay("30",Rect2(179,191,499,718)):he_in_white()
		quad(Vector2(52,605),Vector2(578,686),Vector2(847,900),Vector2(-42,932),MILK)
		for i in 7:
			pen(Vector2(218+i*40,664),Vector2(121+i*78,906),Color("#e89d7b"),5)
		if not lay("52",Rect2(358,620,446,252)):
			ellipse(Vector2(570,840),221,.20,TAR)
			box(382,704,377,123,PINK)
			ellipse(Vector2(570,823),189,.20,PINK)
			ellipse(Vector2(570,700),189,.25,RICE)
			for i in 17:
				blob(Vector2(391+22*i,707+34*sin(i*PI/16)),15,RICE)
			for t in [Vector2(480,684),Vector2(663,708)]:
				for j in 6:blob(t+Vector2(33,0).rotated(j*PI/3),23,CARMINE)
				blob(t,23,PINK)
				star(t,13,GOLD)
	quad(Vector2(-2,-8),Vector2(994,-6),Vector2(990,198),Vector2(-5,139),TAR)
	for i in 10:
		var x=i*107.
		quad(Vector2(x-28,-7),Vector2(x+105,-7),Vector2(x+76,157+37*sin(i*2)),Vector2(x-42,154+55*cos(i)),MILK)
		pen(Vector2(x-18,88+25*sin(i)),Vector2(x+67,100+21*sin(i*2)),CARMINE,5)
	hair(Vector2(260,536),Vector2(851,872),Vector2(-278,660),Vector2(-28,968),TAR,18)
	hair(Vector2(260,536),Vector2(851,872),Vector2(-278,660),Vector2(-28,968),RED,10)

func borrowed_mouth():
	# Only a single seat has a voice of its own.
	var field=Color("#3529a7")
	box(0,0,1600,900,field)
	var t=tick if quality.motion else 1.
	var p=Vector2(372,304)
	quad(Vector2(39,-14),Vector2(416,-120),Vector2(785,538),Vector2(203,721),Color("#4a44e0"))
	blob(p,237,MILK)
	print_dots(Vector2(121,161),8,11,17,Color("#726aea"),3.1)
	draw_set_transform(p,-.14)
	if not lay("62",Rect2(-328,-139,656,286),Color.WHITE,true):
		var mouth=PackedVector2Array()
		for i in 61:
			var a=i*TAU/61.
			var y=sin(a)
			var x=cos(a)
			mouth.append(Vector2(324*x,134*y+34*cos(a*2.)+(23*cos(5*x) if y<0 else 0.)))
		poly(mouth,RED)
		var laugh=PackedVector2Array()
		for i in 51:
			var a=i*TAU/51.
			laugh.append(Vector2(299*cos(a),(64+3*sin(t*2))*sin(a)-63*pow(cos(a),2)+10))
		poly(laugh,TAR)
		for i in range(-5,5):
			var x=i*37.
			var y=-59-.00038*x*x
			quad(Vector2(x,y),Vector2(x+36,y),Vector2(x+35,y+54),Vector2(x+1,y+56),MILK)
	draw_set_transform(Vector2.ZERO)
	house_rows(570,4,1.42,29)
	guest_seat(Vector2(463,700),2.32,GOLD,0)
	var start=Vector2(378,354)
	hair(start,Vector2(441,705),Vector2(1141,233),Vector2(902,660),TAR,18)
	ribbon(start,Vector2(449,691),Vector2(1115,221),Vector2(897,659),24,1.)
	hair(Vector2(480,712),Vector2(379,961),Vector2(754,723),Vector2(768,934),RED,11)
	star(Vector2(495,665),27,MILK,.23)
	star(Vector2(729,106),35,GOLD,-.27)

func wedding_trick():
	box(0,0,1600,900,Color("#103589"))
	var t=tick if quality.motion else 1.
	blob(Vector2(415,377),343,Color("#66e8d4"))
	print_dots(Vector2(38,22),12,19,14,Color("#2459dc"),3.0)
	quad(Vector2(154,25),Vector2(720,73),Vector2(612,756),Vector2(94,713),TAR)
	quad(Vector2(168,41),Vector2(698,86),Vector2(590,728),Vector2(111,697),Color("#2159d6"))
	empty_gown(Vector2(398,380))
	quad(Vector2(154,268),Vector2(688,183),Vector2(601,736),Vector2(110,689),Color("#012899",.66))
	hair(Vector2(145,269),Vector2(684,192),Vector2(274,236),Vector2(460,200+16*sin(t)),AQUA,8)
	for i in 17:
		var y=391-fmod(i*24.2+t*69.,353)
		ring(Vector2(381+26*sin(.8*i+t)+.27*(302-y),y),2+posmod(89*i,12),MILK,2.3)
	quad(Vector2(246,51),Vector2(285,53),Vector2(161,692),Vector2(142,692),Color(MILK,.27))
	hair(Vector2(392,427),Vector2(966,728),Vector2(832,168),Vector2(1,1074),TAR,17)
	hair(Vector2(392,427),Vector2(966,728),Vector2(832,168),Vector2(1,1074),RED,10)
	star(Vector2(158,33),36,MILK,.3)
	star(Vector2(663,251),28,GOLD,.31)
	curtain_side(Vector2(896,0),-1,Color("#151341"))
	house_rows(702,2,1.33,29)
	guest_seat(Vector2(105,768),2.84,TAR,2)
	guest_seat(Vector2(747,773),3.14,TAR,3)

func house_price():
	box(0,0,1600,900,RED)
	var labels=house.cutaways.boxoffice
	var h=0. if not quality.motion else 27*(1.-smoothstep(.0,.24,beat_age))
	quad(Vector2(37,-40),Vector2(233,-40),Vector2(778,966),Vector2(66,983),CARMINE)
	print_dots(Vector2(535,18),21,28,13,Color("#cc182e"),2.6)
	draw_set_transform(Vector2(36-h,143),-.105)
	box(10,13,721,367,TAR)
	if not lay("63",Rect2(0,0,721,367),Color.WHITE,true):
		box(0,0,721,367,MILK)
		edge(20,20,680,327,TAR,3)
		for i in 13:
			blob(Vector2(0,17+i*28),7,RED)
			blob(Vector2(721,17+i*28),7,TAR)
	text_at(labels[0],52,45,49,TAR,BRUSH)
	text_at(labels[1],651,59,33,TAR,heavy,2)
	pen(Vector2(55,134),Vector2(666,134),TAR,2)
	text_at(labels[2],59,198,32,TAR,heavy)
	text_at(labels[3],173,126,139,TAR,heavy)
	text_at(labels[4],649,295,23,CARMINE,heavy,2)
	draw_set_transform(Vector2(304+2*h,468),.124)
	box(9,13,544,268,TAR)
	if not lay("64",Rect2(0,0,544,268),Color.WHITE,true):box(0,0,544,268,GOLD)
	for i in 17:pen(Vector2(i*32,83),Vector2(i*32+21,83),TAR,2)
	text_at(labels[5],29,11,42,TAR,BRUSH)
	text_at(labels[6],481,21,31,TAR,heavy,2)
	text_at(labels[7],31,166,29,TAR,heavy)
	text_at(labels[8],116,78,116,TAR,heavy)
	draw_set_transform(Vector2(701+2*h,675),-.26)
	edge(-68,-46,159,87,RED,5)
	text_at(labels[9],9,-44,57,RED,BRUSH,1)
	draw_set_transform(Vector2.ZERO)
	house_rows(822,1,1.74,36)
