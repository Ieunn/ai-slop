extends RefCounted
## Physical bindings are kept outside rollback. The wire format represents
## moves, including leverless subframe directional changes, on either platform.
const R=preload("res://scripts/rules.gd")
const SAVE:="user://controls.cfg"
const AXIS_LT:=101
const AXIS_RT:=102
const MOUSE_BASE:=100000000
const BITS:=[R.LEFT,R.RIGHT,R.UP,R.DOWN,R.LP,R.MP,R.HP,R.LK,R.MK,R.HK,R.GRAB,R.PARRY,R.IMPACT,R.DASH]
const NAMES:=["向左","向右","跳跃","下蹲","轻拳","中拳","重拳","轻脚","中脚","重脚","投技","蓝防","迸发","冲刺"]
const MODERN_NAMES:=["向左","向右","跳跃","下蹲","必杀","辅助","超杀","轻攻击","中攻击","重攻击","投技","蓝防","迸发","冲刺"]
const MOD_BITS:=[R.LEFT,R.RIGHT,R.UP,R.DOWN,R.SPECIAL,R.ASSIST,R.SUPER,R.LP,R.MP,R.HP,R.GRAB,R.PARRY,R.IMPACT,R.DASH]
const DEFAULT:=[
	[KEY_A,KEY_D,KEY_W,KEY_S,KEY_U,KEY_I,KEY_O,KEY_J,KEY_K,KEY_L,KEY_SPACE,KEY_H,KEY_Y,KEY_N],
	[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_KP_4,KEY_KP_5,KEY_KP_6,KEY_KP_1,KEY_KP_2,KEY_KP_3,KEY_KP_7,KEY_KP_0,KEY_KP_9,KEY_KP_8]]
const LEVERLESS:=[KEY_A,KEY_D,KEY_SPACE,KEY_S,KEY_U,KEY_I,KEY_O,KEY_J,KEY_K,KEY_L,KEY_P,KEY_H,KEY_Y,KEY_N]
const COMPACT:=[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_BACKSLASH,KEY_COMMA,KEY_PERIOD,KEY_SLASH,KEY_SEMICOLON,KEY_SHIFT,KEY_APOSTROPHE,KEY_MINUS]
const PAD:=[JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_A,JOY_BUTTON_B,AXIS_RT,JOY_BUTTON_LEFT_STICK,AXIS_LT,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_STICK]
const SHORT_PAD:={JOY_BUTTON_DPAD_LEFT:"←",JOY_BUTTON_DPAD_RIGHT:"→",JOY_BUTTON_DPAD_UP:"↑",JOY_BUTTON_DPAD_DOWN:"↓",JOY_BUTTON_X:"X",JOY_BUTTON_A:"A",JOY_BUTTON_B:"B",JOY_BUTTON_Y:"Y",JOY_BUTTON_LEFT_SHOULDER:"LB",JOY_BUTTON_RIGHT_SHOULDER:"RB",JOY_BUTTON_LEFT_STICK:"LS",JOY_BUTTON_RIGHT_STICK:"RS",AXIS_LT:"LT",AXIS_RT:"RT"}
const SHORT_KEY:={KEY_BRACKETLEFT:"[",KEY_BRACKETRIGHT:"]",KEY_BACKSLASH:"\\",KEY_SEMICOLON:";",KEY_APOSTROPHE:"'",KEY_MINUS:"-",KEY_COMMA:",",KEY_PERIOD:".",KEY_SLASH:"/",KEY_SPACE:"空格",KEY_LEFT:"←",KEY_RIGHT:"→",KEY_UP:"↑",KEY_DOWN:"↓",KEY_SHIFT:"Shift",KEY_CTRL:"Ctrl",KEY_ALT:"Alt",KEY_KP_0:"Num 0",KEY_KP_1:"Num 1",KEY_KP_2:"Num 2",KEY_KP_3:"Num 3",KEY_KP_4:"Num 4",KEY_KP_5:"Num 5",KEY_KP_6:"Num 6",KEY_KP_7:"Num 7",KEY_KP_8:"Num 8",KEY_KP_9:"Num 9"}
const RESERVED:=[KEY_ESCAPE,KEY_F1,KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_F6,KEY_F7,KEY_F8,KEY_F9,KEY_F10,KEY_F11,KEY_M,KEY_R,KEY_ENTER,KEY_KP_ENTER,KEY_BACKSPACE]
var keys:Array=DEFAULT.duplicate(true)
var pads:Array=[PAD.duplicate(),PAD.duplicate()]
var down:Dictionary={}
var axes:Dictionary={}
var buttons:Dictionary={}
var pulse:=[0,0]
var edges:=[[],[]]
var last_dir:=[5,5]
var pad_last:=false
var modern:=[false,false]
var compact:=true
var single_pad:=1

func load_keys():
	var cfg=ConfigFile.new()
	if cfg.load(SAVE)!=OK: return
	for side in 2:
		for src in ["keyboard","pad"]:
			var values=cfg.get_value(src,str(side),[])
			if values is Array and values.size()==BITS.size() and values.all(func(x): return typeof(x)==TYPE_INT):
				if src=="pad": pads[side]=values
				elif side==0 and not cfg.has_section_key("options","layout") and values==[KEY_A,KEY_D,KEY_W,KEY_S,KEY_U,KEY_I,KEY_O,KEY_J,KEY_K,KEY_L,KEY_H,KEY_SPACE,KEY_P,KEY_N] and not KEY_Y in cfg.get_value("keyboard","1",[]):
					keys[side]=DEFAULT[0].duplicate()
				else: keys[side]=values
		modern[side]=bool(cfg.get_value("modern",str(side),false))
	_refresh_compact()
	single_pad=clampi(cfg.get_value("options","single",1),0,1)

func save_keys():
	var cfg=ConfigFile.new()
	for side in 2:
		cfg.set_value("keyboard",str(side),keys[side])
		cfg.set_value("pad",str(side),pads[side])
		cfg.set_value("modern",str(side),modern[side])
	cfg.set_value("options","single",single_pad)
	cfg.set_value("options","layout",4)
	cfg.save(SAVE)

func key_name(side:int,i:int,pad:bool=false) -> String:
	var code:int=pads[side][i] if pad else keys[side][i]
	if pad: return SHORT_PAD.get(code,"B"+str(code+1))
	if code>=MOUSE_BASE: return "鼠标 "+str(code-MOUSE_BASE)
	return SHORT_KEY.get(code,OS.get_keycode_string(code))

func _refresh_compact():
	# Fallback punctuation keys are only safe while the second keyboard
	# has its default layout and none of the first player's keys overlap.
	compact=keys[1]==DEFAULT[1]
	for code in keys[0]:
		if code in COMPACT:
			compact=false
			return

func install_layout(side:int,layout:Array) -> String:
	# A preset never silently steals the second seat's custom keyboard keys.
	for code in layout:
		if code in keys[1-side]: return "另一个玩家正在用 "+SHORT_KEY.get(code,OS.get_keycode_string(code))
	keys[side]=layout.duplicate()
	_refresh_compact()
	clear()
	save_keys()
	return ""

func restore(side:int,pad:bool) -> String:
	if not pad: return install_layout(side,DEFAULT[side])
	pads[side]=PAD.duplicate()
	clear()
	save_keys()
	return ""

func bind(side:int,pad:bool,slot:int,code:int) -> String:
	var map:Array=pads[side] if pad else keys[side]
	if not pad:
		if code in RESERVED: return "这个键留给菜单和训练了，换一个试试"
		if code in keys[1-side]: return "另一个玩家正在用这个键"
	elif code in [JOY_BUTTON_START,JOY_BUTTON_BACK,JOY_BUTTON_GUIDE]: return "这个键留给菜单了，换一个试试"
	var other:int=map.find(code)
	if other!=-1: map[other]=map[slot]
	map[slot]=code
	if not pad: _refresh_compact()
	clear()
	save_keys()
	return ""

func clear():
	down.clear()
	buttons.clear()
	pulse=[0,0]
	axes.clear()
	edges=[[],[]]
	last_dir=[5,5]

func side_for(device:int,couch:bool) -> int:
	if not couch: return 0
	var all:=Input.get_connected_joypads()
	if all.size()==1: return single_pad
	return clampi(all.find(device),0,1)

func pad_index(side:int,couch:bool) -> int:
	for device in Input.get_connected_joypads():
		if side_for(device,couch)==side: return device
	return -1

static func key_code(e:InputEventKey) -> int:
	if e.keycode in [KEY_SHIFT,KEY_ALT,KEY_CTRL]: return e.keycode
	return e.physical_keycode if e.physical_keycode else e.keycode

static func capture_code(e:InputEvent,pad:bool) -> int:
	if not pad:
		if e is InputEventKey and e.pressed and not e.echo: return key_code(e)
		if e is InputEventMouseButton and e.pressed and e.button_index not in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]: return MOUSE_BASE+int(e.button_index)
	else:
		if e is InputEventJoypadButton and e.pressed: return e.button_index
		if e is InputEventJoypadMotion and e.axis_value>0.63 and e.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
			return AXIS_LT if e.axis==JOY_AXIS_TRIGGER_LEFT else AXIS_RT
	return -1

func _keymask(side:int) -> int:
	var out:=0
	for i in BITS.size():
		if down.has(keys[side][i]) or (side==1 and compact and down.has(COMPACT[i])):
			out|=BITS[i]
	return out

func _padmask(device:int,side:int) -> int:
	if device<0: return 0
	var out:=0
	for i in BITS.size():
		var b:int=pads[side][i]
		if b==AXIS_LT or b==AXIS_RT:
			if Input.get_joy_axis(device,JOY_AXIS_TRIGGER_LEFT if b==AXIS_LT else JOY_AXIS_TRIGGER_RIGHT)>0.38: out|=BITS[i]
		elif b<JOY_BUTTON_MAX and Input.is_joy_button_pressed(device,b): out|=BITS[i]
	var ax:=Input.get_joy_axis(device,JOY_AXIS_LEFT_X)
	var ay:=Input.get_joy_axis(device,JOY_AXIS_LEFT_Y)
	if ax < -0.4: out|=R.LEFT
	if ax > 0.4: out|=R.RIGHT
	if ay < -0.48: out|=R.UP
	if ay > 0.4: out|=R.DOWN
	return out

func _edge(side:int,mask:int):
	var d:=R.dir_num(R.clean(mask))
	if d==last_dir[side]: return
	last_dir[side]=d
	edges[side].append(d)
	if edges[side].size()>4: edges[side].pop_front()

func feed(ev:InputEvent,couch:bool):
	if (ev is InputEventKey and not ev.echo) or ev is InputEventMouseButton:
		var k:int=key_code(ev) if ev is InputEventKey else MOUSE_BASE+int(ev.button_index)
		if ev.pressed:
			down[k]=true
			pad_last=false
		else: down.erase(k)
		for side in 2:
			var i:int=keys[side].find(k)
			if i<0 and side==1 and compact: i=COMPACT.find(k)
			if i<0: continue
			if i<4: _edge(side,_keymask(side)|_padmask(pad_index(side,couch),side))
			elif ev.pressed: pulse[side]|=BITS[i]
	elif ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
		var side:=side_for(ev.device,couch)
		var code:=capture_code(ev,true)
		if code>=0:
			pad_last=true
			var i:int=pads[side].find(code)
			if i>=4: pulse[side]|=BITS[i]
		_edge(side,_keymask(side)|_padmask(ev.device,side))

func sample(side:int,couch:bool) -> int:
	var mask:int=R.clean(pulse[side]|_keymask(side)|_padmask(pad_index(side,couch),side))
	pulse[side]=0
	_edge(side,mask)
	var path:Array=edges[side]
	if path.size()>1 and path[-1]==5 and path[-2] in [7,8,9] and mask&15==0:
		mask|=R.UP
	if modern[side]:
		var modern_mask:int=R.MODERN
		for i in BITS.size():
			if mask&BITS[i]: modern_mask|=MOD_BITS[i]
		mask=modern_mask
	for j in clampi(path.size()-1,0,3): mask|=int(path[j])<<(R.SUBSHIFT+4*j)
	path.clear()
	return mask

func navigation(ev:InputEvent,couch:bool) -> Array:
	var side:=0
	var cmd:=""
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var k:int=ev.keycode
		if k in DEFAULT[1] or k in COMPACT or k==KEY_V: side=1
		match k:
			KEY_W,KEY_UP: cmd="up"
			KEY_S,KEY_DOWN: cmd="down"
			KEY_A,KEY_LEFT: cmd="left"
			KEY_D,KEY_RIGHT: cmd="right"
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: cmd="accept"
			KEY_J,KEY_U,KEY_KP_1,KEY_KP_4,KEY_COMMA,KEY_BRACKETLEFT: cmd="lock"
			KEY_K,KEY_KP_2,KEY_PERIOD,KEY_BACKSPACE: cmd="cancel"
			KEY_ESCAPE: cmd="esc"
			KEY_Q: cmd="stage-"
			KEY_E: cmd="stage+"
			KEY_TAB: cmd="option"
			KEY_C,KEY_V: cmd="style"
			KEY_F3: cmd="bindings"
			KEY_F4: cmd="infinite"
			KEY_F6: cmd="history"
			KEY_F7: cmd="guide_flip"
			KEY_F8: cmd="reset_bind"
			KEY_F9: cmd="trial"
			KEY_F1: cmd="dummy"
			KEY_F2: cmd="boxes"
			KEY_R: cmd="reset"
			KEY_M: cmd="sound"
			KEY_F10: cmd="motion"
			KEY_F11: cmd="fullscreen"
			KEY_F5: cmd="guide"
	elif ev is InputEventJoypadButton and ev.pressed:
		side=side_for(ev.device,couch)
		match ev.button_index:
			JOY_BUTTON_DPAD_UP: cmd="up"
			JOY_BUTTON_DPAD_DOWN: cmd="down"
			JOY_BUTTON_DPAD_LEFT: cmd="left"
			JOY_BUTTON_DPAD_RIGHT: cmd="right"
			JOY_BUTTON_A,JOY_BUTTON_X: cmd="lock"
			JOY_BUTTON_B: cmd="cancel"
			JOY_BUTTON_Y: cmd="option"
			JOY_BUTTON_RIGHT_STICK: cmd="style"
			JOY_BUTTON_LEFT_STICK: cmd="infinite"
			JOY_BUTTON_LEFT_SHOULDER: cmd="stage-"
			JOY_BUTTON_RIGHT_SHOULDER: cmd="stage+"
			JOY_BUTTON_START: cmd="esc"
			JOY_BUTTON_BACK: cmd="guide"
	elif ev is InputEventJoypadMotion and ev.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var tag:int=ev.device*8+ev.axis
		if abs(ev.axis_value)<0.36: axes[tag]=0
		elif abs(ev.axis_value)>0.62 and axes.get(tag,0)!=signf(ev.axis_value):
			pad_last=true
			axes[tag]=signf(ev.axis_value)
			side=side_for(ev.device,couch)
			if ev.axis==JOY_AXIS_LEFT_X: cmd="left" if ev.axis_value<0 else "right"
			else: cmd="up" if ev.axis_value<0 else "down"
	return [cmd,side]

func vibrate(side:int,couch:bool,power:float):
	var id:=pad_index(side,couch)
	if id>=0: Input.start_joy_vibration(id,power*0.65,power,0.07+0.05*power)
