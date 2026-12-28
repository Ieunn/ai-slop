extends Node2D
## The stage, print space, buttons and page editor use the same 1600 x 900 sheet.
const Edition=preload("res://src/book.gd")
const FULL=Rect2(0,0,1600,900)
const WIN=Vector2(1600.,900.)
const MIDDLE=Vector2(800.,450.)
const ZERO=Vector2.ZERO
const WHITE=Color.WHITE
const CLEAR=Color(1.,1.,1.,0.)
var INK=Color("110e23")
var PAPER=Color("fffdf4")
var BLUE=Color("4434e7")
var RED=Color("f4055a")
var PINK=Color("ff9dc6")
var GOLD=Color("ffdc37")
var MINT=Color("a3f7e1")
var SMOKE=Color("cdc9ed")
var NIGHT=Color("262148")
var book
var fonts=[]
var wt={}
var paragraphs={}
var hot=[]
var focus=""
var mouse=Vector2(-20,-20)
var over=""
var finger=false
var tick=.0
var frame_nr=0
var active_page=""
var file_screen=""
var platform=""
var sets={}
var nav={}
var cast={}
var guide={}
var clues={}
var art_steps={}
var cfg={}
var letters={}
var rigs={}
var words={}
var score={}
var opt={"help":1,"motion":0,"font":0,"music":6,"sound":8,"full":0,"auto":0,"speed":1}
var report=[]
var type_check
var edit_file=""
var ui_touched=false
var press_id=""
var press_point=ZERO
var stretch=.0
var dev_mode=false
var release_test=false
var closed=false
var own
var drawer_active=false

func prepare_pen():
	var f=load("res://fonts/Text.ttf") as FontFile
	f.hinting=TextServer.HINTING_LIGHT
	f.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.multichannel_signed_distance_field=false
	for w in [560,920,735,430]:
		var font=FontVariation.new()
		font.base_font=f
		font.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):w}
		fonts.append(font)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	RenderingServer.set_default_clear_color(INK)

func bind_issue(b):
	book=b
	var d=b.data
	sets=d.rooms
	cast=d.crew
	guide=d.guide
	clues=d.evidence
	art_steps=d.shots
	nav=d.roundtable
	cfg=d.settings
	letters=d.letters
	rigs=d.dolls
	words=d.ui
	score=d.sound
	for k in ["INK","PAPER","BLUE","RED","PINK","GOLD","MINT","SMOKE","NIGHT"]:
		if cfg.colors.has(k):set(k,Color.from_string(cfg.colors[k],get(k)))
	wt.clear()
	paragraphs.clear()

func key_text(s):
	if not s.contains("{") or cfg.is_empty():return s
	for k in cfg.keys:
		var token="{"+k+"}"
		if s.contains(token):
			var text=cfg.keys[k][0]
			s=s.replace(token,"Esc" if text=="Escape" else text)
	return s

func ui(key):
	return words.get(key,key)

func tint(s):
	if s is Color:return s
	if s in ["INK","PAPER","BLUE","RED","PINK","GOLD","MINT","SMOKE","NIGHT"]:return get(s)
	return Color.from_string(str(s),PAPER)

func rgb(c,a):
	return Color(c,clampf(a,0.,1.))

func pic(which):
	return book.picture(which)

func state(p=ZERO,a=.0,sc=Vector2.ONE,lean=0.):
	if lean!=0.:
		var m=Transform2D(a,sc,0.,p)
		m.y-=m.x*lean
		draw_set_transform_matrix(m)
	else:draw_set_transform(p,a,sc)

func area(img):
	return Rect2(Vector2.ZERO,img.get_size())

func panel(corners,color=INK,outline=null,weight=4.):
	var pts=PackedVector2Array(corners)
	if pts.size()<3:return
	draw_colored_polygon(pts,color)
	if outline!=null and weight>0:
		pts.append(pts[0])
		draw_polyline(pts,outline,weight,true)

func slab(r,c=INK,outline=null,weight=3.,tilt=0.):
	if tilt==0.:
		draw_rect(r,c)
		if outline!=null:draw_rect(r,outline,false,weight,true)
		return
	panel([r.position+Vector2(tilt,0),Vector2(r.end.x,r.position.y),r.end-Vector2(tilt,0),Vector2(r.position.x,r.end.y)],c,outline,weight)

func rule(a,b,c=INK,w=3.):
	draw_line(a,b,c,w,true)

func dot(p,r,c=INK):
	draw_circle(p,r,c,true,-1.,true)

func hoop(p,r,c=INK,w=3.):
	draw_arc(p,r,0,TAU,48,c,w,true)

func oval_points(r,bulb=2.38,steps=60):
	var pts=PackedVector2Array()
	var c=r.get_center()
	for i in steps:
		var a=TAU*i/steps
		var x=cos(a)
		var y=sin(a)
		pts.append(c+Vector2(signf(x)*pow(absf(x),2./bulb),signf(y)*pow(absf(y),2./bulb))*r.size*.5)
	return pts

func oval(r,c,outline=null,w=4.,bulb=2.38):
	panel(oval_points(r,bulb),c,outline,w)

func spot(cx,cy,rx,ry,c):
	oval(Rect2(cx-rx,cy-ry,rx*2.,ry*2.),c,null,0.,2.)

func ball(r,tail,fill=PAPER,stroke=INK,w=5.,bulb=3.):
	# A single white contour, with the tail pointing to the current speaker.
	var pts=oval_points(r,bulb,84)
	if tail!=null and not r.has_point(tail):
		var corner=r.get_center()
		var u=((tail-corner)/r.size).normalized()
		var best=-2.
		var closest=0
		for i in pts.size():
			var n=u.dot(((pts[i]-corner)/r.size).normalized())
			if n>best:best=n;closest=i
		var wide=1
		var next=PackedVector2Array()
		next.append(tail)
		for j in range(wide,pts.size()-wide+1):next.append(pts[(closest+j)%pts.size()])
		pts=next
	panel(pts,fill,stroke,w)

func fit_frame(src:Rect2,dim:Vector2,anchor=Vector2(.5,.5)):
	var factor=minf(src.size.x/dim.x,src.size.y/dim.y)
	var wh=dim*factor
	return Rect2(src.position+(src.size-wh)*anchor,wh)

func art(id,r,alpha=1.,src=Rect2(),c=WHITE,crop=true):
	if r.size.x<=0 or r.size.y<=0 or alpha<=.001:return
	var t=pic(id)
	if t==null:return
	if src==Rect2():src=area(t)
	if crop:src=fit_frame(src,r.size)
	draw_texture_rect_region(t,r,src,rgb(c,c.a*alpha))

func cutout(id,points,dest,src=Rect2(),c=WHITE,anchor=Vector2(.5,.5)):
	var tex=pic(id)
	if tex==null:return
	if src==Rect2():src=area(tex)
	src=fit_frame(src,dest.size,anchor)
	var coords=PackedVector2Array()
	var cols=PackedColorArray()
	for p in points:
		coords.append((src.position+((p-dest.position)/dest.size)*src.size)/tex.get_size())
		cols.append(c)
	draw_polygon(PackedVector2Array(points),cols,coords,tex)

func wedge(id,r,skew=32.,src=Rect2(),c=WHITE,edge=INK,w=4.,anchor=Vector2(.5,.5)):
	var p0=r.position
	var p1=r.end
	var pts=[Vector2(p0.x+maxf(skew,0.),p0.y),Vector2(p1.x+minf(0.,skew),p0.y),Vector2(p1.x-maxf(skew,.0),p1.y),Vector2(p0.x-minf(skew,.0),p1.y)]
	cutout(id,pts,r,src,c,anchor)
	if w>0:
		pts.append(pts[0])
		draw_polyline(PackedVector2Array(pts),edge,w,true)

func grid_rect(id,n,col=3,row=2,margin=3.):
	var tex=pic(id)
	if tex==null:return Rect2()
	var wh=tex.get_size()/Vector2(col,row)
	return Rect2(wh*Vector2(n%col,int(n/col)),wh).grow(-margin)

func port(n,r,skew=18.,mood=0,edge=INK,w=4.,alpha=1.):
	if not cast.has(n):return
	var row=cast[n]
	if not row.has("face"):return
	var id=row.face
	var i=int(row.slot)+mood if id=="her" else int(row.slot)
	if mood>0 and row.has("alt"):
		id=row.alt
		i=int(row.slot)
	var source=grid_rect(id,i)
	var key="pic."+n+"."+str(mood)
	if book.data.art.has(key):
		id=key
		source=Rect2()
	wedge(id,r,skew,source,rgb(WHITE,alpha),edge,w,Vector2(.5,.37))

func text_w(s,px=25,style=0):
	s=key_text(s)
	var k1=str(style)+"."+str(px)+"."+s
	if wt.has(k1):return wt[k1]
	var length=fonts[style].get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if wt.size()>14000:wt.clear()
	wt[k1]=length
	return length

func label(t,x,y,px=24,c=PAPER,ft=0,align=.0,max_span=.0,border=0,outline=INK):
	if t.is_empty():return
	t=key_text(t)
	var w=text_w(t,px,ft)
	if w>max_span and max_span>0:
		px=maxi(11,floori(px*max_span/w))
		w=text_w(t,px,ft)
	var p=Vector2(roundf(x-w*align),roundf(y))
	if border>0:draw_string_outline(fonts[ft],p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,border,outline)
	draw_string(fonts[ft],p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func print_slant(t,x,y,px,fg=PAPER,align=.0,angle=.0,lean=.13,outline=0,ed=INK,maxspan=.0,scale_y=1.):
	var span=text_w(t,px,1)
	var squeeze=minf(1.,maxspan/span) if maxspan>0 and span>.0 else 1.
	state(Vector2(x,y),angle,Vector2(squeeze,scale_y),lean)
	label(t,0.,0.,px,fg,1,align,0.,outline,ed)
	state()

func lines_of(txt,span,px,ft=0):
	txt=key_text(txt)
	var key=str(int(span))+"/"+str(px)+"/"+str(ft)+"/"+txt
	if paragraphs.has(key):return paragraphs[key]
	var rows=[]
	var a=""
	var w=.0
	var closing="，。？！：；》」”）、…〕】～』,.?!%—"
	var opening="“（《「『【"
	for ch in txt:
		if ch=="\n":
			rows.append(a)
			a=""
			w=.0
			continue
		var cw=text_w(ch,px,ft)
		var bound=span-((px+2) if opening.contains(ch) else 0.)
		if w+cw>bound and not a.is_empty() and not closing.contains(ch):
			if a[-1] in opening and a.length()>1:
				rows.append(a.left(-1))
				a=a[-1]
			else:
				rows.append(a)
				a=""
			w=text_w(a,px,ft)
		a+=ch
		w+=cw
	if a!="":rows.append(a)
	if paragraphs.size()>2600:paragraphs.clear()
	paragraphs[key]=rows
	return rows

func block(s,r,px=25,c=INK,ft=0,inter=1.42,cent=false,vert=false):
	if s=="":return 0.
	var l=lines_of(s,r.size.x,px,ft)
	while r.size.y>0 and (l.size()-1)*px*inter+px*1.1>r.size.y and px>14:
		px-=1
		l=lines_of(s,r.size.x,px,ft)
	var h=(l.size()-1)*px*inter+px*1.1
	if type_check!=null:type_check.measure(s,px,r,h)
	var y=r.position.y+px*.92+(maxf(.0,r.size.y-h)*.5 if vert else 0.)
	for z in l:
		label(z,r.get_center().x if cent else r.position.x,y,px,c,ft,.5 if cent else 0.,r.size.x+px*.63)
		y+=px*inter
	return h

func zone(id,r,keyboard=true,desc=""):
	hot.append([id,r,keyboard,desc])
	return (id==focus and focus!="") or (r.has_point(mouse) and not drawer_active)

func hit(at):
	for i in range(hot.size()-1,-1,-1):
		if hot[i][1].has_point(at):return hot[i][0]
	return ""

func key_button(id,title,r,fill=GOLD,px=25,with_edge=true,cut=11.,on_hover=RED,ink=INK):
	var f=zone(id,r)
	var shade=on_hover if f else fill
	var foreground=WHITE if f else ink
	var p=r
	if f:p.position.y-=2.
	if with_edge:
		slab(Rect2(p.position+Vector2(4,5),p.size),INK,null,0.,cut)
	slab(p,shade,INK if with_edge else null,3.0,cut)
	label(title,p.get_center().x,p.get_center().y+px*.35,px,foreground,1,.5,p.size.x-maxf(14,cut+14))
	return f

func word_button(id,t,r,px=23,fg=PAPER,color=GOLD,align=.5):
	var q=zone(id,r)
	var x=r.position.x+r.size.x*align
	var y=r.get_center().y+px*.34
	if q:
		var w=minf(text_w(t,px,1),r.size.x)
		rule(Vector2(x-align*w,y+8),Vector2(x+(1.-align)*w,y+5),color,4.)
	label(t,x,y,px,color if q else fg,1,align,r.size.x)
	return q

func spot_title(t,r,fg=INK,bg=GOLD,px=23):
	slab(r,bg,INK,2.,11.)
	label(t,r.get_center().x,r.get_center().y+px*.35,px,fg,1,.5,r.size.x-24.)

func mark_arrow(p,sz=22.,dir=1.,c=INK):
	var scale_v=Vector2(sz*dir,sz)
	var pts=[]
	for v in [Vector2(-.91,-.15),Vector2(.18,-.15),Vector2(.02,-.56),Vector2(.98,.0),Vector2(.02,.56),Vector2(.19,.15),Vector2(-.98,.15)]:
		pts.append(p+scale_v*v)
	panel(pts,c)

func tick_mark(p,col=RED,sc=1.):
	panel([p+Vector2(-15,0)*sc,p+Vector2(-9,-3)*sc,p+Vector2(-2,4)*sc,p+Vector2(19,-15)*sc,p+Vector2(4,11)*sc,p+Vector2(-2,14)*sc],col)

func hatch(p,wh,step,c):
	var n=int(wh.x/step)
	if n<=0:return
	for y in range(int(wh.y/step)):
		for x in n:
			var pos0=p+Vector2(x+(y%2)*.5,y)*step
			dot(pos0,maxf(.7,(1.-float(x)/n)*step*.35),c)

func point_array(a):
	return Vector2(float(a[0]),float(a[1]))

func rect_array(a):
	return Rect2(float(a[0]),float(a[1]),float(a[2]),float(a[3]))
