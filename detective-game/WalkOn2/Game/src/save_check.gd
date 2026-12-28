extends RefCounted
## Reject incomplete, parseable saves as well as truncated JSON. The reader
## checks the previous copy before hiding a bad slot. Never modify either file.

static func present(row,keys):
	return row is Dictionary and row.has_all(keys)

static func number(x):
	return (x is int or x is float) and is_finite(x)

static func between(n,low,high):
	return number(n) and n==int(n) and n>=low and n<=high

static func triple(a):
	return a is Array and a.size()==3 and a[0] is bool and a[1] is bool and a[2] is bool

static func layout(a):
	if not (a is Array and a.size()==9):return false
	for r in 3:
		var mask=0
		for j in 3:
			var n=a[r*3+j]
			if not between(n,0,2):return false
			mask|=1<<int(n)
		if mask!=7:return false
	return true

static func bubble(row):
	return present(row,["who","text","mood","block","index"]) and row.who is String and row.text is String and row.block is String and number(row.index) and between(row.mood,0,2)

static func valid(d):
	if not (d.clock is String and d.agenda is String and d.room is String and d.segment is String):return false
	if not (d.previous is Array and d.get("pins",[]) is Array and d.get("told",{}) is Dictionary and d.get("seen",{}) is Dictionary):return false
	for k in ["stamp","playtime","x","y","line"]:
		if not number(d.get(k)):return false
	if d.has("told") and d.told.has("calls") and not layout(d.told.calls):return false
	if not d.say.is_empty() and not bubble(d.say):return false
	for row in d.log:
		if not bubble(row) or not row.has_all(["echo","place"]):return false
	for row in d.previous:
		if not bubble(row):return false
	for p in d.picks:
		if not present(p,["text","to","at","style"]) or not number(p.at) or not p.text is String:return false
	var q=d.task
	match d.act:
		"","poster":return true
		"film":return present(q,["x","y","waiting","hint","focus"]) and number(q.x) and number(q.y)
		"drawer":return present(q,["stage","side","aim"]) and between(q.stage,0,2) and number(q.side) and number(q.aim)
		"seats":return present(q,["result","served","keyboard","offset"]) and triple(q.served) and between(q.result,-1,2) and number(q.offset)
		"foley":return present(q,["play","spin","done","time","event","label"]) and triple(q.done) and between(q.play,0,2) and number(q.time) and between(q.event,0,999999)
		"calls":
			return present(q,["layout","pick","cursor","show","reaction","hint","message"]) and layout(q.layout) and between(q.pick,-1,8) and between(q.cursor,0,8) and between(q.show,-1,3) and between(q.reaction,-1,5)
		"walktest":
			if not present(q,["x","y","walking","to","dir","state","pause","speed","steps","spin","weight","turned","stamp","quiet"]):return false
			if not (q.steps is Array and q.steps.size()>0 and between(q.state,0,3)):return false
			for row in q.steps:
				if not row is Array or row.size()!=5:return false
				for n in row:
					if not number(n):return false
			return true
	return false
