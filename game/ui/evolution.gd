extends "res://ui/station_skin.gd"
## 只读已经结算的形态。跳过分镜、关窗或展厅回放均不再发放奖励。
signal finished
const Forms = preload("../core/forms.gd")
const Species = preload("../battle/species.gd")
const Roster = preload("../art/duel/roster.gd")
const Catalog = preload("res://art/rare/catalog.gd")
const Palette = preload("../battle/fx.gd")
const DURATION := 4.35
const NIGHT := Color("071629")
const SKIP := Rect2(1062,650,188,49)
# 终形的标志结构与前一形态分开取景。坐标为单幅精灵局部比例。
const DETAILS := {
	"ember":[Vector2(.78,.59),Vector2(.38,.39),"炭鳞"],
	"tide":[Vector2(.59,.43),Vector2(.32,.56),"贝纹"],
	"reed":[Vector2(.32,.36),Vector2(.40,.28),"鸣管"],
	"crag":[Vector2(.44,.53),Vector2(.53,.37),"岩甲"],
	"lamp":[Vector2(.57,.40),Vector2(.59,.38),"灯壳"],
	"oat":[Vector2(.38,.41),Vector2(.49,.34),"穗角"],
	"ray":[Vector2(.50,.52),Vector2(.60,.46),"潮翼"],
	"spark":[Vector2(.42,.37),Vector2(.59,.64),"磁足"],
	"ex01":[Vector2(.34,.47),Vector2(.56,.70),"炉尾"],
	"ex06":[Vector2(.40,.50),Vector2(.49,.41),"水弦"],
	"ex07":[Vector2(.36,.38),Vector2(.59,.51),"飞鳍"],
	"ex10":[Vector2(.33,.33),Vector2(.39,.58),"果拳"],
	"ex11":[Vector2(.36,.49),Vector2(.36,.36),"斧喙"],
	"ex14":[Vector2(.31,.38),Vector2(.63,.44),"刺果"],
	"ex16":[Vector2(.28,.46),Vector2(.61,.54),"雷羽"],
	"ex18":[Vector2(.36,.61),Vector2(.39,.45),"雷鼓"],
	"ex25":[Vector2(.40,.40),Vector2(.55,.62),"雪绒"],
	"ex26":[Vector2(.43,.39),Vector2(.61,.49),"竹锋"],
	"ex29":[Vector2(.57,.40),Vector2(.49,.28),"风尾"],
	"ex31":[Vector2(.41,.37),Vector2(.59,.57),"石鳞"],
	"ex38":[Vector2(.37,.37),Vector2(.55,.39),"星花"],
	"ex42":[Vector2(.43,.35),Vector2(.61,.53),"眼斑"],
	"ex02":[Vector2(.38,.44),Vector2(0.42,0.6),"榴籽"],
	"ex03":[Vector2(.38,.44),Vector2(0.58,0.38),"汽阀"],
	"ex04":[Vector2(.38,.44),Vector2(0.59,0.46),"蝉翼"],
	"ex05":[Vector2(.38,.44),Vector2(0.3,0.61),"砧牙"],
	"ex08":[Vector2(.38,.44),Vector2(0.47,0.65),"鼓腕"],
	"ex09":[Vector2(.38,.44),Vector2(0.33,0.49),"钩吻"],
	"ex12":[Vector2(.38,.44),Vector2(0.62,0.35),"苗圃"],
	"ex13":[Vector2(.38,.44),Vector2(0.54,0.57),"根须"],
	"ex15":[Vector2(.38,.44),Vector2(0.6,0.43),"花粉"],
	"ex17":[Vector2(.38,.44),Vector2(0.66,0.43),"雷尾"],
	"ex19":[Vector2(.38,.44),Vector2(0.37,0.4),"雷螯"],
	"ex20":[Vector2(.38,.44),Vector2(0.29,0.53),"磁吻"],
	"ex21":[Vector2(.38,.44),Vector2(0.32,0.44),"霜矢"],
	"ex22":[Vector2(.38,.44),Vector2(0.52,0.55),"冰心"],
	"ex23":[Vector2(.38,.44),Vector2(0.42,0.46),"雪盾"],
	"ex24":[Vector2(.38,.44),Vector2(0.55,0.46),"冰梭"],
	"ex27":[Vector2(.38,.44),Vector2(0.6,0.35),"伞翼"],
	"ex28":[Vector2(.38,.44),Vector2(0.63,0.39),"琴羽"],
	"ex30":[Vector2(.38,.44),Vector2(0.58,0.37),"巡羽"],
	"ex32":[Vector2(.38,.44),Vector2(0.59,0.33),"岳壳"],
	"ex33":[Vector2(.38,.44),Vector2(0.57,0.43),"棘轮"],
	"ex34":[Vector2(.38,.44),Vector2(0.31,0.52),"星鼻"],
	"ex35":[Vector2(.38,.44),Vector2(0.6,0.38),"砂塔"],
	"ex36":[Vector2(.38,.44),Vector2(0.5,0.4),"虹羽"],
	"ex37":[Vector2(.38,.44),Vector2(0.47,0.33),"日冕"],
	"ex39":[Vector2(.38,.44),Vector2(0.57,0.42),"罗盘"],
	"ex40":[Vector2(.38,.44),Vector2(0.52,0.6),"游铃"],
	"ex41":[Vector2(.38,.44),Vector2(0.62,0.44),"影尾"],
	"ex43":[Vector2(.38,.44),Vector2(0.34,0.32),"引灯"],
	"ex44":[Vector2(.38,.44),Vector2(0.42,0.34),"钟冠"],
	"ex45":[Vector2(.38,.44),Vector2(0.58,0.45),"花脉"],
	"ex46":[Vector2(.38,.44),Vector2(0.32,0.43),"喙尖"],
	"ex47":[Vector2(.38,.44),Vector2(0.63,0.44),"星轨"],
	"ex48":[Vector2(.38,.44),Vector2(0.54,0.54),"逆砂"],
	"ex49":[Vector2(.38,.44),Vector2(0.32,0.41),"穿隙"],
	"ex50":[Vector2(.43,.39),Vector2(.56,.51),"麦穗"],
}

var events := []
var index := 0
var time := 0.0
var before: Texture2D
var after: Texture2D
var prior := ""
var current := ""
var colors: Array
var detail: Array
var total_stages := 3
var terminal := false
var ended := false
var hover := false
var rare_title := ""


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE


func play(queue: Array) -> void:
	events = queue.duplicate(true)
	index = 0
	_show_event()


func _show_event() -> void:
	if index >= events.size():
		ended = true
		finished.emit()
		return
	var tick: Dictionary = events[index]
	var id: String = tick.id
	var src: int = tick["from"]
	var dst: int = tick.to
	prior = Forms.title(id,src)
	current = Forms.title(id,dst)
	total_stages = Forms.count_for(id)
	terminal = dst+1==total_stages
	rare_title = ""
	if tick.get("rare",false) and id in Catalog.ORDER:
		var first := Catalog.get_form(id,src)
		var second := Catalog.get_form(id,dst)
		before = first.rare
		after = second.rare
		rare_title = second.title
		detail = [first.eye,second.eye,rare_title]
		var accent: Color = second.accent
		colors = [accent.darkened(.64),accent.darkened(.18),accent.lightened(.22),accent.lightened(.61),WHITE]
	else:
		before = Roster.texture(Forms.art(id,src))
		after = Roster.texture(Forms.art(id,dst))
		var element: String = Species.DATA[id][1] if id in Species.DATA else "火水木雷冰风土光暗无"[floori((int(id.substr(2))-1)/5.0)]
		colors = Palette.PALETTES[element]
		detail = DETAILS.get(id,[Vector2(.40,.40),Vector2(.54,.48),"辉光"])
	time = 0
	queue_redraw()


func _process(delta: float) -> void:
	if ended: return
	time += minf(delta,.10)
	if time >= DURATION:
		index += 1
		_show_event()
	else: queue_redraw()


func handle(event: InputEvent) -> void:
	if ended: return
	if event is InputEventMouseMotion:
		hover = SKIP.has_point(event.position)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			index = events.size()
		elif event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			index += 1
		else: return
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and SKIP.has_point(event.position):
		index += 1
	else: return
	_show_event()


func _quad(a:Vector2,b:Vector2,c:Vector2,d:Vector2,tone:Color) -> void:
	draw_colored_polygon(PackedVector2Array([a,b,c,d]),tone)


func _portrait(tex:Texture2D,center:Vector2,limit:Vector2,shade:=Color.WHITE) -> void:
	var extent := tex.get_size()*minf(limit.x/tex.get_width(),limit.y/tex.get_height())
	var box := Rect2(center-extent/2,extent)
	draw_texture_rect(tex,Rect2(box.position+Vector2(-9,12),extent),false,Color(NIGHT,.68))
	draw_texture_rect(tex,box,false,shade)


func _burst(hub: Vector2, age: float, strength: float) -> void:
	for i in 108:
		var noise := fposmod(i*13.47,1)
		var d := Vector2.from_angle(i*TAU/108.0+0.015*noise)
		var offset := d.orthogonal()*(4+34*noise)*strength
		var far := hub+d*1040
		var near := hub+d*(215+fposmod(noise*753-age*448,478))
		draw_colored_polygon(PackedVector2Array([near,far+offset,far-offset]),Color(colors[3] if i%4==0 else colors[1],(.15+.45*noise)*strength))


func _dots(origin: Vector2, tone: Color) -> void:
	for row in 10:
		for col in 14-row:
			var point := Vector2(col*16+row%2*8,row*16)
			draw_circle(origin+point,4.5-float(col+row)*.27,tone,false,1.7,false)


func _cutin(tex: AtlasTexture, focus: Vector2, box: Rect2, progress: float, light: Color) -> void:
	# 正交相机沿原画扫过，两幅斜边框外的纹理不会进入画面。
	var p := box.position
	var q := box.end
	var points := PackedVector2Array([p+Vector2(82,0),Vector2(q.x,p.y),q-Vector2(82,0),Vector2(p.x,q.y)])
	var corners := PackedVector2Array()
	var scale_px := maxf(box.size.x/tex.region.size.x,box.size.y/tex.region.size.y)*(1.30+.36*progress)
	var span := box.size / scale_px
	var at := ((focus+Vector2(.12*(progress-.5),0))*tex.region.size).clamp(span/2,tex.region.size-span/2)
	for v in points:
		corners.append((tex.region.position+at+(v-box.get_center())/scale_px)/tex.atlas.get_size())
	draw_colored_polygon(points,light)
	draw_polygon(points,PackedColorArray([Color.WHITE]),corners,tex.atlas)
	points.append(points[0])
	draw_polyline(points,NIGHT,18)
	draw_polyline(points,WHITE,7)


func _first(t:float) -> void:
	var v := 1.0-pow(1.0-clampf(t/.38,0,1),3.0)
	var hub := Vector2(339,339)
	draw_circle(hub,227+sin(t*7)*6,Color(colors[0],.7))
	_burst(hub,t,.44)
	draw_arc(hub,238,-.7+t*.9,3.9+t*.9,104,colors[2],4)
	draw_arc(hub,251,2.4-t,5.6-t,82,WHITE,2)
	for i in 28:
		var u := fposmod(i*.618+t*.70,1)
		var pos := hub+Vector2.from_angle(i*2.43+t*.72)*(372-275*u)
		star(pos,3+6*sin(PI*u),Color(colors[3],sin(PI*u)))
	_portrait(before,hub-Vector2(145*(1.0-v),0),Vector2(430,367)*(0.70+.30*v))
	_quad(Vector2(66,528),Vector2(563,528),Vector2(531,596),Vector2(34,596),colors[3])
	caption(prior,Vector2(295,561),38,NIGHT,title_face)
	if t>.25:
		var s := smoothstep(.25,.49,t)
		_cutin(before,detail[0],Rect2(590+730*(1-s),83,742,235),clampf((t-.25)/1.8,0,1),colors[1])
	if t>.86:
		var s := smoothstep(.86,1.09,t)
		_cutin(after,detail[1],Rect2(501+820*(1-s),336,824,272),clampf((t-.86)/1.3,0,1),colors[2])
		draw_set_transform(Vector2(896+760*(1-s),326),-.077,Vector2.ONE)
		plaque(Rect2(-182,-33,364,66),NIGHT,6)
		caption(detail[2]+"   ·   觉醒",Vector2.ZERO,38,colors[3],title_face,2)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if t>1.59:
		var d:=smoothstep(1.59,2.16,t)
		for i in 7:
			var x:=1510-i*250.0
			var w:=d*(144+i%3*25)
			_quad(Vector2(x-w,0),Vector2(x+w,0),Vector2(x+w-368,720),Vector2(x-w-368,720),colors[3] if i%2 else WHITE)


func _second(t:float) -> void:
	var ease := 1.0-pow(1.0-clampf(t/.48,0,1),4)
	var settle := smoothstep(.2,.73,t)
	var center := Vector2(640,314+10*sin(t*3)-14*(1-settle))
	draw_circle(center,308,Color(colors[1],.32))
	draw_circle(center,283,Color(colors[3],.15))
	_burst(center,t,.85)
	for i in 3:
		var radius := 265.0+15*i+18*sin(t*2+i)
		draw_arc(center,radius,t*(i+1),t*(i+1)+PI*1.45,88,Color(colors[3],.48),3+i)
	for i in 66:
		var angle:=i*2.4
		var life:=fposmod(i*.34+t*.42,1)
		var pos:=center+Vector2.from_angle(angle)*(142+life*443)
		var shade:=Color(WHITE if i%2 else colors[3],sin(life*PI))
		if i%3: diamond(pos,3+8*life,shade)
		else: star(pos,5+9*life,shade)
	var size_factor := .45+.55*ease+.075*sin(PI*clampf(t/.52,0,1))
	_portrait(after,center,Vector2(665,454)*size_factor)
	if t<.31: draw_rect(VIEW,Color(WHITE,1.0-smoothstep(0,.31,t)))
	if t>.16:
		# 结果横幅横向滑入，标题在最初一帧也避开底部的进化说明和跳过提示。
		var y := 595.
		draw_set_transform(Vector2(-60.*(1.-smoothstep(.16,.41,t)),0),0,Vector2.ONE)
		_quad(Vector2(183,y-34),Vector2(1140,y-51),Vector2(1068,y+41),Vector2(130,y+56),colors[2])
		_quad(Vector2(162,y-26),Vector2(1098,y-42),Vector2(1050,y+37),Vector2(103,y+47),NIGHT)
		caption("终形" if terminal else "进化",Vector2(307,y+7),33,colors[2],title_face,2)
		caption(current,Vector2(640,y+3),57,WHITE,title_face,3)
		for j in total_stages: diamond(Vector2(925+j*34,y-3),12,colors[3] if terminal or j<2 else BLUE)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		caption(prior+"   进化成了   "+current+"！",Vector2(640,681),22,WHITE)


func _draw() -> void:
	if ended or before == null or after == null: return
	draw_rect(VIEW,NIGHT)
	_quad(Vector2(0,78),Vector2(1280,39),Vector2(1280,596),Vector2(0,656),colors[0].lerp(NIGHT,.58))
	_dots(Vector2(8,88),Color(colors[2],.5))
	if time < 2.08: _first(time)
	else: _second(time-2.08)
	diamond(Vector2(49,39),11,colors[2])
	caption("进化时刻" if rare_title.is_empty() else "珍稀进化",Vector2(143,38),25,WHITE,title_face)
	if not rare_title.is_empty():
		caption(rare_title,Vector2(640,39),26,colors[3],title_face,3,NIGHT)
		for side in [-1,1]:
			star(Vector2(640+side*84,39),8+2*sin(time*6),colors[3])
	if events.size()>1:
		caption("%d   /   %d" % [index+1,events.size()],Vector2(286,39),20,colors[2])
		caption("Esc   跳过全部",Vector2(941,676),16,PAPER)
	panel(SKIP,SEA if hover else NIGHT,colors[3],false)
	key_hint("空格","跳过",SKIP.get_center(),colors[3])
	draw_rect(Rect2(0,715,1280*time/DURATION,5),colors[2])
