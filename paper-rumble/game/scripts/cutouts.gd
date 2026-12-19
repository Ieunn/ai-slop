extends RefCounted
## Small vector cutouts drawn from reference/roster.png. Each component is
## rasterized once at boot so that joint animation never rasterizes an SVG.
const INK := "171425"
const PAPER := "fff9e7"
const PELT := ["a19fa2","af816b","916d85","fffdf7","fffef9","1c1b23","825449","f9bc35"]
const CORE := [
	"M -68,-55 Q -70,-86 -61,-115 Q -60,-121 -54,-119 Q -36,-116 -22,-104 Q -3,-109 21,-103 Q 37,-116 56,-118 Q 62,-119 62,-112 L 65,-74 Q 76,-35 71,14 C 68,87 48,106 -3,105 C -62,105 -77,80 -74,16 Q -74,-26 -68,-55Z",
	"M -56,-70 C -39,-109 26,-116 53,-74 Q 71,-77 68,-61 Q 68,-55 62,-52 C 66,-36 71,-21 68,1 C 71,48 57,88 32,96 C 11,104 -31,104 -48,89 C -75,70 -69,9 -65,-23 Q -63,-42 -63,-51 Q -78,-69 -65,-72Z",
	"M -61,-52 C -50,-108 31,-104 55,-69 Q 67,-52 68,-8 Q 75,30 62,66 C 58,96 38,104 0,103 C -57,105 -70,82 -69,39 Q -72,-20 -61,-52Z",
	"M -68,-43 C -67,-88 -19,-104 13,-100 C 51,-97 73,-72 80,-25 C 92,22 83,73 64,94 Q 48,114 -2,111 C -53,112 -77,99 -81,55 Q -90,5 -68,-43Z",
	"M -59,-47 C -58,-95 -21,-105 4,-104 C 42,-104 61,-82 61,-47 Q 61,-24 71,5 C 82,38 63,81 39,96 Q 14,111 -25,102 C -66,98 -77,69 -74,18 Q -73,-12 -59,-47Z",
	"M -52,-66 Q -42,-100 -10,-104 L -8,-117 L 0,-108 L 6,-119 L 9,-105 Q 46,-105 58,-70 C 64,-48 63,-19 71,18 C 84,96 30,108 -10,106 Q -71,106 -75,51 C -77,14 -66,-17 -52,-66Z",
	"M -70,-54 Q -62,-101 -30,-101 L -40,-106 Q -21,-112 -8,-106 L -3,-111 Q 10,-107 17,-104 L 13,-108 C 48,-107 66,-82 70,-62 L 75,-50 L 69,-53 L 77,-23 L 70,-28 C 84,1 76,59 48,85 C 19,112 -36,100 -56,83 C -76,66 -84,20 -72,-24 L -78,-20 L -72,-43 L -77,-40 L -73,-56Z",
	"M -65,-40 C -56,-87 -31,-107 0,-103 C 43,-104 60,-71 63,-34 C 78,21 76,56 55,85 C 43,103 18,110 -8,107 C -58,104 -80,70 -71,2Z"
]
const TAIL := [
	"M 8,-9 Q -10,-7 -37,-1 L -31,2 Q -62,6 -74,12 L -68,15 L -99,26 Q -80,31 -66,30 L -71,34 Q -35,36 -22,27 L -25,32 Q 0,25 14,15Z",
	"M 6,-20 Q -9,-9 -45,1 L -115,19 Q -57,27 -19,19 Q 7,17 18,9Z",
	"M 1,-10 C -30,-7 -47,12 -71,9 C -92,9 -93,-6 -102,-10 C -112,-13 -114,0 -104,13 C -77,45 -39,10 8,8Z",
	"M 10,-17 C -35,-30 -32,23 -9,20 Q 11,17 10,-17Z",
	"M 9,-15 L -42,6 L -38,9 L -45,18 L -35,16 L -34,21 Q -8,24 16,10Z",
	"M 10,-18 L -38,15 Q -11,25 13,18Z",
	"M -23,-17 L -69,34 L -65,38 L -60,37 L -36,60 L -32,57 L -29,61 L 8,4Z",
	"M 21,1 L -31,22 L -17,-19Z"
]
const WEB := "M -17,1 Q -22,-10 -16,-14 Q -12,-17 -6,-10 Q -1,-20 5,-11 Q 13,-20 17,-9 Q 24,7 10,12 C 1,16 -15,13 -17,1Z"
const PAD := "M -19,0 Q -18,-18 -5,-20 Q 15,-24 18,-9 C 26,13 9,22 -10,17 Q -23,13 -19,0Z"
var atlas:Dictionary={}

func _shape(path:String, fill:String, stroke:String=INK, thickness:float=5.6) -> String:
	return '<path d="'+path+'" fill="#'+fill+'" stroke="#'+stroke+'" stroke-width="'+str(thickness)+'"/>'

func _paint(path:String, fill:String) -> String:
	return '<path d="'+path+'" fill="#'+fill+'"/>'

func _line(path:String, col:String=INK, width:float=4.0) -> String:
	return '<path d="'+path+'" fill="none" stroke="#'+col+'" stroke-width="'+str(width)+'"/>'

func _dot(x:float,y:float,r:float,fill:String) -> String:
	return '<circle cx="%s" cy="%s" r="%s" fill="#%s"/>'%[x,y,r,fill]

func _bake(key:String,w:int,h:int,art:String,origin:Vector2=Vector2.ZERO):
	var img:=Image.new()
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%s %s %d %d" stroke-linecap="round" stroke-linejoin="round">%s</svg>'%[w,h,-w*0.5-origin.x,-h*0.5-origin.y,w,h,art]
	var code:=img.load_svg_from_string(svg,2.5)
	if code!=OK:
		push_error("Cutout %s failed to load"%key)
		return
	img.fix_alpha_edges()
	img.generate_mipmaps()
	atlas[key]=[ImageTexture.create_from_image(img),Rect2(Vector2(-w*0.5,-h*0.5)-origin,Vector2(w,h))]

func _part(key:String,path:String,base:String,detail:String="",w:int=200,h:int=270,origin:Vector2=Vector2.ZERO,edge:String=INK,thick:float=5.7):
	_bake(key+"!",w,h,_shape(path,PAPER,PAPER,thick+10),origin)
	_bake(key,w,h,_shape(path,base,edge,thick)+detail+_line(path,edge,thick),origin)

func _init():
	var chest:Array=[]
	# Dog with a penguin body and a short triangular scarf.
	chest.append(_paint("M -43,-10 Q -41,-54 0,-56 C 42,-59 51,-43 53,-8 C 70,46 53,80 12,82 C -37,85 -63,52 -43,-10Z","fffef9") +
		_paint("M -58,-110 L -38,-101 L -55,-90Z M 34,-98 L 54,-108 L 53,-89Z","ffffff") +
		_paint("M -72,5 Q -74,86 -8,93 Q 45,100 62,59 Q 48,113 -12,104 Q -73,104 -72,53Z","83828b")+
		_line("M -42,-85 Q -37,-91 -29,-92","cccacb",4.5))
	chest.append(_paint("M -27,-31 C -42,-48 -20,-59 12,-56 C 36,-58 59,-47 45,-30 Q 33,-23 37,1 C 47,44 39,77 10,79 C -28,83 -32,49 -23,5 Q -17,-20 -27,-31Z","fff9f2")+
		_line("M -30,-84 Q -24,-91 -11,-91","b3f6ed",4.3)+_dot(-3,-90,2.5,"e9ffff")+
		_paint("M -67,21 Q -71,83 -18,91 Q 27,99 52,79 Q 34,106 -6,100 Q -68,105 -67,46Z","925f51"))
	chest.append(_line("M -34,-31 l 4,-4 5,4 5,-4 5,4 M 37,-34 l 6,-4 5,4 5,-3 3,3","efabcd",3.4)+
		_paint("M -66,13 C -54,95 18,102 48,85 Q 34,108 -1,102 Q -64,108 -66,51Z","6c526f"))
	chest.append(_paint("M -83,12 Q -77,91 -8,96 Q 33,106 68,82 Q 50,115 -6,110 Q -82,115 -83,50Z","dce2ed")+
		_line("M 3,-21 l -3,5 M 12,-21 l 1,5 M 20,-20 l 4,3 M -12,-79 l -4,-4 M 26,-83 l 6,3",INK,4.4))
	chest.append(_paint("M -74,27 C -63,99 14,99 49,87 Q 17,116 -32,101 Q -74,100 -74,27Z","dadfeb"))
	chest.append(_paint("M -68,40 C -68,-7 -44,0 -42,-51 Q -37,-100 -7,-81 C 4,-76 34,-98 41,-65 Q 45,-12 58,10 C 78,65 34,108 -15,106 Q -67,108 -68,40Z","fffdf8")+
		_line("M 25,-43 L 34,-48 L 33,-40 L 40,-31 L 36,-29 L 41,-19",INK,3.3)+
		_paint("M -68,36 C -58,96 18,105 52,78 Q 7,127 -47,96 Q -69,84 -68,36Z","dadde7"))
	chest.append(_paint("M -64,-42 L -62,-57 L -67,-53 Q -63,-102 -19,-101 L 5,-99 Q 56,-104 69,-65 L 69,-43 L 76,-21 L 45,-4 L -69,-21Z","f6d864")+
		_shape("M -39,-70 Q -32,-96 13,-89 Q 50,-90 47,-67 L 51,-58 L 46,-55 L 50,-45 L 47,-42 L 49,-27 Q 13,-3 -39,-29 L -37,-41 L -44,-45 L -39,-51 L -44,-57 L -40,-61Z","f7d9b5","423845",3.7)+
		_paint("M -37,-67 Q -28,-95 3,-86 C 23,-92 49,-83 45,-63 Q 36,-43 23,-45 L 7,-42 L -10,-45 Q -36,-49 -37,-67Z","fff8e6")+
		_shape("M -74,-29 L 0,-13 L 75,-22 L 78,-7 L 3,-5 L -72,-13Z","515460","292637",4.7)+
		_line("M 2,-5 L -3,22 L 1,25 L -4,80","3c3643",3.5)+
		_paint("M -67,63 C -43,90 23,88 63,64 Q 41,108 -11,98 Q -57,95 -67,63Z","77574b"))
	chest.append(_paint("M -65,26 Q -63,89 14,93 Q 48,94 63,68 Q 44,120 -22,104 Q -70,96 -65,26Z","ec8c2f")+
		_line("M -13,-80 Q -4,-87 5,-85","ffdf73",5.0))

	for i in 8:
		_part("body"+str(i),CORE[i],"f0b570" if i==6 else PELT[i],chest[i],200,270)
		var tail_fill:String="6d5146" if i==6 else PELT[i]
		_part("tail"+str(i),TAIL[i],tail_fill,"",164,126,Vector2(48,-13),INK,4.4)
		var toes:String=["d6ad63","ac7d65","916d85","ffffff","ffaf38","d3ab63","84584a","fff0ba"][i]
		var foot_art:=""
		if i==3 or i==2:
			var pad_col:String="f29ab2" if i==2 else INK
			foot_art=_dot(1,5,7.5,INK)+_dot(1,5,5.8,pad_col)
			for pos in [Vector2(-10,-4),Vector2(-5,-10),Vector2(3,-11),Vector2(11,-6)]:
				foot_art+=_dot(pos.x,pos.y,4.3,INK)+_dot(pos.x,pos.y,3.0,pad_col)
		elif i==6:
			foot_art=_line("M -9,4 L -15,16 M 1,6 L 1,17 M 10,3 L 17,13",INK,4.1)
		_part("foot"+str(i),PAD if i in [2,3,6] else WEB,toes,foot_art,70,68,Vector2.ZERO,INK,5.0)
	_accessories()

func _accessories():
	_part("scarf","M -71,-26 Q -15,-9 69,-23 Q 58,-10 51,-9 L 9,21 Q 4,24 0,20 L -60,-14Z","ef4939",
		_paint("M -66,-21 Q -2,-4 56,-17 L 9,20 L 36,-9 Q -28,-3 -66,-21Z","b73334")+
		_line("M -53,-17 Q -33,-12 -21,-11","ff8c62",3),174,80,Vector2.ZERO,INK,5.0)
	_part("hat","M -103,8 Q -99,-6 -46,-6 L 2,-91 L 27,-108 L 40,-10 Q 99,-6 104,7 C 98,23 31,25 0,25 Q -104,24 -103,8Z","675297",
		_paint("M -103,8 C -24,18 44,17 101,6 C 96,27 -78,32 -103,8Z","463770")+
		_paint("M -44,-6 L 27,-108 L 3,-24Z","8065b8")+
		_line("M -48,-8 Q -3,3 41,-9 M 8,-68 L -8,-59 L 7,-50",INK,3.6)+
		_shape("M -44,-16 C -55,-53 -19,-58 -25,-14Z M 17,-13 C 18,-52 48,-48 37,-10Z","916d85",INK,3.9)+
		_shape("M -43,-17 Q -2,-6 38,-16 L 44,-5 Q 1,6 -48,-7Z","4f3d76",INK,3.6)+
		_dot(-11,-8,6,INK)+_dot(-11,-8,3.2,"ae88df")+_dot(1,-10,6,INK)+_dot(1,-10,3.1,"ae88df")+_dot(13,-7,5.2,INK)+_dot(13,-7,2.4,"ae88df"),240,162,Vector2(0,39),INK,4.6)
	_part("board","M -74,-34 L 73,-34 Q 80,-34 78,-25 L 63,41 L -88,38 Q -95,36 -92,29Z","3d3b42",
		_shape("M -67,-25 L 68,-25 L 55,30 L -82,28Z","535158",INK,3.1)+
		_line("M -65,-19 L -75,17","83808b",2.5)+_dot(68,4,2,"99efe0"),218,120,Vector2(6,0),INK,4.2)
	_part("stylus","M -4,-50 Q 1,-56 4,-50 L 4,36 L 0,50 L -4,36 Z","292837",
		_line("M 0,-45 L 0,-23","787889",2.8)+_dot(0,38,2.3,"c7affb"),42,140,Vector2.ZERO,INK,3.1)
	_part("hood","M -72,27 Q -79,23 -73,17 Q -86,13 -78,5 Q -88,-1 -80,-9 Q -86,-18 -75,-20 Q -73,-58 -17,-66 Q 47,-73 67,-23 Q 79,-25 77,-15 Q 88,-13 79,-1 Q 87,6 78,12 Q 84,21 74,24 L 70,35 Q 47,-17 6,-18 Q -52,-23 -71,37Z","fff4b8",
		_paint("M -75,21 Q -59,-30 3,-27 Q 63,-23 74,28 L 69,35 Q 43,-14 5,-18 Q -51,-22 -71,37Z","f4d481")+
		_line("M 3,-65 Q 16,-83 -1,-86",INK,4.4)+_dot(-6,-88,10.1,INK)+_dot(-6,-88,6.1,"ffffff")+
		_dot(-11,-41,12,INK)+_dot(-11,-41,8.1,"ffffff")+_dot(-10,-42,4.5,INK)+
		_dot(22,-39,12,INK)+_dot(22,-39,8.1,"ffffff")+_dot(21,-39,4.5,INK)+
		_shape("M -8,-25 Q 5,-33 18,-24 Q 22,-15 8,-13 Q -8,-12 -8,-25Z","f3969f",INK,4.0)+
		_line("M 1,-22 L 11,-21",INK,3),200,177,Vector2(0,32),INK,4.7)
	_part("ribbon","M -3,3 L -22,-51 L -48,-53 L -103,-6 L -65,-18 L -66,22 L -31,-42 L -9,4 L 8,-42 L 23,-59 L 48,-57 L 75,-4 L 40,-20 L 29,6 L 22,-49 L 9,-22 L 2,3Z","ff3033",
		_line("M -30,-40 L -23,-49 M 23,-48 L 25,-57",INK,3.5),210,115,Vector2(14,18),INK,4.3)
	_part("crest","M -58,-38 Q -10,10 53,-35 Q 52,0 8,9 Q -44,17 -58,-38Z","47606a",
		_line("M -44,-17 Q -12,9 30,-12","678289",3.7),150,86,Vector2(0,13),INK,4.5)
	_part("tuft","M -3,4 L -21,-11 L -13,-16 L -1,-2 L 2,-22 L 9,-21 L 4,-2 L 20,-16 L 25,-10 L 7,4Z",INK,"",70,52,Vector2(0,8),INK,2.8)
	_part("eel","M -10,-108 C 4,-116 21,-110 19,-90 Q 17,-77 11,-56 L 12,33 Q 9,127 -2,181 Q -12,137 -15,80 Q -24,3 -21,-54 L -23,-85 Q -32,-93 -26,-102 Q -20,-110 -10,-108Z","faf9f5",
		_paint("M -18,-53 Q -5,44 -4,126 L -3,164 Q -13,119 -14,77Z","dddded")+
		_dot(12,-74,7,INK)+_dot(-11,-42,8.5,INK)+_dot(3,-13,9,INK)+_dot(-8,18,8,INK)+_dot(3,48,8.5,INK)+_dot(-6,77,7.7,INK)+_dot(0,112,6,INK)+
		_shape("M -12,-91 L 11,-96 L 29,-94 L 26,-88 L -6,-86Z","ecebe7",INK,2.8)+
		_line("M 13,-93 L 16,-95 L 23,-94",INK,2)+
		_paint("M -23,-95 Q -25,-84 -18,-82 Q -10,-83 -11,-96 L -6,-97 Q -2,-84 9,-86 Q 15,-87 16,-100Z",INK)+
		_line("M -21,-96 L 13,-99",INK,3.3)+_dot(-2,-72,2.4,INK)+_dot(4,-68,1.9,INK)+_dot(-7,-68,1.8,INK)+_dot(-2,-64,1.8,INK)+_dot(5,-76,1.8,INK),
		88,325,Vector2(0,-36),INK,4.8)
