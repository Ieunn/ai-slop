extends RefCounted
## The relay only forwards input. Store compact pre-tick state for a few ticks.
## Prediction repeats the last remote mask. Only late changes require a rewind.
const R=preload("res://scripts/rules.gd")
const DELAY:=2
const WINDOW:=10
const RETAIN:=35

var game
var side:int
var own:Dictionary={}
var real:Dictionary={}
var used:Dictionary={}
var history:Dictionary={}
var event_keys:Dictionary={}
var confirmed:=DELAY-1
var dirty:=-1
var rollbacks:=0
var stalling:=false
var mismatch:=false
var output:Array=[]
var sounds:Array=[]
var checks:Dictionary={}
var remote_checks:Dictionary={}
var pending:=0
var pending_dirs:Array[int]=[]

func _init(sim,index:int):
	game=sim
	side=index
	for t in DELAY:
		own[t]=0
		real[t]=0

func receive(t:int, mask:int) -> bool:
	if t<=confirmed: return true
	if t!=confirmed+1 or t>game.s.n+WINDOW+60 or mask<0 or mask>R.MASK:
		return false
	real[t]=mask
	confirmed=t
	if used.has(t) and used[t]!=mask:
		dirty=t if dirty<0 else mini(t,dirty)
	return true

func _play(t:int):
	history[t]=game.s.duplicate(true)
	var remote:int=real.get(t,real.get(confirmed,0)&R.BASE_MASK)
	used[t]=remote
	if side==0: game.step(own[t],remote)
	else: game.step(remote,own[t])
	if not event_keys.has(t): event_keys[t]={}
	for ev in game.events:
		var k:String="%s.%s.%s"%[ev.kind,ev.i,ev.a]
		if not event_keys[t].has(k):
			sounds.append(ev)
			event_keys[t][k]=true

func reconcile():
	if dirty<0: return
	var present:int=game.s.n
	if not history.has(dirty):
		mismatch=true
		return
	game.s=history[dirty].duplicate(true)
	for t in range(dirty,present):
		_play(t)
	dirty=-1
	rollbacks+=1

func verify(t:int,code:int):
	remote_checks[t]=code
	_compare(t)

func _compare(t:int):
	if checks.has(t) and remote_checks.has(t):
		if checks[t]!=remote_checks[t]: mismatch=true
		remote_checks.erase(t)
		checks.erase(t)

# If prediction reaches its limit, the game has to stop advancing. Preserve
# movement edges as well as button taps until the next packet can go out.
func _queue_direction(d:int):
	if d<=0 or (not pending_dirs.is_empty() and pending_dirs[-1]==d): return
	pending_dirs.append(d)
	if pending_dirs.size()>4: pending_dirs.pop_front()

func _sample_during_stall(mask:int):
	pending|=mask&(R.BASE_MASK&~15)
	for j in 3: _queue_direction((mask>>(R.SUBSHIFT+j*4))&15)
	_queue_direction(R.dir_num(mask))

func _resume_input(mask:int) -> int:
	if pending_dirs.is_empty(): return mask
	_sample_during_stall(mask)
	var bits:=pending|(mask&15)
	var last:int=pending_dirs.pop_back()
	if last==5 and not pending_dirs.is_empty() and pending_dirs[-1] in [7,8,9]: bits|=R.UP
	for j in pending_dirs.size(): bits|=pending_dirs[j]<<(R.SUBSHIFT+4*j)
	pending_dirs.clear()
	pending=0
	return bits

# UI strings may change independently of the simulation. Do not mutate
# the rollback snapshot, including the label's remaining display time.
static func checkpoint(state:Dictionary) -> int:
	var compact:=state.duplicate()
	compact.p=state.p.duplicate()
	for i in compact.p.size():
		var fighter:Dictionary=state.p[i].duplicate()
		fighter.erase("label")
		fighter.erase("label_t")
		fighter.erase("alert")
		fighter.erase("alert_t")
		compact.p[i]=fighter
	return hash(compact)

func tick(mask:int):
	output.clear()
	sounds.clear()
	reconcile()
	var t:int=game.s.n
	stalling=t>confirmed+WINDOW
	if stalling:
		_sample_during_stall(mask)
		return
	var send_at:int=t+DELAY
	own[send_at]=_resume_input(mask)
	output.append("F %d %d"%[send_at,own[send_at]])
	_play(t)
	var at:=t-WINDOW-2
	if at>0 and at%120==0:
		var code:=checkpoint(history[at])
		checks[at]=code
		output.append("HASH %d %d"%[at,code])
		_compare(at)
	for store in [own,real,used,history,event_keys]:
		store.erase(t-RETAIN)
