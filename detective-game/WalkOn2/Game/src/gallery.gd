extends RefCounted
## Virtual image slots borrow a rectangle of a sheet until the author supplies
## an individual picture. Only an override is added to the public art.json.
const NAMES={
	"dusk":"封面", "cover":"雨棚里的电影海报", "lobby":"旅店前台", "wardrobe":"服装间",
	"cut":"剪片房", "meal":"饭堂", "pier":"码头", "sound":"录音间", "rain":"片场雨棚",
	"table":"二〇三的房间", "wood":"桌面", "line":"接电话", "third":"三个人的电话",
	"hem":"镜子里的手", "through":"隔墙的抽屉", "lunchtin":"半个鸡蛋", "dream":"问自己",
	"everyone":"剧组合影", "together":"靠窗吃饭", "wake":"站在船上", "evidence":"两段片子",
	"people":"同事的头像拼图", "quiet":"同事的另一组表情", "her":"小祝和祝好的头像拼图",
	"crew":"同事的站姿拼图", "sitting":"同事的坐姿拼图", "things":"桌上的道具拼图",
	"rig":"小祝的走路部件", "coat":"祝好的走路部件", "turn":"转身的六个姿势"
}
const THINGS=["饭盒和鸡蛋","打包的盒饭","打开的盒饭","胶片","房间钥匙","橘子","红裙子","高跟鞋","签到簿"]
var catalog={}
var slots={}
var g

func add(id,title,art,box,group):
	slots[id]={"name":title,"sheet":art,"area":box,"group":group}

func index(owner):
	g=owner
	catalog.clear()
	slots.clear()
	for who in g.cast:
		var person=g.cast[who]
		if not person.has("face"):continue
		for mood in 3:
			var which=person.face
			var idx=int(person.slot)
			if which=="her":idx+=mood
			elif mood>0 and person.has("alt"):which=person.alt
			add("pic."+who+"."+str(mood),person.name+"  表情 "+str(mood+1),which,g.grid_rect(which,idx),"头像")
	for who in g.cast:
		var person=g.cast[who]
		if not person.has("face") or person.face=="her":continue
		var idx=int(person.slot)
		add("body."+who,person.name+"  站在片场","crew",g.grid_rect("crew",idx,3,2,1.),"人物")
		add("seat."+who,person.name+"  坐在桌边","sitting",g.grid_rect("sitting",idx,3,2,2.),"人物")
	for k in g.art_steps.things.size():
		var title=THINGS[k] if k<THINGS.size() else str(k)
		add("item."+str(k),title,"things",g.rect_array(g.art_steps.things[k]),"道具")
	for n in g.book.data.art:
		if not slots.has(n):catalog[n]={"name":NAMES.get(n,n),"group":"大图"}
	for k in slots:catalog[k]=slots[k]
	return catalog.keys()

func find(id):
	return id+" "+catalog[id].name+" "+catalog[id].group+" "+g.book.data.art.get(id,"")

func preview(id,rect,replacement):
	var single=slots.has(id)
	var rec=catalog[id]
	var borrowed=single and not g.book.data.art.has(id)
	var t=replacement if replacement else g.pic(rec.sheet if borrowed else id)
	if not t:return
	var source=rec.area if borrowed and not replacement else g.area(t)
	var s=source.size
	var factor=minf(rect.size.x/s.x,rect.size.y/s.y)
	var frame=Rect2(rect.get_center()-s*factor*.5,s*factor)
	if single:g.slab(rect,Color("d6c5d0"))
	g.draw_texture_rect_region(t,frame,source)
	g.spot_title("%d × %d"%[s.x,s.y],Rect2(75,682,205,44),g.INK,g.GOLD)
	if single:g.spot_title("取自拼图" if borrowed and not replacement else "独立图片",Rect2(738,682,220,44),g.PAPER,g.INK,22)

func help(id):
	if slots.has(id):
		return "这里能单独更换这一张。清空文件名再保存，就能用回原来的拼图。站姿和道具适合用透明底的图片。"
	if id in ["people","her","crew","rig","coat","sitting","things","quiet","evidence","turn"]:
		return "换整张拼图时请保持原来的布局和尺寸。只想换一个人，可以点下面的「头像」或「人物」。"
	return "原图会保留。宽高比不合适时，游戏会裁掉部分边缘。支持 PNG、JPG、WebP。"
