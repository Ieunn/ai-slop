extends RefCounted
## This is an offline editor for the external Book. It never evaluates code.
const Reader=preload("res://src/book.gd")
const PIX=Rect2(66,211,928,522)
const MODES=["对白","图片","互动位置","引导","界面","场内文字"]
const CopyDesk=preload("res://src/copydesk.gd")
var copy_jump=""
var gallery=preload("res://src/gallery.gd").new()
const PARTS={"aim":"左上的问题","todo":"眼下的事","short":"物品上的标签","help":"便签里的一段提示","done":"笔记里的进展"}
var g
var field
var search
var page=0
var row=0
var area_no=0
var kind=0
var order=[]
var items=[]
var old=""
var moved=false
var tray={}
var capture=""
var note=""
var hint=""
var picture_id=""
var replacement
var permit=false
var confirm=false
var quit_requested=false
var stamp=""
var file=""
var pick_img
var deferrals=-1

func _init(owner):
	g=owner
	field=TextEdit.new()
	field.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	field.scroll_fit_content_height=false
	field.selecting_enabled=true
	field.context_menu_enabled=true
	search=LineEdit.new()
	search.placeholder_text="找一句话、一个人或一个文件名"
	search.clear_button_enabled=true
	search.text_submitted.connect(func(_s): command("find"))
	for c in [field,search]:
		g.add_child(c)
		c.hide()
		c.add_theme_font_override("font",g.fonts[0])
		c.add_theme_font_size_override("font_size",24 if c==field else 22)
		for k in ["font_color","font_selected_color","caret_color","font_placeholder_color","selection_color"]:
			c.add_theme_color_override(k,g.WHITE if k=="font_selected_color" else g.BLUE if k=="selection_color" else Color("746e86") if k=="font_placeholder_color" else g.INK)
		for k in ["normal","focus"]:
			var skin=StyleBoxFlat.new()
			skin.bg_color=g.PAPER
			skin.border_color=g.GOLD if k=="focus" else g.INK
			skin.set_border_width_all(4)
			skin.set_content_margin_all(11.)
			c.add_theme_stylebox_override(k,skin)
	pick_img=FileDialog.new()
	pick_img.title="选一张本机图片，会复制到当前游戏的 Book/art 里"
	pick_img.use_native_dialog=true
	pick_img.access=FileDialog.ACCESS_FILESYSTEM
	pick_img.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	pick_img.filters=PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp ; 图片"])
	pick_img.file_selected.connect(pic_import)
	g.add_child(pick_img)

func open():
	quit_requested=false
	g.editor_on=true
	g.empty_input()
	g.arrow_keys.clear()
	g.finger=false
	search.position=Vector2(64,116)
	search.size=Vector2(479,56)
	search.text=""
	field.show()
	search.show()
	page=0
	copy_jump=""
	area_no=maxi(0,g.sets.keys().find(g.room))
	kind=0
	var jump="phone"
	var idx=-1
	var image_id="dusk" if g.mode=="home" else g.sets[g.room].art
	if g.mode=="play":
		if not g.say.is_empty():
			jump=g.say.block;idx=g.say.index
		elif not g.picks.is_empty():
			jump=g.segment;idx=g.picks[0].at
		elif g.dialog():jump=g.segment
		elif g.act!="" or g.table_mode:
			page=5
			copy_jump=g.act if g.act!="" else "table"
		else:page=3
		if g.vignette!="":image_id=g.vignette
		elif g.act=="film":image_id=g.art_steps.film.art
		elif g.table_mode:image_id="table"
	if g.mode=="end":
		page=5
		copy_jump="end"
	elif g.pane in ["map","tips","notes"]:
		page=5
		copy_jump="notes" if g.pane=="notes" else "map"
	picture_id=image_id
	hint=jump
	refill()
	if page==0:
		for i in items.size():
			if items[i].block==jump and (idx==-1 or items[i].idx==idx):
				row=i
				break
	display()
	note="修改后按 Ctrl + S 保存，F10 返回。"

func close(discard=false):
	if dirty() and not discard:
		confirm=true
		search.release_focus()
		field.release_focus()
		field.hide();search.hide()
		return
	field.hide();search.hide()
	search.release_focus()
	field.release_focus()
	replacement=null
	capture=""
	confirm=false
	g.editor_on=false
	g.alert_time=0
	g.empty_input()
	g.finger=false
	if quit_requested:
		quit_requested=false
		g.call_deferred("exit_game")

func writing():
	return field.has_focus() or search.has_focus()

func current():
	return items[row]

func site():
	return g.sets.keys()[area_no]

func original():
	if page==2:return g.sets[site()].spots[row]
	return {}

func dirty():
	return moved or field.text!=old

func short_label(key):
	return "我的回答" if key==">" else key.trim_suffix("2").trim_suffix("3")

func refill():
	var selected=hint
	row=0
	items=[]
	match page:
		0:
			for id in g.book.text:
				var n=0
				for line in g.book.text[id]:
					if line.part[0] not in ["+","-","@","~","*"]:
						items.append({"block":id,"idx":n,"line":line.line,"file":g.book.locations[id][0],"label":short_label(line.part[0]),"body":line.part[1]})
					n+=1
			for i in items.size():
				if items[i].block==selected:
					row=i
					break
		1:
			items=gallery.index(g)
			row=maxi(0,items.find(picture_id))
		2:
			items=g.sets[site()].spots.duplicate(true)
			for i in items.size():
				if g.target_room()==site() and g.target_id()==items[i].id:row=i
		3:
			items=g.guide.steps
			row=min(g.step_nr,items.size()-1)
		4:
			items=g.words.keys()
			items.push_front("@intro")
			items.push_front("@episode")
			items.push_front("@subtitle")
			items.push_front("@title")
		5:
			items=CopyDesk.new().collect(g.book.data)
			if copy_jump!="":
				for i in items.size():
					if items[i].group==copy_jump:row=i;break
	display()

func display():
	moved=false
	permit=false
	capture=""
	note=""
	replacement=null
	var it=current()
	match page:
		0:
			file=it.file
			hint=it.block
			old=it.body
		1:
			file="data/art.json"
			picture_id=it
			old=g.book.data.art.get(it,"")
		2:
			file="data/rooms.json"
			tray=original().duplicate(true)
			old=tray.label
		3:
			file="data/guide.json"
			old=it[PARTS.keys()[kind]]
		4:
			file="data/settings.json" if it.begins_with("@") else "data/ui.json"
			old=g.cfg[it.substr(1)] if it.begins_with("@") else g.words[it]
		5:
			file=it.file
			old=it.body
			copy_jump=it.group
	field.placeholder_text="沿用原图，或选择一张新图" if page==1 and gallery.slots.has(current()) else ""
	field.text=old
	field.clear_undo_history()
	field.position=Vector2(1031,393 if page in [1,2] else 333)
	field.size=Vector2(508,79 if page in [1,2] else 187)
	field.scroll_vertical=0
	field.release_focus()
	stamp=g.book.file_body(file)

func search_row(i):
	var a=items[i]
	match page:
		0:return a.body+" "+a.label+" "+a.block
		1:return gallery.find(a)
		2:return a.label+" "+a.id
		3:return a.aim+" "+a.todo+" "+a.help+" "+a.done
		4:return a+" "+(g.cfg[a.substr(1)] if a.begins_with("@") else g.words[a])
		5:return a.name+" "+a.caption+" "+a.body+" "+a.trace+" "+a.file
	return ""

func find_word():
	var q=search.text.strip_edges()
	if q=="":search.grab_focus();return
	for j in range(1,items.size()+1):
		var i=posmod(row+j,items.size())
		if search_row(i).containsn(q):
			row=i
			display()
			return
	note="这一栏没找到。试试更短的词。"

func key(code,name):
	if confirm:
		if name=="back":cancel_leave()
		return
	if name=="back":close()
	elif name in ["previous","up"]:command("prev")
	elif name in ["forward","down"]:command("next")
	elif name in ["accept","interact"]:field.grab_focus()

func cancel_leave():
	quit_requested=false
	confirm=false
	field.show();search.show()

func checked_image(path):
	var im=Image.new()
	if (path.get_extension().to_lower() not in ["jpg","jpeg","png","webp"]) or not FileAccess.file_exists(path):return null
	if im.load(path)!=OK or im.is_empty():return null
	return ImageTexture.create_from_image(im)

func pic_import(path):
	if not g.editor_on or page!=1:return
	var image=checked_image(path)
	if not image:
		note="这张图打不开。请试试 PNG、JPG 或 WebP。"
		return
	var dest=g.base.path_join("art")
	var filename=path.get_file()
	if not g.book.safe(filename):
		note="文件名里有特殊符号，请先换个名字。";return
	if dest.path_join(filename).simplify_path().to_lower()!=path.simplify_path().to_lower():
		var j=1
		while FileAccess.file_exists(dest.path_join(filename)):
			j+=1
			filename=path.get_file().get_basename()+"-"+str(j)+"."+path.get_extension()
		if DirAccess.copy_absolute(path,dest.path_join(filename))!=OK:
			note="无法复制到 Book/art。请确认这个文件夹可以写入。"
			return
	field.text=filename
	replacement=image
	note="已放进图片目录。点保存后游戏才会用这张图。"


func test_image():
	var name=field.text.strip_edges()
	replacement=null
	if g.book.safe(name):
		replacement=checked_image(g.base.path_join("art").path_join(name))
	if replacement==null:
		note="没能打开这个文件。请检查它在 Book/art 里的名字。"
		return false
	note="预览中。点保存后使用新图。"
	return true

func proposed():
	var val=field.text.strip_edges()
	if (val.is_empty() and not (page==1 and gallery.slots.has(current()))) or val.contains("|") and page==0:
		note="要有内容。对白里请别用竖线 |。"
		return ""
	if page==0:
		var a=stamp.split("\n")
		var ln=int(current().line)-1
		if ln<0 or ln>=a.size() or a[ln].count("|")==0:
			note="原句不在这个位置了。请关闭编辑，再按 F6 读一遍。"
			return ""
		var parts=a[ln].split("|")
		parts[1]=val.replace("\n","\\n")
		a[ln]="|".join(parts)
		return "\n".join(a)
	var body=g.book.data[file.get_file().get_basename()].duplicate(true)
	if page==1:
		if val.is_empty():body.erase(current())
		else:
			if not test_image():return ""
			body[current()]=val
	elif page==2:
		tray.label=val
		body[site()].spots[row]=tray
	elif page==3:body.steps[row][PARTS.keys()[kind]]=val
	elif page==4:body[current().trim_prefix("@")]=val
	elif page==5:CopyDesk.change(body,current().path,val)
	return JSON.stringify(body,"  ",false,true)+"\n"

func save_edit(undo=false):
	if not dirty() and not undo:
		note="还没有改动。"
		return false
	var path=g.base.path_join(file)
	var body=""
	if undo:
		if not FileAccess.file_exists(path+".bak"):
			note="还没有保存过这个文件。";return false
		if not permit:
			permit=true
			note="这个文件里的其他修改也会回退。确定的话再点一下。"
			return false
		body=FileAccess.get_file_as_string(path+".bak")
	else:body=proposed()
	if body=="":return false
	var on_disk=FileAccess.get_file_as_string(path).trim_prefix("\ufeff").replace("\r","")
	if stamp!=on_disk:
		note="这个文件刚在别处改过。请先退出编辑，按 F6 更新，避免覆盖。"
		return false
	var b=Reader.new()
	b.file_store[file]=body
	if not b.load_issue(g.base,g.book):
		note="没有保存。"+str(b.faults.front())
		return false
	if not g.can_bind(b):
		note="不能直接改动正在播放的段落。请先回到标题画面。"
		return false
	if not g.write_file(path,body):
		note="没有写入。请检查游戏目录的写入权限。"
		return false
	var v=row
	g.install_book(b)
	g.sync_talk()
	g.empty_input()
	refill()
	row=clampi(v,0,items.size()-1)
	display()
	note="已还原。原来的改动仍然有备份。" if undo else "已生效。上一次的内容留在同目录的 .bak 文件中。"
	return true

func command(id):
	if confirm:
		if id=="discard":close(true)
		elif id=="persist":
			var quit_after=quit_requested
			cancel_leave()
			if save_edit():
				quit_requested=quit_after
				close()
		elif id=="cancel":cancel_leave()
		return
	if id!="undo":permit=false
	match id:
		"save":save_edit();return
		"close":close();return
		"reset":display();return
		"preview":test_image();return
		"browse":
			pick_img.current_dir=g.base.path_join("art")
			pick_img.popup_centered_ratio(.72)
			return
		"dir":
			OS.shell_open(ProjectSettings.globalize_path(g.base.path_join("art" if page==1 else file.get_base_dir())))
			return
	if dirty():
		note="先保存刚才的改动，或者点「放弃改动」。"
		return
	match id:
		"undo":save_edit(true)
		"find":find_word()
		"prev","next":
			row=posmod(row+(-1 if id=="prev" else 1),items.size())
			display()
		"left","right":
			area_no=posmod(area_no+(-1 if id=="left" else 1),g.sets.size())
			refill()
		"prevgroup","nextgroup":
			var here=current().group
			var diff=1 if id=="nextgroup" else -1
			for j in items.size():
				row=posmod(row+diff,items.size())
				if current().group!=here:break
			if diff==-1:
				while row>0 and items[row-1].group==current().group:row-=1
			display()
		"backward","ahead":
			var diff=-1 if id=="backward" else 1
			var sel=current().block
			for i in items.size():
				row=posmod(row+diff,items.size())
				if current().block!=sel:break
			if diff<0:
				while row>0 and items[row-1].block==current().block:row-=1
			display()
		_:
			var c=id.get_slice(":",0)
			var i=int(id.get_slice(":",1)) if id.contains(":") else 0
			match c:
				"gallery":
					for j in items.size():
						if gallery.catalog[items[j]].group==["大图","头像","人物","道具"][i]:
							row=j
							break
					display()
				"page":
					page=i
					search.text=""
					refill()
				"choose":
					row=i
					display()
				"part":
					kind=i
					display()

func activate(id):
	if id.begins_with("edit/"):
		command(id.substr(5))

func on_image(x,y):
	return PIX.position+Vector2(float(x),float(y))*PIX.size/g.WIN

func pos_of(p):
	return on_image(p.x,p.y)

func landing(p):
	return on_image(p.get("walk",p.x),p.get("feet",maxf(767.,g.sets[site()].ground+48.)))

func drag(at,part):
	if part==0:
		if not field.get_rect().has_point(at):field.release_focus()
		if not search.get_rect().has_point(at):search.release_focus()
	if page!=2 or confirm:return
	if part==0:
		capture=""
		if not PIX.has_point(at):return
		if at.distance_to(landing(tray))<=22:capture="feet"
		elif at.distance_to(pos_of(tray))<=23:capture="pos"
		else:
			var which=-1
			var d=24.
			for i in items.size():
				var dist=pos_of(items[i]).distance_to(at)
				if dist<d:d=dist;which=i
			if which>=0:
				if dirty():note="先保存位置，或者放弃改动。";return
				row=which
				display()
				capture="pos"
	elif part==1 and capture!="":
		if not moved and (at-g.press_point).length()<4.:return
		var p=(at-PIX.position)*g.WIN/PIX.size
		if capture=="pos":
			var y=clampi(roundi(p.y),4,896)
			if tray.has("stand"):tray.stand=clampi(roundi(tray.stand+y-tray.y),75,896)
			tray.x=clampi(roundi(p.x),4,1596)
			tray.y=y
		else:
			tray.walk=clampi(roundi(p.x),66,1534)
			tray.feet=clampi(roundi(p.y),g.sets[site()].ground,818)
		moved=true
		note=""
	elif part==2:capture=""

func button(id,s,x,y,w=151,h=58,col=null,sz=23):
	g.key_button("edit/"+id,s,Rect2(x,y,w,h),col if col else g.PAPER,sz)

func text_btn(id,s,x,y,w=152,h=50,c=null,sz=21):
	g.word_button("edit/"+id,s,Rect2(x,y,w,h),sz,g.PAPER,c if c else g.GOLD)

func draw_layer():
	g.state()
	g.hot.clear()
	g.slab(g.FULL,g.INK)
	g.hatch(Vector2(5.,17.),Vector2(720.,186.),11,g.NIGHT)
	g.print_slant("改一改",71,79,49,g.GOLD,0.,-.05,.16)
	for i in MODES.size():
		button("page:"+str(i),MODES[i],302+165*i,32,157,59,g.GOLD if page==i else g.PAPER,25)
	button("close","回到游戏    F10",1308,32,230,59,g.MINT)
	button("find","查找下一个",552,116,175,56)
	button("prev","上一条",748,116,130,56)
	button("next","下一条",885,116,130,56)
	g.label("%d  /  %d"%[row+1,items.size()],1041,153,23,g.SMOKE,1)
	button("dir","打开文件夹",1311,116,228,56,g.PINK)
	g.slab(Rect2(61,206,938,532),g.PAPER)
	g.slab(Rect2(1022,207,523,530),g.NIGHT,null,0.,0.)
	match page:
		0:draw_lines()
		1:draw_gallery()
		2:draw_stage()
		3:draw_steps()
		4:draw_words()
		5:draw_copy()
	g.label("Book/"+file+("     第 %d 行"%current().line if page==0 else ""),70,798,23,g.MINT,0,0.,890.)
	g.block(note if note!="" else ("有改动还没有保存。" if dirty() else "可以在别处改文件。退出编辑后按 F6，就能看到效果。"),Rect2(70,819,906,68),22,g.GOLD if dirty() or note!="" else g.SMOKE,2)
	button("reset","放弃改动",1026,773,180,67,g.PAPER)
	button("save","保存    Ctrl + S",1217,773,326,67,g.GOLD)
	text_btn("undo","还原这个文件的上一次备份",1084,853,417,37,g.GOLD,19)
	if confirm:
		g.hot.clear()
		g.slab(g.FULL,g.rgb(g.INK,.82))
		g.slab(Rect2(388,303,824,288),g.PAPER,g.INK,6,23)
		g.label("退出游戏前，保存这次的修改吗？" if quit_requested else "这次的修改要留下来吗？",800,396,36,g.INK,1,.5)
		button("cancel","接着改",435,463,205,71,g.PINK)
		button("discard","放弃并退出" if quit_requested else "不要了",688,463,207,71,g.SMOKE)
		button("persist","保存并退出" if quit_requested else "保存并返回",936,463,222,71,g.GOLD)

func title(s,y=275,px=36):
	g.label(s,1051,y,px,g.PAPER,1,0.,468.)

func desc(s,y,h=120,px=22,fg=null):
	g.block(s,Rect2(1051,y,470,h),px,g.SMOKE if fg==null else fg,0)


func draw_lines():
	var a=current()
	g.slab(PIX,g.NIGHT)
	var face=a.label
	var where=Rect2(129,255,810,224)
	if g.cast.get(face,{}).has("face"):
		g.portrait(face,Rect2(93,247,214,217),0,1,false)
		where=Rect2(339,248,627,230)
	g.ball(where,Vector2(270,402) if where.position.x>200 else null,g.PAPER)
	g.block(g.text_format(field.text.left(360)),where.grow_individual(-42,-25,-42,-25),27,g.INK,2,1.4,false,true)
	var j=clampi(row-1,0,maxi(0,items.size()-3))
	for i in range(j,min(j+3,items.size())):
		var line=items[i]
		var r=Rect2(89,522+(i-j)*66,885,60)
		var h=g.zone("edit/choose:"+str(i),r)
		var fill=g.GOLD if i==row else g.MINT if h else g.PAPER
		g.slab(r,fill,g.INK,2.,10.)
		g.label(line.label,r.position.x+22,r.position.y+40,23,g.INK,1,0.,115)
		var t=str(line.body).replace("\n"," ")
		g.label(t.left(29)+("…" if t.length()>29 else ""),r.position.x+160,r.position.y+40,22,g.INK,0,0.,696)
	title(a.label)
	desc("放在「"+a.block+"」里的第 "+str(a.idx+1)+" 行",288,39,21,g.GOLD)
	desc("只改说话的内容，人物、出现条件和选项去向都照旧。想分行可以直接按回车。",545,109)
	button("backward","上一段",1050,656,222,58,g.MINT)
	button("ahead","下一段",1295,656,222,58,g.MINT)

func draw_gallery():
	g.slab(PIX,g.NIGHT)
	var id=current()
	gallery.preview(id,PIX,replacement)
	title(gallery.catalog[id].name,258,31)
	desc(id,275,43,20,g.MINT)
	desc("选一张本机图片，或填入 Book/art 里的文件名。",320,70,21)
	button("browse","选择新图片",1046,489,222,58,g.MINT)
	button("preview","预览文件名",1287,489,225,58,g.PINK)
	desc(gallery.help(id),565,110,21)
	var groups=["大图","头像","人物","道具"]
	for i in groups.size():
		button("gallery:"+str(i),groups[i],1048+118*i,674,111,48,g.GOLD if groups[i]==gallery.catalog[id].group else g.PAPER,21)

func draw_stage():
	var room=g.sets[site()]
	g.art(room.art,PIX)
	g.rule(Vector2(PIX.position.x,on_image(0,room.ground).y),Vector2(PIX.end.x,on_image(0,room.ground).y),g.rgb(g.MINT,.78),2.)
	for i in items.size():
		var p=items[i] if i!=row else tray
		if p.has("actor"):
			g.crew_cut(p.actor,on_image(p.x,p.stand),p.height*PIX.size.y/900.,p.get("scale_x",1))
	var from=pos_of(tray)
	var to=landing(tray)
	var wh=g.point_array(tray.get("reach",[94,94]))*PIX.size/g.WIN
	g.slab(Rect2(from-wh,wh*2.),g.rgb(g.GOLD,.2),g.GOLD,2.)
	g.rule(from,to,g.INK,6.)
	g.rule(from,to,g.GOLD,3.)
	for i in items.size():
		if i==row:continue
		var c=pos_of(items[i])
		g.dot(c,17,g.INK)
		g.dot(c,14,g.PAPER)
		g.label(str(i+1),c.x,c.y+7,18,g.INK,1,.5)
	g.dot(from,22,g.INK)
	g.dot(from,18,g.GOLD)
	g.label(str(row+1),from.x,from.y+8,21,g.INK,1,.5)
	g.dot(to,21,g.INK)
	g.dot(to,17,g.MINT)
	g.dot(to,6,g.INK)
	title(room.name)
	button("left","前一处场景",1050,304,216,62,g.MINT)
	button("right","后一处场景",1292,304,219,62,g.MINT)
	desc("黄色　互动位置    %d，%d"%[tray.x,tray.y],496,42,23,g.GOLD)
	desc("绿色　小祝站的位置    %d，%d"%[tray.get("walk",tray.x),tray.get("feet",maxf(767.,room.ground+48.))],537,42,23,g.MINT)
	desc("在图上拖动圆点试试。点别的编号可以换对象。上面的文字框里可以改这个位置的名字。",593,126)

func draw_steps():
	g.art(g.sets[current().at.get_slice(".",0)].art,PIX)
	g.slab(PIX,g.rgb(g.INK,.58))
	title("第 %d 件事"%(row+1))
	desc("指向「"+g.sets[current().at.get_slice(".",0)].name+"」",288,38,22,g.GOLD)
	var keys=PARTS.keys()
	for i in keys.size():
		button("part:"+str(i),PARTS[keys[i]],1050+(i%2)*242,535+floori(i/2.)*61,228,54,g.GOLD if i==kind else g.PAPER,21)
	var x=151
	var y=282
	var q=current().duplicate()
	q[keys[kind]]=field.text.left(212)
	g.slab(Rect2(x,y,755,369),g.PAPER,g.INK,6.,15)
	g.spot_title(q.short,Rect2(x+32,y-27,309,57),g.INK,g.GOLD,25)
	g.label(q.aim,x+50,y+83,25,g.INK,2,0.,672.)
	g.label(q.todo,x+50,y+143,38,g.INK,1,0.,675.)
	g.block(q.help,Rect2(x+52,y+178,652,112),23,g.INK,0)
	g.label(q.done,x+50,y+335,24,g.BLUE,2,0.,655.)

func draw_words():
	g.slab(PIX,g.NIGHT)
	var j=clampi(row-3,0,maxi(0,items.size()-7))
	for i in range(j,min(j+7,items.size())):
		var a=items[i]
		var s=g.cfg[a.substr(1)] if a.begins_with("@") else g.words[a]
		var r=Rect2(91,228+70*(i-j),879,66)
		var h=g.zone("edit/choose:"+str(i),r)
		g.slab(r,g.GOLD if i==row else g.MINT if h else g.PAPER,g.INK,2.,10.)
		g.label(a.left(16),r.position.x+21,r.position.y+43,21,g.INK,2,0.,210)
		s=(s if i!=row else field.text).replace("\n"," ")
		g.label(s.left(27)+("…" if s.length()>27 else ""),r.position.x+271,r.position.y+43,22,g.INK,0,0.,553)
	title({"@intro":"第一句话","@episode":"封面小字","@title":"游戏标题","@subtitle":"副标题"}.get(current(),current()))
	desc("原来的编号会保留",288,38,22,g.GOLD)
	desc("按钮上的字尽量短一点。像 {travel}、%s 这样留给按键和人名的记号请保留。",558,151,22)


func draw_copy():
	g.slab(PIX,g.NIGHT)
	var j=clampi(row-3,0,maxi(0,items.size()-7))
	for i in range(j,min(j+7,items.size())):
		var a=items[i]
		var s=a.body if i!=row else field.text
		var r=Rect2(91,228+70*(i-j),879,66)
		var h=g.zone("edit/choose:"+str(i),r)
		g.slab(r,g.GOLD if i==row else g.MINT if h else g.PAPER,g.INK,2.,10.)
		g.label(a.caption,r.position.x+20,r.position.y+42,21,g.INK,2,0.,203)
		s=s.replace("\n"," ")
		g.label(s.left(27)+("…" if s.length()>27 else ""),r.position.x+237,r.position.y+42,22,g.INK,0,0.,607)
	var it=current()
	title(it.name+"　"+it.caption if it.name!=it.caption else it.name,263,30)
	g.label(it.trace,1051,306,20,g.MINT,0,0.,459.)
	button("prevgroup","上一类",1048,550,211,55,g.PAPER,22)
	button("nextgroup","下一类",1285,550,211,55,g.PAPER,22)
	desc("这里可以搜笔记、纸条、人物简介、道具上的字和片尾。保存时会保留同一条里的触发条件和去处。",628,93,21)
