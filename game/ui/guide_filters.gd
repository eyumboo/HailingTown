extends "res://ui/porcelain.gd"
## 只选区域时保留未见线索。筛战斗数据时仅返回已见家族，避免从筛选推断未知属性。

signal closed(apply: bool)

const Species := preload("../battle/species.gd")
const Growth := preload("../battle/growth.gd")
const Habitats := preload("../core/habitats.gd")
const Powers := preload("guide_powers.gd")
const ALL := ["","",""]
const WORLDS := {"world_coast":"海铃世界","world_sky":"浮空群岛","world_amber":"琥珀沙海","tales":"列传限定"}
const GROUPS := ["","物攻型","特攻型","双攻型"]
const LIMIT := 14
const PREV := Rect2(848,244,82,33)
const NEXT := Rect2(1034,244,82,33)
const RESET := Rect2(157,615,160,51)
const CANCEL := Rect2(702,615,180,51)
const APPLY := Rect2(898,615,220,51)
var seen: Dictionary
var values: Array
var choices: Array
var colors: Dictionary
var row := 0
var count := 0
var region := ""
var ultimate := ""
var levels := {}
var pointer := Vector2(-1,-1)


static func group(id: String) -> String:
	var weights: Array = Growth.ROLES[id]
	if weights[2] > 0 and weights[4] > 0: return GROUPS[3]
	return GROUPS[1] if weights[2] > 0 else GROUPS[2]


static func matches(id: String, known: Dictionary, conditions: Array, area:="",skill:="",roster:={}) -> bool:
	if area=="tales":
		if id not in Habitats.TALES: return false
	elif area in WORLDS:
		var in_world := false
		for zone in Habitats.zones(id):
			var world:="world_amber" if zone in preload("res://world/amber/layout.gd").NAMES else ("world_sky" if zone in preload("res://world/sky/layout.gd").NAMES else "world_coast")
			if area==world:
				in_world = true
				break
		if not in_world: return false
	elif area!="" and area not in Habitats.zones(id): return false
	if conditions == ALL and skill.is_empty(): return true
	if not known.has(id): return false
	if conditions[0] and conditions[0]!=Species.DATA[id][1]: return false
	if conditions[1] and conditions[1]!=group(id): return false
	if conditions[2] and conditions[2]!=Growth.role_name({"id":id}): return false
	return Powers.matches(id,skill,roster)


static func summary(conditions: Array, area:="",skill:="") -> String:
	var labels := PackedStringArray()
	if area: labels.append(WORLDS.get(area,Habitats.ZONES.get(area,"")))
	if conditions[0]: labels.append(conditions[0]+"系")
	if conditions[2]: labels.append(conditions[2])
	elif conditions[1]: labels.append(conditions[1])
	if skill: labels.append("终极 · "+skill)
	return " · ".join(labels)


func setup(known: Dictionary, current: Array, types: Array, tones: Dictionary, area:="",skill:="",roster:={}) -> void:
	seen = known
	values = current.duplicate()
	colors = tones
	region = area
	ultimate = skill
	levels = roster
	choices = [[""]+types,GROUPS,[],[""]+WORLDS.keys()+Habitats.ZONES.keys(),Powers.FILTERS]
	_refresh()


func _refresh() -> void:
	# 具体定位仅列出符合前两项的已见家族。切条件时清掉已失效的定位。
	var roles := [""]
	for id in seen:
		if not matches(id,seen,[values[0],values[1],""],region,ultimate,levels): continue
		var role := Growth.role_name({"id":id})
		if role not in roles: roles.append(role)
	choices[2] = roles
	if values[2] not in roles: values[2] = ""
	count = 0
	for id in Species.WILD:
		if matches(id,seen,values,region,ultimate,levels): count += 1
	queue_redraw()


func _offset() -> int:
	return floori(float(choices[2].find(values[2]))/LIMIT)*LIMIT


func _value(field:int) -> String:
	if field==3: return region
	if field==4: return ultimate
	return values[field]


func _choose(field:int,option:String) -> void:
	row=field
	if row==3: region=option
	elif row==4: ultimate=option
	else: values[row]=option
	_refresh()


func _step(delta: int) -> void:
	var options: Array = choices[row]
	_choose(row,options[posmod(options.find(_value(row))+delta,options.size())])


func _turn(delta: int) -> void:
	row = 2
	var total := ceili(float(choices[2].size())/LIMIT)
	var target := posmod(floori(float(_offset())/LIMIT)+delta,total)
	if total > 1: values[2] = choices[2][target*LIMIT]
	_refresh()


func _box(field: int, i: int) -> Rect2:
	if field==0: return Rect2(168+i*87,107,79,56)
	if field==1: return Rect2(168+i*158,201,149,37)
	if field==3: return Rect2(158+(i%11)*88,403+floori(i/11.0)*30,85,27)
	if field==4: return Rect2(168+i*120,527,112,38)
	return Rect2(168+(i%7)*137,284+floori((i%LIMIT)/7.0)*45,129,40)


func _reset() -> void:
	row = 0
	region = ""
	ultimate = ""
	values = ALL.duplicate()
	_refresh()


func handle_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.keycode if event.keycode else event.physical_keycode
		match key:
			KEY_ESCAPE,KEY_BACKSPACE,KEY_F,KEY_G: closed.emit(false)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				if count: closed.emit(true)
			KEY_UP,KEY_W: row = posmod(row-1,choices.size())
			KEY_DOWN,KEY_S,KEY_TAB: row = (row+1)%choices.size()
			KEY_U:
				row=4
				_step(1)
			KEY_LEFT,KEY_A: _step(-1)
			KEY_RIGHT,KEY_D: _step(1)
			KEY_Q,KEY_PAGEUP: _turn(-1)
			KEY_E,KEY_PAGEDOWN: _turn(1)
			KEY_R: _reset()
	elif event is InputEventMouseMotion:
		pointer = event.position
	elif event is InputEventMouseButton and event.pressed:
		pointer = event.position
		match event.button_index:
			MOUSE_BUTTON_RIGHT: closed.emit(false)
			MOUSE_BUTTON_WHEEL_UP: _turn(-1)
			MOUSE_BUTTON_WHEEL_DOWN: _turn(1)
			MOUSE_BUTTON_LEFT:
				if CANCEL.has_point(pointer): closed.emit(false)
				elif APPLY.has_point(pointer) and count: closed.emit(true)
				elif RESET.has_point(pointer): _reset()
				elif PREV.has_point(pointer): _turn(-1)
				elif NEXT.has_point(pointer): _turn(1)
				else:
					for field in choices.size():
						var start := _offset() if field==2 else 0
						for i in range(start,mini(choices[field].size(),start+(choices[3].size() if field==3 else LIMIT))):
							if _box(field,i).has_point(pointer):
								_choose(field,choices[field][i])
								return
	else: return
	queue_redraw()


func _draw() -> void:
	if choices.is_empty(): return
	wash()
	shell(Rect2(111,14,1058,683))
	bell(Vector2(181,55),3)
	caption("筛选图鉴",Vector2(285,55),28,TEXT)
	caption("↑ ↓ 选条件     ← → 选取     Q / E 翻定位",Vector2(637,56),17,SUB)
	badge(Rect2(932,36,181,39),"符合  %d 族" % count,MINT if count else SUN,19,TIDE if count else RUST)
	for field in choices.size():
		var y: int = [87,182,261,389,508][field]
		if field==row: diamond(Vector2(151,y),6,TIDE)
		caption(["野外能力","攻击倾向","战斗定位","栖息区域","终极技"][field],Vector2(204,y),19,TIDE if field==row else SUB)
		var start := _offset() if field==2 else 0
		for i in range(start,mini(choices[field].size(),start+(choices[3].size() if field==3 else LIMIT))):
			var box := _box(field,i)
			var option: String = choices[field][i]
			var selected: bool = _value(field)==option
			tile(box,selected,box.has_point(pointer),FOAM)
			var label := option if option else "全部"
			if field==3 and i>0: label=WORLDS.get(option,Habitats.ZONES.get(option,""))
			if field==0 and i>0:
				badge(Rect2(box.position+Vector2(8,5),Vector2(63,23)),label+"系",Color(colors[option]),16)
				caption(Powers.NAMES[option],box.get_center()+Vector2(0,13),16,TIDE if selected else SUB)
			else: caption(label,box.get_center(),fit_px(label,box.size.x-16,18),TIDE if selected else TEXT)
	caption("按家族属性筛选。对应属性的伙伴同行即可使用野外能力。",Vector2(551,87),16,SUB,regular)
	caption("按升级加点的物攻、特攻权重归类",Vector2(959,220),16,SUB,regular)
	caption("只列出符合条件的已见定位",Vector2(477,261),16,SUB,regular)
	caption("含主、次栖息地。只选区域可以查未见线索。",Vector2(496,389),16,SUB,regular)
	cap(Rect2(249,494,30,28),"U",row==4)
	caption(Powers.conditions(ultimate),Vector2(578,508),16,SUB,regular)
	var pages := ceili(float(choices[2].size())/LIMIT)
	if pages>1:
		tab_key(PREV,"‹ Q",false,17)
		tab_key(NEXT,"E ›",false,17)
		caption("%d / %d" % [floori(float(_offset())/LIMIT)+1,pages],Vector2(983,261),17,TIDE)
	divider(166,572,947)
	var line := summary(values,region,ultimate)+"    ·    仅筛已见家族"
	if values==ALL and ultimate.is_empty(): line=(WORLDS.get(region,Habitats.ZONES.get(region,"")) if region else "全部条目")+"    ·    含未见线索"
	if not count: line = "暂无符合条件的已见家族。试试其他属性或按 R 重置。"
	caption(line,Vector2(640,592),19,TIDE if count else RUST)
	command(RESET,"R","重置条件",false,RESET.has_point(pointer))
	command(CANCEL,"Esc","取消",false,CANCEL.has_point(pointer))
	if count: command(APPLY,"Enter","应用筛选",true,APPLY.has_point(pointer))
	else: badge(APPLY,"暂无结果",WASH,18,SUB)
