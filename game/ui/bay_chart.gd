extends "porcelain.gd"
## 兼作码头调查站、地区旅行与守卫战前预览。
signal done(action:String)
const Layout=preload("res://world/bay/layout.gd")
const EXIT:=Rect2(1083,55,119,45)
const BEGIN:=Rect2(884,574,295,57)
const BACK_HOME:=Rect2(97,578,191,48)
const TOGGLE_1:=Rect2(301,578,241,48)
const TOGGLE_2:=Rect2(555,578,286,48)
const PATHS:=[Vector2(187,484),Vector2(215,326),Vector2(443,451),Vector2(429,233),Vector2(668,486),Vector2(730,334),Vector2(679,189)]
const HINTS:=[
	"向东到镜盐滩，港口备有补给。",
	"低潮点亮盐镜，北边可抄近道。",
	"高潮点亮红树，向北通往钟楼。",
	"平潮找珊瑚印，挑战守礁人。",
	"低潮找沉钟印，东行抵达回廊。",
	"集齐四印和门钥，在东北开门。",
	"低潮适合先击破触手。"]
const DESCRIPTIONS:=["点亮盐镜与红树两枚潮印。","捕获五个不同的遗湾家族。","击败灯母，记录星界门坐标。"]
var bay
var t
var current:=0
var tab:=""
var hover:=Vector2(-10,-10)
var elapsed:=0.0
var _pictures:Dictionary={}
var demo:=false
var hard:=false
var locked_hint:=""


func _image(path:String)->Texture2D:
	if not _pictures.has(path): _pictures[path]=load(path)
	return _pictures[path]


func open(driver,trip,section:String,temp:bool)->void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bay=driver
	t=trip
	tab=section
	current=maxi(0,bay.ROUTE.find(t.zone))
	demo=temp
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta:float)->void:
	elapsed+=delta
	queue_redraw()


func _rect(i:int)->Rect2:
	# 七个据点沿分叉航道展开。
	return Rect2(PATHS[i]-Vector2(78,55),Vector2(156,110))


func _choose()->void:
	match tab:
		"map":
			var z:String=bay.ROUTE[current]
			if not bay.can_visit(t,z):
				locked_hint="先击败普通磁轨天牛" if not t.marks.has("rt_hangar_boss") else ("先在回廊开启水门" if z=="sanctum" else "步行到访后可直接靠岸")
				return
			done.emit(z)
		"board": done.emit("claim")
		"boss": done.emit("hard" if hard else "boss")
		"elite": done.emit("elite")


func handle(ev:InputEvent)->void:
	var key:int=ev.keycode if ev is InputEventKey and ev.pressed and not ev.echo else 0
	if ev is InputEventMouse: hover=ev.position
	var click:bool=ev is InputEventMouseButton and ev.pressed and ev.button_index==1
	if key in [KEY_ESCAPE,KEY_K] or (click and EXIT.has_point(hover)) or (ev is InputEventMouseButton and ev.pressed and ev.button_index==2):
		done.emit("")
		return
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or (click and BEGIN.has_point(hover)):
		_choose()
		return
	if tab=="map":
		if key==KEY_V or (click and TOGGLE_1.has_point(hover)): t.rare_intro=not t.rare_intro
		elif key==KEY_X or (click and TOGGLE_2.has_point(hover)): t.fast_wild=not t.fast_wild
		elif key==KEY_G or (click and BACK_HOME.has_point(hover)):
			if t.zone!="town": done.emit("town")
			else: done.emit("")
			return
		elif key in [KEY_A,KEY_W,KEY_LEFT,KEY_UP]: current=posmod(current-1,7)
		elif key in [KEY_D,KEY_S,KEY_RIGHT,KEY_DOWN]: current=posmod(current+1,7)
		elif key>=KEY_1 and key<=KEY_7: current=key-KEY_1
		elif click:
			for i in 7:
				if _rect(i).has_point(hover):
					current=i
					break
		else: return
		locked_hint=""
	elif tab=="boss" and t.marks.has("bay_boss") and (key in [KEY_H,KEY_LEFT,KEY_RIGHT] or (click and TOGGLE_1.has_point(hover))):
		hard=not hard
	elif tab=="board" and (key==KEY_H or (click and BACK_HOME.has_point(hover))): done.emit("camp")


func _draw()->void:
	if not t: return
	draw_rect(VIEW,Color("041a31b8"))
	shell(Rect2(56,32,1168,654))
	bell(Vector2(106,79),3)
	var heading:String={"map":"潮汐遗湾    /    航图","elite":"珊瑚墓园    /    守礁人","board":"贝灯港    /    调查站","boss":"潮汐神殿    /    千腕灯母"}[tab]
	caption(heading,Vector2(342,79),28,TEXT,title_face)
	badge(Rect2(601,56,181,41),"临时测试" if demo else "远洋航线   01",GLASS,18,TIDE)
	var level:int=bay.level(t)
	badge(Rect2(798,56,262,41),"%s   %d 秒   →   %s"%[Layout.TIDES[level],ceili(t.tide_left),Layout.TIDES[bay.CYCLE[(t.tide_phase+1)%4]]],MINT,18,TIDE)
	command(EXIT,"Esc","返回",false,EXIT.has_point(hover),16)
	if tab=="map": _chart()
	elif tab=="board": _board()
	else: _fight()


func _chart()->void:
	plaque(Rect2(88,119,749,433),Color("0a3851"),14)
	for y in 13:
		for x in 23:
			var pt:=Vector2(111+31*x,142+32*y)
			if (x+3*y)%5==0: draw_arc(pt,6,0,PI,10,Color("45889e73"),2)
			else: draw_circle(pt,1.3,Color("7bcaca55"))
	for i in 7:
		for to in Layout.LINKS[bay.ROUTE[i]]:
			var j:int=bay.ROUTE.find(to)
			if i>=j: continue
			draw_line(PATHS[i],PATHS[j],Color("082936"),8)
			draw_dashed_line(PATHS[i],PATHS[j],Color("f1e0a7"),3,8)
	for i in 7:
		var z:String=bay.ROUTE[i]
		var r:=_rect(i)
		var seen:bool=bay.can_visit(t,z)
		var sel:=current==i
		var p:Vector2=PATHS[i]
		var tint:=Color("ffd486") if sel else (MINT if seen else Color("457996"))
		plaque(r.grow(4 if sel else 1),tint,9)
		plaque(r,Color("072e48"),7)
		var preview:Texture2D=_image("res://art/bay/%s.png"%z)
		draw_texture_rect(preview,Rect2(r.position+Vector2(4,4),Vector2(148,71)),false,Color.WHITE if seen or sel else Color("8598a9"))
		badge(Rect2(r.position+Vector2(3,3),Vector2(28,25)),str(i+1),tint,16)
		if t.zone==z: badge(Rect2(r.position+Vector2(99,3),Vector2(53,25)),"在此",MINT,15,TIDE)
		caption(Layout.NAMES[z],p+Vector2(0,36),18,FOAM)
		if t.marks.has("bay_seal_"+z): star(p+Vector2(57,36),8,Color("ffdb75"))
	var z:String=bay.ROUTE[current]
	var site:String=Layout.NAMES[z]
	plaque(Rect2(858,119,334,433),GLASS,11)
	caption(site,Vector2(1024,158),27,TEXT,title_face)
	var primary:Texture2D=_image("res://art/bay/%s.png"%z)
	draw_texture_rect(primary,Rect2(878,187,294,172),false)
	caption(HINTS[current],Vector2(1025,385),fit_px(HINTS[current],304,18),TEXT)
	caption("宝箱  ·  "+("已开启" if t.marks.has("bay_box_"+z) else Layout.TIDES[Layout.BOX_TIDE[z]]+"  "+Layout.ROADS[Layout.BOX_TIDE[z]]),Vector2(1025,421),18,TIDE)
	caption("潮印  %d / 4     门钥  %s"%[bay.count(t),"已取得" if t.marks.has("bay_elite") else "未取得"],Vector2(1025,458),18,TEXT)
	var notice:=locked_hint
	if notice=="": notice="按方向键或数字选区" if bay.can_visit(t,z) else ("击败普通磁轨天牛后开航" if not t.marks.has("rt_hangar_boss") else "首次到访须从邻区步行")
	badge(Rect2(878,487,294,43),notice,FOAM,17,RUST if locked_hint!="" else TIDE)
	command(BACK_HOME,"G","回海铃镇",false,BACK_HOME.has_point(hover),17)
	command(TOGGLE_1,"V","珍稀登场  "+("开" if t.rare_intro else "关"),false,TOGGLE_1.has_point(hover),17)
	command(TOGGLE_2,"X","普通重遇快结算  "+("开" if t.fast_wild else "关"),false,TOGGLE_2.has_point(hover),17)
	command(BEGIN,"Enter","前往"+site,bay.can_visit(t,z),BEGIN.has_point(hover),18)
	var goal:String=bay.objective(t) if t.marks.has("rt_hangar_boss") else "在锈潮群山击败普通磁轨天牛，即可从室外乘船。野战设置随旅行保存。"
	caption(goal,Vector2(640,655),17,TIDE)


func _board()->void:
	plaque(Rect2(93,125,471,418),DEEP,10)
	draw_texture_rect(_image("res://art/bay/port.png"),Rect2(105,137,447,298),false)
	caption("四座石台上，灯油浸出铜羽的纹路。",Vector2(328,473),21,IVORY)
	caption("集齐潮印，向守礁人迟舟取回门钥。",Vector2(328,508),18,MINT)
	var rows:Array=bay.task_data(t)
	for i in rows.size():
		var y:=129+i*141
		tile(Rect2(587,y,596,128),false,false,GLASS)
		var done_job:bool=t.marks.has("bay_job_"+str(i))
		caption(bay.TASKS[i],Vector2(710,y+36),22,TEXT,title_face)
		caption(DESCRIPTIONS[i],Vector2(790,y+84),18,TIDE)
		badge(Rect2(945,y+21,209,37),"已交付" if done_job else "%d / %d    ·    %d 金币"%[mini(rows[i][0],rows[i][1]),rows[i][1],bay.PAY[i]],MINT,17,TIDE)
	command(BACK_HOME,"H","免费治疗",false,BACK_HOME.has_point(hover),17)
	caption("调查自动记录，完成后在这里领取奖励。",Vector2(571,602),19,TIDE)
	command(BEGIN,"Enter","领取调查奖励",true,BEGIN.has_point(hover))


func _fight()->void:
	var boss:=tab=="boss"
	plaque(Rect2(92,120,586,425),DEEP,12)
	draw_texture_rect(_image("res://art/bay/temple.png" if boss else "res://art/bay/coral.png"),Rect2(103,131,564,403),false)
	if boss:
		draw_texture_rect(_image("res://art/medusa/body.png"),Rect2(196,140+sin(elapsed*2)*5,390,390),false)
	else:
		for i in 3:
			var u:Dictionary={"id":["bay05","bay07","bay08"][i],"stage":2}
			var pos:=Vector2(203+183*i,317)
			CoastHud.icon(self,u,pos,Vector2(171,152))
			badge(Rect2(pos+Vector2(-84,105),Vector2(168,37)),preload("res://core/forms.gd").title(u.id,2),FOAM,18,TIDE)
	var title:="守礁人 · 迟舟" if not boss else ("千腕灯母 · 狂潮" if hard else "千腕灯母 · 碧阙悬灯")
	caption(title,Vector2(942,181),30,TEXT,title_face)
	badge(Rect2(779,221,325,46),"水系    Lv.%d    ·    %s"%[20 if hard else 18,Layout.TIDES[bay.level(t)]] if boss else "守礁队   ·   Lv.14 ~ 15",MINT,20,TIDE)
	var hints:=["击破触手，削减下一次雷击的威力。","幻象能分担伤害，优先清除。","蓄雷时破坏部位或猛攻本体可打断。","低潮触手较脆，高潮落雷更强。"] if boss else ["三位伙伴轮番守住珊瑚墓园。","岩甲承伤，长牙破防，贝鸣疗伤。","胜利后获得神殿门钥。","挑战结束后队伍自动恢复。"]
	for i in hints.size(): caption(hints[i],Vector2(941,317+i*52),20,TEXT)
	if boss and t.marks.has("bay_boss"): command(TOGGLE_1,"H","切换至"+("普通" if hard else "狂潮"),false,TOGGLE_1.has_point(hover),17)
	caption("返回后按 P 整理队伍",Vector2(702,603),16,SUB)
	command(BEGIN,"Enter","开始挑战",true,BEGIN.has_point(hover))
