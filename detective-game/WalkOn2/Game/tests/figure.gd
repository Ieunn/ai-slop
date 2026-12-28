extends "res://src/actor.gd"
var frames=0
var folder=""
func _ready():
	prepare_pen()
	folder=OS.get_cmdline_user_args()[2]
	book=Edition.new()
	book.base=ProjectSettings.globalize_path("res://Book")
	rigs=JSON.parse_string(book.file_body("data/dolls.json"))
	book.data.art={"rig":"rig.png","coat":"coat.png","rain":"rain.png"}
	build_dolls()

func _draw():
	var k=frames
	slab(FULL,Color("f5cc98"))
	if k<6:
		for row in 2:
			var y=float(399+row*438)
			rule(Vector2(0,y),Vector2(1600,y),INK)
			for n in 8:
				var t=n/8.
				actor("rig" if row==0 else "coat",Vector2(105+198*n,y),1,1.13,t,1.,.2)
				label(str(n),100+n*198,y+30,20,INK,1)
	else:
		art("rain",FULL)
		for n in 4:
			var act=["","phone","","think"][n]
			actor("rig" if n<2 else "coat",Vector2(191+375*n,831),1 if n<2 else -1,1.83,.26,0.,.0,act)
		label("小祝，麻烦你接一下电话。",90,81,43,WHITE,0)
		label("给我留个座",904,81,62,GOLD,1)

func _process(_dt):
	frames+=1
	queue_redraw()
	if frames in [4,7]:
		await RenderingServer.frame_post_draw
		var img=get_viewport().get_texture().get_image()
		img.save_png(folder.path_join("figure"+str(frames)+".png"))
		img.resize(1120,630,Image.INTERPOLATE_LANCZOS)
		img.save_jpg(folder.path_join("figure"+str(frames)+".jpg"),.94)
	if frames==10:
		print("CHECK PASSED figures")
		get_tree().quit()
