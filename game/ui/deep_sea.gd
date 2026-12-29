extends RefCounted
## 深海蓝与海玻璃。由对战画面在战场之后绘制，按键和弹窗交给宿主。
const SPEED_BOX := Rect2(513,17,127,46)
const PAUSE_BOX := Rect2(640,17,127,46)
const LOG := Rect2(513,69,127,38)
const OPTIONS := Rect2(640,69,127,38)
const STATUS := Rect2(306,473,91,30)
const Ultimate = preload("res://battle/ultimate.gd")
const ULTIMATE := Rect2(20,151,464,36)
const RIVAL_ULTIMATE := Rect2(796,151,464,36)
const ITEMS_BOX := Rect2(433,455,137,41)
const RELAY_BOX := Rect2(700,455,201,41)
const CHANGE_BELL := Rect2(907,452,86,44)
const CAPTURE := Rect2(999,452,162,44)
const ESCAPE := Rect2(1167,452,93,44)
const Supplies := preload("res://core/supplies.gd")

const Storm := preload("res://ui/reactor_stage.gd")
const Rail := preload("res://ui/beetle_stage.gd")
const Lamp := preload("res://ui/medusa_stage.gd")
const Eclipse := preload("res://art/sky_boss/stage.gd")
const Orchid := preload("res://art/orchid/stage.gd")
const Hour := preload("res://art/hourglass/stage.gd")
const Abyss := preload("res://ui/abyss_stage.gd")
const PLATES: Texture2D = preload("res://art/deep_sea/plates.res")
const Roster = preload("res://art/duel/roster.gd")
const Showcase = preload("res://battle/showcase.gd")
const WHITE := Color("fffefa")
const FOAM := Color("bfe6f7")
const AQUA := Color("63ffeb")
const BRASS := Color("eec779")
const GOLD := Color("ffe5a4")
const CORAL := Color("ffad89")
const MUTE := Color("9cb6c6")
const NIGHT := Color("081d31")
const EDGE := Color("4d91a4")
const ELEMENTS := {"水":5,"土":6,"火":7,"木":9,"雷":10,"冰":11,"风":12,"光":13,"暗":14,"无":15}
const Portraits = preload("deep_sea_portraits.gd")
const RareActor = preload("res://art/rare/field_actor.gd")
const UnitPortrait = preload("unit_portrait.gd")
const Gear = preload("res://core/gear.gd")

const DEBUFFS := ["灼伤","破绽","夜幕","钟链","根笼","寂静"]
const EFFECTS := {
	"防御":[2,"下次受击伤害减半，换人解除。"],
	"灼伤":[7,"攻击造成的伤害降低 15%。"],
	"破绽":[1,"受到的伤害提高 15%。"],
	"护盾":[2,"抵消等量伤害，耗尽后消失。"],
	"坚甲":[17,"受到的伤害降低 15%。"],
	"蓄势":[22,"消耗至少 3 EP 的攻击伤害提高 18%。"],
	"凝神":[13,"特殊攻击伤害提高 15%。"],
	"警戒":[8,"受到伤害后转为反击状态。"],
	"反击":[16,"下一次攻击伤害提高 20%。"],
	"夜幕":[14,"封住防御和第四招，至少保留一招可用。"],
	"根笼":[21,"只能防御，行动后解除。"],
	"钟链":[8,"只能使用撞击，行动后解除。"],
	"寂静":[14,"全队暂停积累觉醒能量，已有能量保留。"],
	"复苏":[19,"己方行动结束后，存活成员各回复 8% 生命。换人保留。"],
	"壁垒":[2,"降低全队受到的攻击伤害，换人保留。"],
	"星河":[13,"提高全队的攻击伤害，换人保留。"],
	"闪避":[12,"避开下一次攻击，不受伤害。"],
	"蓄雷":[10,"下次使出蹼掌惊雷时威力提高 24。"],
	"星露":[19,"使用非专属招式时回复 10 HP。"],
	"塔钳联动":[10,"巨钳与灯塔可以合击，击破其一即可打断。"],
	"双角联动":[10,"左角护体，右角增伤。引雷时击断任一角可打断蓄力。"],
}

# 不持有画面或队伍，状态仅供这一帧绘制。图标、无字边框和刻度在同一张透明图集。
var view
var field: Dictionary
var phase: String
var choice: bool
var focus: Dictionary
var auxiliary := ""
var numbers := SystemFont.new()
var status_boxes: Array[Rect2] = []
var gilded := false
var _tip := {}
var _items := preload("res://ui/gear_icons.gd")
var _icons := {}


func _init() -> void:
	numbers.font_names = ["Segoe UI","Microsoft YaHei UI","Noto Sans"]
	numbers.font_weight = 800
	numbers.antialiasing = TextServer.FONT_ANTIALIASING_GRAY


static func move_box(i: int) -> Rect2:
	if i == 4: return Rect2(1045,508,215,192)
	if i < 0 or i > 3: return Rect2()
	return Rect2(417 + (i % 2) * 314, 508 + (i >> 1) * 102, 300, 90)


func _tile(region: Rect2, target: Rect2, tint := Color.WHITE) -> void:
	view.draw_texture_rect_region(PLATES,target,Rect2(region.position*2,region.size*2),tint)


func _frame(at: Vector2, rect: Rect2, tint := Color.WHITE) -> void:
	var shade := Color(1.28,.88,1.19) if gilded else Color.WHITE
	_tile(Rect2(at,rect.size).grow(8),rect.grow(8),tint*shade)
	if not gilded: return
	# 收藏主题「流金星潮」。描边不占用原状态和控件的热区。
	for corner in [rect.position,rect.end]:
		var signum := 1. if corner==rect.position else -1.
		var arm := Vector2.RIGHT*signum
		var leg := Vector2.DOWN*signum
		var trail := PackedVector2Array([corner+arm*47.,corner+arm*12.,corner+leg*12.,corner+leg*41.])
		view.draw_polyline(trail,Color("f8cc83"),2,true)
		var gem: Vector2 = corner+(arm+leg)*6.
		view.diamond(gem,6,Color("665072"))
		view.diamond(gem,4,GOLD)
		view.star(gem,6+2*sin(view.clock*4.+corner.x*.07),Color("fff8cc"))
		view.diamond(corner+arm*53.,2.9,Color("ffb8a0"))


func _icon(index: int, at: Vector2, width: float, tint := Color.WHITE) -> void:
	var src := Rect2(12+72*(index%14),732+72*floori(index/14.0),64,64)
	_tile(src,Rect2(at-Vector2.ONE*width/2,Vector2.ONE*width),tint)


func _txt(value: String, x: float, y: float, px: int, color: Color, width: float, digits := false) -> void:
	var font: Font = numbers if digits else view.heavy
	var w := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if w > width:
		px = maxi(1,floori(px*width/w))
		while px>1 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width: px -= 1
	view.caption(value,Vector2(x,y),px,color,font)


func _wrap(value: String, x: float, y: float, width: int, px: int, color: Color, gap := 21) -> void:
	if value.is_empty(): return
	var font: Font = view.heavy
	var w := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if w<=width:
		_txt(value,x,y,px,color,width)
		return
	# 优先在标点处换行，保留成组的数字、HP 和 EP。
	var split := clampi(roundi(value.length()*0.5),1,value.length()-1)
	for step in 8:
		var found := false
		for i in [split+step,split-step]:
			if i<=1 or i>=value.length()-1 or value[i-1] not in ["，","、","。","！","·"]: continue
			var a := font.get_string_size(value.left(i),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			if maxf(a,w-a)>width: continue
			split=i
			found=true
			break
		if found: break
	while split>1 and split<value.length() and value.unicode_at(split-1)<128 and value.unicode_at(split)<128: split-=1
	if split<value.length() and value[split] in ["，","、","。","！","·"]: split+=1
	_txt(value.left(split),x,y-gap*0.5,px,color,width)
	_txt(value.substr(split),x,y+gap*0.5,px,color,width)


func _cut(r: Rect2, fill: Color, edge: Color, k := 6.0) -> void:
	var p := r.position
	var q := r.end
	var pts := PackedVector2Array([p+Vector2(k,0),Vector2(q.x-k,p.y),Vector2(q.x,p.y+k),
		q-Vector2(0,k),q-Vector2(k,0),Vector2(p.x+k,q.y),Vector2(p.x,q.y-k),p+Vector2(0,k)])
	view.draw_colored_polygon(pts,fill)
	pts.append(pts[0])
	view.draw_polyline(pts,edge,1.0,true)


func _key(key: String, at: Vector2, style := 0) -> void:
	var w := 44 if key.length()>1 else 28
	_tile(Rect2(115+62*style,605,32,30),Rect2(at-Vector2(w/2.0,13),Vector2(w,28)))
	_txt(key,at.x,at.y,14,NIGHT if style==1 else WHITE,w-4,true)


func _button(box: Rect2, key: String, name: String, color: Color, active: bool) -> void:
	if active: _cut(box.grow(-3),Color("175660"),AQUA,5)
	var center := box.get_center()
	var span := 43 if key.length()>1 else 28
	var x := box.position.x+9
	_key(key,Vector2(x+span*0.5,center.y),1 if active else 2)
	var width := box.size.x-22-span
	_txt(name,x+span+width/2.0+2,center.y,16,color,width)


static func skill_icon(move: Dictionary) -> int:
	if move.kind == "switch": return 4
	if move.kind == "guard": return 2
	if move.name == "贝心回潮": return 3
	if move.name == "撞击": return 1
	if move.name in ["烈焰冲撞","涌浪回旋","熔火角","翠枝突刺"]: return 16
	var kind: String = move.get("element","无")
	if move.get("physical",false):
		return {"无":16,"木":21,"土":17,"雷":22,"水":0}.get(kind,ELEMENTS.get(kind,16))
	if move.get("heal",0)>0: return 19
	if kind == "无": return 20
	if kind == "水": return 0
	return ELEMENTS.get(kind,18)


func _title() -> String:
	if view.is_arena and field.trainer:
		return "海铃杯 · "+view.contest_title if not view.contest_title.is_empty() else "海铃杯"
	var title := "海滨练习赛"
	if view.state.wild: title = "野外 · "+str(Rail.ZONES.get(view.arena,view.LOCATIONS.get(view.arena,"海岸")))
	if view.state.wild and view.arena in view.AmberLayout.NAMES: title="野外 · "+view.AmberLayout.NAMES[view.arena]
	if view.state.wild and view.arena in view.SkyLayout.NAMES: title="野外 · "+view.SkyLayout.NAMES[view.arena]
	if view.state.wild and view.arena in view.Bay.NAMES: title = "野外 · "+view.Bay.NAMES[view.arena]
	if field.wild and field.teams[1][0].get("rare",false):
		title = "珍稀 · "+RareActor.appearance(field.teams[1][0]).title
	if view.state.trainer: title = "样板试战" if view.audition else "巡林人 · 青岚"
	if view.state.trial: title = "展厅试战 · %s 号" % view.trial_unit.id.substr(2)
	if field.trainer and not view.audition:
		if not view.contest_title.is_empty(): title = view.contest_title
		elif view.arena in view.AmberLayout.NAMES: title=view.AmberLayout.NAMES[view.arena]+" · 邀战"
		elif view.arena in view.SkyLayout.NAMES: title=view.SkyLayout.NAMES[view.arena]+" · 邀战"
		elif view.arena in view.Bay.NAMES: title = view.Bay.NAMES[view.arena]+" · 训练师"
		elif view.arena in Rail.ZONES: title = Rail.ZONES[view.arena]+" · 训练师"
		elif view.arena in view.ISLANDS: title = view.LOCATIONS[view.arena]+" · 训练师"
		elif not view.contest_id.is_empty() and view.contest_id in view.LOCATIONS:
			title = view.LOCATIONS[view.contest_id]+" · 训练师"
	if field.vault=="elite": title = "守桥精英"
	if Eclipse.is_boss(field):
		return ("天穹 · " if field.hard else "普通 · ")+field.sky_boss.phase+" · "+("暗" if field.sky_boss.dark else "光")
	if Orchid.is_boss(field):
		return ("挑战 · " if field.hard else "普通 · ")+field.orchid.phase+" · 木"
	if Hour.is_boss(field):
		return ("强化 · " if field.hard else "普通 · ")+field.hour.phase+" · 土"
	if Lamp.is_boss(field):
		return ("困难 · " if field.hard else "")+field.medusa.water+" · "+field.medusa.phase
	if Rail.is_boss(field):
		var mode: String=["","磁甲吸附","磁极反转","余电过载"][field.stage]
		return ("困难 · " if field.hard else "")+mode+" · 速度 %d"%field.beetle.speed
	if field.get("whale",false):
		var rank: String=["","困难 · ","大师 · "][field.get("difficulty",0)]
		return rank+("深层二阶段" if field.stage==2 else "浅层一阶段")+"  ·  储能 %d"%field.get("pressure",0)
	if field.get("dive",false):
		return "深海远征" if view.contest_title.is_empty() else view.contest_title
	if field.get("reactor",false):
		return ("困难" if field.hard else "机组")+" · "+("狂雷" if field.stage==2 else "一阶段")+(" · 已接地" if field.grounded else "")
	if field.boss or field.vault=="boss":
		var level: int = clampi(field.stage,1,3)
		var place := "灯塔" if field.boss else "遗窟"
		var stage := ["一阶段","狂潮二阶段" if field.boss else "震怒二阶段","急潮三阶段"][level-1] as String
		title = ("困难 · " if field.hard else "")+place+" · "+stage
	return title


func _bell_name() -> String:
	if phase=="action" and view.runner.event.kind=="capture": return view.runner.event.name
	var key: String=field.get("bell","")
	return "潮铃" if key.is_empty() else Supplies.name_of(key)


func _buttons() -> void:
	var mouse: Vector2 = view.get_local_mouse_position()
	for r in [SPEED_BOX.merge(PAUSE_BOX),LOG.merge(OPTIONS)]:
		_tile(Rect2(108,380,270,62),r.grow(7))
		view.draw_line(r.get_center()-Vector2(0,11),r.get_center()+Vector2(0,11),EDGE)
	_button(SPEED_BOX,"X","倍速 %d×" % view.battle_speed,GOLD if view.battle_speed>1 else WHITE,view.hover_speed)
	_button(PAUSE_BOX,"Esc","暂停",WHITE,view.hover_pause)
	_button(LOG,"L","战报",FOAM,LOG.has_point(mouse))
	_button(OPTIONS,"O","设置",FOAM,OPTIONS.has_point(mouse))
	if phase!="action" and view.is_arena and field.trainer:
		_cut(Rect2(504,114,272,36),Color("082138f2"),BRASS)
		var icon: Texture2D=view.arena_portrait
		if icon:
			var size:=icon.get_size()
			size=(size*minf(37.0/size.x,34.0/size.y)).round()
			view.draw_texture_rect(icon,Rect2((Vector2(529,132)-size*.5).round(),size),false)
		_txt(_title(),659 if icon else 640,132,17,GOLD,214 if icon else 254)
	elif phase!="action":
		_cut(Rect2(530,114,220,32),Color("082138eb"),Color("367382"))
		_txt(_title(),640,130,17,GOLD if field.hard else FOAM,204)
	if not field.wild: return
	var catchable: bool=choice and view.moves[5].enabled
	var escape: bool=choice and view.moves[6].enabled
	var chance: int=field.chance
	if phase=="action" and view.runner.event.kind=="capture": chance=view.runner.event.chance
	_cut(CHANGE_BELL,Color("0b324bf5"),AQUA if choice else EDGE,8)
	_button(CHANGE_BELL,"B","换铃",AQUA if choice else MUTE,auxiliary=="bell")
	_cut(CAPTURE,Color("175660") if auxiliary=="capture" else Color("0b324bf5"),BRASS if catchable else EDGE,9)
	_key("C",Vector2(1019,474),1 if auxiliary=="capture" else 2)
	_txt(_bell_name()+"捕获",1070,473,16,WHITE if catchable else MUTE,65)
	_txt("%d%%"%chance,1131,473,19,GOLD if catchable else MUTE,50,true)
	_track(Rect2(1038,487,114,3),chance*.01,BRASS if catchable else EDGE)
	_cut(ESCAPE,Color("0b324bec"),EDGE,9)
	_button(ESCAPE,"F","逃跑",WHITE if escape else MUTE,auxiliary=="escape")


func _hover_action() -> String:
	if not choice or view.switch_panel or not view.tools.page.is_empty(): return ""
	var at: Vector2=view.tools.pointer
	if has_ultimate(field):
		if ULTIMATE.has_point(at) or (view.ultimate_hint and view.warning_left>0): return "ultimate"
		if RIVAL_ULTIMATE.has_point(at): return "rival"
	if field.wild:
		if view.bell_help or CHANGE_BELL.has_point(at): return "bell"
		if CAPTURE.has_point(at): return "capture"
		if ESCAPE.has_point(at): return "escape"
	if not view.support.is_empty():
		if ITEMS_BOX.has_point(at): return "potion"
		if RELAY_BOX.has_point(at): return "relay"
	return ""


func _support_buttons() -> void:
	var stock: Dictionary=view.item_bag
	var count:=0
	for id in view.SpecialPicker.MEDICINE: count+=mini(1000,Supplies.count(stock,id))
	if phase=="action" and view.runner.event.kind=="item" and view.runner.progress<view.IMPACT: count+=1
	var label: String="道具  "+("999+" if count>999 else "×%d"%count)
	var second: String="接力"
	var items_ok:=false
	var relay_ok:=false
	if not view.support.is_empty():
		for id in view.SpecialPicker.MEDICINE:
			if view.SpecialPicker.first(view.support[id])>=0:
				items_ok=true
				break
		relay_ok=view.SpecialPicker.first(view.support.relay)>=0
		second+=" · "+view.support.relay[0].name
	_cut(ITEMS_BOX,Color("0a2a44fa"),EDGE if not items_ok else AQUA,8)
	_cut(RELAY_BOX,Color("0a2a44fa"),EDGE if not relay_ok else AQUA,8)
	_button(ITEMS_BOX,"I",label,AQUA if items_ok else MUTE,auxiliary=="potion")
	_button(RELAY_BOX,"R",second,AQUA if relay_ok else MUTE,auxiliary=="relay")


func _dial(side: int, x: float) -> void:
	var at := Vector2(x,82)
	var bar := clampi(field.bars[side],0,100)
	var tint := Color("ffbc63") if side else AQUA
	var angle := TAU*bar/100.0 - PI/2
	if bar>0:
		view.draw_arc(at,43,-PI/2,angle,64,tint,5.5,true)
		if bar<100:
			view.draw_circle(at+Vector2.from_angle(angle)*43,3.1,WHITE,true,-1,true)
		else:
			var pulse := .52+.27*sin(view.clock*4.5)
			view.draw_arc(at,47,-PI/2,TAU-PI/2,72,Color(tint,pulse),1.7,true)
			view.star(at+Vector2.from_angle(view.clock*1.7)*43,4.0,WHITE)
	_txt("行动",x,69,15,FOAM,57)
	_txt("%d%%"%bar,x,93,22,tint,66,true)


static func labels_of(unit: Dictionary) -> Array:
	var labels: Array = unit.status_labels.duplicate() if unit.get("status_labels") is Array else []
	if unit.get("linked",false): labels.append("双角联动" if unit.get("id")=="reactor" else "塔钳联动")
	if unit.get("guard",false) and "防御1" not in labels: labels.push_front("防御1")
	return labels


static func effect(raw: String, unit: Dictionary) -> Dictionary:
	# 快照中护层后的数字是每次减伤值，岩甲是层数，护盾则是剩余吸收量。
	var split := raw.length()
	while split>0 and raw[split-1].is_valid_int(): split -= 1
	var title := raw.left(split)
	var n := raw.substr(split)
	var info: Array = EFFECTS.get(title,[8,"状态随战斗进程变化。"])
	var remain := "持续生效" if n.is_empty() else "剩 %s 次"%n
	var short := title if n.is_empty() else "%s %s"%[title,n]
	match title:
		"灼伤": short+=" 次"; remain="攻击剩 %s 次"%n
		"破绽","坚甲": short+=" 次"; remain="受击剩 %s 次"%n
		"反击": remain="攻击剩 %s 次"%n
		"防御","闪避": remain="受击剩 %s 次"%n
		"蓄势","凝神","蓄雷": remain="触发剩 %s 次"%n
		"警戒": remain="受伤时触发"
		"夜幕","根笼","钟链","寂静","复苏": remain="行动剩 %s 次"%n
		"壁垒": remain="受击剩 %s 次"%n
		"星河": remain="攻击剩 %s 次"%n
		"护盾": remain="剩 %s 点"%n
		"护层":
			info=[2,"每次受击抵消 %s 点伤害。"%n]
			remain="剩 %d 次"%unit.get("layers",1)
		"岩甲":
			info=[17,"每层抵消 5 点伤害，最多叠加 3 层。"]
			remain="%s / 3 层"%n
	return {"title":title,"short":short,"desc":info[1],"remain":remain,"icon":info[0],"bad":title in DEBUFFS}


func _item(id: String, at: Vector2, size: int) -> void:
	if Gear.DATA.has(id) and not _icons.has(id):
		_icons[id] = _items.icon(id)
	var tex: Texture2D = _icons.get(id)
	if tex:
		var dim := tex.get_size()
		dim = (dim*size/maxf(dim.x,dim.y)).round()
		view.draw_texture_rect(tex,Rect2((at-dim*.5).round(),dim),false)
	else:
		_icon(8,at,size)


func _gear_for_line(line: String) -> String:
	for id in Gear.IDS:
		if line.contains(Gear.name_of(id)): return id
	return ""


func _badge_icon(info: Dictionary, at: Vector2, width: int) -> void:
	if info.has("gear"): _item(info.gear,at,width)
	else: _icon(info.icon,at,width)


func _status_badge(info: Dictionary, box: Rect2) -> void:
	status_boxes.append(box)
	var hover := box.has_point(view.tools.pointer)
	var tint := GOLD if info.has("gear") else (CORAL if info.bad else AQUA)
	var edge := BRASS if info.has("gear") else (Color("bb674d") if info.bad else Color("317e91"))
	_cut(box,Color("522d38") if info.bad else Color("10374f"),tint if hover else edge)
	var compact := box.size.x<90
	var span := 19 if compact else 26
	if box.size.x<76: span=13
	var center := box.get_center()
	_badge_icon(info,Vector2(box.position.x+span*.5+2,center.y),span-1)
	_txt(info.short,center.x+span*.5,center.y,15,tint,box.size.x-span-4)
	if hover: _tip={"info":info,"box":box,"tint":tint}


func _tooltip() -> void:
	if _tip.is_empty() or view.runner.paused or phase=="result" or view.switch_panel or not view.tools.page.is_empty(): return
	var info: Dictionary = _tip.info
	var anchor: Vector2 = _tip.box.get_center()
	var x := clampf(anchor.x-185,108,116) if anchor.x<640 else clampf(anchor.x-185,794,890)
	var dy:=40 if has_ultimate(field) else 0
	var box := Rect2(x,185+dy,370,104)
	var tint: Color = _tip.tint
	_cut(box,Color("082338fa"),tint,10)
	var p := Vector2(clampf(anchor.x,x+14,x+356),box.position.y)
	view.draw_colored_polygon(PackedVector2Array([p+Vector2(-7,0),p+Vector2(7,0),p-Vector2(0,7)]),tint)
	_badge_icon(info,Vector2(x+30,211+dy),35)
	_txt(info.title,x+117,210+dy,20,tint,132)
	_txt(info.remain,x+280,210+dy,17,WHITE,146)
	view.draw_line(Vector2(x+16,235+dy),Vector2(x+354,235+dy),EDGE)
	_wrap(info.desc,x+185,261+dy,344,16,FOAM,21)


func _active_effect(raw:String, unit:Dictionary, side:int) -> Dictionary:
	var info:=effect(raw,unit)
	var effects:Array=view._field_state().get("team_effects",[])
	if effects.size()<=side: return info
	var buffs:Dictionary=effects[side]
	if info.title=="壁垒" and buffs.has("wall_rate"):
		info.desc="全队受到的攻击伤害降低 %d%%，换人保留。"%buffs.wall_rate
	if info.title=="星河" and buffs.has("star_rate"):
		info.desc="全队攻击伤害提高 %d%%，换人保留。"%buffs.star_rate
	return info


func _badges(side: int, unit: Dictionary, sx: float) -> void:
	var labels := labels_of(unit)
	var gear: String = unit.get("gear","")
	var equipped := Gear.DATA.has(gear)
	var first := Rect2(sx+205,30,109,29)
	if equipped:
		_status_badge({"gear":gear,"title":Gear.name_of(gear),"short":Gear.name_of(gear),"remain":"携带装备",
			"desc":Gear.DATA[gear].desc,"bad":false},first)
	elif not labels.is_empty():
		_status_badge(_active_effect(labels.pop_front(),unit,side),first)
	else:
		var label := "我方" if side==0 else ("野生" if field.wild else "对手")
		if side and (field.boss or field.vault=="boss"): label = "首领"
		var team: Array = field.teams[side]
		if field.trainer and team.size()>1:
			var alive := 0
			for mate in team:
				if mate.hp>0: alive+=1
			label+="  %d/%d"%[alive,team.size()]
		_cut(first,Color("122f45"),Color("4f6e85"))
		_txt(label,first.get_center().x,44,15,GOLD if side else AQUA,96)
		return
	if labels.is_empty(): return
	var count := mini(5,labels.size())
	var width := minf(104,floorf((374.0 if has_ultimate(field) else 420.0)/count)-4)
	for i in count:
		var x := 109.0+i*(width+4) if side==0 else 1258.0-width-i*(width+4)
		var box := Rect2(x,192 if has_ultimate(field) else 152,width,26)
		if i==count-1 and labels.size()>count:
			_status_badge({"title":"更多状态","short":"+%d"%(labels.size()-i),"remain":"H 查看全部",
				"desc":"、".join(labels.slice(i)),"icon":8,"bad":false},box)
		else:
			_status_badge(_active_effect(labels[i],unit,side),box)


func _track(box: Rect2, amount: float, clr: Color) -> void:
	view.draw_rect(box,Color("284760"))
	if amount>0:
		view.draw_rect(Rect2(box.position,Vector2(box.size.x*clampf(amount,0,1),box.size.y)),clr)
	for k in 4:
		var x := roundf(box.position.x+box.size.x*(k+1)/5.0)
		view.draw_line(Vector2(x,box.position.y),Vector2(x,box.end.y),Color("071d324c"),1.5)


func _forecast_bar(box: Rect2, fraction: float, delta: float) -> void:
	var x := box.position.x+box.size.x*minf(fraction,fraction+delta)
	var w := absf(delta)*box.size.x
	if w<.5: return
	view.draw_rect(Rect2(x,box.position.y,w,box.size.y),Color("9ce8ca") if delta>0 else Color("ffad76"))
	for k in ceili((w+box.size.y)/7.0):
		var offset := k*7.0
		var a := maxf(0,offset-w)
		var b := minf(box.size.y,offset)
		if b>a: view.draw_line(Vector2(x+offset-a,box.position.y+a),Vector2(x+offset-b,box.position.y+b),Color("ffffff93"),2.4,true)


func _health(side: int, unit: Dictionary, slot: int, x: float) -> void:
	var hp: int = view._display_hp(side,slot)
	var max_hp := maxi(1,unit.max_hp)
	var frac := clampf(float(hp)/max_hp,0.0,1.0)
	var box := Rect2(x+37,76,177,13)
	_txt("HP",x+13,82,18,FOAM,33,true)
	_txt("%d / %d"%[hp,max_hp],x+267,82,17,WHITE,97,true)
	view.draw_rect(box,Color("284760"))
	var filled := box.size.x*frac
	if filled>.01:
		var src := 554 if frac>.45 else (624 if frac>.22 else 691)
		_tile(Rect2(src+2,400,20,278),Rect2(box.position,Vector2(filled,13)))
		view.draw_rect(Rect2(box.position,Vector2(filled,2)),Color("ffffff68"))
	if choice and _previewing() and focus.get("enabled",false) and focus.kind in ["attack","support"] and focus.has("damage"):
		var delta := 0
		if side==0:
			delta = mini(max_hp-hp,focus.get("heal",focus.get("bonus",{}).get("heal",0)))
			delta += int(focus.get("gear_heal",0))+int(focus.get("boon_heal",0))-int(focus.get("reflected",0))
			delta-=int(focus.get("hp_cost",0))
			delta = clampi(delta,1-hp if focus.get("ultimate",false) else -hp,max_hp-hp)
		elif not field.boss or field.part==0:
			delta = int(focus.get("target_heal",0))-mini(hp,focus.damage)
		_forecast_bar(box,frac,float(delta)/max_hp)
	if phase=="action" and view._pose_time()>=view.IMPACT:
		var lost: int = view.runner.before.teams[side][slot].hp-hp
		if lost>0:
			var tail := box.size.x*lost/max_hp
			view.draw_rect(Rect2(box.position+Vector2(filled,0),Vector2(tail,13)),Color(1,.46,.29,1-smoothstep(.6,.8,view._pose_time())))
	for n in 3:
		var dx := box.position.x+roundf(box.size.x*(n+1)/4.0)
		view.draw_line(Vector2(dx,76),Vector2(dx,89),Color("0b2f4742"),1.5)


func _hourglass(x: float) -> void:
	var info: Dictionary = field.hour
	var marks := PackedStringArray()
	for damage in info.hits: marks.append(str(damage))
	var quota := "剩 %d 次"%info.shots if info.shots else "已停止"
	var trace := "暂无记录" if marks.is_empty() else " + ".join(marks)
	if field.parts[1].hp<=0: trace="沙漏已破"
	elif info.shots==0: trace="流砂耗尽"
	_txt("回溯",x+19,117,19,GOLD,41)
	_txt(trace,x+140,117,20,WHITE,170)
	_txt(quota,x+277,117,19,GOLD if info.shots else MUTE,83)
	var hue := CORAL if field.charging else AQUA
	var clue := "记录本体伤害" if info.shots else "无法回溯"
	if field.staggered: clue="攻击减弱"
	elif field.charging:
		clue="将恢复 %d HP"%info.heal if info.step==1 else "可防御追斩"
		if choice and _previewing() and focus.enabled and focus.kind=="attack" and focus.damage>0:
			if field.part==0 and focus.damage>=field.parts[0].hp:
				clue="击倒后无法反击"
			elif field.part==info.step and focus.damage>=field.parts[field.part].hp:
				clue="本招可打断"
			elif info.step==1 and field.part==0:
				var last: int = 0 if info.hits.is_empty() else info.hits.back()
				clue="本招后可回 %d HP"%(last+focus.damage)
	_cut(RIVAL_ULTIMATE,Color("1b485b") if auxiliary=="rival" else Color("0b2842f9"),hue,8)
	_icon(ELEMENTS["土"],Vector2(820,169),22)
	_txt("下招",860,169,17,FOAM,44)
	_txt(info.next,974,169,18,hue,151)
	_txt(clue,1152,169,17,WHITE,180)


func _nectar(x: float) -> void:
	var plant: Dictionary = field.orchid
	var live: bool = field.parts[1].hp>0
	var hue := GOLD if live else MUTE
	_txt("储蜜",x+19,117,19,hue,41)
	if live:
		var gap: float = 166. / plant.limit
		for i in plant.limit:
			var box := Rect2(x+50+i*gap,107,gap+1,20)
			_tile(Rect2(185 if i<plant.stored else 125,556,40,20),box)
		_txt("%d / %d"%[plant.stored,plant.limit],x+278,117,25,GOLD,79,true)
	else:
		_txt("花茎断裂  ·  不再吸取 EP",x+186,117,18,MUTE,265)
	var tone := CORAL if field.charging else (GOLD if plant.stored else AQUA)
	var clue := "吸取后强化挥藤" if live else "无法强化挥藤"
	if field.charging: clue="防御可阻止吸取"
	elif plant.stored>0: clue="消耗 %d EP 强化"%plant.stored
	var panel := Color("1b485b") if auxiliary=="rival" else Color("0b2842f9")
	_cut(RIVAL_ULTIMATE,panel,tone,8)
	_icon(ELEMENTS["木"],Vector2(820,169),22)
	_txt("下招",860,169,17,FOAM,44)
	_txt(plant.next,974,169,18,tone,151)
	_txt(clue,1152,169,17,WHITE,179)


func _energy(side: int, slot: int, x: float) -> void:
	var on_hit: bool = view._is_ultimate() or (Orchid.is_boss(field) and phase=="action" and view.runner.event.has("orchid_drain"))
	var ep: int = field.teams[side][slot].ep if on_hit else view.state.teams[side][slot].ep
	var old: int = view.runner.before.teams[side][slot].ep if phase=="action" else ep
	_txt("EP",x+13,117,21,GOLD,33,true)
	_txt("%d / 5"%ep,x+278,117,25,GOLD,79,true)
	for i in 5:
		var cell := Rect2(x+34+37*i,107,40,20)
		_tile(Rect2(185 if i<ep else 125,556,40,20),cell)
		if old>i and ep<=i and view.runner.progress<.30:
			var fade := 1-smoothstep(0,.30,view.runner.progress)
			_tile(Rect2(185,556,40,20),cell,Color(1,1,1,fade))
			view.star(cell.get_center(),fade*9,Color(1,1,.92,fade))


static func has_ultimate(snapshot: Dictionary) -> bool:
	return snapshot.has("charge") and (snapshot.wild or snapshot.boss or snapshot.trainer)


func _previewing() -> bool:
	return auxiliary.is_empty() or (auxiliary=="ultimate" and not view.ultimate_move.is_empty())


# 同队共享，出战者的等级、家族资格与能量值分开显示。换人不会清槽。
func _ultimate_bar(side: int, u: Dictionary) -> void:
	var box:=RIVAL_ULTIMATE if side else ULTIMATE
	var pos:=box.position
	var y:=box.get_center().y
	var charge:int=field.charge[side]
	var lock:int=field.charge_lock[side]
	var move:Dictionary=Ultimate.DATA.get(u.id,{})
	var known:=not move.is_empty()
	var unlocked:bool=known and u.get("level",0)>=Ultimate.LEVEL
	var ready:bool=unlocked and charge==Ultimate.MAX_CHARGE and u.hp>0 and not (side and field.wild)
	var usable:bool=side==0 and choice and view.ultimate_move.get("enabled",false)
	var hover:bool=auxiliary==("rival" if side else "ultimate")
	var tint:=Color("ffaf74") if side else AQUA
	var bright:=GOLD if ready else tint
	var panel:=Color("513a25") if ready else Color("0b2842f9")
	if hover: panel=Color("1b485b") if not usable else Color("695128")
	_cut(box,panel,WHITE if hover else (BRASS if ready else EDGE),8)
	if side: _icon(13,Vector2(pos.x+24,y),23,MUTE if not ready else GOLD)
	else: _key("U",Vector2(pos.x+24,y),1 if usable else 2)
	_txt("终极",pos.x+59,y,17,bright,38)
	var track:=Rect2(pos.x+89,y-6,157,12)
	var fill:=float(charge)/100
	if phase=="action" and view._pose_time()>=view.IMPACT:
		var previous:float=view.runner.before.charge[side]*.01
		fill=lerpf(previous,fill,smoothstep(view.IMPACT,.67,view._pose_time()))
	_track(track,fill,Color("b8a4f0") if lock>0 else bright)
	var w:=roundf(track.size.x*fill)
	if w>0:
		view.draw_rect(Rect2(track.position,Vector2(w,2)),Color("ffffff86"))
		view.diamond(Vector2(track.position.x+w,y),3.8,WHITE)
		if ready:
			var shine:=Vector2(track.position.x+fposmod(view.clock*.7,1)*w,y)
			view.star(shine,6,WHITE)
	_txt("%d / 100"%roundi(fill*100),pos.x+294,y,17,bright,82,true)
	var status:="本族未开放"
	if known:
		status=move.name
		if u.hp<=0: status="已倒下"
		elif not unlocked: status="15 级解锁"
		elif usable: status="释放 · "+move.name
		elif ready: status="就绪 · "+move.name
	if ready and side==0 and choice and not usable: status="当前无法释放"
	if side and field.wild: status="野生不释放"
	if side and (field.boss or field.vault=="boss"): status="首领无终极技"
	if lock>0 and not ready: status="封锁积累 · %d 动"%lock
	if view._is_ultimate() and view.runner.event.side==side: status="终极发动"
	_txt(status,pos.x+397,y,16,WHITE if usable or ready else (FOAM if known else MUTE),120)


func _status(side: int) -> void:
	var x := 796 if side else 20
	var sx := x+(133 if side else 19)
	var u: Dictionary = view._visible_unit(side)
	var slot: int = view._visible_slot(side)
	_frame(Vector2(510 if side else 16,16),Rect2(x,17,464,130))
	_icon(ELEMENTS.get(u.element,15),Vector2(sx+14,44),26)
	if u.get("rare",false):
		UnitPortrait.mark(view,Vector2(sx+40,44))
		_txt(u.name,sx+96,44,22,GOLD,88)
	else: _txt(u.name,sx+90,44,23,WHITE,101)
	var lv := "Lv.%d"%u.level if u.has("level") else str(u.element)+"系"
	_txt(lv,sx+169,45,16,GOLD,52,u.has("level"))
	_badges(side,u,sx)
	_dial(side,x+(66 if side else 398))
	_health(side,u,slot,sx)
	if side and Orchid.is_boss(field):
		_nectar(sx)
		return
	if side and Hour.is_boss(field):
		_hourglass(sx)
		return
	_energy(side,slot,sx)
	if has_ultimate(field): _ultimate_bar(side,u)


func _face(side: int, at: Vector2, radius: float, reserve: int) -> void:
	var actor: Dictionary = field.teams[0][reserve] if side==0 and reserve>=0 else view._visible_unit(side)
	_portrait(actor,side,at,radius)


func _art(art: String) -> Texture2D:
	if art=="firmament": return Eclipse.Bird.BODY
	if art=="orchid": return Orchid.Actor.texture()
	if art=="hour": return Hour.Actor.texture()
	if art=="medusa": return Lamp.Body.BODY
	if art=="beetle": return Rail.Body.texture()
	if art=="reactor": return Storm.texture("stag")
	if art=="whale": return Abyss.texture("whale")
	return view.BEACON if art=="beacon" else Roster.texture(art)


func _portrait(actor: Dictionary, side: int, at: Vector2, radius: float) -> void:
	var art: String = actor.get("art",actor.id)
	var form := RareActor.appearance(actor)
	var tex: Texture2D = _art(art) if form.is_empty() else form.rare
	var line := Color("ffbc63") if side else AQUA
	view.draw_circle(at,radius+2,line,true,-1,true)
	view.draw_circle(at,radius,Color("f9c477") if side else Color("99eedf"),true,-1,true)
	if tex:
		var rect: Rect2
		if not form.is_empty(): rect=RareActor.portrait(form)
		elif art=="medusa": rect=Lamp.Body.FACE
		elif art=="firmament": rect=Eclipse.Bird.FACE
		elif art=="orchid": rect=Orchid.Actor.FACE
		elif art=="hour": rect=Hour.Actor.FACE
		elif art=="beetle": rect=Rail.Body.FACE
		elif art=="reactor": rect=Rect2(385,167,501,501)
		elif art=="whale": rect=Abyss.portrait(tex.get_size())
		else: rect=Portraits.region(art,tex.get_size())
		var src: Texture2D = tex
		if tex is AtlasTexture:
			src = tex.atlas
			rect.position += tex.region.position
		# 直接用图集 UV 画圆形肖像，无需读回图片或每帧生成缩图。
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		var flip: bool = view._mirror_actor(art if view._tidal_family(art) else actor.id,side) if form.is_empty() else RareActor.facing(form,side)
		var mirror := -1 if flip else 1
		for i in 32:
			var v := Vector2.from_angle(TAU*i/32)
			points.append(at+radius*v)
			uvs.append((rect.get_center()+v*Vector2(mirror,1)*rect.size*.5)/src.get_size())
		view.draw_polygon(points,PackedColorArray([Color.WHITE]),uvs,src)
	view.draw_arc(at,radius-.4,0,TAU,40,WHITE,.9,true)
	if not form.is_empty():
		view.draw_arc(at,radius+1,0,TAU,40,GOLD,2,true)
		UnitPortrait.mark(view,at+Vector2(-.69,.69)*radius)


func _lethal(move: Dictionary) -> bool:
	if not move.get("enabled",false) or not move.has("damage"): return false
	var hp: int = field.parts[field.part].hp if field.boss else field.teams[1][field.active[1]].hp
	return hp>0 and move.damage>=hp


func _timeline() -> void:
	if phase not in ["choice","charge","thinking"]: return
	var reserve := -1
	if choice and auxiliary.is_empty() and focus.kind=="switch" and focus.enabled and not field.trial:
		# 只有一个人能上场时直接预览半条入场。多人候选由换人页逐只预览。
		for i in field.teams[0].size():
			if i==field.active[0] or field.teams[0][i].hp<=0: continue
			if reserve>=0:
				reserve=-1
				break
			reserve=i
	var predict: bool = choice and _previewing() and focus.enabled and focus.has("forecast")
	var order: Array = focus.forecast if predict else view.runner.forecast(reserve)
	var finishing: bool=predict and (not field.boss or field.part==0) and _lethal(focus)
	if order.is_empty():
		if finishing:
			_cut(Rect2(21,193,80,102),Color("0c243df5"),BRASS)
			_icon(16,Vector2(61,218),35)
			_txt("本击",61,246,16,FOAM,69)
			_txt("可结束",61,271,17,GOLD,69)
		return
	var normal: Array=view.runner.forecast() if predict else order
	if has_ultimate(field):
		_tile(Rect2(9,381,96,327),Rect2(13,185,96,303))
		_txt("换人后" if reserve>=0 else ("后续行动" if choice else "预计行动"),61,211,15,FOAM,70)
	else:
		_frame(Vector2(17,389),Rect2(21,169,80,311))
		_txt("换人后" if reserve>=0 else ("后续" if choice else "预计"),61,191,16,FOAM,70)
		_txt("行动",61,212,16,FOAM,70)
	view.draw_line(Vector2(61,239),Vector2(61,454),Color("337188"),2)
	for i in mini(order.size(),4):
		var side: int = order[i]
		var y := 253+64*i
		var at := Vector2(61,y)
		if i==0:
			view.draw_arc(at,28+.75*sin(view.clock*4),0,TAU,48,BRASS,1.6,true)
			view.draw_colored_polygon(PackedVector2Array([Vector2(93,y-7),Vector2(101,y),Vector2(93,y+7)]),AQUA)
		else:
			view.draw_polyline(PackedVector2Array([Vector2(56,y-35),Vector2(61,y-30),Vector2(66,y-35)]),AQUA,2.5,true)
		# 击倒后仅显示对手会换人，避免把已倒下者画进预测队列。
		if finishing and side==1:
			view.draw_circle(at,22,NIGHT)
			view.draw_arc(at,22,0,TAU,32,GOLD,1.8)
			_txt("替补",61,y,14,GOLD,35)
		else:
			_face(side,at,23 if i==0 else 20,reserve)
		if normal.size()>i and side!=normal[i]:
			var arrow := Color("46f6bf") if side==0 else GOLD
			view.draw_polyline(PackedVector2Array([Vector2(28,y+3),Vector2(28,y-5),Vector2(34,y-1)]),arrow,2.4)
		var badge := Vector2(80,y+14)
		view.draw_circle(badge,9.7,NIGHT,true,-1,true)
		_txt("敌" if side else "我",80,y+14,13,GOLD if side else AQUA,18)


func _targets() -> void:
	for i in 3:
		var box: Rect2 = view._target_box(i)
		var p: Dictionary = field.parts[i]
		var on: bool = i==field.part
		var tint := GOLD if on else (WHITE if p.hp>0 else MUTE)
		var y := box.get_center().y
		_cut(box,Color("09555bf9") if on else Color("09263dee"),BRASS if on else EDGE,9)
		_key(["Q","W","E"][i],Vector2(511,y),1 if on else 0)
		_txt(p.name,556,y,17,tint,51)
		var track := Rect2(591,y-5,98,10)
		var value: float = float(p.hp)/p.max_hp
		_track(track,value,AQUA if i==0 else BRASS)
		if on and choice and _previewing() and focus.enabled and focus.kind=="attack":
			_forecast_bar(track,value,-float(mini(p.hp,focus.get("damage",0)))/p.max_hp)
		var dormant: bool = Lamp.is_boss(field) and i==2 and field.stage==1
		_txt("%d/%d"%[p.hp,p.max_hp] if p.hp>0 else ("未现身" if dormant else "已击破"),740,y,16,tint,88,p.hp>0)
	if Eclipse.is_boss(field):
		var sky: Dictionary = field.sky_boss
		var hue := CORAL if field.charging else (Eclipse.DUSK if sky.dark else GOLD)
		_cut(Rect2(487,329,306,83),Color("632639f7" if field.charging else "0a273ff7"),hue)
		_txt(sky.banner,640,350,18,hue,282)
		view.draw_line(Vector2(500,368),Vector2(780,368),EDGE)
		_txt(sky.hint,640,389,17,GOLD if field.charging else WHITE,282)
		return
	if Orchid.is_boss(field):
		var plant: Dictionary = field.orchid
		var hue := CORAL if field.charging else (GOLD if plant.stored > 0 else AQUA)
		_cut(Rect2(487,329,306,83),Color("632639f7" if field.charging else "0a273ff7"),hue)
		_txt(plant.banner,640,350,18,hue,282)
		view.draw_line(Vector2(500,368),Vector2(780,368),EDGE)
		_txt(plant.hint,640,389,17,GOLD if field.charging else WHITE,282)
		return
	if Hour.is_boss(field):
		var info: Dictionary = field.hour
		var hue := CORAL if field.charging else AQUA
		_cut(Rect2(487,329,306,83),Color("632639f7" if field.charging else "0a273ff7"),hue)
		_txt(info.banner,640,350,18,hue,282)
		view.draw_line(Vector2(500,368),Vector2(780,368),EDGE)
		_txt(info.hint,640,389,17,GOLD if field.charging else WHITE,282)
		return
	if Lamp.is_boss(field):
		var lamp: Dictionary = field.medusa
		var hue := CORAL if field.charging else (Lamp.VIOLET if lamp.echo else AQUA)
		_cut(Rect2(487,329,306,83),Color("632639f7" if field.charging else "0a273ff7"),hue)
		var banner: String = ["低潮 · 触手较脆","平潮 · 水位平稳","高潮 · 落雷增强"][lamp.tide]
		if lamp.echo: banner="幻象护体 · 本体减伤一半"
		if field.charging: banner="雷暴将至 · 再伤本体 %d 点"%lamp.remaining
		if field.staggered: banner="灯芯暗淡 · 下次攻击减弱"
		_txt(banner,640,350,18,hue,282)
		view.draw_line(Vector2(500,368),Vector2(780,368),EDGE)
		_txt(lamp.hint,640,389,17,GOLD if field.charging else WHITE,282)
		return
	if Rail.is_boss(field):
		var b:Dictionary=field.beetle
		var color:=CORAL if field.charging or b.overload else (AQUA if b.armor>0 else GOLD)
		_cut(Rect2(487,329,306,89),Color("53253af7" if field.charging else "0b243cf5"),color)
		_txt("磁甲",522,349,16,color,53)
		var track:=Rect2(555,344,121,10)
		_track(track,float(b.armor)/b.max_armor,color)
		if choice and _previewing() and focus.enabled and focus.get("magnet_absorbed",0)>0:
			_forecast_bar(track,float(b.armor)/b.max_armor,-float(focus.magnet_absorbed)/b.max_armor)
		_txt("%d / %d"%[b.armor,b.max_armor] if b.armor>0 else "已卸甲",733,349,16,color,97,b.armor>0)
		view.draw_line(Vector2(499,365),Vector2(781,365),EDGE)
		_wrap(b.hint,640,390,283,17,GOLD if field.charging else WHITE,20)
		return
	if field.get("whale",false):
		var hint: String=field.whale_hint
		var tint:=CORAL if field.charging else (AQUA if field.staggered else BRASS)
		_cut(Rect2(487,329,306,52),Color("672a3bf5" if field.charging else "0c243df5"),tint)
		_wrap(hint,640,355,283,17,GOLD if field.charging else WHITE,21)
		return
	if field.get("reactor",false):
		var hint: String=field.reactor_hint
		hint=hint.replace("下次失衡踏步","巨鹿失衡").replace("双角过载将至","双角蓄力").replace("独角落雷将至","单角蓄力")
		if field.charging: hint=hint.trim_prefix("已接地 · ")
		var edge:=CORAL if field.charging else (AQUA if field.staggered else BRASS)
		_cut(Rect2(487,329,306,44),Color("672a3bf5" if field.charging else "0c243df5"),edge)
		_wrap(hint,640,351,287,17,GOLD if field.charging else WHITE,19)
		return
	var tips := ["击倒本体即可获胜","破钳使物攻减半","破塔可阻止怒潮"]
	if field.hard: tips=["破钳可卸下本体护甲","破钳卸甲并削弱物攻","破塔可瓦解合击与怒潮"]
	var msg: String = "首领蓄力 · 破塔或防御" if field.charging else tips[field.part]
	_cut(Rect2(487,329,306,39),Color("663239e8") if field.charging else Color("0c243de5"),BRASS)
	_txt(msg,640,348,17,GOLD,282)


func _warning() -> String:
	# 首领提示可能含预定技能名。仅显示已发生的蓄力、护盾或阶段变化。
	if field.vault=="boss":
		if field.charging: return "首领蓄力"
		var hint: String = field.get("vault_hint","")
		if hint.contains("封住") or hint.contains("打断"): return "蓄力已打断"
		if field.stage==3: return "急潮阶段"
		if field.teams[1][0].guard: return "潮盾护体"
		if hint.contains("即将"): return "留意蓄力"
	return ""


func _center() -> void:
	if phase not in ["choice","charge","thinking"]: return
	if field.boss:
		_targets()
		return
	var warning := _warning()
	if not warning.is_empty():
		var sub: String = {"首领蓄力":"当心重击","蓄力已打断":"趁机出击","急潮阶段":"蓄力加快",
			"潮盾护体":"下次受击减半","留意蓄力":"预留防御时机"}[warning]
		_tile(Rect2(112,448,248,80),Rect2(516,279,248,80))
		_icon(8,Vector2(560,319),39+sin(view.clock*5)*1.5)
		view.draw_line(Vector2(592,298),Vector2(592,340),Color("ecbf7082"))
		_txt(warning,667,307,19,Color("ffce51"),154)
		_txt(sub,667,335,17,WHITE,154)
	elif field.vault=="elite" and not field.vault_hint.is_empty():
		_cut(Rect2(496,310,288,63),Color("08243be8"),BRASS,9)
		_wrap(field.vault_hint,640,341,266,16,GOLD)
	elif field.trial:
		_trial_hint()


func _trial_hint() -> void:
	var turn: int = field.teams[0][0].get("actions",0)+1
	var n: int = view.example.length()
	_cut(Rect2(511,393,258,77),Color("07243dea"),EDGE,9)
	_txt("第 %d 次行动    ·    示例按键"%turn,640,413,16,FOAM,238)
	for i in n:
		var key_style := 1 if i<view.example_step else 0
		var at := Vector2(640+(i-(n-1)*.5)*34,445)
		if choice and i==view.example_step:
			_cut(Rect2(at-Vector2(14,13),Vector2(28,26)),BRASS,GOLD,4)
			_txt(view.example[i],at.x,at.y,16,NIGHT,23,true)
		else:
			_key(view.example[i],at,key_style)


func _special(move: Dictionary, i: int) -> bool:
	return move.get("signature",false) or (field.trial and i==3)


func _skill(i: int) -> void:
	var m: Dictionary = view.moves[i]
	var box := move_box(i)
	var p := box.position
	var selected: bool = choice and auxiliary.is_empty() and i==view.selected
	var disabled: bool = choice and not m.enabled
	_frame(Vector2(410,286 if selected else 168),box,Color("b7afc0") if disabled else Color.WHITE)
	if selected:
		var k := .65+.3*sin(view.clock*4)
		var tint := CORAL if disabled else AQUA
		view.star(p+Vector2(284,74),4+2*k,Color(tint,k))
		view.draw_line(p+Vector2(13,1),p+Vector2(287,1),Color(tint,k),2)
	var icon_at := p+Vector2(54,45)
	if selected: icon_at.y-=1.7*sin(view.clock*4.0)
	_icon(skill_icon(m),icon_at,52,Color("c4cee0") if disabled else Color.WHITE)
	_key(str(i+1),p+Vector2(17,17),3 if disabled else (1 if selected else 0))
	var name_color := MUTE if disabled else WHITE
	_txt(m.name,p.x+151,p.y+30,22,name_color,107)
	var desc: String = m.element+" · "+("物理" if m.get("physical",false) else "特殊")
	if m.kind=="guard": desc="减伤 50%"
	if disabled and not str(m.reason).is_empty(): desc=m.reason.get_slice("，",0)
	_txt(desc,p.x+151,p.y+62,16,CORAL if disabled else (AQUA if selected else FOAM),105)
	var show_damage:bool=choice and not disabled and m.has("damage")
	if show_damage:
		# 替换图集内置的单行能量边框，分两行显示 EP 和实际扣血。
		_cut(Rect2(p+Vector2(209,18),Vector2(78,56)),Color("0b3845") if selected else NIGHT,AQUA if selected else EDGE,7)
		view.draw_line(p+Vector2(220,46),p+Vector2(276,46),Color(EDGE,.7))
	_txt("%d EP"%m.cost,p.x+248,p.y+(32 if show_damage else 45),18 if show_damage else 19,CORAL if disabled else (AQUA if m.get("pulse",false) else GOLD),66,true)
	if show_damage:
		var lethal:=_lethal(m)
		var text:=("击破" if field.boss and field.part!=0 else "击倒") if lethal else ("格挡" if m.damage==0 else "−%d"%m.damage)
		_txt(text,p.x+248,p.y+59,16,GOLD if lethal else (AQUA if selected else FOAM),62,not lethal and m.damage>0)
	if _special(m,i):
		view.star(p+Vector2(284,15),6,BRASS if disabled else GOLD)


func _switch_card() -> void:
	var r := move_box(4)
	var x := r.get_center().x
	var on: bool = view.selected==4 and choice and auxiliary.is_empty()
	var m: Dictionary = view.moves[4]
	var disabled: bool = not field.trial and choice and not m.enabled
	_frame(Vector2(736,384 if on else 168),r,Color("c2becb") if disabled else Color.WHITE)
	_key("5",Vector2(1070,533),1 if on else 0)
	_icon(4,Vector2(x,547),49,Color("b9c7d9") if disabled else Color.WHITE)
	if field.trial:
		_txt("返回展厅",x,592,23,WHITE,188)
		_txt("回原格继续验收",x,628,16,FOAM,183)
		_txt("5  /  T",x,670,20,AQUA,180,true)
		return
	_txt("换人",x,592,23,MUTE if disabled else WHITE,185)
	_txt(m.reason if disabled else "消耗本次行动",x,624,16,CORAL if disabled else FOAM,187)
	_track(Rect2(x-73,645,146,6),.5,Color("4fcabc"))
	_txt("基础行动条 50%",x,672,17,MUTE if disabled else AQUA,187)


func _phase_text() -> String:
	match phase:
		"choice": return "我方行动"
		"thinking": return "对手思考"
		"action": return "我方行动" if view.runner.event.side==0 else "对手行动"
		"replace": return "队员补位"
		"result": return "战斗结束"
	return "行动蓄力"


## 实战伤害按当前部位、护盾和技能确定。区间取四槽中此刻付得起的攻击，选中技能仍显示准确数值。
static func damage_range(choices: Array) -> String:
	var low:=2147483647
	var high:=-1
	for move in choices:
		if move.get("kind","")!="attack" or not move.enabled or not move.has("damage"): continue
		low=mini(low,move.damage)
		high=maxi(high,move.damage)
	if high<0: return ""
	return str(low) if low==high else "%d–%d"%[low,high]


func _strip() -> void:
	var tint := AQUA if choice else FOAM
	if view._show_support():
		_support_buttons()
		view.caption(_phase_text(),Vector2(635,476),17,tint,view.heavy,3,NIGHT)
	else:
		view.draw_line(Vector2(419,491),Vector2(561,491),Color("83e4d68a"),1.2)
		view.draw_line(Vector2(708,491),Vector2(1031,491),Color("83e4d68a"),1.2)
		view.diamond(Vector2(562,491),3.5,tint)
		view.diamond(Vector2(707,491),3.5,tint)
		view.caption(_phase_text(),Vector2(634,489),17,tint,view.heavy,3,NIGHT)
	if not field.wild:
		var prompt := "← → 选择   Enter 确认" if choice else "X  切换倍速"
		if view.audition: prompt="T  返回动作验收"
		if field.trainer and not view.audition and field.vault!="boss" and choice:
			prompt = "我方 %d/%d    对手 %d/%d"%[field.teams[0].filter(func(u):return u.hp>0).size(),field.teams[0].size(),field.teams[1].filter(func(u):return u.hp>0).size(),field.teams[1].size()]
		view.caption(prompt,Vector2(1152,488),14,FOAM,view.heavy,3,NIGHT)
	var left := "L  展开战报" if choice else "出战时随时间恢复 EP"
	var span:=damage_range(view.moves) if choice and auxiliary.is_empty() else ""
	var lethal_rare: bool=field.wild and field.teams[1][0].get("rare",false) and choice and _previewing() and _lethal(focus)
	if view.warning_left>0 and choice and not view.warning_reason.is_empty(): left=view.warning_reason
	elif lethal_rare: left="本招可击倒，珍稀个体将消失"
	elif not span.is_empty(): left="可用招式伤害   "+span+" HP"
	elif field.wild and choice: left="← → 选择    Enter 确认    L 战报"
	elif field.trainer and field.vault!="boss" and not choice:
		var alive := [0,0]
		for i in 2:
			for unit in field.teams[i]:
				if unit.hp>0: alive[i]+=1
		left = "我方 %d/%d    对手 %d/%d    ·    L 战报"%[alive[0],field.teams[0].size(),alive[1],field.teams[1].size()]
	view.caption(left,Vector2(161,489),15,CORAL if view.warning_left>0 or lethal_rare else FOAM,view.heavy,3,NIGHT)
	_cut(STATUS,Color("082138eb"),EDGE)
	_button(STATUS,"H","状态",FOAM,STATUS.has_point(view.tools.pointer))


# 与战报共用规则给出的触发文字。倍速只影响动作，短提示按实际时间退场。
func _gear_feedback() -> void:
	var lines: PackedStringArray = view.tools.flash
	var left: float = view.tools.flash_left
	if left<=0 or lines.is_empty() or phase=="result" or field.trial: return
	var n := mini(2,lines.size())
	var shift := 8.0*(1.0-smoothstep(0,.20,left))
	for i in n:
		var y := 426.0+shift+42.0*(i-n+1)
		var text := lines[i]
		if i==1 and lines.size()>2: text+="  +%d"%[lines.size()-2]
		var width := clampf(view.heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+70,216,382)
		_cut(Rect2(640-width*.5,y-19,width,38),Color("082338f5"),BRASS,9)
		_item(_gear_for_line(lines[i]),Vector2(665-width*.5,y),33)
		_txt(text,659,y,17,GOLD,width-56)


func _report() -> void:
	var event: Dictionary = view.runner.event
	var playing := phase=="action"
	var title := "等待行动"
	var text := "行动条蓄满即可出招，出战时会恢复 EP。"
	if not event.is_empty():
		var before_impact: bool = playing and view._pose_time()<(0.79 if event.kind=="capture" else view.IMPACT)
		title = "本次行动" if playing else "上次行动"
		if event.get("ultimate",false):
			title="终极 · "+event.name
		if before_impact:
			match event.kind:
				"capture": text=event.name+"正在共鸣……"
				"escape": text="准备撤离……"
				"switch": text="队员正在换位……"
				"item": text="正在使用"+event.name+"……"
				"relay": text="正在交接 · "+event.name
				_:
					var actor: Dictionary = view.runner.before.teams[event.side][view.runner.before.active[event.side]]
					text = "%s使出%s"%[actor.name,event.name]
		else:
			text = view.tools.visible_text(event.text)
	if phase=="replace": title="请选择补位队员"
	_icon(8,Vector2(61,542),43)
	_txt(title,199,542,22,WHITE,203)
	_txt("回顾" if not playing else "演出中",350,542,16,GOLD,82)
	_wrap(text,211,622,349,17,FOAM,25)
	_txt("L  展开战报",210,675,16,AQUA,340)


func _detail_head(name: String, ico: int, badge: String, error := false) -> void:
	_icon(ico,Vector2(62,542),50)
	_txt(name,172,542,24,WHITE,150)
	_cut(Rect2(260,527,122,30),Color("4b3036") if error else Color("28404c"),CORAL if error else BRASS)
	_txt(badge,321,542,16,CORAL if error else GOLD,112)


func _reason(m: Dictionary) -> String:
	if m.enabled: return ""
	if m.reason=="EP 不足":
		var lack: int = m.cost-view._visible_unit(0).ep
		if lack>0: return "还差 %d EP"%lack
	return m.reason.get_slice("，",0)


func _guard_or_switch() -> void:
	var swapping: bool = focus.kind=="switch"
	var back: bool = swapping and field.trial
	var badge := "继续验收" if back else _reason(focus)
	var invalid := not badge.is_empty() and not back
	if badge.is_empty(): badge="主动换人" if swapping else "防御技能"
	_detail_head("返回展厅" if back else focus.name,skill_icon(focus),badge,invalid)
	var main := "下次受击减伤 50%"
	var sub := "换人解除防御"
	if swapping:
		if back:
			main="回到原来的展厅格子"
			sub="试战不会改变冒险队伍或进度"
		else:
			main="消耗本次行动 · 各自保留 EP"
			sub="基础入场 50% · 选人时确认加成"
			if not (field.wild or field.trainer or field.boss) and focus.enabled:
				sub=focus.description+" · 半条入场"
	elif focus.get("bonus",{}).get("heal",0)>0:
		sub="回复 %d HP · 换人解除防御"%focus.bonus.heal
	_txt(main,210,613,21,WHITE,345)
	_wrap(sub,210,660,346,17,AQUA)


func _matchup(m: Dictionary) -> String:
	var element: String = m.element
	var other: String = view._visible_unit(1).element
	if m.multiplier>1: return element+"克"+other+" ×"+str(m.multiplier)
	if m.multiplier<1: return "抵抗 ×"+str(m.multiplier)
	return "等倍 ×1"


func _stock_label(key: String, compact := true) -> String:
	var n := Supplies.count(view.item_bag,key)
	return Supplies.name_of(key)+" ×"+("999+" if compact and n>999 else str(n))


func _bell_detail() -> void:
	var key: String=field.get("bell","")
	var action: Dictionary=view.moves[5]
	_detail_head(_bell_name()+"捕获",8,"%d%%"%field.chance,not action.enabled)
	_txt("潮铃 ∞      %s      %s"%[_stock_label("net"),_stock_label("lure")],210,582,17,FOAM,345)
	var effect: String="生命越低越易捕获 · 可反复使用"
	var bonus:=true
	if key=="net":
		var target: Dictionary=field.teams[1][0]
		bonus=target.hp*2<=target.max_hp
		effect="生命≤50% 加 20 个百分点"+(" · 生效" if bonus else " · 未生效")
	elif key=="lure":
		bonus=field.get("lure_ready",false)
		effect="首次行动加 30 个百分点"+(" · 生效" if bonus else " · 已错过")
	_txt(effect,210,617,18,AQUA if bonus else CORAL,347)
	var hint := "捕获失败会消耗本次行动"
	if not key.is_empty(): hint="每投消耗 1 枚 · 捕获失败消耗行动"
	_txt(hint if action.enabled else action.reason,210,647,16,FOAM if action.enabled else CORAL,347)
	_txt("B  切换已有铃    ·    C  投掷",210,676,16,GOLD,347)


func _ultimate_detail(side: int) -> void:
	if side and Hour.is_boss(field):
		_detail_head("逆刻回砂",ELEMENTS["土"],"首领招式")
		_wrap("回溯会恢复本体最近两次受击损失的生命。部位伤害不计入，倒下后不能回溯。",210,608,346,17,WHITE,22)
		_txt("W 破沙漏可打断，E 断镰尾可阻止追斩",210,670,17,AQUA,350)
		return
	if side and Orchid.is_boss(field):
		_detail_head("花茎供能",ELEMENTS["木"],"首领招式")
		_wrap("悬花每吸取 1 EP，下一次挥藤的威力就会提高。防御能阻止吸取。",210,609,346,18,WHITE,24)
		_txt("击破悬花可清空储能并截断供能",210,668,17,AQUA,350)
		return
	var u:Dictionary=view._visible_unit(side)
	var move:Dictionary=Ultimate.DATA.get(u.id,{}) if side else view.ultimate_move
	var held:int=field.charge[side]
	if move.is_empty():
		_detail_head("终极技",13,"暂无招式",true)
		var text:="首领没有终极技" if side and field.boss else "本家族的终极技暂未开放"
		_txt(text,210,610,21,WHITE,350)
		_txt("H → Tab  查看双方觉醒进度",210,660,17,AQUA,350)
		return
	var tint:Color=view.ELEMENT_COLORS[move.element]
	var unlocked:bool=u.get("level",0)>=Ultimate.LEVEL
	var badge:String="对手 · 终极" if side else "终极 · "+move.element
	if not unlocked: badge="15 级解锁"
	elif held<100: badge="还差 %d 能量"%(100-held)
	elif not side and not move.enabled: badge="暂不可用"
	_detail_head(move.name,ELEMENTS[move.element],badge,not unlocked)
	if side:
		_wrap(move.desc,210,618,346,17,WHITE,23)
		_txt("点击能量槽查看双方阵容",210,669,16,AQUA,340)
		return
	var benefit:=""
	var spec:=""
	if move.kind=="support":
		benefit="全队合计 +%d HP"%move.total_heal if move.total_heal>0 else move.role
		if move.get("total_ep",0)>0: benefit+=" · +%d EP"%move.total_ep
		spec=move.desc
		if not move.cleared.is_empty(): spec="净化 · "+"、".join(move.cleared)
	else:
		benefit="预计伤害  %d"%move.damage
		if _lethal(move): benefit+=" · "+("击破" if field.boss and field.part!=0 else "击倒")
		match move.family:
			"ember": spec="消耗 %d HP，至少保留 1 HP"%move.get("hp_cost",0)
			"ex18": spec=move.get("tactic_text","震退 %d%% 行动条"%absi(move.get("shift",0)))
			"ex44":
				if move.has("ep_drain"):
					spec="削去 %d EP  ·  封锁积能 2 次行动"%move.ep_drain
					if move.damage==0 or _lethal(move): spec="目标未受伤或倒下时不封锁"
				else: spec=move.get("tactic_text","命中首领时附加破绽")
			"ex45": spec="三段合计 · 自身回复 %d HP"%move.heal
			_: spec=move.desc
		if move.get("magnet_absorbed",0)>0: benefit+=" · 磁甲吸附 %d"%move.magnet_absorbed
		if move.family!="ember" and move.get("hp_cost",0)>0: spec+=" · 自损%d HP"%move.hp_cost
	_txt(benefit,210,600,22,tint,348)
	_wrap(spec,210,637,348,17,WHITE,20)
	var hint:="全队共用 100 能量 · 不耗 EP · 1 次行动"
	if unlocked and held==100 and not move.enabled: hint=move.reason
	_txt(hint,210,676,16,AQUA if move.enabled else FOAM,348)


func _support_detail() -> void:
	match auxiliary:
		"ultimate": _ultimate_detail(0)
		"rival": _ultimate_detail(1)
		"potion":
			_detail_head("战斗道具",19,"1 次行动")
			_txt(_stock_label("potion",false),210,578,17,WHITE,347)
			_txt(_stock_label("revive",false),210,598,17,WHITE,347)
			_txt(_stock_label("tonic")+"    "+_stock_label("group"),210,620,17,WHITE,347)
			_txt(_stock_label("cleanse"),210,642,17,WHITE,347)
			_txt("出战者留场 · 行动条回到 50%",210,670,17,FOAM,347)
		"relay":
			var rows: Array=view.support.relay
			var available: int=view.SpecialPicker.first(rows)
			var pick: Dictionary=rows[view.SpecialPicker.target_index(rows,field.teams[0],field.active[0],true)]
			_detail_head(pick.name,4,"%d EP"%pick.cost,available<0)
			var effect_text: String=preload("res://battle/relay.gd").info(pick.relay).desc
			_wrap(effect_text,210,610,347,18,WHITE,24)
			var hint: String=pick.reason if available<0 else "消耗本次行动 · 每只每场一次"
			_txt(hint,210,666,17,CORAL if available<0 else AQUA,347)
		"capture","bell": _bell_detail()
		"escape":
			var action: Dictionary=view.moves[6]
			_detail_head("逃跑",8,"撤离",not action.enabled)
			_txt(action.description,210,610,20,WHITE,347)
			_txt("立刻结束本场战斗" if action.enabled else action.reason,210,657,17,AQUA if action.enabled else CORAL,347)


func _detail() -> void:
	_frame(Vector2(16,168),Rect2(20,508,381,192))
	if not choice:
		_report()
		return
	if not auxiliary.is_empty():
		_support_detail()
		return
	if focus.kind!="attack":
		_guard_or_switch()
		return
	var m := focus
	var special := _special(m,view.selected)
	var reason := _reason(m)
	var badge := "专属技能" if special else ("物理攻击" if m.physical else "特殊攻击")
	if not reason.is_empty(): badge=reason
	_detail_head(m.name,skill_icon(m),badge,not reason.is_empty())
	var bonus: Dictionary = m.get("bonus",{})
	var multi: int = m.get("hits",bonus.get("hits",1))
	var heal: int = m.get("heal",bonus.get("heal",0))
	var has_damage := m.has("damage")
	var label := "预计伤害" if multi<=1 else "合计伤害"
	var value := str(m.get("damage",0))
	if not has_damage:
		label = "练习赛"
		value = "命中结算"
	var info: String = m.get("info","")
	if field.trial and special: info=Showcase.EFFECTS.get(view.trial_unit.motif,"")
	var cue: String = m.get("cue",bonus.get("cue",""))
	if m.has("tactic_text"):
		info = info+" · "+m.tactic_text if special and not info.is_empty() else m.tactic_text
	var power_text: String = m.description.get_slice("·",0).strip_edges()
	if m.has("power") or bonus.has("power"):
		power_text="威力 %d"%m.get("power",bonus.get("power",0))
	if not power_text.contains("威力") or power_text.contains("预计"): power_text="物理攻击" if m.physical else "特殊攻击"
	if field.boss: power_text=power_text.trim_prefix(field.parts[field.part].name+" ")
	if info.is_empty(): info="出战时自动恢复 EP" if not has_damage else ("目标 · "+field.parts[field.part].name if field.boss else "")
	if m.get("absorbed",0)>0: info="护盾抵挡 %d · "%m.absorbed+info
	if m.get("magnet_absorbed",0)>0: info="磁甲吸附 %d · "%m.magnet_absorbed+info
	var effect := power_text
	if not cue.is_empty(): effect=cue
	if heal>0: effect="回复 %d HP"%heal
	elif multi>1: effect="%d 段 · "%multi+effect
	elif m.get("shield",false): effect="获得防御"
	elif m.has("tactic") and not info.begins_with(m.tactic): effect=m.tactic+" · "+power_text
	var long_info: bool = view.heavy.get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x>351
	var extra := 11 if info.is_empty() else (-5 if long_info else 0)
	_txt(label,95,597+extra,17,FOAM,130)
	_txt(value,95,634+extra,(37 if long_info else 41) if has_damage else 21,GOLD,129,has_damage)
	view.draw_line(Vector2(168,588+extra),Vector2(168,653+extra),Color("497586"))
	_icon(ELEMENTS.get(m.element,15),Vector2(196,604+extra),26)
	_txt(_matchup(m),296,604+extra,20,AQUA if m.multiplier>1 else (CORAL if m.multiplier<1 else FOAM),164)
	if heal>0:
		_icon(19,Vector2(196,637+extra),23)
		_txt(effect,296,637+extra,19,Color("a1efcd"),165)
	else:
		_txt(effect,281,637+extra,18,WHITE,202)
	_wrap(info,210,673,351,15,FOAM,20)


func draw(c) -> void:
	status_boxes.clear()
	_tip.clear()
	view=c
	gilded=c.rare_skin
	field=c._field_state()
	phase=c.runner.phase
	choice=phase=="choice" and not c.runner.paused
	focus=c.moves[clampi(c.selected,0,4)]
	auxiliary=_hover_action()
	if auxiliary=="ultimate" and not view.ultimate_move.is_empty(): focus=view.ultimate_move
	var tint := Color(1.8,.86,1.24) if gilded else Color.WHITE
	_tile(Rect2(492,400,32,278),Rect2(0,0,1280,259),tint)
	_tile(Rect2(422,400,32,278),Rect2(0,442,1280,278),tint)
	if gilded:
		# 金色潮线沿下边框汇入中央星芒。
		for signum in [-1,1]:
			for i in 28:
				var x: float = 640.+signum*(i*22.+13.)
				var y := 711.+sin(view.clock*1.5+i*.47)*2.
				var glow := .64+.32*cos(view.clock*2.4-i*.54)
				view.diamond(Vector2(x,y),3.8 if i%5==0 else 1.8,Color(GOLD,glow))
		view.star(Vector2(640,711),7,GOLD)
	for side in 2: _status(side)
	_buttons()
	_timeline()
	_center()
	_strip()
	_detail()
	for i in 4: _skill(i)
	_switch_card()
	_gear_feedback()
	_tooltip()
	focus={}
	field={}
	view=null
