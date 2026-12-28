extends "res://src/notebook.gd"

func logo():
	var title=cfg.title
	if title.length()!=4:
		var parts=[title]
		if title.length()>3:
			var center=ceili(title.length()*.5)
			parts=[title.left(center),title.substr(center)]
		for j in parts.size():
			var y=333 if parts.size()==1 else 237+j*191
			var sz=clampi(int(400./parts[j].length()),56,177)
			print_slant(parts[j],323,y+16,sz,INK,.5,-.09,.12,17,INK,433)
			print_slant(parts[j],316,y+10,sz,RED,.5,-.09,.12,12,INK,433)
			print_slant(parts[j],310,y,sz,PAPER,.5,-.09,.12,6,INK,433)
	for i in (4 if title.length()==4 else 0):
		var x=[109,309,104,304][i] if i<4 else 100
		var y=[246,225,444,417][i] if i<4 else 554
		var a=[-.103,-.047,-.085,-.121][clampi(i,0,3)]
		var px=[189,167,181,191][clampi(i,0,3)]
		var col=PAPER
		print_slant(title[i],x+11,y+14,px,INK,.0,a,.12,21,INK,195,1.01)
		print_slant(title[i],x+5,y+8,px,RED,.0,a,.12,12,INK,195,1.01)
		print_slant(title[i],x,y,px,col,.0,a,.12,6,INK,195,1.01)
	var r=Rect2(105,468,417,82)
	state(r.position,-.08)
	slab(Rect2(9,9,420,87),INK,INK,3.,18.)
	slab(Rect2(0,0,421,86),GOLD,INK,6.,17.)
	state()
	print_slant(cfg.subtitle,312,512,58,INK,.5,-.078,.105,0,INK,369)

func draw_home():
	art("dusk",FULL)
	logo()
	var fresh=latest()==""
	var y=620. if fresh else 602.
	var r=Rect2(88,y,437,94)
	var h=zone("start" if fresh else "resume",r)
	slab(Rect2(r.position+Vector2(6,9),r.size),INK,null,0.,19.)
	slab(r,GOLD if h else PAPER,INK,5.,19)
	print_slant(ui("home") if fresh else ui("continue"),121,y+65,42,INK,0.,-.027,.12,0,INK,300)
	mark_arrow(Vector2(466 if h else 455,y+46),32.,1.,RED)
	if not fresh:
		var d=snaps[latest()]
		var t=sets[d.room].name+"    /    "+d.agenda
		label(t,92,735,22,PAPER,2,.0,551,7,INK)
		var rail=Rect2(76,759,592,68)
		slab(rail,INK,PAPER,2.,12.)
		word_button("start",ui("erase"),Rect2(89,766,151,54),24)
		word_button("files",ui("files"),Rect2(248,766,95,54),24)
		word_button("options",ui("opts"),Rect2(357,766,88,54),24)
		word_button("credits",ui("片尾"),Rect2(456,766,92,54),24)
		word_button("quit",ui("leave"),Rect2(555,766,93,54),24)
	else:
		slab(Rect2(78,754,446,63),INK,PAPER,2.,12.)
		word_button("options",ui("opts"),Rect2(96,759,122,50),26)
		word_button("credits",ui("片尾"),Rect2(231,759,121,50),26)
		word_button("quit",ui("leave"),Rect2(371,759,123,50),26)
	label(cfg.episode,1549,858,22,PAPER,2,1.,417,7,INK)

func ep_match(rows):
	for r in rows:
		if can(r[0]):return r
	return rows[-1]

func draw_final():
	var e=letters.end
	var memory=ep_match(e.what)
	if ending==0:
		art("wake",FULL)
		slab(Rect2(0,770,1600,142),INK)
		print_slant(e.title,58,106,51,PAPER,0.,-.027,.12,6,INK,672)
		spot_title(e.part,Rect2(55,123,337,58),INK,GOLD,24)
		label(memory[2],68,848,33,PAPER,2,.0,741)
		key_button("end:next",e.accounts,Rect2(1065,804,475,68),GOLD,28)
		word_button("end:home",e.menu,Rect2(820,807,199,58),23)
	elif ending==1:
		art("wood",FULL)
		feature_strip(memory[1],Rect2(15,84,924,590),56.)
		paper(Rect2(858,93,681,573),PAPER,32.)
		label(e.accounts,932,198,39,INK,1,0.,520)
		rule(Vector2(930,228),Vector2(1459,211),RED,4.)
		var row_id=0
		for line in e.sums:
			if not can(line[0]):continue
			var y=285.+row_id*91.
			label(line[1],936,y,24,INK,2,.0,525)
			label(line[2],942,y+37,23,NIGHT,0,.0,507)
			row_id+=1
		label(memory[2],75,765,33,GOLD,1)
		block(memory[3],Rect2(78,794,830,83),22,PAPER,0)
		key_button("end:next",e.tomorrow,Rect2(1017,754,426,76),PAPER,28)
	else:
		art("table",FULL)
		slab(FULL,rgb(INK,.36))
		var r=Rect2(74,81,782,638)
		paper(r,PAPER,38.)
		print_slant(e.heading,172,211,54,INK,0.,-.06,.11)
		rule(Vector2(163,245),Vector2(725,223),RED,5.)
		block(ep_match(e.after)[1],Rect2(162,298,575,150),29,INK,2,1.43)
		block(ep_match(e.echo)[1],Rect2(159,477,575,154),27,INK,0,1.43)
		print_slant(ui("祝好"),672,669,36,INK,.5,-.12,.18)
		feature_strip("dusk",Rect2(931,102,663,514),43.,Rect2(540,69,1100,843))
		spot_title(cfg.subtitle,Rect2(1023,616,359,75),INK,GOLD,36)
		key_button("end:before",e.before,Rect2(69,779,370,70),PAPER,25)
		key_button("end:again",e.again,Rect2(465,779,372,70),PAPER,25)
		key_button("end:credits",ui("片尾"),Rect2(861,779,217,70),PAPER,25)
		key_button("end:home",e.menu,Rect2(1102,779,428,70),GOLD,27)

func draw_pane():
	hot=[]
	match pane:
		"pause":pause_sheet()
		"credits":credits_sheet()
		"options":options_screen()
		"files":files_sheet()
		"plan":view_plan()
		"notes":draw_notes()
		"tips":tips_sheet()
		"map":show_map()
		"review":draw_log()
		"error":show_errors()
		_:approval()

func do_approve():
	match pane:
		"quit":call("exit_game")
		"new":
			new_game()
			save("now",true)
		"leave":
			panel_close(true)
			return_home()
		"overwrite":
			var id=sheet_meta.slot
			panel_close()
			save(id)
		"load":
			var id=sheet_meta.slot
			read_slot(id)

func handle_pane(id):
	if id=="":return false
	var prefix=id.get_slice(":",0)
	var arg=id.get_slice(":",1)
	if prefix=="end":
		match arg:
			"home":return_home()
			"again":return_point("chair")
			"before":return_point("boat")
			"credits":panel_open("credits")
			"next":
				ending=wrapi(ending+1,0,3)
				sound("flip",-17.)
				empty_input()
		return true
	if pane=="":return false
	if id=="back":panel_close();return true
	if id=="yes":do_approve();return true
	if pane=="options" and prefix in ["o","level","more","less"]:option_change(id);return true
	if pane=="files" and prefix in ["save","read"]:
		if prefix=="read":
			if mode!="play":read_slot(arg)
			else:panel_open("load",{"slot":arg})
		elif snaps.has(arg):panel_open("overwrite",{"slot":arg})
		else:save(arg)
		return true
	if pane in ["notes","map","review"] and book_acts(id):return true
	if id in ["prev","next"]:
		var step=1 if id=="next" else -1
		if pane=="credits":pane_page=wrapi(int(pane_page)+step,0,letters.credits.size())
		elif pane=="tips":pane_page=wrapi(int(pane_page)+step,0,ceili(guide.help.size()/3.))
		else:return false
		sound("paper",-22.)
		return true
	match id:
		"travel":follow_note()
		"saveHere":save("now")
		"options","review","files","quit","credits","map","plan","tips","leave":panel_open(id)
		_:return false
	return true
