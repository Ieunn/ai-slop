extends Node2D

const PAGE = Rect2(0,0,1600,900)
const INK = Color("#101019")
const TAR = Color("#080811")
const MILK = Color("#fff1d8")
const RICE = Color("#fffcf3")
const RED = Color("#ff3829")
const BLUE = Color("#1111ac")
const LIME = Color("#cbe936")
const AQUA = Color("#51f3d3")
const GOLD = Color("#ffcf3f")
const ROSE = Color("#ff81a9")
const NOTE = Color("#c7bfb4")
const MIST = Color("#777587")
const SANS_FILE = preload("res://type/NotoSansSC.ttf")
const SERIF = preload("res://type/NotoSerifSC.ttf")
const BRUSH = preload("res://type/MaShanZheng.ttf")
const SAVE_VERSION = 2
const TAU_F = 2.0 * PI

var SANS = FontVariation.new()
var heavy = FontVariation.new()
var serif = FontVariation.new()
var root_dir = ""
var imgs = {}
var library = {}
var cast = {}
var traits = {}
var words = {}
var warnings: Array = []
var fitting = {}
var txt_lengths = {}
var room_data = {}
var memory={}
var memory_sources={}
var book_ui = {}
var house = {}
var tunes = {}
var soundbank = {}
var players = []
var fx_next = 0
var time = 0.0
var live_time = 0.0
var last_save = 0.0
var tick = 0.0
var cursor = Vector2(-10,-10)
var pointer = ""
var regions = []
var pressed_id = ""
var press_at = Vector2.ZERO
var over_id = ""
var ui_hot = ""
var held = false
var modal = ""
var focus_item = 0
var status_msg = ""
var msg_time = 0.0
var quality = {"sound":0.85,"score":0.67,"font":1,"motion":true,"full":false,"hints":false,"pace":true}
var master_fade = 0.0
var track = ""
var quiet = false
var fullscreen_ready = false
var pad_help = false
var mode = "title"
var page_time = 0.0
var seen_slots = {}
var g = {}
var debug_run = false
var simulation_saves = false
var drawing_caption = false
var display_base = ""
var color_sheet = {}
var cut = 0.0
var user_info = false
var last_size = Vector2i()
var art_pending = []
var loaded_ready = false
var boot = 0.0
var leaving=false

func stop_voices():
	quiet=true
	for stream_player in tunes.values()+players:
		if is_instance_valid(stream_player):
			stream_player.stream_paused=false
			stream_player.stop()
			stream_player.stream=null
	tunes.clear()
	players.clear()
	soundbank.clear()

func quit_game(result=0):
	if leaving:return
	leaving=true
	if not ("--check-book" in OS.get_cmdline_user_args()):call("flush_progress")
	stop_voices()
	set_process(false)
	set_process_input(false)
	await get_tree().create_timer(0.10,true,false,true).timeout
	get_tree().quit(result)

func _exit_tree():
	stop_voices()

func read_file(path):
	var f = FileAccess.open(root_dir.path_join(path),FileAccess.READ)
	if f == null:
		warn_data("找不到文件 "+path)
		return ""
	return f.get_as_text().trim_prefix("\ufeff").replace("\r","")

func data(path):
	var j = JSON.new()
	if j.parse(read_file(path)) != OK:
		warn_data(path+" "+str(j.get_error_line())+" "+j.get_error_message())
		return {}
	if not j.data is Dictionary or j.data.is_empty():
		warn_data(path+" 的根节点应当是非空对象")
		return {}
	return j.data

func warn_data(what):
	if what not in warnings:
		push_error(what)
		warnings.append(what)

func load_core():
	root_dir = OS.get_executable_path().get_base_dir().path_join("book") if OS.has_feature("template") else ProjectSettings.globalize_path("res://book")
	SANS.base_font = SANS_FILE
	SANS.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):470}
	heavy.base_font = SANS_FILE
	heavy.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):800}
	serif.base_font = SERIF
	serif.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):720}
	library = data("images.json")
	load_plates()
	cast = data("cast.json")
	traits = data("traits.json")
	room_data = data("places.json")
	memory = data("clues.json")
	memory_sources = data("recall.json")
	book_ui = data("print.json")
	house = data("house.json")
	color_sheet = data("colors.json")
	read_settings()
	art_pending = library.keys()
	for item in ["hero","runner","deck","cast"]:
		art_pending.erase(item)
		pic(item)
	load_music()
	read_slots()
	init_state()

func finish_ink():
	if art_pending.size() > 0:
		pic(art_pending.pop_front())
	else:
		loaded_ready = true

# Only read explicitly named, local production plates. Raw takes and the
# optional layout notes are never put into the shipped fallback library.
var plates={}
var plate_index={}
var private_walk=false
var plate_usage={}
var fitting_adjust={}

# A bad optional cut must never hide a usable public background or leave
# the player with only half a walk cycle.
func stage_local_bitmap(path,name):
	var file=FileAccess.open(root_dir.path_join(path),FileAccess.READ)
	if not file or file.get_length()<32 or file.get_length()>67108864:return false
	file.big_endian=true
	if file.get_32()!=0x89504e47 or file.get_32()!=0x0d0a1a0a:return false
	file.seek(16)
	var w=file.get_32()
	var h=file.get_32()
	if w<1 or h<1 or w>8192 or h>8192 or w*h>16777216:return false
	file.seek(0)
	var bitmap=Image.new()
	if bitmap.load_png_from_buffer(file.get_buffer(file.get_length()))!=OK or bitmap.is_empty():return false
	if maxi(w,h)>2400:
		var unit=2400./maxi(w,h)
		bitmap.resize(maxi(1,roundi(w*unit)),maxi(1,roundi(h*unit)),Image.INTERPOLATE_LANCZOS)
	bitmap.generate_mipmaps()
	imgs[name]=ImageTexture.create_from_image(bitmap)
	return true

func load_plates():
	plates=data("plates.json")
	plate_index.clear()
	private_walk=false
	var considered={}
	fitting_adjust=plates.get("offset",{}).duplicate(true)
	const DIR="private/"
	var local=root_dir.path_join(DIR)
	if not DirAccess.dir_exists_absolute(local):return
	if FileAccess.file_exists(local.path_join("layout.json")):
		var local_layout=JSON.parse_string(FileAccess.get_file_as_string(local.path_join("layout.json")))
		if local_layout is Dictionary:
			for id in local_layout:
				var rule=local_layout[id]
				if rule is Array and rule.size()==3 and rule.all(func(q):return q is float or q is int):
					fitting_adjust[id]=rule
	for meta in plates.assets.values():
		for id in meta[2]:
			if id in considered or "/" in id or "\\" in id or ".." in id:continue
			considered[id]=true
			var path=DIR+id+".png"
			if not FileAccess.file_exists(root_dir.path_join(path)):continue
			var name="private_"+id
			for k in plates.rooms:
				if id==plates.rooms[k]:name=k
			if not stage_local_bitmap(path,name):
				push_warning("已跳过无法读取的本地图片 "+id)
				continue
			library[name]=path
			plate_index[id]=name
	private_walk=true
	for n in range(1,9):
		if not has_plate("w"+str(n)):private_walk=false

func has_plate(id):
	return plate_index.has(id)

func use_plate(id):
	if not has_plate(id):return null
	if debug_run:plate_usage[id]=true
	return pic(plate_index[id])

func lay(id,r,tint=Color.WHITE,stretch=false):
	var tex=use_plate(id)
	if tex==null:return false
	var sz=tex.get_size()
	var rect=r
	if not stretch:
		var s=minf(r.size.x/sz.x,r.size.y/sz.y)
		rect=Rect2(r.get_center()-sz*s*.5,sz*s)
	if id in fitting_adjust:
		var q=fitting_adjust[id]
		var a=rect.size*clampf(q[2],.1,4)
		rect=Rect2(rect.get_center()-a*.5+Vector2(q[0],q[1]),a)
	draw_texture_rect(tex,rect,false,tint)
	return true

func private_person(id,h,tint=Color.WHITE):
	var tex=use_plate(id)
	if tex==null:return false
	var adj=fitting_adjust.get(id,[0.,0.,1.])
	var sc=(float(h)/tex.get_height())*clampf(adj[2],.1,4)
	var sz=tex.get_size()*sc
	draw_texture_rect(tex,Rect2(Vector2(-sz.x*.5+adj[0],-sz.y+adj[1]),sz),false,tint)
	return true

func pic(id):
	if not imgs.has(id):
		if not library.has(id):
			warn_data("缺少图像配置 "+str(id))
			return null
		var bitmap = Image.load_from_file(root_dir.path_join(library[id]))
		if bitmap == null or bitmap.is_empty():
			warn_data("图片读不出来 "+library[id])
			bitmap = Image.create(8,8,false,Image.FORMAT_RGBA8)
			bitmap.fill(RED)
		bitmap.generate_mipmaps()
		imgs[id] = ImageTexture.create_from_image(bitmap)
	return imgs[id]

func load_music():
	var config = data("music.json")
	for k in config:
		var file = root_dir.path_join("score").path_join(config[k])
		if not FileAccess.file_exists(file):
			warn_data("缺少声音 "+file)
			continue
		var stream = AudioStreamOggVorbis.load_from_file(file)
		if stream == null:
			warn_data("声音读不出来 "+file)
			continue
		if k in ["below","ashore","harbor","set","receipt"]:
			stream.loop = true
			var p = AudioStreamPlayer.new()
			add_child(p)
			p.stream = stream
			p.volume_db = -70
			tunes[k] = p
		else:
			soundbank[k] = stream
	for i in range(12):
		var p = AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

func fx(id,level=0.6,pitch=1.0):
	if not soundbank.has(id) or quiet or quality.sound<0.02:
		return
	var p = players[fx_next]
	fx_next = wrapi(fx_next+1,0,players.size())
	p.stream = soundbank[id]
	var gain={"pick":4.35,"page":1.55,"cup":1.5,"sole":1.3}.get(id,1.0)
	p.volume_db = linear_to_db(level * quality.sound * gain)
	p.pitch_scale = pitch
	p.play()

func mix(delta):
	if quiet:
		return
	var target_track = "ashore"
	if g.get("act",0)==2 and mode not in ["title","casting","error"]:
		target_track="set"
	if mode in ["rope","water","abyss","cups"] or modal == "mind" or track == "below":
		target_track = "below"
	if (flag("gather") or mode=="finish") and mode not in ["title","casting","error"]:
		target_track="receipt"
	for k in tunes:
		var p = tunes[k]
		var dest = 0.0
		if k=="harbor":
			dest = quality.sound * (0.32 if g.get("room","")=="deck" or mode=="rope" else 0.09)
		elif k == target_track:
			dest = quality.score * (0.50 if mode=="title" else 0.33)
		if mode=="tape" or modal=="log":
			dest *= 0.28
		if modal in ["pause","settings","files"]:
			dest *= 0.48
		var val = move_toward(db_to_linear(p.volume_db),dest,delta*0.36)
		if p.stream_paused and val>0.001:
			p.stream_paused=false
		if not p.playing and val>0.005:
			p.play()
		elif p.playing and val<=0.001 and k=="harbor":
			p.stop()
		elif p.playing and k!="harbor":
			p.stream_paused=val<=0.001
		p.volume_db = linear_to_db(maxf(val,0.0001))

func init_state():
	last_save = 0.0
	g = {"v":SAVE_VERSION,"date":"","act":0,"room":"hall","mode":"talk","x":807.0,"dir":1.0,"lesson":"","habits":[],"lost":"groom",
	"clues":[],"board":{},"flags":{},"diary":[],"log":[],"trail":"","proof":[],"route":"","foil":"","main":"","pair":[],"pin":[],"send":"",
	"note":"","why":"","talk":"","index":0,"face":"","hue":"","skip":[],"held":"","tried":[],"fields":{},"seconds":0.0,"table":"groom","scene":"","spoken":[],"last":"","roll":0,"ending":"","stance":"","tunings":{},"used":{},"stage":"","witness":"","hand":"","win":[],"came":"deck","talk_from":"stage","other":{}}
	track = ""
	g.nickname=""
	g.opponent=""
	g.tear=[]
	g.claimed=""
	g.cutline=""
	g.aim=""
	g.verdict=""
	g.pulls=0
	g.experiment={}
	g.quotes={}
	g.noticed={}
	g.pending={}
	g.ideas=[]

func profile(filename):
	return ("user://checks/" if debug_run else "user://")+filename

func read_cfg(filename):
	if not FileAccess.file_exists(profile(filename)):
		return {}
	var q = JSON.parse_string(FileAccess.get_file_as_string(profile(filename)))
	return q if q is Dictionary else {}

func write_cfg(filename,obj):
	if debug_run and DirAccess.make_dir_recursive_absolute("user://checks")!=OK:
		return false
	var path = profile(filename)
	var temp_file = path+".part"
	var prev = path+".prev"
	var file = FileAccess.open(temp_file,FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(obj))
	file.flush()
	var err = file.get_error()
	file.close()
	if err != OK:
		return false
	if FileAccess.file_exists(path):
		if DirAccess.rename_absolute(path,prev) != OK:
			return false
	if DirAccess.rename_absolute(temp_file,path)!=OK:
		if FileAccess.file_exists(prev):
			DirAccess.rename_absolute(prev,path)
		return false
	return true

func read_settings():
	var q = read_cfg("options.json")
	for k in ["full","motion","pace","hints"]:
		if q.get(k) is bool:
			quality[k]=q[k]
	for k in ["score","sound"]:
		if typeof(q.get(k)) in [TYPE_FLOAT,TYPE_INT]:
			quality[k]=clampf(q[k],0.0,1.0)
	if typeof(q.get("font")) in [TYPE_FLOAT,TYPE_INT]:
		quality.font=clampi(int(q.font),0,2)
	if not debug_run:
		apply_full()

func apply_full():
	var current = DisplayServer.window_get_mode()
	if quality.full:
		if current != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif current in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func option_changed():
	write_cfg("options.json",quality)
	apply_full()

func readable_slot(q):
	if q.get("v",0)!=SAVE_VERSION or not q.get("flags") is Dictionary:return false
	if not q.get("room","") in room_data or not q.get("lesson","") in traits.get("lesson",{}):return false
	if not q.get("habits") is Array or q.habits.size()!=2:return false
	for h in q.habits:
		if not h in traits.get("habits",{}):return false
	if not q.get("clues") is Array or not q.get("pin") is Array or not q.get("log") is Array:return false
	for k in q.clues+q.pin:
		if not k in memory:return false
	return q.get("mode","") in ["stage","talk","finish","mic","angle","ticket","matchstub","film","cord","edit","gesture","knocks","water","lift","tape","cups","leave","fold","cross","splice","returning"]

func read_slots():
	seen_slots.clear()
	for i in range(4):
		var k = "story"+str(i)+".json"
		var q = read_cfg(k)
		if not readable_slot(q):
			q = read_cfg(k+".prev")
		if readable_slot(q):
			seen_slots[i] = q

func save_to(slot=0):
	if mode=="ticket":call("stash_ticket")
	if mode in ["title","casting","error"] or g.lesson.is_empty():
		return false
	if mode in ["tape","water","lift"]:call("store_probe")
	g.mode = mode
	g.date = Time.get_datetime_string_from_system(false,true).left(16)
	g.seconds = live_time
	g.scene = track
	g.stage = display_base
	if debug_run and simulation_saves:
		return true
	var ok = write_cfg("story"+str(slot)+".json",g)
	if ok:
		seen_slots[slot] = g.duplicate(true)
	else:
		toast(book_ui.on_set.save_error)
	return ok

func restore(i):
	if not seen_slots.has(i):
		return
	init_state()
	g.merge(seen_slots[i].duplicate(true),true)
	for k in ["index","act","roll","pulls"]:
		g[k] = int(g[k])
	live_time = g.seconds
	last_save = live_time
	mode = g.mode
	track = g.scene
	display_base = g.stage
	modal = ""
	held = false
	pressed_id = ""
	focus_item = 0
	call("reset_motion")
	page_time = 0
	cut = 0.15
	call("on_restore")
	if i!=0:
		save_to()

func toast(s):
	status_msg = s
	msg_time = 2.8

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func edge(x,y,w,h,c,t=2.0):
	draw_rect(Rect2(x,y,w,h),c,false,t,true)

func blob(p,r,c):
	draw_circle(p,r,c,true,-1,true)

func ring(p,r,c,t=2.0):
	draw_arc(p,r,0,TAU,80,c,t,true)

func pen(a,b,c,w=2.0):
	draw_line(a,b,c,w,true)

func quad(a,b,c,d,col):
	draw_colored_polygon(PackedVector2Array([a,b,c,d]),col)
	if col.a>0.99:
		draw_polyline(PackedVector2Array([a,b,c,d,a]),col,1.0,true)

func poly(pts,c):
	draw_colored_polygon(PackedVector2Array(pts),c)

func skew(x,y,w,h,c,cut_x=13,tilt=0):
	quad(Vector2(x+cut_x,y),Vector2(x+w,y+tilt),Vector2(x+w-cut_x,y+h+tilt),Vector2(x,y+h),c)

func hair(a,b,ctrl1,ctrl2,c,w=3,segments=36):
	var arr = PackedVector2Array()
	for i in range(segments+1):
		arr.append(a.bezier_interpolate(ctrl1,ctrl2,b,float(i)/segments))
	draw_polyline(arr,c,w,true)

func waves(a,b,c1,c2,clr,width,wiggle=0.0,offset=0.0):
	var pts = PackedVector2Array()
	var pts2 = PackedVector2Array()
	for i in range(49):
		var t = float(i)/48
		var pos = a.bezier_interpolate(c1,c2,b,t)
		var n = a.bezier_derivative(c1,c2,b,t).normalized().orthogonal()
		var wave = sin(t*PI)
		var w = width * pow(absf(wave),0.52) * (0.69+0.29*cos(t*PI*3+offset))
		var off = wave*sin(t*TAU+tick*1.3+offset)*wiggle
		pts.append(pos+n*(off+w))
		pts2.append(pos+n*(off-w))
	for i in range(48):
		# Split the strip at folds. The two offsets can cross when cards touch.
		wave_segment(pts[i],pts[i+1],pts2[i+1],clr)
		wave_segment(pts[i],pts2[i+1],pts2[i],clr)
	draw_polyline(pts,clr,1.0,true)
	draw_polyline(pts2,clr,1.0,true)

func wave_segment(a: Vector2,b: Vector2,c: Vector2,clr: Color):
	if absf((b-a).cross(c-a))>0.005:
		poly([a,b,c],clr)

func ribbon(a,b,c1,c2,w=17.0,seed=0.0):
	waves(a+Vector2(0,8),b,c1+Vector2(0,50),c2,AQUA,w*0.35,18,seed+1.0)
	waves(a,b,c1,c2,RED,w,17,seed)
	waves(a,b+Vector2(0,-8),c1,c2-Vector2(0,54),GOLD,w*0.36,25,seed+2.0)
	hair(a,b,c1-Vector2(0,27),c2-Vector2(0,41),RICE,1.6)

func star(p,rad,c,turn=0.0):
	var pts = []
	for k in range(8):
		var r = rad*(0.24 if k%2 else 1.0)
		pts.append(p+Vector2(cos(turn+k*PI/4)*r*0.76,sin(turn+k*PI/4)*r))
	poly(pts,c)

func flag(id):
	return g.flags.get(id,false)

func ink(id):
	var key = str(id)
	return Color(cast[key][2]) if cast.has(key) else MILK

func ink_face(id):
	return str(cast.get(id,["",""])[1])

func actor(id):
	return str(cast.get(id,[id])[0])

func blit(id,r,tint=Color.WHITE,rev=false):
	var tex = pic(id)
	if tex==null:
		return
	if rev:
		draw_set_transform(Vector2(r.position.x+r.size.x,r.position.y),0,Vector2(-1,1))
		draw_texture_rect(tex,Rect2(Vector2.ZERO,r.size),false,tint)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect(tex,r,false,tint)

func sprite(id,dest,src,tint=Color.WHITE):
	var tex = pic(id)
	if tex!=null:
		draw_texture_rect_region(tex,dest,src,tint,false,true)

func portrait(id,x,y,h,rev=false,tint=Color.WHITE):
	var a = ink_face(id)
	if a=="":
		return
	var personal=plates.faces.get(a,"")
	if has_plate(personal):
		var asset=use_plate(personal)
		var span=minf(float(h)*asset.get_width()/asset.get_height(),float(h)*1.08)
		draw_set_transform(Vector2(x,y),0,Vector2(-1,1) if rev else Vector2.ONE)
		lay(personal,Rect2(-span*.5,0,span,h),tint)
		draw_set_transform(Vector2.ZERO)
		return
	var key = a.get_slice(":",0)
	var tex = pic(key)
	if tex==null:
		return
	var src = Rect2(Vector2.ZERO,tex.get_size())
	if ":" in a:
		var cut_x = src.size.x * (0.5 if key!="keeper" else 0.55)
		if a.ends_with("1"):
			src.position.x = cut_x
			src.size.x -= cut_x
		else:
			src.size.x = cut_x
	var w = h * (src.size.x/src.size.y)
	draw_set_transform(Vector2(x,y),0,Vector2(-1,1) if rev else Vector2.ONE)
	sprite(key,Rect2(-w/2,0,w,h),src,tint)
	draw_set_transform(Vector2.ZERO)

func ware(i,p,sz):
	if lay(plates.ware[i],Rect2(p-Vector2.ONE*sz*.5,Vector2.ONE*sz)):return
	var areas=[Rect2(91,74,332,380),Rect2(515,107,497,339),Rect2(1035,22,468,461),Rect2(40,535,452,422),Rect2(517,578,477,397),Rect2(1031,514,459,462)]
	var src=areas[i]
	var dim=src.size*(float(sz)/maxf(src.size.x,src.size.y))
	sprite("wares",Rect2(p-dim/2,dim),src)

func double_body(x,y,h,side,dark,tint=Color.WHITE):
	var src=Rect2(828,0,304,1024) if dark else Rect2(1160,0,369,1024)
	var k=h/990.0
	draw_set_transform(Vector2(x,y),0,Vector2(side,1))
	if private_person("21" if dark else "14",h,tint):
		draw_set_transform(Vector2.ZERO)
		return
	sprite("exchange",Rect2(-src.size.x*k*0.5,-1010*k,src.size.x*k,src.size.y*k),src,tint)
	draw_set_transform(Vector2.ZERO)

func tw(s,size=24,f=null):
	if f==null:
		f = SANS
	var k = str(f.get_instance_id())+"|"+str(int(size))+"|"+s
	if not txt_lengths.has(k):
		if txt_lengths.size()>10000:
			txt_lengths.clear()
		txt_lengths[k] = f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,int(size)).x
	return txt_lengths[k]

func text_at(s,x,y,size=24,col=MILK,f=null,align=0):
	if f == null:
		f = SANS
	if align !=0:
		x -= tw(s,size,f)*(0.5 if align==1 else 1.0)
	draw_string(f,Vector2(round(x),round(y)+f.get_ascent(int(size))),s,HORIZONTAL_ALIGNMENT_LEFT,-1,int(size),col)

func center(s,p,size=24,col=MILK,f=null):
	if f == null:
		f = SANS
	text_at(s,p.x,p.y-f.get_height(size)*0.5,size,col,f,1)

func lines_for(s,width,size,f=null):
	if f == null:
		f = SANS
	var k = str(f.get_instance_id())+"|"+str(int(size))+"|"+str(roundi(width))+"|"+s
	if fitting.has(k):
		return fitting[k]
	var parts = []
	var tail = "，。！？；：…、》」”’）〕】,.!?—"
	var heads = "“‘「《（【"
	for line in s.split("\n"):
		var start = 0
		var i = 0
		var cur = 0.0
		while i<line.length():
			var cw = tw(line[i],size,f)
			if i>start and cur+cw>width:
				if line[i] in tail and cur+cw<=width+size*0.85:
					i+=1
				elif line[i-1] in heads or line[i] in tail:
					i = maxi(i-1,start+1)
					if i-start>1 and line[i] in tail:
						i-=1
				parts.append(line.substr(start,i-start))
				start = i
				cur = 0.0
				continue
			cur+=cw
			i+=1
		if start<i or i==0:
			parts.append(line.substr(start,i-start))
	if fitting.size()>3000:
		fitting.clear()
	fitting[k]=parts
	return parts

func para(s,x,y,width,size=26,col=MILK,f=null,step=0.0,chars=-1):
	if step<=0:
		step = size*1.59
	for line in lines_for(s,width,size,f):
		var t = line
		if chars>=0:
			t = line.substr(0,chars)
			chars = maxi(0,chars-line.length())
		if not t.is_empty():
			text_at(t,x,y,size,col,f)
		y+=step
	return y

func hot(id,rect):
	regions.append([id,rect])
	return rect.has_point(cursor)

func touched(p):
	for k in range(regions.size()-1,-1,-1):
		if regions[k][1].has_point(p):
			return regions[k][0]
	return ""

func link(id,s,x,y,size=28,col=MILK,width=0.0):
	var l = tw(s,size,heavy)
	var area = Rect2(x-18,y-5,maxf(l+36,width),size*1.52+12)
	var h = hot(id,area)
	if h:
		skew(x-12,y+size*0.76,l+30,size*0.55,RED,8,-5)
	text_at(s,x,y,size,RICE if h else col,heavy)
	return h

func btn(id,s,x,y,w,h,active=true,fill=RED,col=MILK,font_size=26):
	var hover = active and hot(id,Rect2(x,y,w,h))
	if active and pad_help:
		if mode=="casting" and id=="aboard" and modal=="" and focus_item==call("cast_keys").size()-1:hover=true
		if modal in ["prompt","askfile"] and id==("confirm" if focus_item==1 else "cancel"):hover=true
	var c = (RICE if fill==RED else RED) if hover else fill
	var tc = (INK if fill==RED else RICE) if hover else col
	skew(x,y,w,h,c if active else Color(MIST,0.34),12,-2.0)
	if hover:lay("33",Rect2(x+3,y+h-17,w-8,19),GOLD,true)
	center(s,Vector2(x+w/2,y+h*0.49-1),font_size,tc if active else Color(MILK,0.42),heavy)

func close_x(id="back",p=Vector2(1534,62),shade=INK):
	var h = hot(id,Rect2(p-Vector2(30,30),Vector2(60,60)))
	blob(p,23,RED if h else shade)
	pen(p-Vector2(8,8),p+Vector2(8,8),RICE,3)
	pen(p-Vector2(8,-8),p+Vector2(8,-8),RICE,3)

func chevron(p,flip=false,col=RICE,size=11):
	var sign_f = -1 if flip else 1
	pen(p+Vector2(-sign_f*size*0.47,-size),p+Vector2(sign_f*size*0.47,0),col,3.5)
	pen(p+Vector2(-sign_f*size*0.47,size),p+Vector2(sign_f*size*0.47,0),col,3.5)

func cue(p):
	star(p,16+2*cos(4*tick),TAR)
	star(p,11+1.6*cos(4*tick),RICE)

func swap(next):
	mode = next
	focus_item = 0
	page_time = 0.0
	ui_hot = ""
	regions.clear()
