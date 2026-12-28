extends "res://src/ink.gd"
## Articulated paper actors. The hip is solved from travel. A planted foot
## moves back by exactly the world displacement. The swing leg bends at the
## knee, with separate heel lift and toe roll. All limbs are original ink.
var doll_id="rig"
var root_matrix=Transform2D.IDENTITY
var body_tone=WHITE
var clip_box=Rect2()
var drawing_parts={}
var bone_data={}
var paper_image=null
var joints={}
var use_pins=false

func build_dolls():
	drawing_parts.clear()
	for set_name in ["rig","coat"]:
		var elements={}
		for k in rigs[set_name]:
			var a=rigs[set_name][k]
			var origin=point_array(a[1])
			var src=rect_array(a[0])
			var bone=a[2] is Array
			var base=point_array(a[2])-origin if bone else Vector2.DOWN
			var m=Vector2(a[3],1.0/base.length()) if bone else Vector2(a[2],a[3])
			elements[k]={"src":src,"box":Rect2(src.position-origin,src.size),"radians":base.angle(),"factor":m}
			if rigs.get("masks",{}).has(k):
				var pts=PackedVector2Array()
				var uv=PackedVector2Array()
				for point in rigs.masks[k]:
					var q=point_array(point)
					pts.append(q-origin)
					uv.append(q/pic(set_name).get_size())
				elements[k].poly=pts
				elements[k].uv=uv
		drawing_parts[set_name]=elements

func limb(n,pos:Vector2,end=null,angle=0.,modulation=WHITE):
	var item=bone_data[n]
	var scales=item.factor
	if end!=null:
		var delta=end-pos
		var a=delta.length()*scales.y
		# Rotate each physical cutout as a unit; the chosen pivot spacing
		# and bone lengths are constant throughout a stride.
		scales=Vector2(scales.x,a)
		angle=delta.angle()-Vector2(cos(item.radians)*scales.x,sin(item.radians)*scales.y).angle()
	var mat=root_matrix*Transform2D(angle,scales,0.,pos)
	var tone=body_tone*modulation
	if item.has("poly") and clip_box==Rect2():
		draw_set_transform_matrix(mat)
		draw_polygon(item.poly,PackedColorArray([tone]),item.uv,paper_image)
	elif clip_box==Rect2():
		draw_set_transform_matrix(mat)
		draw_texture_rect_region(paper_image,item.box,item.src,tone)
	else:
		var r=item.box
		var pts=PackedVector2Array([mat*r.position,mat*Vector2(r.end.x,r.position.y),mat*r.end,mat*Vector2(r.position.x,r.end.y)])
		var bb=Rect2(pts[0],ZERO)
		for p in pts:bb=bb.expand(p)
		if not bb.intersects(clip_box):return
		if clip_box.encloses(bb):
			draw_set_transform_matrix(mat)
			draw_texture_rect_region(paper_image,item.box,item.src,tone)
		else:
			state()
			var br=clip_box
			var spans=Geometry2D.intersect_polygons(pts,PackedVector2Array([br.position,Vector2(br.end.x,br.position.y),br.end,Vector2(br.position.x,br.end.y)]))
			var inv=mat.affine_inverse()
			for group in spans:
				if group.size()<3 or Geometry2D.triangulate_polygon(group).size()<3:continue
				var rgb0=PackedColorArray()
				var uv=PackedVector2Array()
				for p0 in group:
					uv.append((inv*p0-r.position+item.src.position)/paper_image.get_size())
					rgb0.append(tone)
				draw_polygon(group,rgb0,uv,paper_image)
	if use_pins:joints[n]=root_matrix*pos

func foot_path(q,move,side,raise):
	var stride=rigs.step*2.
	var yaw=.0
	var ankle=rigs.ankle
	var x=.0
	var lift=.0
	var contact=.54
	if q<contact:
		var u=q/contact
		x=(.5-u)*stride*contact
		var toe=smoothstep(.68,1.,u)
		var heel=1.-smoothstep(.0,.255,u)
		yaw=.45*toe-.19*heel
		lift=13.*toe+2.8*heel
		x+=1.8*toe
	else:
		var t=(q-contact)/(1.-contact)
		var t2=t*t
		var t3=t2*t
		# Cubic swing matches the stance velocity at both ends.
		x=(t3*2.-3.*t2+1.)*(-.5*stride*contact+1.8)+(3.*t2-2.*t3)*.5*stride*contact-(2.*t3-3.*t2+t)*stride*(1.-contact)
		lift=lerpf(13.,2.8,t)+(14.5+raise*8.)*sin(t*PI)
		yaw=lerpf(.45,-.19,smoothstep(.2,.9,t))+.21*sin(PI*t*2.)
	return [Vector2(lerpf(-14.*side,x,move),-ankle-lift*move),yaw*move]

func bend_leg(pelvis,phase,blend,side,swift,tone):
	var hip=pelvis+Vector2(-side*1.5,0)
	var m=foot_path(phase,blend,side,swift)
	var ankle=m[0]
	var radial=ankle-hip
	var u=radial.normalized()
	var d=clampf(radial.length(),1.,rigs.thigh+rigs.shin-.05)
	ankle=hip+u*d
	var along=(d*d+rigs.thigh*rigs.thigh-rigs.shin*rigs.shin)/(2.*d)
	var k=hip+u*along+Vector2(u.y,-u.x)*sqrt(maxf(0.,rigs.thigh*rigs.thigh-along*along))
	limb("shoe",ankle,null,m[1],tone)
	limb("shin",k,ankle,0.,tone)
	limb("thigh",hip,k,0.,tone)
	return ankle

func arm(p,phase,mix0,side,swift,act,tone):
	var tilt=cos(TAU*(phase-.018))
	var a=.088+side*.056+tilt*mix0*rigs.arm_swing
	var elbow=a-.13-.23*mix0*(1.+swift*.8)
	if act=="reach" and side>.0:
		a=-.38
		elbow=-1.67
	if act=="think" and side>.0:
		a=-.05
		elbow=-2.48
	var mid=p+Vector2(0,45).rotated(a)
	var hand=mid+Vector2(0,43).rotated(elbow)
	limb("upper",p,mid,0.,tone)
	limb("lower",mid,hand,0.,tone)

func actor(who,floor_at,dir=1,h=1.,cyc=.28,motion=.0,clock0=.0,act="",dye=WHITE,speed=.0,mask=Rect2(),flipped=false,glance=.0):
	if dye.a<.002:return
	doll_id=who
	bone_data=drawing_parts[who]
	paper_image=pic(who)
	if paper_image==null:return
	var root_scale=Vector2(float(dir),-1. if flipped else 1.)*h*rigs.scale
	root_matrix=Transform2D(0.,root_scale,0.,floor_at+Vector2(0,rigs.offset))
	body_tone=dye
	clip_box=mask
	var t=fposmod(cyc,1.)
	var back=fposmod(t+.5,1.)
	var m=clampf(motion,0.,1.)
	var breathe=sin(clock0*2.72)*.79+sin(clock0*1.68)*.42
	var wave=cos(TAU*2.*(t-.056))
	var shift=Vector2(-cos(TAU*t)*1.45*m,-174.4+(3.05+wave*rigs.bob)*m+.4*breathe)
	var bend=.024+sin(clock0*1.45)*.005+m*(.052+speed*.067)+.015*sin(TAU*t)
	var pivot=shift+Vector2(0,-17.+breathe*.27)
	var shoulder=pivot+Vector2(-4.,-61.+breathe*.39).rotated(bend)
	var chin=pivot+Vector2(2.0,-73.+breathe+m*.72*sin(4.*PI*t-.91)).rotated(bend)
	var nod=-.018+breathe*.017+glance+m*.026*sin(4.*PI*t-1.12)
	if act=="reach":bend+=.084;chin.x+=6.;nod+=.13
	if act=="think":nod+=.12
	if act=="phone":nod-=.076
	var dark=Color(.57,.54,.72)
	var fb=bend_leg(shift,back,m,-1.,speed,dark)
	arm(shoulder+Vector2(8,2),back,m,-1.,speed,act,dark)
	limb("waist",shift-Vector2(1.,3.),null,bend*.35)
	var ff=bend_leg(shift,t,m,1.,speed,WHITE)
	limb("body",pivot,null,bend)
	limb("head",chin,null,nod)
	if act=="phone":
		limb("call",shoulder+Vector2(-14.,7.),null,-.09)
	else:
		arm(shoulder-Vector2(4.,.0),t,m,1.,speed,act,WHITE)
	state()
	if use_pins:
		for p in joints.values():dot(p,3.,RED)
		dot(root_matrix*ff,4.,GOLD)
		dot(root_matrix*fb,4.,BLUE)
	clip_box=Rect2()


# Three purpose-drawn passing poses for each outfit. The pivots lie on the
# planted sole. No camera motion and no stretching between painted poses.
func pivot_pose(which,at,from_dir,t,scale_v=1.,amount=1.):
	var v=rigs.turn
	var j=clampi(floori(t*3.),0,2)
	if from_dir<0:j=2-j
	if which=="coat":j+=3
	var row=v.boxes[j]
	var src=rect_array(row)
	var s=scale_v*rigs.scale*v.height/maxf(1.,row[5]-src.position.y-9.)
	var c=Vector2(row[4],row[5])
	var rect=Rect2(at+(src.position-c)*s,src.size*s)
	art("turn",rect,amount,src,WHITE,false)
