extends "res://ui/porcelain.gd"
## 主线站点的单次互动。面板只返回意图，旅行层复查所在区域与距离后才落标记。
signal done(action: String)
const Dunes := preload("res://world/amber/backdrop.gd")
const Art := preload("res://art/life/sprites.gd")
const Forms := preload("res://core/forms.gd")
const Roster := preload("res://art/duel/roster.gd")
const FACE := Rect2(96,149,505,366)
const EXIT := Rect2(1068,61,118,46)
const OK := Rect2(865,558,304,56)
const AUX := Rect2(607,558,231,56)
const RESET := Rect2(379,558,200,56)
const MOON := Color("0d3457")
const LAPIS := Color("195079")
const BLUE_GLOW := Color("8de9e1")
const HONEY := Color("ffcf72")
const SANDS := Color("ffe9b9")
const DIALS := {
	"sands":["北","东","南","西"],"bonefield":["中肋","长肋","短肋"],
	"jadepool":["左闸","中闸","右闸"],"sandrift":["左列","中列","右列"],"sunken":["日轮","弯月","星芒"]}
const CLUES := {
	"sands":["太阳正往西边的沙丘里沉。","晷针没有动，影子却指着脚下。","让影子背向落日，指向相反的方位。"],
	"bonefield":["石缝里藏着三截空心肋骨。","风从最短的一截吹起，逐渐低沉。","依次轻敲三截骨笛，从短到长。"],
	"jadepool":["起初只有中渠有水，两侧都干了。","拨动一闸，紧邻它的闸也会翻转。","让三条水渠同时亮起来。"],
	"sandrift":["昨天的峡谷还没有被流沙吞没。","金钉露出的位置，下面有稳固的岩脊。","从下向上，逐排选择有金钉的落脚处。"],
	"sunken":["石柱倒映在水面，渡工的船正对河岸。","从对岸读过去，左右次序会颠倒。","按水中图纹从右到左的顺序铺桥。"]}
const PROMPTS := {"sands":"校正影子","bonefield":"轻敲骨笛","jadepool":"拨动水闸","sandrift":"前进一步","sunken":"放入石板"}
const WINDING := [1,0,1,2]
const HEIGHTS := [2,3,1]
const WATERLINE := [2,0,1]
const HISTORY := {
	"sands":["沙丘上的影子","你伸出手，沙上却出现两只手的影子。","一只跟着你动，另一只还在往回走。","回到那道影子的昨天，重新校准日晷。"],
	"bonefield":["风吹过骨笛","驿信里夹着一小截白苇。","风吹过荒原，苇管和远处的骨笛一齐响了。","在过去找回这段回声，唤醒守印人。"],
	"jadepool":["缺了一半的泉","井绳悬在半空，水桶底还沾着湿泥。","一滴水从你手背升起，往干涸的渠道飞去。","跟它回到过去，让三条水渠重新相连。"],
	"sandrift":["流沙上方的路","一只鸟把羽签丢进沙里，眨眼就没了。","驿信背面画着一排排用金钉固定的石板。","回到风暴之前，为后来的旅人标出路。"],
	"sunken":["对岸的人","王城水册的最后一页，画着渡工举起的灯。","水里有灯火，岸上却找不到渡桥。","回到古都还在水面的时候，找回桥面的图纹。"]}
var driver
var t
var zone := ""
var tab := ""
var older := false
var puzzle := false
var strong := false
var cursor := 0
var steps := 0
var gates := [false,true,false]
var feedback := ""
var hover := Vector2(-1,-1)
var clock := 0.0
var closed := false
var dragon: Texture2D


func open(controller, journey, id: String) -> void:
	driver = controller
	t = journey
	zone = t.zone
	tab = id
	older = driver.past(t,zone)
	puzzle = id == "dial" and older and not t.marks.has(driver.flag(zone,"dial"))
	if tab == "boss":
		var path := "res://art/hourglass/body.png"
		if ResourceLoader.exists(path) or FileAccess.file_exists(path): dragon = Art._sheet(path)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _finish(action: String) -> void:
	if closed: return
	closed = true
	done.emit(action)


func _option(i: int) -> Rect2:
	var n: int = DIALS[zone].size()
	var stride := floorf(540.0/n)
	return Rect2(642+stride*i,421,stride-10,67)


func _alternate() -> bool:
	return tab == "boss" and t.marks.has("amber_altar")


func handle(ev: InputEvent) -> void:
	if closed: return
	if ev is InputEventMouse: hover = ev.position
	var k: int = ev.keycode if ev is InputEventKey and ev.pressed and not ev.echo else 0
	var press: bool = ev is InputEventMouseButton and ev.pressed and not ev.double_click
	var click: bool = press and ev.button_index == MOUSE_BUTTON_LEFT
	if k in [KEY_ESCAPE,KEY_BACKSPACE] or (click and EXIT.has_point(hover)) or (press and ev.button_index == MOUSE_BUTTON_RIGHT):
		_finish("")
		return
	var dir := int(k in [KEY_RIGHT,KEY_D,KEY_DOWN,KEY_TAB])-int(k in [KEY_LEFT,KEY_A,KEY_UP])
	if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or (click and OK.has_point(hover)):
		if puzzle: _solve()
		elif tab == "dial": _finish("turn")
		elif tab == "boss" and strong: _finish("hard")
		else: _finish(tab)
		return
	var second: bool = k == KEY_H or (click and AUX.has_point(hover))
	if _alternate() and (second or dir != 0):
		strong = not strong
		return
	if not puzzle: return
	if second:
		_finish("turn")
		return
	if k == KEY_R or (click and RESET.has_point(hover)):
		cursor = 0
		steps = 0
		gates = [false,true,false]
		feedback = ""
		return
	var n: int = DIALS[zone].size()
	if dir != 0: cursor = posmod(cursor+dir,n)
	elif k >= KEY_1 and k < KEY_1+n: cursor = k-KEY_1
	elif click:
		for i in n:
			if _option(i).has_point(hover): cursor = i
	else: return
	feedback = ""


func _solve() -> void:
	match zone:
		"sands":
			if cursor != 1:
				feedback = "落日向西，影子该指向东方。"
				return
		"bonefield":
			if HEIGHTS[cursor] != steps+1:
				feedback = "回声不对。接下来敲"+["最短","中间长度","最长"][steps]+"的那一截。"
				return
			steps += 1
			if steps < 3: return
		"jadepool":
			for i in 3:
				if absi(i-cursor) <= 1: gates[i] = not gates[i]
			if gates.has(false):
				feedback = "水还没流遍三渠。可按 R 重置，试试两边的闸。"
				return
		"sandrift":
			if cursor != WINDING[steps]:
				feedback = "细沙塌了。退回最近的金钉，再选这一排。"
				return
			steps += 1
			if steps < WINDING.size(): return
		"sunken":
			if cursor != WATERLINE[2-steps]:
				feedback = "换到渡工的视角，从倒影右端开始。"
				return
			steps += 1
			if steps < 3: return
	_finish("dial")


func _story() -> Array:
	match tab:
		"dial":
			if older: return ["现在，去看看结果","金色的砂砾重新向下流了。","你刚才改变的事，已经在现世留下痕迹。","往昔的宝箱不会消失，随时可以再来。"]
			if t.marks.has(driver.flag(zone,"dial")): return ["再访昨天","日晷还记得你的指纹。","回到过去，旧日的驿道和宝箱依然可寻。","已完成的机关与首胜奖励由两个时相共用。"]
			return HISTORY[zone]
		"board":
			if zone == "moonwell": return ["迟到的驿信","「见信请去荒原找砾音，再去峡谷找岚舟。」","「两枚水印可以打开镜门。小心，谷里的路会走。」","信尾有一行小字。寄信人是明天的你。"]
			return ["王城水册","「镜门上有两道水印，一道刻骨，一道藏沙。」","「古都的渡桥拆过一次。站在船头看水中的桥，」","「最右边那块，才是左岸铺下的第一块。」"]
		"well":
			if t.marks.has("amber_well"): return ["深泉清冽","你按住井沿，桶里的水轻轻撞着手心。","舀起一瓢泉水，让辛苦的伙伴们歇一歇。","这里可以反复恢复体力。"]
			return ["让水流到今天","第一声，是水撞进空井的声音。","第二声，是几百年前有人在井底放下了木桶。","把桶提上来。满满一桶水，一滴都没少。"]
		"door": return ["在镜门上合印","两枚水印一左一右，把手心映得透亮。","镜子里，那座沉入水底的城还亮着灯。","将骨纹和砂纹叠在一起，向东的路就会出现。"]
		"bridge": return ["接起两座城","水面上的三道图纹渐渐变成了三块石板。","你踏上第一块，对岸也传来一步脚音。","拉起渡绳，让过去的石桥回到现世。"]
		"elite":
			if zone == "bonefield":
				if older: return ["护骨者 · 砾音","逆潮怀表  ·  三只精灵各可触发一次。","半血以上受到致命直击时，保留 1 点生命。","先磨到半血以下。也可回现世改战重甲阵。"]
				return ["护骨者 · 砾音","沉重锚链  ·  守军降速 12%，受到伤害降低 15%。","「骨笛很轻，可我得让它在风里站稳。」","利用先手连续施压。回到过去可改战怀表阵。"]
			if older: return ["逐沙者 · 岚舟","同心扣  ·  四只精灵首次出场各多 1 EP。","「沙还没落地，下一支羽签就得出手。」","注意换入后的爆发。回现世可改战狂雷阵。"]
			return ["逐沙者 · 岚舟","狂雷核心  ·  对手招式增伤 18%。","攻击命中后消耗自身最大生命的 5%，至少留 1。","防御消耗对手。回到过去可改战同心阵。"]
		"boss":
			return ["噬时沙龙  ·  "+("强化" if strong else "普通"),"Lv.40   ·   土    /    沙漏会记下本体最近两次受伤。","W 击破沙漏可阻止回溯，E 斩断镰尾可阻止追斩。","战胜后，在东侧祭坛归还最后一刻。" if not _alternate() else "按 H 可在普通与强化之间切换。"]
		"altar": return ["寄往昨天的信","最后一粒砂落下，月泉镇的钟终于响了。","你取出白苇，在信背写下砾音、岚舟的名字。","风卷走驿信。你认出来了，正是来时那一封。"]
	return []


func _prompt() -> String:
	if puzzle: return PROMPTS[zone]
	if tab == "dial": return "返回现世" if older else "回到过去"
	if tab == "altar" and t.marks.has("amber_altar"): return "收好回信"
	if tab == "well" and t.marks.has("amber_well"): return "全队恢复"
	return {"board":"读完信件" if zone == "moonwell" else "记下线索","elite":"迎战守印人","well":"汲取泉水","door":"开启镜门","bridge":"升起渡桥","boss":"强化挑战" if strong else "迎战沙龙","altar":"寄出驿信"}[tab]


func _draw() -> void:
	if not t or closed: return
	draw_rect(VIEW,Color("02162ebd"))
	shell(Rect2(56,33,1168,650))
	bell(Vector2(112,84),3)
	var title: String = "琥珀沙海    /    "+driver.Layout.NAMES[zone]
	caption(title,Vector2(344,82),fit_px(title,390,26),TEXT,title_face)
	badge(Rect2(682,60,147,46),"过去" if older else "现世",SUN if older else GLASS,19,RUST if older else TIDE)
	badge(Rect2(844,60,206,46),"修复日晷   %d / 5"%driver.count(t),MINT,18,TIDE)
	command(EXIT,"Esc","返回",false,EXIT.has_point(hover),17)
	divider(94,119,1090)
	_bevel(FACE.grow(6),DEEP,10)
	_bevel(FACE.grow(3),HONEY,9)
	draw_rect(FACE,MOON)
	if puzzle: _device()
	else: _illustration()
	var rows: Array = _story() if not puzzle else [driver.DEVICES[zone]]+CLUES[zone]
	caption(rows[0],Vector2(906,200),fit_px(rows[0],528,31),TEXT,title_face)
	for i in range(1,4):
		caption(rows[i],Vector2(907,231+i*44),fit_px(rows[i],531,20),TIDE if i == 3 else TEXT,regular)
	if puzzle:
		for i in DIALS[zone].size():
			var box := _option(i)
			tile(box,i==cursor,box.has_point(hover),FOAM)
			cap(Rect2(box.position+Vector2(11,18),Vector2(30,30)),str(i+1),cursor==i,16)
			caption(DIALS[zone][i],box.get_center()+Vector2(18,0),18,TEXT)
		command(AUX,"H","先回现世",false,AUX.has_point(hover))
		command(RESET,"R","重置机关",false,RESET.has_point(hover))
		badge(Rect2(102,562,253,47),"← / →  或数字键选择",GLASS,17,TIDE)
	elif tab == "elite": _formation()
	elif _alternate(): command(AUX,"H","切换难度",false,AUX.has_point(hover))
	command(OK,"Enter",_prompt(),true,OK.has_point(hover))
	var tip: String = feedback if feedback!="" else ("选择后按 Enter 试一次。失败可重试，无需消耗道具。" if puzzle else driver.objective(t))
	caption(tip,Vector2(640,646),fit_px(tip,1080,17),RUST if feedback!="" else TIDE)


func _illustration() -> void:
	var tex: Texture2D = Dunes.texture("moonwell" if tab == "altar" else zone)
	if tex != null: draw_texture_rect(tex,FACE,false,Color("ffe2b9") if older else Color.WHITE)
	if tab == "boss" and dragon != null:
		draw_rect(FACE,Color("051c4780"))
		_fit(dragon,FACE.grow(-14))
	elif tab == "elite":
		draw_rect(FACE,Color("051c476b"))
		_fit(Roster.texture(driver.DECKS[zone].back()),FACE.grow(-54))
	elif tab in ["dial","altar"]:
		var mid := FACE.get_center()
		draw_circle(mid,111,Color("062c4dcc"))
		draw_arc(mid,104,0,TAU,64,HONEY,3)
		for i in 24: diamond(mid+Vector2.UP.rotated(TAU*i/24)*96,5 if i%6==0 else 2,BLUE_GLOW)
		for side in [-1,1]:
			var edge := mid+Vector2(0,side*54)
			draw_line(edge-Vector2(54,0),edge+Vector2(54,0),HONEY,6)
			for j in [-1,1]: draw_line(mid,edge+Vector2(49*j,0),SANDS,3)
		for i in 36:
			var f := fposmod(i*0.618+clock*0.32,1.0)
			var y := (2.0*f-1.0)*48.0
			diamond(mid+Vector2(sin(17.1*i)*absf(y)*0.72,y if older else -y),2+i%3,HONEY)
	for i in 22:
		var f := fposmod(i*0.31+clock*0.17,1.0)
		star(FACE.position+Vector2(20+i*193%462,342-f*315),2+i%3,Color(HONEY,0.85*sin(PI*f)))


func _fit(tex: Texture2D, box: Rect2) -> void:
	if tex == null: return
	var size := tex.get_size()
	size *= minf(box.size.x/size.x,box.size.y/size.y)
	draw_texture_rect(tex,Rect2(box.get_center()-size*0.5,size),false)


func _formation() -> void:
	for i in driver.DECKS[zone].size():
		var x: float = 905+(i-(driver.DECKS[zone].size()-1)*0.5)*134.0
		var id: String = driver.DECKS[zone][i]
		tile(Rect2(x-62,402,124,117))
		_fit(Roster.texture(id),Rect2(x-49,407,98,56))
		var name_text := Forms.title(id,2)
		caption(name_text,Vector2(x,478),fit_px(name_text,118,16),TEXT)
		caption("Lv.%d"%[(34 if zone=="bonefield" else 36)+i],Vector2(x,502),15,TIDE)


func _device() -> void:
	var mid := FACE.get_center()
	for i in 6:
		draw_rect(Rect2(FACE.position+Vector2(0,i*61),Vector2(505,61)),MOON.lerp(LAPIS,i*0.075))
	for i in 42:
		diamond(FACE.position+Vector2(12+i*137%480,15+i*53%337),2,Color(SANDS,0.18))
	match zone:
		"sands":
			draw_circle(mid,121,LAPIS)
			for i in 2: draw_arc(mid,106+12*i,0,TAU,72,HONEY,2)
			for i in 32:
				var d := Vector2.UP.rotated(TAU*i/32)
				draw_line(mid+d*96,mid+d*(110 if i%4==0 else 101),BLUE_GLOW,2)
			for i in 4:
				var d := Vector2.UP.rotated(PI*i/2)
				caption(DIALS[zone][i],mid+d*144,22,HONEY if i==cursor else FOAM)
			var tip := Vector2.UP.rotated(PI*cursor/2)
			var wing := tip.orthogonal()
			draw_colored_polygon(PackedVector2Array([mid+tip*93,mid+wing*23-tip*22,mid-wing*23-tip*22]),HONEY)
			draw_circle(mid,12,FOAM)
			draw_circle(mid-Vector2(193,0),23,HONEY)
			for i in 8: star(mid-Vector2(193,0)+Vector2.UP.rotated(TAU*i/8)*32,3,SANDS)
		"bonefield":
			for i in 3:
				var h: float = 55+HEIGHTS[i]*56
				var x := 215+i*134
				var tint := BLUE_GLOW if HEIGHTS[i]<=steps else SANDS
				var pipe := Rect2(x-21,442-h,42,h)
				_bevel(pipe,tint,9)
				for side in [-1,1]: _bevel(Rect2(x-30,pipe.get_center().y+side*(h/2-11)-11,60,22),tint,10)
				for j in HEIGHTS[i]: draw_circle(Vector2(x,400-j*36),7,MOON)
				_index(Vector2(x,475),i)
		"jadepool":
			for i in 3:
				var x := 215+i*134
				var tint := BLUE_GLOW if gates[i] else Color("557a91")
				draw_rect(Rect2(x-28,199,56,219),LAPIS)
				draw_rect(Rect2(x-19,199,38,219),tint)
				if gates[i]:
					for j in 7:
						var p := Vector2(x+9*sin(j*7.5),205+fposmod(j*32+clock*60,201))
						draw_line(p,p+Vector2(0,10),FOAM,3)
				_bevel(Rect2(x-48,287,96,41),GOLD if cursor==i else SANDS,5)
				caption("通" if gates[i] else "断",Vector2(x,307),21,TEXT)
				_index(Vector2(x,464),i)
			draw_line(Vector2(166,191),Vector2(533,191),MINT,12)
		"sandrift":
			for i in 4:
				for j in 3:
					var at := Vector2(215+j*134,406-i*69)
					var row := Rect2(at-Vector2(54,26),Vector2(108,52))
					var safe: bool = WINDING[i] == j
					_bevel(row,BLUE_GLOW if i < steps and safe else (HONEY if i == steps and cursor == j else LAPIS),8)
					_bevel(row.grow(-4),Color("345068") if safe else Color("97683d"),6)
					if safe:
						diamond(at,14,BLUE_GLOW if i<steps else HONEY)
						diamond(at,7,Color("fff8cf"))
					else:
						for k in 3:
							var q := at+Vector2(-33+sin(clock*3+k*5)*7,(k-1)*9)
							draw_line(q,q+Vector2(62,0),Color("efb46f"),3)
			for i in 3: _index(Vector2(215+i*134,469),i)
		"sunken":
			draw_rect(Rect2(96,324,505,191),Color("155777"))
			for j in 9:
				var p := Vector2(125+(j*167)%379,349+j*17)
				draw_line(p,p+Vector2(63,1),Color("53beb9"),1.5)
			for i in 3:
				var x := 212+i*136
				var key: int = WATERLINE[i]
				var shade := Rect2(x-52,367,104,80)
				shade.position.y += sin(clock*1.7+i)*4
				_bevel(shade,MOON,8)
				caption(DIALS[zone][key],shade.get_center(),22,HONEY)
				var laid := i<steps
				_bevel(Rect2(x-52,204,104,80),BLUE_GLOW if laid else LAPIS,8)
				var stone: String = DIALS[zone][WATERLINE[2-i]] if laid else "？"
				caption(stone,Vector2(x,244),22,TEXT if laid else FOAM)
			caption("岸上的桥",Vector2(349,174),18,FOAM)
			caption("水中倒影",Vector2(349,484),18,BLUE_GLOW)


func _index(at: Vector2, i: int) -> void:
	draw_circle(at,19,HONEY if cursor == i else LAPIS)
	caption(str(i+1),at,19,TEXT if cursor == i else FOAM)
