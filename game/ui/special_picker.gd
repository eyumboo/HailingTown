extends "res://ui/reserve_picker.gd"
## 复用换人页的队列、生命条和位置编号。预览可选到灰色行查看原因，只有确认才交给规则层。

const Icons := preload("res://ui/supply_icons.gd")
const MEDICINE := preload("res://battle/battle_support.gd").ITEMS
const Supplies := preload("res://core/supplies.gd")
const SOFT_RED := Color("ffad89")
const TILE := Color("173e55")
var kind := ""
var bag: Dictionary
var options: Dictionary
var pointer := Vector2(-1,-1)
var layout:=preload("res://ui/deep_sea.gd").new()


static func previews(engine, count: int) -> Dictionary:
	var rows := {}
	for key in ["relay"] + MEDICINE:
		rows[key]=[]
		for i in count:
			rows[key].append(engine.special(key,i))
	return rows


static func first(rows: Array) -> int:
	for i in rows.size():
		if rows[i].enabled: return i
	return -1


static func target_index(rows: Array, units: Array, current: int, relay: bool) -> int:
	var available:=first(rows)
	if available>=0: return available
	if not relay: return current
	# 无可用目标时优先解释健康后备为何不能接力，例如缺能或本场已接力。
	for i in units.size():
		if current!=i and units[i].hp>0: return i
	return (current+1)%units.size()


func open(engine, snapshot: Dictionary, palette: Dictionary, action: String, inventory: Dictionary, rows: Dictionary) -> void:
	kind=action
	bag=inventory
	options=rows
	setup(engine,snapshot,palette)
	_select_action(kind)


func _select_action(action: String) -> void:
	kind=action
	index=active if kind in ["group","cleanse"] else target_index(options[kind],team,active,kind=="relay")
	queue_redraw()


func _available(i: int) -> bool:
	return i>=0 and i<team.size() and options[kind][i].enabled


func submit(slot: int) -> bool:
	if _available(slot) and battle.submit_special(kind,slot): return true
	options.merge(previews(battle,team.size()),true)
	queue_redraw()
	return false


func _tab(i: int) -> Rect2:
	return Rect2(645+i*109,144,104,104)


func handle_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		pointer=Vector2(-1,-1)
		var key: Key=event.keycode
		if key==KEY_ESCAPE:
			closed.emit()
			return
		if key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			if _available(index): chosen.emit(index)
			return
		if kind in MEDICINE and key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_TAB]:
			var step: int=-1 if key in [KEY_LEFT,KEY_A] or event.shift_pressed else 1
			_select_action(MEDICINE[posmod(MEDICINE.find(kind)+step,MEDICINE.size())])
		elif key in [KEY_UP,KEY_W,KEY_LEFT,KEY_A]: index=posmod(index-1,team.size())
		elif key in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D,KEY_TAB]: index=(index+1)%team.size()
		elif key>=KEY_1 and key<KEY_1+team.size(): index=key-KEY_1
		elif key>=KEY_KP_1 and key<KEY_KP_1+team.size(): index=key-KEY_KP_1
	elif event is InputEventMouseMotion:
		pointer=event.position
	elif event is InputEventMouseButton and event.pressed:
		pointer=event.position
		if event.button_index==MOUSE_BUTTON_RIGHT or (event.button_index==MOUSE_BUTTON_LEFT and BACK.has_point(pointer)):
			closed.emit()
			return
		if event.button_index!=MOUSE_BUTTON_LEFT: return
		if PICK.has_point(pointer):
			if _available(index): chosen.emit(index)
			return
		if kind in MEDICINE:
			for i in MEDICINE.size():
				if _tab(i).has_point(pointer):
					_select_action(MEDICINE[i])
					return
		for i in team.size():
			if _row(i).has_point(pointer):
				index=i
				break
	else: return
	queue_redraw()


func _fit(text: String, at: Vector2, width: int, px: int, tint: Color) -> void:
	while px>12 and heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width: px-=1
	caption(text,at,px,tint)


func _label(i: int) -> String:
	var nick: String=team[i].get("nickname","")
	return team[i].name if nick.is_empty() else nick


func _status(i: int) -> String:
	if kind=="group":
		var heals: Array=options.group[active].heals
		if i<heals.size() and heals[i]>0: return "+%d HP"%heals[i]
	return super(i)


func _tabs() -> void:
	for i in MEDICINE.size():
		var key: String=MEDICINE[i]
		var row: Dictionary=options[key][index]
		var box:=_tab(i)
		var selected:=kind==key
		var tone:=GOLD if selected else (TEAL if box.has_point(pointer) else MUTED)
		panel(box,Color("185565") if selected else TILE,tone,false)
		var at:=box.position+Vector2(52,29)
		draw_circle(at,21,INK)
		draw_texture_rect(Icons.icon(key),Rect2(at-Vector2(21,21),Vector2(42,42)),false)
		_fit(row.name,at+Vector2(0,33),91,17,WHITE if selected else MUTED)
		var amount:=Supplies.count(bag,key)
		_fit("× %d"%amount if amount<=999999 else "× 999999+",at+Vector2(0,56),91,16,tone)


func _relay(choice: Dictionary) -> void:
	panel(Rect2(645,144,540,96),TILE,TEAL,false)
	var sender: Dictionary=team[active]
	var tex:=Roster.texture(sender.get("art",sender.id))
	var dim:=tex.get_size()*minf(110.0/tex.get_width(),72.0/tex.get_height())
	draw_texture_rect(tex,Rect2(Vector2(715,192)-dim*.5,dim),false)
	_fit(choice.name,Vector2(872,177),197,23,GOLD)
	_fit(_label(active),Vector2(872,210),197,17,WHITE)
	draw_line(Vector2(981,162),Vector2(981,221),Color("47768e"),2)
	caption("消耗 %d EP"%choice.cost,Vector2(1081,177),20,TEAL)
	caption("当前 %d EP"%sender.ep,Vector2(1081,210),17,WHITE)


func _draw() -> void:
	if team.is_empty(): return
	var choice: Dictionary=options[kind][index]
	var relay:=kind=="relay"
	_draw_list("选择接力伙伴" if relay else "选择道具与伙伴",
		"消耗本次行动，每只伙伴每场可发起一次接力" if relay else "消耗本次行动，保留 EP 和出战者，行动条回到 50%")
	if relay: _relay(choice)
	else: _tabs()
	layout.view=self
	if not relay and Supplies.count(bag,kind)>999999:
		layout._txt("当前持有 × %d"%Supplies.count(bag,kind),915,270,16,GOLD,521)
		layout._txt(choice.info,915,296,17,PAPER,521)
	elif kind in ["potion","revive","tonic"] and choice.enabled:
		layout._txt(Supplies.DATA[kind].desc,915,272,17,PAPER,521)
		layout._txt(choice.info,915,298,17,TEAL,521)
	else: layout._wrap(choice.info,915,285,521,18,PAPER,24)
	layout.view=null
	plaque(Rect2(645,325,540,149),TILE,10)
	var target: Dictionary=team[index]
	var tex:=Roster.texture(target.get("art",target.id))
	var dim:=tex.get_size()*minf(153.0/tex.get_width(),121.0/tex.get_height())
	draw_texture_rect(tex,Rect2(Vector2(741,399)-dim*.5,dim),false)
	_fit("%d  ·  %s"%[index+1,_label(index)],Vector2(994,359),330,22,WHITE)
	var hp:=str(target.hp)
	var ep:=str(target.ep)
	if choice.heal>0: hp+=" → %d"%(target.hp+choice.heal)
	if choice.ep_gain>0: ep+=" → %d"%(target.ep+choice.ep_gain)
	_fit("HP  %s / %d      EP  %s / 5"%[hp,target.max_hp,ep],Vector2(994,399),339,18,TEAL)
	var location: String="当前出战" if index==active else "后备队员"
	if target.hp<=0: location="已倒下"
	caption("%s    ·    Lv.%d    %s属性"%[location,target.level,target.element],Vector2(994,439),17,colors[target.element])
	var ready: bool=choice.enabled
	var hint: String=choice.reason
	if ready:
		var order:=PackedStringArray()
		for side in choice.forecast: order.append("我方" if side==0 else "对手")
		hint="行动后预计    "+" → ".join(order)
	_fit(hint,Vector2(915,508),528,18,TEAL if ready else SOFT_RED)
	panel(PICK,GOLD if ready else TILE,WHITE if ready else MUTED,false)
	var verb: String="接力给 "+_label(index) if relay else "给 "+_label(index)+" 使用"+choice.name
	if kind=="group": verb="为全队使用"+choice.name
	_fit(verb+"    Enter" if ready else "当前无法使用",PICK.get_center(),453,22,INK if ready else MUTED)
	var keys: String="" if relay else "← → 切换道具    ·    "
	caption(keys+"↑ ↓ 或 1 – 6 选伙伴    ·    Enter 确认    ·    右键返回",Vector2(640,639),17,MUTED)
