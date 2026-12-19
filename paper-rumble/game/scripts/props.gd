extends "res://scripts/cutouts.gd"
## Same ink, cut line and paper shadow as the puppets. Long weapons are
## authored with the handle at (0, 0) and the tip along the positive X axis.
func _init():
	super()
	_quin()
	_radio()
	_truck()
	_coat()
	_tavern()
	_rigging()
	_kenny()
	_pit()

func _quin():
	_part("lance","M -91,-1 L -76,-8 L 74,-6 L 78,-13 L 91,-10 L 108,-16 L 145,0 L 108,15 L 90,9 L 75,12 L 72,6 L -77,6Z","aa4e34",
		_paint("M -73,-5 L 88,-4 L 79,0 L -77,0Z","f1b36c")+
		_shape("M 87,-6 L 107,-15 L 144,0 L 107,14 L 87,7 L 98,0Z","fff1cc",INK,3.8)+
		_paint("M 99,0 L 142,0 L 107,12 L 89,6Z","7eadc9")+
		_line("M 76,-10 L 74,10 M 82,-9 L 81,7 M -76,-4 L -76,3","ffc24b",4),272,60,Vector2(-26,0),INK,4.4)
	_part("tassel","M 1,-9 Q -17,-13 -34,-6 Q -47,-2 -65,-9 L -52,4 L -59,10 Q -44,17 -23,8 Q -13,4 -2,9 L 6,3 Z","ff4e3b",
		_line("M -33,1 Q -25,-4 -12,-3","ffb94b",3),103,55,Vector2(30,0),INK,3.4)
	_part("blackblade","M -37,-1 L -31,-10 L -20,-7 L 14,-6 L 13,-28 L 24,-25 L 31,-15 L 109,-18 L 143,0 L 108,16 L 29,14 L 24,28 L 12,28 L 14,6 L -23,6 L -33,9Z","302d46",
		_paint("M 31,-12 L 110,-16 L 139,-1 L 32,-2Z","535271")+
		_paint("M 30,10 L 110,8 L 141,0 L 108,16 L 30,14Z","b0b9dd")+
		_line("M 19,-22 L 19,22 M -30,-3 L -30,3","ffc741",5)+
		_line("M 43,-9 L 85,-11 M 95,-11 L 106,-12","cbcce5",2.5),220,88,Vector2(-53,0),INK,4)
	_part("ball","M 0,-35 A 35,35 0 1,1 -0.1,-35 Z","ff892a",
		_paint("M -30,15 Q 9,34 31,-13 Q 39,9 18,28 Q -12,43 -30,15","db4827")+
		_line("M 3,-34 Q -20,-5 6,34 M -33,-6 Q 3,-12 34,-1 M -26,-21 Q -9,-4 -26,19 M 26,-21 Q 4,-4 26,19",INK,3.5)+
		_line("M -18,-21 Q -13,-27 -7,-26","ffda83",4),97,97,Vector2.ZERO,INK,4.4)

func _radio():
	_part("radio","M -18,-24 L -14,-24 L -13,-46 Q -9,-51 -7,-46 L -7,-25 L 16,-25 Q 22,-24 22,-18 L 20,24 Q 19,31 12,31 L -15,31 Q -21,30 -21,24 L -22,-18Z","ffd038",
		_shape("M -14,-17 H 14 V -3 H -14 Z","423749",INK,3)+
		_line("M -9,-10 L 2,-10","80f9dd",3)+
		_line("M -12,7 H 12 M -12,14 H 12 M -10,21 H 10",INK,3.6)+
		_dot(10,-10,2.5,"fd6143"),69,105,Vector2(0,7),INK,4)

func _truck():
	# The drawing board unfolds into the side of a toy dump truck.
	_part("tipper","M -114,-64 L 52,-64 L 61,-104 L 124,-104 Q 136,-103 141,-91 L 159,-58 L 175,-51 L 177,-12 L 151,-9 L 92,-7 L -84,-7 L -110,-47Z","f4b137",
		_paint("M -99,-25 L 173,-25 L 176,-9 L -87,-8Z","c9513d")+
		_shape("M 73,-94 L 128,-94 L 146,-60 L 73,-60Z","8de6ec",INK,4.2)+
		_paint("M 83,-91 L 99,-91 L 84,-63 L 75,-63Z M 125,-91 L 139,-63 L 112,-64 Z","d4fff4")+
		_line("M 109,-93 L 113,-62 M 61,-66 L 58,-30 M 73,-49 H 86 M 151,-21 H 168",INK,4)+
		_shape("M -113,-65 L 50,-66 L 37,-26 L -90,-26Z","76569d",INK,4)+
		_line("M -93,-54 L -79,-37 M -75,-54 L -61,-37 M -55,-54 L -41,-37","b994f1",5)+
		_line("M -23,-54 H -7 L -15,-46 Q -2,-48 -6,-39 Q -10,-33 -22,-36 M 5,-54 H 21 L 13,-46 Q 26,-48 22,-39 Q 18,-33 6,-36",PAPER,4)+
		_shape("M 155,-47 L 173,-46 L 174,-33 L 156,-32Z","fff9c6",INK,3),327,139,Vector2(-31,55),INK,5)
	_part("wheel","M 0,-24 A 24,24 0 1 1 -0.1,-24Z","38314d",
		_dot(0,0,13,INK)+_dot(0,0,9,"fad782")+_dot(0,0,4,INK)+_line("M -16,-9 L -11,-14 M 11,14 L 16,9","a6a4c7",3),75,75,Vector2.ZERO,INK,4)
	_part("star","M -7,-28 Q 0,-49 9,-27 L 15,-15 L 33,-11 Q 47,-6 33,5 L 23,14 L 25,30 Q 26,43 10,35 L 0,29 L -16,37 Q -30,42 -26,25 L -24,13 L -37,0 Q -44,-9 -30,-12 L -15,-15Z","ffc75f",
		_paint("M -24,9 Q 13,19 23,-11 L 37,-5 L 21,12 L 23,35 L 0,26 L -24,35Z","f77897")+
		_line("M -2,-20 L -6,-9 L -19,-6","ffffcd",5),110,110,Vector2.ZERO,INK,4)

func _coat():
	_part("puffer","M -73,-34 Q -65,-51 -38,-35 Q -17,-24 2,-24 Q 28,-24 55,-41 Q 69,-46 76,-32 L 78,-14 Q 82,-5 75,5 Q 82,23 72,40 Q 78,59 60,74 Q 55,97 -4,101 Q -52,103 -63,77 Q -82,66 -76,45 Q -86,26 -78,8 Q -87,-8 -73,-34Z","3b4f74",
		_paint("M -64,67 Q -6,89 64,61 Q 57,93 -5,98 Q -54,97 -64,67","2e3459")+
		_line("M -75,5 Q 0,32 74,4 M -73,39 Q 0,66 71,38 M -57,70 Q 0,87 58,69 M 1,-9 L 1,96","20223d",4)+
		_line("M -66,-26 Q 2,12 69,-30","f1a637",10)+
		_line("M -48,-14 Q 5,7 57,-24 M 5,-6 V 89","ffd970",3)+
		_dot(9,7,6,INK)+_dot(9,8,3,"ffcb51")+
		_line("M 41,30 L 53,29 M -55,51 L -43,62","ddd4c4",4),200,179,Vector2(0,-29),INK,4.6)

func _tavern():
	for gold in [false,true]:
		_part("goldcard" if gold else "card","M -26,-32 Q -25,-40 -18,-40 L 20,-40 Q 27,-40 27,-33 V 35 Q 26,41 19,41 H -19 Q -26,40 -26,32Z","ffd762" if gold else "ffa761",
			_shape("M -19,-30 L 18,-30 L 19,30 L -19,30Z","c35532" if gold else "813643",INK,3)+
			_shape("M -13,0 L 1,-23 L 14,0 L 0,22 Z","fff4ac" if gold else "9be4ea",INK,3)+
			_paint("M -11,0 H 11 L 0,18Z","ffbd2b" if gold else "4382bf")+
			_dot(-17,-30,4,"fff6bf")+_dot(17,30,4,"fff6bf"),80,108,Vector2.ZERO,INK,3.8)
	_part("seal","M -9,16 Q -9,7 -13,-6 Q -25,-25 -4,-29 Q 18,-32 17,-14 L 10,12 L 11,16 L 32,19 L 34,36 H -34 L -33,19Z","ea523a",
		_paint("M -29,25 L 29,25 L 28,34 H -29 Z","9a3440")+_line("M -12,11 H 11","ffcd5a",6),96,93,Vector2.ZERO,INK,4)
	_part("glider","M -64,-28 L 72,0 L -52,34 L -27,7Z","fff2dc",
		_shape("M -27,7 L 66,0 L -30,23Z","94bdd1",INK,3)+
		_paint("M 5,-11 L 22,-8 L -6,3 L -24,4Z","f95e45")+
		_line("M -26,7 L 65,0",INK,3),167,93,Vector2.ZERO,INK,4.4)

func _rigging():
	_part("pivot","M 0,-33 L 28,-17 L 29,15 L 0,34 L -29,15 L -29,-17 Z","404171",
		_shape("M 0,-23 L 20,-10 L 18,12 L 1,23 L -19,11 L -20,-11 Z","54c5ea",INK,3)+
		_dot(0,0,12,INK)+_dot(0,0,7,"b7fcfe")+_line("M -8,-14 L -2,-17","ffffff",3),87,92,Vector2.ZERO,INK,4)

func _kenny():
	_part("throwblade","M -26,-7 H 11 V -21 H 21 L 23,-10 L 84,-10 L 108,0 L 83,10 L 23,10 V 21 H 10 V 7 H -26Z","ffbd41",
		_paint("M 23,-9 L 86,-8 L 107,0 L 85,8 H 23 Z","f4ffea")+
		_paint("M 23,0 H 104 L 85,8 H 24Z","5acad0")+
		_line("M 21,-10 L 22,10 M -21,-3 L 4,-3",INK,3),162,69,Vector2(-40,0),INK,4.3)
	_part("fork","M -43,-3 L -37,-9 H 10 L 16,-5 L 68,-5 L 76,-16 L 112,-16 L 109,-10 L 81,-8 L 80,8 L 109,10 L 112,16 L 76,16 L 68,5 H 16 L 10,9 H -37Z","dbdcef",
		_shape("M -38,-6 H 9 L 14,0 L 8,6 H -38Z","b05e42",INK,2.7)+_dot(-25,0,3,"ffde86"),183,60,Vector2(-34,0),INK,3.3)
	_part("grill","M -39,-7 Q -59,-10 -53,9 Q -50,23 0,23 Q 43,24 52,10 Q 61,-8 39,-8 Q 7,2 -39,-7Z","e36b3c",
		_paint("M -49,8 Q 6,23 52,5 Q 41,25 -6,20 Q -41,20 -49,8","ae3d35")+
		_line("M -27,0 L -34,10 M -9,3 L -15,12 M 11,4 L 5,13 M 30,1 L 24,11","863235",4)+
		_line("M -42,-1 L -35,1 M 17,1 L 24,0","ffd078",3),141,62,Vector2(0,-7),INK,4.2)

func _pit():
	var checks:=""
	for j in 3:
		for i in 5:
			if (i+j)%2==0:
				checks+=_paint("M %s,%s h 11 v 11 h -11Z"%[i*11,j*11-33],INK)
	_part("flag","M 0,-33 H 55 V 0 H 0 V 17 H -5 V -35 Z","fff8dc",checks,85,80,Vector2(-25,10),INK,3.3)
	_part("phones","M -35,0 Q -32,-61 23,-53 Q 59,-47 60,-9 L 49,-9 Q 46,-49 4,-43 Q -26,-37 -23,-2 L -18,16 L -8,30 L 22,33 L 26,41 L -12,36 L -31,20 Z","e64a32",
		_dot(-28,1,19,INK)+_dot(-28,1,14,"e44539")+_dot(-28,1,8,"ffcf5b")+
		_shape("M 14,31 H 33 V 42 H 14 Z","373451",INK,3),136,134,Vector2(-7,6),INK,3.5)
