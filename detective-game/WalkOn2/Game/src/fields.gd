extends RefCounted
## The schema describes the input needed by the drawing and action code.
## Unknown extra fields are retained. "each" is a variable list, "*" a map.
const PAIR=["s","s"]
const XY=["n","n"]
const BOX=["n","n","n","n"]
const FIELD={
 "settings":{
	"title":"s","subtitle":"s","episode":"s","tag":"s","intro":"s","start":{"place":"s","x":"n","y":"n"},
	"colors":{"*":"s"},
	"defaults":{"help":"n","motion":"n","font":"n","music":"n","sound":"n","full":"n","auto":"n","speed":"n"},
	"walk":{"near":"n","automatic_after":"n","actor":"n","links":"n","rain":"n","?speed":"n","?accel":"n","?overlap":"n"},
	"text":{"size":"n","large":"n","seconds_per_char":"n","hold":"n"},"keys":{"*":["each","s"]}
 },
 "rooms":{"*":{"name":"s","art":"s","ground":"n","player":"n","hint":"s","?aside":"s","left":"s","right":"s",
	"spots":["each",{"id":"s","x":"n","y":"n","act":"s","label":"s","?walk":"n","?feet":"n","?reach":XY,"?stand":"n","?height":"n","?when":"s","?actor":"s","?scale_x":"n","?first":"s","?later":"s"}]}},
 "crew":{"*":{"name":"s","tone":"s","?job":"s","?face":"s","?slot":"n","?why":"s","?alt":"s"}},
 "ui":{"*":"s"},
 "art":{"*":"s"},
 "guide":{"steps":["each",{"aim":"s","todo":"s","help":"s","short":"s","when":"s","done":"s","at":"s"}],
	"note":"s","help":["each",PAIR],"tiles":["each",["s","n","n","n","n"]],"icons":["each",["s","s","s"]],"people":{"*":PAIR},"actions":{"*":["each",PAIR]}},
 "roundtable":{"topics":["each",{"when":"s","item":"n","name":"s","ask":"s","id":"s","first":["each","s"],"echo":"s"}],
	"parties":["each",PAIR],"extra":["each",PAIR],"title":"s","first":"s","topic_hint":"s","remarks":{"*":"s"},"places":{"*":["each",["n","n","n"]]},"board":{"*":"s"},"invite":["each","s"],"art":"s"},
 "dolls":{"rig":{"*":[BOX,XY,"b","n"]},"coat":{"*":[BOX,XY,"b","n"]},"?masks":{"*":["each",XY]},
	"turn":{"seconds":"n","height":"n","boxes":["each",["n","n","n","n","n","n"]]},"scale":"n","thigh":"n","shin":"n","ankle":"n","step":"n","walk":"n","sprint":"n","ease_in":"n","ease_out":"n","offset":"n","bob":"n","arm_swing":"n"},
 "evidence":{"items":["each",{"when":"s","item":"n","name":"s","body":"s","at":"s","kind":"s"}],"columns":["each","s"]},
 "letters":{"menu":{"*":"s"},"paths":["each",PAIR],"settings":["each",["s","s",["some","s"]]],"prompts":{"*":PAIR},"slots":{"*":"s"},"credits":["each",["s","s","s","s"]],
	"end":{"title":"s","part":"s","heading":"s","accounts":"s","tomorrow":"s","before":"s","again":"s","menu":"s","what":["each",["s","s","s","s"]],"after":["each",PAIR],"echo":["each",PAIR],"sums":["each",["s","s","s"]]}},
 "shots":{
	"things":["each",BOX],
	"film":{"art":"s","labels":PAIR,"cells":[BOX,BOX],"title":"s","help":"s","find":"s","record":"s","done":"s","continue":"s","tip":"s","guide":"s","complete":"s",
		"detail":["each",{"id":"s","name":"s","body":"s","pos":XY,"area":BOX,"group":"n"}]},
	"poster":{"*":"s"},"drawer":{"*":"s"},"seats":{"title":"s","intro":"s","myBox":"s","wait":"s","go":"s","upper":"s","tip":"s","call":"s","alone":"s","reset":"s","parties":["each",{"id":"s","story":"s","title":"s"}]},
	"splash":{"*":{"voice":BOX,"caption":BOX,"pins":{"*":"p"}}},
	"foley":{"title":"s","length":"n","next":"s","another":"s","guide":"s","hush":"s","voices":["each",{"title":"s","key":"s","hint":"s","?when":"s","track":["each",["n","s","s"]]}],"timeline":["each","s"]},
	"rehearsal":{"start":"n","end":"n","mark":"n","room":"s","title":"s","guide":"s","heard":"s","ask":"s","ignore":"s","hint":"s","finish":"s","next":"s"}
 },
 "calls":{"title":"s","sub":"s","enter":"s","again":"s","header":["s","s","s"],"text":"s","pick":"s","play":"s","show":"s","tip":"s","skip":"s","guide":["each","s"],"cols":["s","s","s"],"retry":"s","continue":"s","voices":["each",{"key":"s","place":"s","color":"s","shuffle":["n","n","n"],"pieces":["each",["s","s","s"]]}],"check":["each",["s","s","s"]]},
 "sound":{"?trim":{"*":"n"},"music":{"*":["s","n"]},"loops":{"*":["s","n"]},"sfx":{"*":"n"},"step":"n","wet":"n"}
}

static func verify(d,errors):
	for file in FIELD:match_value(d[file],FIELD[file],"data/"+file+".json",errors)

static func match_value(v,form,where,out):
	if out.size()>14:return
	if form is String:
		match form:
			"s":
				if not v is String:out.append(where+"  请填文字。")
			"n":
				if not (v is int or v is float) or not is_finite(float(v)):out.append(where+"  请填数字。")
			"b","p":
				if form=="b" and (v is float or v is int):return
				if form=="p" and v==null:return
				match_value(v,XY,where,out)
	elif form is Dictionary:
		if not v is Dictionary:
			out.append(where+"  这里需要一组带名字的项目。")
			return
		for label in form:
			if label=="*":
				for sub in v:match_value(v[sub],form[label],where+" / "+str(sub),out)
				continue
			var key=label.trim_prefix("?")
			if not v.has(key):
				if not label.begins_with("?"):out.append(where+"  缺少 "+key)
				continue
			match_value(v[key],form[label],where+" / "+key,out)
	elif form is Array:
		if not v is Array:
			out.append(where+"  这里需要一个列表。")
			return
		if form[0] is String and form[0] in ["each","some"]:
			if form[0]=="each" and v.is_empty():out.append(where+"  列表是空的。")
			for i in v.size():match_value(v[i],form[1],where+"["+str(i)+"]",out)
			return
		if v.size()<form.size():
			out.append(where+"  这里至少要有 %d 项。"%form.size())
			return
		for i in form.size():match_value(v[i],form[i],where+"["+str(i)+"]",out)
