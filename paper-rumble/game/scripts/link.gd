extends RefCounted
## Direct TCP on a LAN or one session through server/relay.py. The game never
## listens for connections unless the player explicitly creates a LAN room.
const PORT:=36143
const PROTOCOL:="PAPER-1.0"
var server:TCPServer
var peer:StreamPeerTCP
var state:="off"
var why:=""
var seat:=-1
var addr:=""
var room:="-"
var port:=PORT
var queue:Array=[]
var stash:PackedByteArray=PackedByteArray()
var write_queue:PackedByteArray=PackedByteArray()
var start_ms:int
var last_ms:int
var ping_sent:int
var ping:=-1
var resolver:=-1
var direct:=false
var lobby_server:=false
var public_rooms:Array=[]
var online:=0
var open_room:=false
var queued_code:=""
var notice:=""
var pending:=false

func enter_lobby(endpoint:String):
	join(endpoint,"*")

func create_room(is_public:bool):
	if state!="lobby" or pending: return
	notice=""
	pending=true
	send("CREATE OPEN" if is_public else "CREATE PRIVATE")

func quick():
	if state!="lobby" or pending: return
	notice=""
	pending=true
	send("QUICK")

func enter_room(code:String):
	if state!="lobby" or pending: return
	code=code.strip_edges()
	if not _valid_room(code):
		notice="请输入数字房间号"
		return
	notice=""
	pending=true
	send("JOIN "+code)

func leave_pair():
	if not lobby_server or not state in ["wait","paired"]: return
	pending=true
	queue.clear()
	state="leaving"
	send("LEAVE" if seat>=0 else "CANCEL")

static func _valid_room(code:String)->bool:
	return code.is_valid_int() and code.length() in range(4,9) and not code.contains("+") and not code.contains("-")

func invite()->String:
	return addr+(":"+str(port) if port!=PORT else "")+("/"+room if lobby_server and room not in ["-","*"] else "")

static func ips() -> Array:
	var results:Array=[]
	for x in IP.get_local_addresses():
		if not "." in x or ":" in x or x.begins_with("127.") or x.begins_with("169.254."): continue
		if x.begins_with("192.168."): results.push_front(x)
		else: results.append(x)
	if results.is_empty(): results.append("127.0.0.1")
	return results

func close():
	if resolver>=0:
		IP.erase_resolve_item(resolver)
		resolver=-1
	if peer: peer.disconnect_from_host()
	if server: server.stop()
	server=null
	peer=null
	state="off"
	stash.clear()
	write_queue.clear()
	queue.clear()
	seat=-1
	ping=-1
	ping_sent=0
	lobby_server=false
	open_room=false
	public_rooms.clear()
	online=0
	queued_code=""
	notice=""
	pending=false

func _fail(note:String):
	close()
	state="error"
	why=note

func host():
	close()
	why=""
	room="-"
	direct=true
	port=PORT
	server=TCPServer.new()
	if server.listen(PORT)!=OK:
		_fail("端口 %d 已被占用，请先关闭其他房间。"%PORT)
		return
	addr=ips()[0]
	state="hosting"
	seat=0

func join(endpoint:String,code:String=""):
	close()
	why=""
	direct=false
	room="-" if code.strip_edges()=="" else code.strip_edges()
	addr=endpoint.strip_edges()
	if "/" in addr:
		room=addr.get_slice("/",1).strip_edges()
		addr=addr.get_slice("/",0).strip_edges()
	lobby_server=code=="*"
	if lobby_server:
		if room!="*": queued_code=room
		room="*"
	elif room!="-" and not _valid_room(room):
		_fail("房间号需要 4 到 8 位数字")
		return
	port=PORT
	if ":" in addr:
		port=addr.get_slice(":",1).to_int()
		addr=addr.get_slice(":",0)
	if addr=="" or port<1 or port>65535:
		_fail("请填写 IPv4 地址或域名，端口范围为 1 至 65535。")
		return
	start_ms=Time.get_ticks_msec()
	if addr.is_valid_ip_address(): _dial(addr)
	else:
		state="resolving"
		resolver=IP.resolve_hostname_queue_item(addr,IP.TYPE_IPV4)
		if resolver<0: _fail("无法解析地址，请检查域名。")

func _dial(ip:String):
	state="dial"
	peer=StreamPeerTCP.new()
	if peer.connect_to_host(ip,port)!=OK: _fail("连接失败，请检查地址和端口。")

func send(line:String):
	if not peer or state in ["off","error"]: return
	write_queue.append_array((line+"\n").to_utf8_buffer())
	_flush()

func _flush():
	if write_queue.is_empty() or not peer: return
	var ret:=peer.put_partial_data(write_queue)
	if ret[0]!=OK:
		_fail("连接中断，对方可能已退出。")
		return
	write_queue=write_queue.slice(ret[1])

func _read(line:String):
	var fields:=line.split(" ",false)
	if fields.size()==0: return
	var what:String=fields[0]
	if what=="ERROR":
		_fail({"FULL":"该房间已有两人，请换个房间号。","VERSION":"两边版本不同，请使用同一个发行包。","CODE":"请检查房间号","GONE":"对方已离开房间。"}.get(fields[1] if fields.size()>1 else "","连接未成功，请检查房间设置。"))
		return
	if lobby_server:
		if what=="LOBBY":
			state="lobby"
			seat=-1
			room="-"
			queue.clear()
			pending=false
			notice="对手离开了房间" if fields.size()>1 and fields[1]=="LEFT" else ""
			open_room=false
			if not queued_code.is_empty():
				enter_room(queued_code)
				queued_code=""
			return
		if what=="LIST" and fields.size()>=2:
			online=fields[1].to_int()
			public_rooms.clear()
			for i in range(2,fields.size()):
				if _valid_room(fields[i]): public_rooms.append(fields[i])
			return
		if what=="NOTICE" and fields.size()>1:
			pending=false
			notice={"FULL":"房间已满","MISSING":"没找到这个房间","CODE":"请检查房间号"}.get(fields[1],"请重新选择房间")
			return
		if what=="ROOM" and fields.size()==4 and fields[2] in ["0","1"]:
			seat=fields[2].to_int()
			room=fields[1]
			open_room=fields[3]=="1"
			state="wait"
			notice=""
			pending=false
			return
	if direct and state=="hello":
		if line!="HI "+PROTOCOL+" -":
			send("ERROR VERSION")
			_fail("两边模式或版本不一致。直连无需房间号。")
			return
		send("SEAT 1")
		send("PAIRED")
		state="paired"
		ping_sent=0
		return
	if what=="SEAT" and state=="hello" and fields.size()==2 and fields[1] in ["0","1"]:
		seat=fields[1].to_int()
		state="wait"
		return
	if what=="PAIRED" and state=="wait":
		state="paired"
		ping_sent=0
		return
	if what=="PING" and fields.size()==2:
		send("PONG "+fields[1])
	elif what=="PONG" and fields.size()==2:
		ping=clampi(Time.get_ticks_msec()-fields[1].to_int(),0,9999)
	elif state=="paired" and what in ["PICK","F","HASH","AGAIN","LEAVE"]:
		queue.append(fields)

func poll():
	if state=="off" or state=="error": return
	var now:=Time.get_ticks_msec()
	if state=="resolving":
		if IP.get_resolve_item_status(resolver)==IP.RESOLVER_STATUS_DONE:
			var ip:=IP.get_resolve_item_address(resolver)
			IP.erase_resolve_item(resolver)
			resolver=-1
			_dial(ip)
		elif now-start_ms>7000 or IP.get_resolve_item_status(resolver)==IP.RESOLVER_STATUS_ERROR:
			_fail("域名解析失败，请检查服务器地址。")
		return
	if state=="hosting":
		if server.is_connection_available():
			peer=server.take_connection()
			peer.set_no_delay(true)
			server.stop()
			state="hello"
			start_ms=now
			last_ms=now
		return
	if not peer: return
	peer.poll()
	var status:=peer.get_status()
	if state in ["dial","hello"] and now-start_ms>10000:
		_fail("连接超时，请检查地址、端口及联网方式。")
		return
	if status==StreamPeerTCP.STATUS_CONNECTING: return
	if status!=StreamPeerTCP.STATUS_CONNECTED:
		_fail("无法连接房主或服务器。" if state in ["hello","dial"] else "连接已断开，对方可能已退出。")
		return
	if state=="dial":
		peer.set_no_delay(true)
		state="hello"
		send("HI "+PROTOCOL+" "+room)
		last_ms=now
		return
	var heartbeat:=state=="paired" or (lobby_server and state in ["lobby","wait","leaving"])
	if heartbeat and now-ping_sent>1500:
		send("PING "+str(now))
		ping_sent=now
	if heartbeat and now-last_ms>14000:
		_fail("连接超时，请重新加入")
		return
	_flush()
	if not peer: return
	var count:=mini(peer.get_available_bytes(),65536)
	if count<=0: return
	var data:=peer.get_data(count)
	if data[0]!=OK:
		_fail("无法读取对方消息。")
		return
	stash.append_array(data[1])
	last_ms=now
	while not stash.is_empty():
		var cut:=stash.find(10)
		if cut<0: break
		var raw:=stash.slice(0,cut)
		stash=stash.slice(cut+1)
		if cut>128:
			_fail("无效的房间数据。")
			return
		_read(raw.get_string_from_ascii())
		if not peer: return
	if stash.size()>128: _fail("房间数据格式错误。")
