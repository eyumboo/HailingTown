extends "res://ui/porcelain.gd"
## 两侧都是独立样本。只将这两个临时数组交给战斗界面。
signal closed
signal fight(whale:bool)
const Habitats=preload("res://core/habitats.gd")
const Roster=preload("res://art/duel/roster.gd")
const Trip=preload("res://core/test_trip.gd")
const Gear=preload("res://core/gear.gd")
const Relay=preload("res://battle/relay.gd")
const FIELDS:=["精灵家族","等级","携带装备","技能 1","技能 2","技能 3","技能 4","接力"]
const BACK:=Rect2(1038,44,156,47)
const WHALE:=Rect2(693,587,220,55)
const START:=Rect2(930,587,255,55)
const COPY:=Rect2(94,587,183,55)
const FILL:=Rect2(294,587,156,55)
const REDUCE:=Rect2(467,587,171,55)
var teams:Array
var side:=0
var index:=0
var field:=0
var source:Array
var over:=Vector2(-1,-1)
var locked:=false


func open(trip,party:Array) -> void:
	source=party.duplicate(true)
	if trip.lineups.is_empty():
		trip.lineups=[_fresh(source),[]]
		for id in ["ex09","ex23","ex44","ex05","ex27","ex40"]:
			trip.lineups[1].append(_sample(id,20))
	teams=trip.lineups
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


func _sample(id:String,lvl:int) -> Dictionary:
	var u:=Trip.Species.make(id)
	u.level=lvl
	u.stage=0
	u.iv=[1,1,1,1,1,1]
	u.trait={"name":"坚韧"}
	for step in Trip.Forms.sequence(id):
		if lvl>=Trip.Forms.threshold(id,step.from): u.stage=step.to
	Trip.Growth.ensure(u)
	Trip.Growth.auto_spend(u)
	if lvl>=5: Trip.Growth.equip(u,3,Trip.Growth.SIGNATURE_INDEX)
	u.hp=u.max_hp
	return u


func _fresh(group:Array) -> Array:
	var units:=group.duplicate(true)
	for u in units: u.hp=u.max_hp
	return units


func _edit(amount:int) -> void:
	var u:Dictionary=teams[side][index]
	if field<=1:
		var id:String=u.id
		var lvl:int=u.level
		if field==0: id=Habitats.IDS[posmod(Habitats.IDS.find(id)+amount,Habitats.IDS.size())]
		else: lvl=posmod(lvl-1+amount,20)+1
		var next:=_sample(id,lvl)
		next.gear=u.get("gear","")
		if id==u.id:
			next.relay=Relay.selected(u)
			if Trip.Growth.valid_moves(next,u.moves): next.moves=u.moves.duplicate()
		teams[side][index]=next
	elif field==2:
		var all:=[""]+Gear.IDS
		u.gear=all[posmod(all.find(u.get("gear",""))+amount,all.size())]
	elif field==7:
		var pool:=Relay.pool(u.id)
		u.relay=pool[posmod(pool.find(Relay.selected(u))+amount,pool.size())]
	else:
		var skills:=Trip.Growth.skills(u)
		var old:int=u.moves[field-3]
		for j in range(1,skills.size()):
			if Trip.Growth.equip(u,field-3,posmod(old+j*signi(amount),skills.size())): break


func _line(i:int) -> Rect2:
	return Rect2(710,129+i*54,472,47)


func _unit(s:int,i:int) -> Rect2:
	return Rect2(94+s*294,165+i*65,279,57)


func _select(s:int,i:int) -> void:
	if i>teams[s].size() or i<0 or i>=6: return
	side=s
	index=i
	if i==teams[s].size(): teams[s].append(_sample(Habitats.IDS[(s*6+i)%58],20))


func _remove() -> void:
	if teams[side].size()<2: return
	teams[side].remove_at(index)
	index=mini(index,teams[side].size()-1)


func _fill() -> void:
	for i in teams[side].size():
		teams[side][i]=Trip.Cup.player(teams[side][i],true)
	while teams[side].size()<6:
		var i:int=teams[side].size()
		teams[side].append(_sample(Habitats.IDS[(side*19+i*7)%58],20))


func _action(action:int) -> void:
	locked=true
	if action==0: closed.emit()
	else: fight.emit(action==2)


func handle(event:InputEvent) -> void:
	if locked: return
	if event is InputEventKey and event.pressed and not event.echo:
		var amount:=5 if event.shift_pressed and field<=2 else 1
		match event.keycode:
			KEY_ESCAPE,KEY_F2: _action(0)
			KEY_ENTER,KEY_KP_ENTER: _action(1)
			KEY_B: _action(2)
			KEY_TAB: _select(1-side,0)
			KEY_Q: _select(side,posmod(index-1,teams[side].size()))
			KEY_E: _select(side,posmod(index+1,teams[side].size()))
			KEY_UP,KEY_W: field=posmod(field-1,FIELDS.size())
			KEY_DOWN,KEY_S: field=posmod(field+1,FIELDS.size())
			KEY_LEFT,KEY_A: _edit(-amount)
			KEY_RIGHT,KEY_D: _edit(amount)
			KEY_DELETE: _remove()
			KEY_F: _fill()
			KEY_R:
				teams[side]=_fresh(source)
				index=0
			_:
				if event.keycode>=KEY_1 and event.keycode<=KEY_6: _select(side,event.keycode-KEY_1)
	elif event is InputEventMouse:
		over=event.position
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT: _action(0)
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if BACK.has_point(over): _action(0)
				elif START.has_point(over): _action(1)
				elif WHALE.has_point(over): _action(2)
				elif COPY.has_point(over):
					teams[side]=_fresh(source)
					index=0
				elif REDUCE.has_point(over): _remove()
				elif FILL.has_point(over): _fill()
				else:
					for s in 2:
						for i in 6:
							if _unit(s,i).has_point(over): _select(s,i)
					for i in FIELDS.size():
						if _line(i).has_point(over):
							field=i
							_edit(-1 if over.x<946 else 1)
			elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				for i in FIELDS.size():
					if _line(i).has_point(over):
						field=i
						_edit(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
	queue_redraw()


func _draw() -> void:
	if teams.is_empty(): return
	wash()
	shell(Rect2(55,22,1170,677))
	bell(Vector2(112,68),3)
	caption("模拟对战",Vector2(222,67),31,TEXT,title_face)
	badge(Rect2(327,49,162,38),"仅在内存中测试",SUN,17,RUST)
	caption("Tab  切换阵营    ·    Q / E  选择成员    ·    1–6  选位",Vector2(762,68),17,SUB)
	command(BACK,"Esc","返回",false,BACK.has_point(over))
	divider(92,109,1096)
	for s in 2:
		var row:Array=teams[s]
		caption(("我方" if s==0 else "对方")+"   ·   %d / 6"%row.size(),Vector2(231+s*294,138),20,TIDE if s==side else SUB)
		for i in 6:
			var r:=_unit(s,i)
			var at:=r.get_center()
			if i>=row.size():
				if i==row.size():
					tile(r,false,r.has_point(over),GLASS)
					caption("＋   添加成员",at,18,TIDE)
				continue
			var u:Dictionary=row[i]
			tile(r,side==s and index==i,r.has_point(over))
			CoastHud.icon(self,u,at+Vector2(-96,0),Vector2(66,47))
			caption(u.name,at+Vector2(7,0),fit_px(u.name,128,18),TEXT)
			caption("Lv.%d"%u.level,at+Vector2(98,0),16,TIDE)
	var current:Dictionary=teams[side][index]
	var skills:=Trip.Growth.skills(current)
	var labels:=[Trip.Species.DATA[current.id][0],"Lv. %02d"%current.level,Gear.name_of(current.get("gear",""))]
	for id in current.moves: labels.append("%s   ·   %d EP"%[skills[id].name,skills[id].cost])
	labels.append(Relay.info(Relay.selected(current)).name)
	for i in FIELDS.size():
		var r:=_line(i)
		var p:=r.get_center()
		tile(r,field==i,r.has_point(over))
		caption(FIELDS[i],p+Vector2(-173,0),17,SUB)
		caption("‹",p+Vector2(-86,-2),27,TIDE)
		caption(labels[i],p+Vector2(52,0),fit_px(labels[i],248,18),TEXT)
		caption("›",p+Vector2(205,-2),27,TIDE)
	divider(92,567,1096)
	command(COPY,"R","复制队伍",false,COPY.has_point(over))
	command(FILL,"F","满级六人",false,FILL.has_point(over),16)
	command(REDUCE,"Del","移除成员",false,REDUCE.has_point(over),16)
	command(WHALE,"B","挑战涡轮鲸",false,WHALE.has_point(over))
	command(START,"Enter","双方对战",true,START.has_point(over))
	caption("↑ ↓  选项目    ·    ← → 或滚轮调整    ·    Shift  快调家族、等级和装备    ·    主动技能至少保留一招 0 EP",Vector2(640,668),17,SUB)
