extends "res://ui/porcelain.gd"
## 航线、事件与战利品都只读同一次 open 的模型。进度和奖励仅由 DiveTrip 结算。
signal action(id: String)

const Symbols := preload("dive_symbols.gd")
const Run := preload("res://core/dive_run.gd")
const Supplies := preload("supply_icons.gd")
const Roster := preload("res://art/duel/roster.gd")
const BACKDROP := "res://art/abyss/route.png"
const WINDOWS := {
	"ruins":"res://art/dive_sites/ruins.png",
	"station":"res://art/dive_sites/station.png",
	"sky":"res://art/dive_sites/sky.png",
	"whale":"res://art/abyss/arrival.png",
}
const NAVY := Color("08223b")
const SEAFOAM := Color("79f6db")
const DEPTH := Color("9dcbd9")
const LAMP := Color("ffda77")
const LENS := Color("184664")
const STERN := Rect2(1110,35,125,44)
const CREW := Rect2(910,443,285,43)
const BOONS := Rect2(679,559,565,67)
const CLOSE_BOONS := Rect2(1052,54,138,44)
const DIFFICULTIES := ["普通","困难","大师"]
const RANKS := [[13,16,17],[15,18,19],[17,20,20]]
const TIERS := [Color("99e3c3"),Color("ffcc83"),Color("d1b9ff")]
const ACCEPT := Rect2(676,484,138,44)
const LABELS := {
	"fight":"前哨","ruins":"沉船","elite":"精英","event":"事件",
	"cache":"宝库","station":"观测站","sky":"天井","rest":"补给","whale":"涡轮鲸"
}
const ITEMS := ["potion","revive","tonic","group","cleanse"]
const MEDS := ["回血","复活","高级","群疗","净化"]

var model: Dictionary = {}
var page := ""
var options: Array = []
var selected := 0
var difficulty: int = 0
var review := false
var fresh := -1
var _branches := {}
var step := 0
var path: Array = []
var route: Array = []
var hover := Vector2(-1,-1)
var elapsed := 0.0
var age := 0.0
var sea: Texture2D
var preview: Texture2D
var _wrapped := {}
var _art := {}


func open(data: Dictionary) -> void:
	var last_size: int = model.get("boons",[]).size()
	var new_size: int = data.get("boons",[]).size()
	fresh = new_size-1 if page=="draft" and data.get("page")=="route" and new_size>last_size else -1
	model = data
	page = model.get("page","port")
	options = model.get("options",[])
	review = false
	var legacy: bool = page!="port" and model.get("chart",0)==0
	difficulty = 0 if legacy else clampi(int(model.get("difficulty",0)),0,2)
	path = model.get("path",[])
	route = model.get("route",[])
	step = clampi(int(model.get("step",path.size())),0,6)
	selected = 0
	if page == "leave":
		for i in options.size():
			if options[i].get("icon") in ["back","cancel"]: selected = i
	age = 0.0
	hover = Vector2(-1,-1)
	_wrapped.clear()
	_art.clear()
	if sea == null and ResourceLoader.exists(BACKDROP):
		sea = load(BACKDROP)
	preview = null
	_branches.clear()
	if page=="route" and options.size()==2:
		for item in options:
			var code: String = item.get("icon","")
			if code in WINDOWS and ResourceLoader.exists(WINDOWS[code]):
				_branches[code]=load(WINDOWS[code])
	if page in ["route","result"] and options.size()==1:
		var key: String = options.front().get("icon","")
		if page=="result" and path.size()==6: key = "whale"
		var file: String = WINDOWS.get(key,BACKDROP)
		if file == BACKDROP: preview = sea
		elif ResourceLoader.exists(file): preview = load(file)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	show()
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	age += delta
	elapsed = fmod(elapsed + delta,180.0)
	queue_redraw()


func _map_page() -> bool:
	return page in ["port","route","result"]


func difficulty_box(i: int) -> Rect2:
	return Rect2(876+119*i,166,113,43)


func _toggle_list() -> void:
	if not model.get("boons",[]).is_empty():
		review = not review
		queue_redraw()


func _difficulty_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
			difficulty=posmod(difficulty+(-1 if event.keycode in [KEY_LEFT,KEY_A] else 1),3)
			return true
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for i in 3:
			if difficulty_box(i).has_point(event.position):
				difficulty=i
				return true
	return false


func _boost_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_H or (review and event.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_BACKSPACE]):
			_toggle_list()
			return true
	if event is InputEventMouseButton and event.pressed:
		if review and (event.button_index==MOUSE_BUTTON_RIGHT or (event.button_index==MOUSE_BUTTON_LEFT and CLOSE_BOONS.has_point(event.position))):
			_toggle_list()
			return true
		if not review and event.button_index==MOUSE_BUTTON_LEFT and BOONS.has_point(event.position):
			_toggle_list()
			return true
	return review


func option_box(i: int) -> Rect2:
	var n := options.size()
	if _map_page():
		if page=="port": return Rect2(877,330,350,106)
		if preview: return Rect2(877,256,350,230)
		if n == 1: return Rect2(877,289,350,134)
		return Rect2(877,255+120*i,350,111)
	var w := 346 if n == 3 else 424
	var gap := 24
	return Rect2(640-(w*n+gap*(n-1))*0.5+i*(w+gap),217,w,263)


func node_at(layer: int,branch: int) -> Vector2:
	var split := 0.0
	if layer < route.size() and route[layer].size()>1:
		split = (branch - (route[layer].size()-1)*0.5)*158
	var y := 376 if layer==5 and _forked() else 216+layer*40
	return Vector2(106+127*layer,y+split)


func _forked() -> bool:
	return route.size()>3 and route[3].size()==2


func _branch(i: int) -> int:
	if step>=route.size(): return i
	var match_at: int = route[step].find(options[i].get("icon",""))
	return match_at if match_at>=0 else i


func _pick(point: Vector2) -> int:
	for i in options.size():
		if option_box(i).has_point(point): return i
		if page=="route" and step<route.size():
			var offset := point-node_at(step,_branch(i))
			if offset.length()<=46 or Rect2(-51,40,102,37).has_point(offset): return i
	return -1


func _back() -> void:
	if page!="draft": action.emit("quit" if page=="route" else "back")


func _choose(index: int) -> void:
	if index<0 or index>=options.size(): return
	selected = index
	action.emit(str(index))


func handle(event: InputEvent) -> void:
	if not visible or page.is_empty(): return
	if _boost_input(event): return
	if page=="port" and _difficulty_input(event):
		queue_redraw()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		hover = Vector2(-1,-1)
		match event.keycode:
			KEY_ESCAPE,KEY_BACKSPACE: _back()
			KEY_P:
				if page=="port": action.emit("party")
			KEY_1,KEY_KP_1: _choose(0)
			KEY_2,KEY_KP_2: _choose(1)
			KEY_3,KEY_KP_3: _choose(2)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _choose(selected)
			KEY_UP,KEY_LEFT,KEY_A,KEY_W,KEY_DOWN,KEY_RIGHT,KEY_D,KEY_S,KEY_TAB:
				if not options.is_empty():
					var back: bool = event.keycode in [KEY_UP,KEY_LEFT,KEY_A,KEY_W] or event.shift_pressed
					selected = posmod(selected+(-1 if back else 1),options.size())
	elif event is InputEventMouse:
		hover = event.position
		var index := _pick(hover)
		if index>=0: selected = index
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT:
				_back()
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if STERN.has_point(hover): _back()
				elif page=="port" and CREW.has_point(hover): action.emit("party")
				elif not _map_page() and ACCEPT.has_point(hover): _choose(selected)
				else: _choose(index)
	queue_redraw()


func _left(s: String, at: Vector2, width: float, px: int, color: Color, face: Font=null) -> void:
	if face==null: face=heavy
	var size_px := fit_px(s,width,px,face)
	var span := face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x
	caption(s,at+Vector2(span*0.5,0),size_px,color,face)


# 在不增加总行数的前提下，尽量在句读处换行，避免把数字和百分号拆开。
func _lines(s: String,w: float,px: int) -> Array:
	var out := []
	for part in s.split("\n"):
		var remaining := part.strip_edges()
		while not remaining.is_empty():
			var span := regular.get_string_size(remaining,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			if span<=w:
				out.append(remaining)
				break
			var count := ceili(span/w)
			var best := INF
			var split := 1
			for i in range(1,remaining.length()):
				var length_px := regular.get_string_size(remaining.left(i),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
				if length_px>w: break
				var score := absf(length_px-span/count)
				var prev := remaining[i-1]
				var next := remaining[i]
				if span-length_px>w*(count-1): score+=w*2
				if next in "。．、，；！？）】》」％%" or prev in "（【《「": score+=w
				if prev in "。？！；": score-=px*5
				elif prev in "，、": score-=px*3
				if prev==" ": score-=px
				if prev.is_valid_int() and next.is_valid_int(): score+=w
				if score<best:
					best=score
					split=i
			out.append(remaining.left(split).strip_edges())
			remaining=remaining.substr(split).strip_edges()
	return out


func _paragraph(s: String, box: Rect2, font_px: int, color: Color, centered := false) -> void:
	if s.is_empty(): return
	var key := [s,box.size,font_px]
	if not _wrapped.has(key):
		var px := font_px
		var lines := _lines(s,box.size.x,px)
		while px>13 and (px+5)*lines.size()>box.size.y+1:
			px-=1
			lines=_lines(s,box.size.x,px)
		_wrapped[key]=[lines,px]
	var row: Array = _wrapped[key][0]
	var size_px: int = _wrapped[key][1]
	var y := box.get_center().y-(row.size()-1)*(size_px+5)*0.5
	for line in row:
		if centered:
			caption(line,Vector2(box.get_center().x,y),size_px,color,regular)
		else:
			_left(line,Vector2(box.position.x,y),box.size.x,size_px,color,regular)
		y+=size_px+5


func _icon(key: String,at: Vector2,extent: float,modulate_color := Color.WHITE) -> void:
	var texture := Symbols.get_icon(key)
	var dims := texture.get_size() * (extent / texture.get_width())
	draw_texture_rect(texture,Rect2((at-dims*0.5).round(),dims),false,modulate_color)


func _draw() -> void:
	if page.is_empty(): return
	_ocean()
	if review:
		_boost_list()
		return
	_banner()
	if _map_page():
		_course()
		_logbook()
	else:
		_choices()
	_manifest()

func _ocean() -> void:
	if sea:
		draw_texture_rect(sea,VIEW,false)
	else:
		for row in 72:
			draw_rect(Rect2(0,row*10,1280,10),Color("328fa1").lerp(Color("061836"),row/71.0))
	draw_rect(VIEW,Color("03173144") if _map_page() else Color("03163094"))
	var cols := Color("d0fbe91c")
	for i in 21:
		draw_line(Vector2(32+64*i,0),Vector2(32+64*i,720),cols,1)
	for j in 12:
		draw_line(Vector2(0,24+64*j),Vector2(1280,24+64*j),cols,1)
	for i in 48:
		var y := fposmod(i*153.0 - (14+i%5*4)*elapsed,740.0)
		var p := Vector2((i*547+27)%1280 + 5.0*sin(y*0.03),y)
		if i%3==0:
			draw_circle(p,2+i%5,Color("91f4f766"),false,1.5)
			draw_circle(p-Vector2.ONE*(i%5*0.5),1,Color("e3fff7aa"))
		else:
			draw_rect(Rect2(p,Vector2(2,2)),Color("cefaff99"))
	# 舷窗上下缘和铆钉
	for y in [0,712]:
		draw_rect(Rect2(0,y,1280,8),NAVY)
		draw_rect(Rect2(0,y+4,1280,2),Color("318589"))
		for x in range(32,1280,64):
			draw_rect(Rect2(x,y+3,4,4),LAMP)


func _plate(box: Rect2,fill := Color("081f36ed"),rim := Color("77babe")) -> void:
	plaque(Rect2(box.position+Vector2(0,4),box.size),SHADOW,11)
	plaque(box,NAVY,11)
	plaque(box.grow(-2),rim,10)
	plaque(box.grow(-3),fill,9)
	draw_rect(Rect2(box.position+Vector2(15,4),Vector2(box.size.x-30,1)),Color("c9fff22b"))


func _banner() -> void:
	_plate(Rect2(24,20,1232,73))
	_icon("sonar",Vector2(70,56),51)
	var name_text: String = model.get("title","深海远征")
	var size_px := fit_px(name_text,289,31,title_face)
	var span := title_face.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x
	_left(name_text,Vector2(112,55),289,31,WHITE,title_face)
	var x := 112.0+span+22
	draw_rect(Rect2(x,41,1,30),Color("6999aa"))
	var tag := str(DIFFICULTIES[difficulty])
	if page!="port" and model.get("chart",0)==0: tag="旧线 · 普通"
	if model.get("testing",false): tag="测试 · "+tag
	var tag_w := maxf(64,heavy.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+22)
	var sub: String = model.get("subtitle","")
	var free := 787-x-tag_w
	var sub_px := fit_px(sub,free,18)
	if heavy.get_string_size(sub,HORIZONTAL_ALIGNMENT_LEFT,-1,sub_px).x<=free:
		_left(sub,Vector2(x+21,56),free,sub_px,SEAFOAM)
		badge(Rect2(821-tag_w,39,tag_w,34),tag,TIERS[difficulty],16)
	else:
		_left(sub,Vector2(x+21,56),817-x-27,18,SEAFOAM)
	_icon("coin",Vector2(852,56),34)
	var amount := str(model.get("coins",0))
	_left("打捞 "+amount if page=="result" else amount+" 金币",Vector2(875,56),109,18,LAMP)
	_icon("relic",Vector2(1007,56),36)
	_left("遗物 "+str(model.get("relics",0)),Vector2(1029,56),73,18,WHITE)
	if page=="draft":
		badge(STERN,"选择一项",MINT,18)
	else:
		command(STERN,"Esc","撤离" if page=="route" else "返回",false,STERN.has_point(hover),17)


func _on_path(i: int,j: int) -> bool:
	return i<path.size() and route[i][j]==path[i]


func _target(i: int,j: int) -> bool:
	return page=="route" and i==step and selected<options.size() and _branch(selected)==j


func _link(a: Vector2,b: Vector2,status: int) -> void:
	var tone := [Color("c1dae9ce"),SEAFOAM,LAMP,Color("83b3ca80")][status] as Color
	var thick := 4 if status in [1,2] else 2
	draw_line(a,b,Color("08253dbf"),thick+4,true)
	if status==1: draw_line(a,b,tone,thick,true)
	else: draw_dashed_line(a,b,tone,thick,9,true,true)
	if status in [1,2]:
		var dot := a.lerp(b,fmod(elapsed*0.56,1.0))
		draw_circle(dot,5.0,Color(tone,0.35))
		draw_circle(dot,2.5,Color.WHITE)
	# 小箭头标出航向。
	var d := a.direction_to(b)
	# 连续岔路的两条斜线互相穿过，箭头分别移到交点的左右。
	var progress := 0.5
	if _forked() and absf(a.y-b.y)>100:
		progress=0.66 if b.y>a.y else 0.34
	var c := a.lerp(b,progress)
	draw_polyline(PackedVector2Array([c-6*d+5*d.orthogonal(),c+d*2,c-6*d-5*d.orthogonal()]),tone,2.5,true)


func _course() -> void:
	var region := Rect2(24,112,809,425)
	plaque(region,Color("05233741"),12)
	for i in 13:
		draw_rect(Rect2(53+62*i,114,2,6),Color("d0f6e98a"))
		draw_rect(Rect2(53+62*i,529,2,6),Color("d0f6e98a"))
	for corner in [region.position,region.end,Vector2(region.position.x,region.end.y),Vector2(region.end.x,region.position.y)]:
		var dir: Vector2 = (region.get_center()-corner).sign()
		draw_polyline(PackedVector2Array([corner+Vector2(dir.x*24,0),corner,corner+Vector2(0,dir.y*24)]),SEAFOAM,2)
	var key := "示例航线" if page=="port" else ("航行记录" if page=="result" else "深潜航线")
	caption(key,Vector2(105,142),19,FOAM,heavy,4,NAVY)
	if page=="port":
		caption("每次出航，岔路会有变化",Vector2(692,143),17,WHITE,heavy,3,NAVY)
	else:
		for i in 3:
			var q := Vector2(489+i*126,143)
			var ink: Color = [SEAFOAM,LAMP,DEPTH][i]
			if page=="result" and i==1: continue
			draw_circle(q,10,NAVY)
			draw_circle(q,6,ink,i!=2,-1.0 if i!=2 else 2.0)
			caption(["已通过","当前","未到达"][i],q+Vector2(46,0),16,WHITE,heavy,3,NAVY)
	if route.is_empty():
		_icon("boat",Vector2(410,314+sin(elapsed*2.1)*4),192)
		return
	var highlighted := []
	for i in range(1,route.size()):
		for src in route[i-1].size():
			for dst in route[i].size():
				var status := 0
				if i<path.size(): status=1 if _on_path(i-1,src) and _on_path(i,dst) else 3
				elif _on_path(i-1,src) and _target(i,dst): status=2
				elif i==path.size() and not _on_path(i-1,src): status=3
				var start := node_at(i-1,src)
				var stop := node_at(i,dst)
				if status in [1,2]: highlighted.append([start,stop,status])
				else: _link(start,stop,status)
	# 让实走的航线跨过未选路线，不被暗色虚线切断。
	for edge in highlighted: _link(edge[0],edge[1],edge[2])
	for i in route.size():
		for j in route[i].size(): _porthole(i,j)
	if page=="route" and step<route.size() and not options.is_empty():
		_submarine(_boat_position())
	elif page=="port":
		_submarine(Vector2(236,173))


func _boat_position() -> Vector2:
	var branch := _branch(selected)
	var aim := node_at(step,branch)
	# 位于下支路时，从左靠近，避开上支路的地名及节点序号。
	if _forked() and step==3: return Vector2(383,493) if branch>0 else Vector2(441,181)
	if _forked() and step==4 and branch>0: return Vector2(738,494)
	if branch>0: return aim+Vector2(-103,20)
	if step==0 or step==2: return aim+Vector2(107,-37)
	return aim+Vector2(0,-87)


func _submarine(center: Vector2) -> void:
	var pos := center+Vector2(0,roundf(sin(elapsed*2.1)*3))
	for i in 5:
		var unit := fposmod(i*0.2+elapsed*0.7,1)
		var point := pos-Vector2(45+unit*27,unit*19-5)
		draw_circle(point,unit*3+1,Color(SEAFOAM,1.0-unit),false,1.5)
	_icon("boat",pos,92)


func _porthole(i: int,j: int) -> void:
	var q := node_at(i,j)
	var id: String = route[i][j]
	var taken := _on_path(i,j)
	var active := _target(i,j)
	var choice := page=="route" and i==step
	var passed := i<path.size() and not taken
	var ink := SEAFOAM if taken else (LAMP if active else (WHITE if choice else DEPTH))
	if passed: ink=Color("5d8498")
	if active:
		var wave := fmod(age*0.77,1.0)
		draw_arc(q,45+wave*21,0,TAU,64,Color(LAMP,1-wave),2.5,true)
		for k in 4:
			var a := k*PI*0.5+elapsed*0.6
			draw_arc(q,42,a,a+PI*0.25,15,WHITE,2,true)
	var radius := 38 if active else (34 if id=="whale" or choice else 31)
	draw_circle(q+Vector2(0,3),radius+2,SHADOW)
	draw_circle(q,radius+1,NAVY)
	draw_circle(q,radius-1,ink)
	draw_circle(q,radius-5,Color("03626d") if taken else (Color("7c4332") if active else Color("123551")))
	draw_arc(q,radius-8,PI,1.78*PI,24,Color("c1ffff4d"),2)
	_icon(id,q,48 if active else 42, Color("95b4c6") if passed else Color.WHITE)
	var title: String = model.get("node_names",{}).get(id,LABELS.get(id,id))
	var plaque_box := Rect2(q+Vector2(-51,41),Vector2(102,29))
	plaque(plaque_box,ink if taken or active else NAVY,5)
	var idx := "✓" if taken else str(i+1)
	caption(idx,plaque_box.get_center()-Vector2(34,0),16,NAVY if taken or active else ink)
	_left(title,plaque_box.get_center()+Vector2(-18,0),64,16,NAVY if taken or active else ink)
	if choice:
		cap(Rect2(q+Vector2(19,-38),Vector2(26,26)),str(j+1),active)


func _boon_id(i: int) -> String:
	var ids: Array = model.get("boon_ids",[])
	if i<ids.size(): return ids[i]
	var title: String = model.boons[i]
	for code in Run.BUFFS:
		if Run.BUFFS[code][0]==title: return code
	return ""


func _boost_list() -> void:
	var boosts: Array = model.get("boons",[])
	draw_rect(VIEW,Color("02152977"))
	shell(Rect2(50,29,1180,659))
	_icon("sonar",Vector2(103,77),47)
	_left("航次强化",Vector2(145,76),247,32,TEXT,title_face)
	badge(Rect2(300,57,126,40),"已选 %d 项"%boosts.size(),GLASS,19)
	_left("按获得顺序排列   ·   本次航行结束后失效",Vector2(458,77),549,18,SUB)
	command(CLOSE_BOONS,"H","收起",true,false)
	divider(83,115,1113)
	# 常规出航最多五项。开发者调试可带五项额外强化，逐项列出实际效果。
	var cols := 1 if boosts.size()<=5 else 2
	for i in boosts.size():
		var code := _boon_id(i)
		var r := Rect2(81+(i%cols)*565,131+floori(i/float(cols))*106,1118 if cols==1 else 551,97)
		tile(r,i==fresh,false,FOAM if i%2==0 else PALE)
		_icon(code,r.position+Vector2(49,48),58)
		var at := r.position+Vector2(90,25)
		_left(boosts[i],at,317,21,TEXT)
		badge(Rect2(r.end.x-88,r.position.y+11,73,29),"刚选中" if i==fresh else "%02d"%(i+1),LAMP if i==fresh else GLASS,16)
		if code in Run.BUFFS:
			_paragraph(Run.BUFFS[code][1],Rect2(at+Vector2(0,16),Vector2(r.size.x-100,47)),17,SUB)


func _boost_band(boosts: Array) -> void:
	if boosts.is_empty():
		_left("强化",Vector2(688,593),59,18,SEAFOAM)
		_left("尚未获得",Vector2(762,593),200,17,DEPTH,regular)
		return
	cap(Rect2(684,580,28,27),"H",BOONS.has_point(hover))
	_left("强化",Vector2(720,593),39,16,SEAFOAM)
	var double_row := boosts.size()>5
	var columns := 5 if double_row else boosts.size()
	var stride := floorf(475.0/columns)
	for i in boosts.size():
		var y := 564+floori(i/float(columns))*28 if double_row else 576
		var r := Rect2(764+(i%columns)*stride,y,stride-6,25 if double_row else 35)
		var glow := i==fresh
		badge(r,boosts[i],LAMP if glow else LENS,15 if double_row else 16,NAVY if glow else WHITE)
		if glow and age<2.0: star(r.position+Vector2(3,3),4+2*sin(age*10),WHITE)


func _wins(level: int) -> int:
	var stats: Dictionary=model.get("stats",{})
	var hard := int(stats.get("hard_wins",0))
	var master := int(stats.get("master_wins",0))
	if level==0: return maxi(0,int(stats.get("wins",0))-hard-master)
	return hard if level==1 else master


func _harbour() -> void:
	_left("出航难度",Vector2(878,141),152,23,TEXT)
	_left("← →  切换难度",Vector2(1105,142),128,16,SUB)
	for i in 3:
		var r := difficulty_box(i)
		var active := i==difficulty
		tile(r,active,r.has_point(hover))
		if active:
			plaque(r.grow(-3),TIERS[i],6)
			diamond(r.get_center()-Vector2(35,0),4,TEXT)
		caption(DIFFICULTIES[i],r.get_center(),19,TEXT)
	for i in 3:
		var q := Vector2(896+119*i,237)
		_icon(["fight","elite","whale"][i],q,36)
		_left(["前哨","精英","巨鲸"][i]+" %d级"%RANKS[difficulty][i],q+Vector2(21,0),81,17,TEXT)
	divider(878,262,348)
	var bonus := ["通关金币按原额","敌人强化  ·  通关金币 +50%","敌人强化  ·  通关金币 +100%"]
	_left(bonus[difficulty],Vector2(879,282),246,17,TIDE)
	badge(Rect2(1124,269,103,27),"胜 %d 次"%_wins(difficulty),GLASS,15)
	_left("首通纪念奖励不参与倍率计算",Vector2(879,309),346,16,SUB,regular)
	command(CREW,"P","调整队伍",false,CREW.has_point(hover))
	# 右侧卡片留给难度和出航按钮，整备规则放在示例航线的留白区。
	_plate(Rect2(42,454,380,79),NAVY,RIM)
	_paragraph(model.get("body",""),Rect2(54,461,356,65),16,WHITE)


func _rewards() -> void:
	_plate(Rect2(42,459,380,69),NAVY,RIM)
	var extra: String = model.get("extra","")
	var stats: Dictionary = model.get("stats",{})
	var best: String = DIFFICULTIES[clampi(stats.get("best_depth",0),0,2)] if stats.get("wins",0)>0 else "未通关"
	var record := "%s通关 %d 次    ·    最高 %s"%[DIFFICULTIES[difficulty],_wins(difficulty),best]
	if not extra.is_empty():
		_left(extra,Vector2(58,479),346,17,LAMP)
	_left(record,Vector2(58,493 if extra.is_empty() else 509),346,16,WHITE)


func _branch_thumb(key: String,box: Rect2) -> void:
	var texture: Texture2D = _branches[key]
	var size_px := texture.get_size()
	var area := Vector2(size_px.y*box.size.x/box.size.y,size_px.y)
	var pick := Rect2((size_px-area)*0.5,area)
	draw_rect(box.grow(2),DEEP)
	draw_texture_rect_region(texture,box,pick)
	_icon(key,box.end-Vector2(16,16),33)


func _logbook() -> void:
	shell(Rect2(850,109,406,431),IVORY)
	if page=="port" and not options.is_empty():
		_harbour()
	else:
		var labels := {"port":"出航准备","route":"选择航点","result":"航行结算"}
		_left(labels[page],Vector2(880,150),184,23,TEXT)
		badge(Rect2(1101,131,123,36),("第 %d / 6 段"%(mini(step+1,6))) if page=="route" else ("%d / 6 段"%path.size()),GLASS,18)
		divider(878,178,349)
		_paragraph(model.get("body",""),Rect2(879,182,347,68),18,TEXT)
		if page=="result": _rewards()
	for i in options.size():
		var r := option_box(i)
		var option: Dictionary = options[i]
		var active := selected==i
		tile(r,active,false,FOAM)
		if preview:
			var frame := Rect2(r.position+Vector2(9,8),Vector2(r.size.x-16,109))
			var height_px := preview.get_width()*frame.size.y/frame.size.x
			var y := (preview.get_height()-height_px)*0.43
			var source := Rect2(0,y,preview.get_width(),height_px)
			draw_rect(frame.grow(2),DEEP)
			draw_texture_rect_region(preview,frame,source)
			r.position.y+=119
			r.size.y-=119
		var code: String = option.get("icon","start")
		if _branches.has(code):
			_branch_thumb(code,Rect2(r.position+Vector2(14,12),Vector2(65,87)))
		else:
			_icon(code,r.position+Vector2(47,r.size.y/2),64)
		var first := r.position+Vector2(91,24+(r.size.y-111)*0.25)
		cap(Rect2(first-Vector2(0,14),Vector2(28,28)),str(i+1),active)
		_left(option.get("title",""),first+Vector2(38,0),206,21,TEXT)
		_paragraph(option.get("desc",""),Rect2(r.position+Vector2(91,43),Vector2(r.size.x-102,r.size.y-48)),17,TIDE if active else SUB)
	if options.is_empty():
		_icon("anchor",Vector2(1053,310),92)
		badge(Rect2(923,372,260,33),"暂时无法出航",SUN,18,RUST)
		if page=="port": command(CREW,"P","调整队伍",false,CREW.has_point(hover))
	if not options.is_empty():
		var keys := "方向键选择     Enter 确认    ·    单击执行" if options.size()>1 else "Enter 确认    ·    也可点击卡片"
		caption(keys,Vector2(1053,510),16,SUB)


func _choices() -> void:
	var length_px := 1038 if options.size()<3 else 1086
	var note := Rect2(640-length_px*0.5,109,length_px,84)
	_plate(note,Color("0d3348"),Color("67adae"))
	_paragraph(model.get("body",""),note.grow(-12),21,WHITE,true)
	for i in options.size():
		var r := option_box(i)
		var center := r.get_center()
		var option: Dictionary = options[i]
		var active := i==selected
		var icon_key: String = option.get("icon","event")
		if active:
			plaque(r.grow(5),Color(LAMP,0.35+0.2*sin(elapsed*4)),15)
		_plate(r,NAVY if active else Color("0b3144"),LAMP if active else RIM)
		plaque(r.grow(-7),IVORY if active else Color("d6edea"),7)
		plaque(Rect2(r.position+Vector2(7,7),Vector2(r.size.x-14,103)),Color("105d70") if active else Color("174861"),8)
		var med := center-Vector2(0,72)
		for k in 24:
			var d := Vector2.from_angle(k*TAU/24)
			draw_line(med+d*40,med+d*(49 if k%3==0 else 44),Color("a4ffee55"),1.5,true)
		draw_circle(med,42,Color("03273e9b"))
		draw_arc(med,42,0,TAU,64,LAMP if active else RIM,1.5,true)
		_icon(icon_key,med+Vector2(0,roundf(sin(elapsed*2)*2) if active else 0),70)
		if active:
			star(med+Vector2(48,17),6,LAMP)
			star(med+Vector2(-47,-17),4,FOAM)
		cap(Rect2(r.position+Vector2(23,20),Vector2(36,32)),str(i+1),active,20)
		if page=="draft":
			var travel := icon_key in ["medic","salvage","treasure","flask","beacon","bounty","camp","cart","lifeline","tithe"]
			badge(Rect2(r.end.x-87,r.position.y+20,63,29),"航行" if travel else "战斗",LAMP if travel else MINT,15)
		var name_text: String = option.get("title","")
		caption(name_text,center+Vector2(0,9),fit_px(name_text,r.size.x-64,25,title_face),TEXT,title_face)
		divider(int(r.position.x)+28,roundi(center.y+32),roundi(r.size.x)-56)
		_paragraph(option.get("desc",""),Rect2(r.position+Vector2(26,170),Vector2(r.size.x-52,76)),19,TEXT,true)
	key_hint("← →","选择",Vector2(504,508))
	command(ACCEPT,"Enter","确认",true,ACCEPT.has_point(hover),17)


func _manifest() -> void:
	_plate(Rect2(24,556,1232,142))
	var members: Array = model.get("party",[])
	var cargo: Dictionary = model.get("bag",{})
	var boosts: Array = model.get("boons",[])
	draw_rect(Rect2(669,572,1,108),Color("466780"))
	for i in 6:
		var slot := Rect2(42+i*103,570,98,111)
		var p := slot.get_center()
		plaque(slot,Color("103c54") if i<members.size() else Color("13354a"),7)
		if i>=members.size():
			diamond(p,5,Color("447387"))
			continue
		var unit: Dictionary = members[i]
		var hp := int(unit.get("hp",0))
		var maximum := maxi(1,int(unit.get("max_hp",1)))
		var ratio := clampf(float(hp)/maximum,0.0,1.0)
		var art_key: String = unit.get("art",unit.get("id",""))
		if unit.get("rare",false): art_key="rare_"+art_key
		if not _art.has(art_key): _art[art_key]=preload("unit_portrait.gd").texture(unit)
		var pic: Texture2D = _art[art_key]
		if pic:
			var dims := pic.get_size()
			dims = (dims*minf(80/dims.x,51/dims.y)).round()
			draw_texture_rect(pic,Rect2((p-Vector2(0,11)-dims/2).round(),dims),false,Color.WHITE if hp>0 else Color("8ca1b1"))
		caption("Lv.%d"%int(unit.get("level",1)),p+Vector2(0,-44),14,DEPTH)
		bar(Rect2(p.x-39,p.y+21,78,7),ratio,Color("38dca4") if ratio>0.35 else ACCENT)
		caption("%d / %d"%[hp,maximum],p+Vector2(0,40),15,WHITE if hp>0 else Color("ff996b"))
	_boost_band(boosts)
	draw_rect(Rect2(688,624,546,1),Color("466780"))
	_left("补给",Vector2(688,652),59,18,SEAFOAM)
	for i in ITEMS.size():
		var at := Vector2(773+i*96,653)
		draw_texture_rect(Supplies.icon(ITEMS[i]),Rect2(at-Vector2(17,17),Vector2(34,34)),false)
		_left(MEDS[i],at+Vector2(21,-10),61,14,DEPTH)
		var count := int(cargo.get(ITEMS[i],0))
		_left("× %d"%count,at+Vector2(21,11),61,17,WHITE if count>0 else Color("7792a8"))
