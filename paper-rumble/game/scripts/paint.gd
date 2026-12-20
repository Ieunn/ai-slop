extends RefCounted
## Shared, resolution-independent pen and lettering for a 1600 × 900 canvas.
const R=preload("res://scripts/rules.gd")
const Throws=preload("res://scripts/throws.gd")
const Puppet=preload("res://scripts/puppets.gd")
const TITLE=preload("res://fonts/SmileySans-Oblique.ttf")
const UI=preload("res://fonts/Interface.ttf")
const POSTER=preload("res://art/poster.png")
const BG=[preload("res://art/snow.png"),preload("res://art/court.png"),preload("res://art/fort.png")]
const INK:=Color("1a1533")
const DEEP:=Color("100f24")
const PAPER:=Color("fff6db")
const WHITE:=Color("fffdf6")
const GOLD:=Color("ffda35")
const RED:=Color("ff4b30")
const MINT:=Color("36e2dc")
const SEA:=Color("1a94c3")
const PINK:=Color("ff578b")
const SOFT:=Color("b2afc8")
const SIDES:=[RED,MINT]
const FULL:=Rect2(0,0,1600,900)
var g
var rig=Puppet.new()
var targets:Array=[]
var matrix:=Transform2D.IDENTITY
var now:=0.0
var dot_tex:Texture2D
var grit_tex:Texture2D

func _init(owner):
	g=owner
	var img:=Image.create(256,256,false,Image.FORMAT_RGBA8)
	img.fill(Color(1,1,1,0))
	var grain:=Image.create(256,256,false,Image.FORMAT_RGBA8)
	var noise:=RandomNumberGenerator.new()
	noise.seed=80
	for y in 256:
		for x in 256:
			var x2:int=(x+((y>>4)%2)*8)%16-8
			var y2:int=y%16-8
			var amt:=clampf(3.9-sqrt(x2*x2+y2*y2),0,1)
			if amt: img.set_pixel(x,y,Color(1,1,1,amt))
			grain.set_pixel(x,y,Color(1,1,1,noise.randf()**3))
	dot_tex=ImageTexture.create_from_image(img)
	grit_tex=ImageTexture.create_from_image(grain)

func set_tf(tf:Transform2D=Transform2D.IDENTITY):
	matrix=tf
	g.draw_set_transform_matrix(matrix)

func box(x:float,y:float,w:float,h:float,col:Color):
	g.draw_rect(Rect2(x,y,w,h),col)

func quad(points:Array,col:Color):
	var poly:=PackedVector2Array()
	for j in range(0,points.size(),2):
		poly.push_back(Vector2(points[j],points[j+1]))
	g.draw_colored_polygon(poly,col)

func slant(x:float,y:float,w:float,h:float,col:Color,skew:float=14):
	quad([x+skew,y,x+w+skew,y,x+w,y+h,x,y+h],col)

func slash(x:float,y:float,w:float,h:float,col:Color):
	quad([x+13,y+5,x+w*0.27,y+2,x+w*0.23,y+6,x+w+17,y,x+w+10,y+10,x+w+23,y+6,x+w-1,y+h-4,x+w-41,y+h-6,x+w-32,y+h,x,y+h,x+6,y+h-9,x-8,y+h-5],col)

func line(x:float,y:float,x2:float,y2:float,c:Color,w:float=2):
	g.draw_line(Vector2(x,y),Vector2(x2,y2),c,w,true)

func circle(cx:float,cy:float,r:float,c:Color):
	if r>0.02: g.draw_circle(Vector2(cx,cy),r,c,true,-1,true)

func ring(cx:float,cy:float,r:float,width:float,c:Color):
	if r>0.02: g.draw_arc(Vector2(cx,cy),r,0,TAU,64,c,width,true)

func shine(x:float,y:float,r:float,c:Color,rot:float=0):
	if r<0.7 or c.a<0.01: return
	var pts:=PackedVector2Array()
	for j in 8:
		pts.append(Vector2(x,y)+Vector2.from_angle(rot+j*TAU/8.0)*r*(0.30 if j%2 else 1.0))
	g.draw_colored_polygon(pts,c)

func burst(x:float,y:float,r:float,arms:int,c:Color,rot:float=0,core:float=0.45,squish:float=1.0):
	if r<0.7 or c.a<0.01: return
	var pts:=PackedVector2Array()
	for j in arms*2:
		var radius:float=r*(core if j%2 else 0.87+0.13*sin(j*7.1))
		var v:=Vector2.from_angle(rot+j*PI/arms)*radius
		pts.append(Vector2(x,y)+Vector2(v.x,v.y*squish))
	g.draw_colored_polygon(pts,c)

func textured(tex:Texture2D, rect:Rect2,color:Color):
	g.draw_texture_rect(tex,rect,true,color)

func paper(color:Color):
	g.draw_rect(FULL,color)
	textured(grit_tex,FULL,Color(0.02,0.01,0.10,0.062))

func dots(x:float,y:float,w:float,h:float,col:Color):
	textured(dot_tex,Rect2(x,y,w,h),col)

func text_width(txt:String,size:int,f:Font=UI) -> float:
	return f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x

func _text(f:Font,txt:String,x:float,y:float,size:int,col:Color,align:float,outline:int,edge:Color,weight:int=0,width_limit:float=0.0):
	if txt=="": return
	var w:float=text_width(txt,size,f)
	if width_limit>0 and w>width_limit:
		size=maxi(10,floori(size*width_limit/w))
		w=text_width(txt,size,f)
	var off:=Vector2(roundf(x-align*w),roundf(y+(f.get_ascent(size)-f.get_descent(size))*0.5))
	if outline>0:
		g.draw_string_outline(f,off,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,outline+weight,edge)
	if weight>0:
		g.draw_string_outline(f,off,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,weight,col)
	g.draw_string(f,off,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func txt(msg:String,x:float,y:float,size:int=24,col:Color=INK,align:float=0.0,outline:int=0,edge:Color=INK,limit:float=0.0):
	_text(UI,msg,x,y,size,col,align,outline,edge,0,limit)

func head(msg:String,x:float,y:float,size:int,col:Color=INK,align:float=0.0,outline:int=0,edge:Color=INK,weight:int=1,limit:float=0.0):
	_text(TITLE,msg,x,y,size,col,align,outline,edge,weight,limit)

func hit(x:float,y:float,w:float,h:float,cmd:String,n:int=0):
	targets.append([Rect2(x,y,w,h),cmd,n])

func hot(cmd:String,n:int=0) -> bool:
	return g.hover==[cmd,n]

func arrows(x:float,y:float,dir:int,col:Color,size:float=12):
	var d:float=size*dir
	quad([x-d*0.53,y-size,x+d*0.57,y,x-d*0.53,y+size,x-d*0.8,y+size,x+d*0.1,y,x-d*0.8,y-size],col)

func keycap(label:String,x:float,y:float,w:float=38,h:float=35,bg:Color=PAPER,fg:Color=INK):
	var r:=Rect2(x,y-h*0.5,w,h)
	g.draw_rect(r,bg)
	box(x,y+h*0.5-4,w,4,Color(fg,0.24))
	txt(label,x+w*0.5,y-2,roundi(h*0.56),fg,0.5,0,INK,w-6)

func pad_hint(btn:String,title:String,x:float,y:float,bg:Color=PAPER,fg:Color=INK,size:int=21) -> float:
	var w:=maxf(34,text_width(btn,18)+16)
	keycap(btn,x,y,w,32,bg,fg)
	txt(title,x+w+10,y-1,size,bg)
	return x+w+10+text_width(title,size)+32

func portrait(c:int,x:float,y:float,z:float,flip:int=1,a:String="idle",t:int=0,options:Dictionary={},turn:float=0.0):
	rig.show(g,c,matrix*Puppet.trans(x,y,turn,z*flip,z),a,t,now,options)
	g.draw_set_transform_matrix(matrix)

func cap(label:String,x:float,y:float,w:float,bg:Color,fg:Color=INK,h:float=40.0):
	slant(x-5,y-h*0.5,w,h,bg,10)
	txt(label,x+w*0.5,y-1,roundi(h*0.54),fg,0.5,0,INK,w-14)

func button(msg:String,x:float,y:float,w:float,h:float,selected:bool,cmd:String,n:int=0,point:bool=true):
	var shade:=GOLD if selected else Color("36304e")
	if selected: slant(x+3,y+6,w,h,RED)
	slant(x,y,w,h,shade)
	if point and selected:
		quad([x+15,y+h*0.5-10,x+28,y+h*0.5,x+15,y+h*0.5+10],INK)
	head(msg,x+w*0.5+5,y+h*0.5-1,roundi(h*0.52),INK if selected else PAPER,0.5,0,INK,1,w-41)
	hit(x,y,w+10,h,cmd,n)

func back_button(label:String="返回"):
	var bg:=GOLD if hot("back") else PAPER
	slant(1395,34,143,47,bg,12)
	arrows(1424,57,-1,INK,10)
	txt(label,1484,56,23,INK,0.5,0,INK,90)
	hit(1395,29,160,58,"back")

func banner(name:String,sub:String,icon_back:bool=true):
	slant(-36,20,490,77,RED,28)
	slant(-36,11,488,77,INK,28)
	head(name,48,47,52,PAPER,0,0,INK,2)
	txt(sub,277,53,21,GOLD,0,0,INK,166)
	if icon_back: back_button()

func setting_row(label:String,value:String,y:float,n:int):
	var sel:bool=g.cursor==n
	slant(512,y-28,564,57,GOLD if sel else Color("36304e"))
	txt(label,551,y,25,INK if sel else PAPER)
	txt(value,962,y,24,INK if sel else GOLD,0.5)
	for i in [-1,1]:
		var x:int=963+i*82
		arrows(x,y,i,INK if sel else PAPER,10)
	hit(512,y-29,570,58,"pref",n)
	hit(848,y-29,62,58,"minus",n)
	hit(1013,y-29,62,58,"plus",n)

func tipbar():
	if g.status_time>0:
		var w:=maxf(270,text_width(g.status,23)+68)
		slant(800-w/2,771,w,55,DEEP,13)
		txt(g.status,806,798,23,GOLD,0.5)
