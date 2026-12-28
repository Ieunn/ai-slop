extends RefCounted
## Replay each distinct layout reached by the narrative tests through the
## real speech/choice painter. Measurements come from the production font.
var sheets=[]
var catalog={}
var read_index=0
var page=""
var running=false
var low=200
var large_low=200
var misses=[]
var count=0
var letters=0
var widest=0
var low_at=""
var smallest=""
var histogram={}
var ends={}
var g
var over=false

func collect(source):
	var v=source
	if not v.dialog():return
	var key=v.segment+"~"+str(v.line_no)+"~"+v.vignette+"~"+v.say.get("text","")+"~"+str(v.table_mode)+str(v.picks)
	if catalog.has(key):return
	catalog[key]=true
	var bubble={}
	if v.table_mode:
		var guests=v.active_members()
		if not guests.is_empty():
			var p=v.nav.places[str(guests.size())]
			for j in guests.size():bubble[guests[j]]=Vector2(p[j][0],p[j][1]-11.-p[j][2]*.57)
	sheets.append([v.segment,v.picks.duplicate(true),v.say.duplicate(true),v.vignette,v.table_mode,bubble,v.has("mirror")])

func measure(s,px,r,h):
	if not running:return
	count+=1
	letters+=s.length()
	if px<low:
		low=px
		low_at=page
	if g.opt.font==1 and px<large_low:
		large_low=px
		smallest=page
	histogram[px]=histogram.get(px,0)+1
	if h>r.size.y+1. or not g.FULL.encloses(r) or px<18:
		misses.append([page,px,r,h,s])

func paint(source):
	if read_index>=sheets.size()*2 or not running:return
	g=source
	g.type_check=self
	# A few sheets per presented frame. Skip scene art and sound.
	for turns in 9:
		if read_index>=sheets.size()*2:break
		var d=sheets[read_index/2]
		g.opt.font=read_index%2
		g.segment=d[0]
		g.picks=d[1]
		g.say=d[2]
		g.vignette=d[3]
		g.table_mode=d[4]
		g.meet_zone=d[5]
		g.flags.mirror=d[6]
		g.hot=[]
		g.safe_ink=[]
		page=g.segment+"."+str(g.say.get("index",""))+"  "+g.vignette
		g.draw_chat()
		var choices=g.picks.size()
		widest=maxi(choices,widest)
		for j in g.safe_ink.size():
			var a=g.safe_ink[j][1]
			if not g.FULL.encloses(a):misses.append([page,"outside",a])
			if choices>0 and g.safe_ink[j][0] in ["speech","caption"]:
				var first=g.hot.filter(func(e):return e[0]=="pick:0")
				if first.size()>0 and a.intersects(first[0][1]):misses.append([page,"choice",a,first[0][1]])
			for next in range(j+1,g.safe_ink.size()):
				if a.intersects(g.safe_ink[next][1]):misses.append([page,"overlap",a,g.safe_ink[next]])
		read_index+=1
	g.type_check=null
	if read_index>=sheets.size()*2:running=false

func finish():
	print("TYPESET ",sheets.size()," compositions x 2 sizes / ",count," blocks / ",letters," characters / up to ",widest," choices / ",misses.size()," layout problems")
	print("SMALLEST ",low," ",low_at,"  large type ",large_low," ",smallest)
	print("HISTOGRAM ",histogram)
	for m in misses.slice(0,10):print("TYPE CHECK ",m)
	return misses.is_empty()
