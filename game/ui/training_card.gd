extends "res://ui/porcelain.gd"
## 图鉴用固定等级终形，培养页用当前个体。两处共用相同的技能、装备和战斗规则。
signal closed
const Growth := preload("res://battle/growth.gd")
const Ultimate := preload("res://battle/ultimate.gd")
const Forms := preload("res://core/forms.gd")
const Roster := preload("res://art/duel/roster.gd")
const Advice := preload("training_advice.gd")
const Preview := preload("guide_preview.gd")
const Powers := preload("guide_powers.gd")
const BACK := Rect2(1063,36,158,47)
const PLAY := Rect2(80,601,332,52)
var unit:Dictionary
var move:Dictionary
var plan:Dictionary
var skills:Array
var catalog:=false
var preview:Preview
var pointer:=Vector2(-1,-1)


func open(member:Dictionary,from_book:bool) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	catalog=from_book
	unit=member.duplicate(true)
	if catalog:
		unit.level=Ultimate.LEVEL
		unit.stage=Forms.count_for(unit.id)-1
	Growth.ensure(unit)
	skills=Growth.skills(unit)
	plan=Advice.plan(unit)
	move=Ultimate.info(unit.id)
	queue_redraw()


func _play() -> void:
	if preview or move.is_empty(): return
	preview=Preview.new()
	add_child(preview)
	preview.closed.connect(_stop)
	if not preview.open(unit.id): _stop()
	queue_redraw()


func _stop() -> void:
	preview.hide()
	preview.queue_free()
	preview=null
	queue_redraw()


func handle(event:InputEvent) -> void:
	if preview:
		preview.handle(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key:int=event.keycode if event.keycode else event.physical_keycode
		match key:
			KEY_ESCAPE,KEY_U,KEY_BACKSPACE,KEY_F: closed.emit()
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _play()
	elif event is InputEventMouse:
		pointer=event.position
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT: closed.emit()
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if BACK.has_point(pointer): closed.emit()
				elif PLAY.has_point(pointer): _play()
		queue_redraw()


func _draw() -> void:
	if preview or unit.is_empty(): return
	wash()
	shell(Rect2(35,18,1210,84))
	bell(Vector2(80,58),3)
	caption("培养手记",Vector2(194,58),31,TEXT,title_face)
	badge(Rect2(299,39,189,39),"Lv.%d  终形参考"%unit.level if catalog else "Lv.%d  当前伙伴"%unit.level,MINT,18,TIDE)
	var help:="回到探索后，按 P → B 查看伙伴的推荐，Enter 采用四招。" if catalog else "回到队伍后，按 B 查看推荐，Enter 采用四招。"
	caption(help,Vector2(772,59),fit_px(help,534,18,regular),SUB,regular)
	command(BACK,"Esc","返回",false,BACK.has_point(pointer))
	shell(Rect2(35,116,422,573))
	shell(Rect2(474,116,771,573))
	caption(unit.name,Vector2(192,160),fit_px(unit.name,222,30),TEXT,title_face)
	badge(Rect2(313,141,105,38),unit.element+"系",GLASS,19,TIDE)
	var image:=preload("unit_portrait.gd").texture(unit)
	var size_px:=image.get_size()*minf(237.0/image.get_width(),138.0/image.get_height())
	medallion(Vector2(246,255),69,Color("78dacf"))
	draw_texture_rect(image,Rect2(Vector2(246,255)-size_px*0.5,size_px),false)
	tile(Rect2(59,331,374,56),false,false,PALE)
	var element:=Powers.element(unit.id)
	Powers.icon(self,element,Vector2(87,359))
	var action:="野外 · %s    %s"%[Powers.NAMES[element],Powers.places(element)]
	caption(action,Vector2(266,347),fit_px(action,307,17),TIDE)
	caption("同行即可使用，免费且不占招式槽。",Vector2(266,371),16,SUB,regular)
	if move.is_empty(): _ordinary()
	else: _ultimate()
	_recommendations()


func _ordinary() -> void:
	var special:Dictionary=skills[Growth.SIGNATURE_INDEX]
	badge(Rect2(78,408,93,33),"专属技+" if special.get("upgraded",false) else "专属技",SUN,17,RUST)
	caption(special.name,Vector2(294,424),fit_px(special.name,213,26),TEXT)
	var style:="物理" if special.physical else "特殊"
	var specs:="%s系 · %s · 基础威力 %d · %d EP"%[special.element,style,special.power,special.cost]
	if special.power==0: specs="%s系 · 辅助 · %d EP"%[special.element,special.cost]
	caption(specs,Vector2(246,469),fit_px(specs,358,18,regular),SUB,regular)
	tile(Rect2(70,505,352,142),false,false,PALE)
	caption(("强化天赋  ·  " if unit.talent.enhanced else "天赋  ·  ")+unit.talent.name,Vector2(246,535),20,TIDE)
	caption(unit.talent.desc,Vector2(246,575),19,TEXT)
	caption("Lv.%d 解锁专属技，Lv.%d 强化威力" % [special.level,Growth.SIGNATURE_UPGRADE_LEVEL],Vector2(246,617),17,SUB,regular)


func _ultimate() -> void:
	badge(Rect2(68,398,78,32),"终极技",SUN,17,RUST)
	caption(move.name,Vector2(222,414),fit_px(move.name,148,26),TEXT,title_face)
	badge(Rect2(304,398,121,32),move.role,GLASS,17,TIDE)
	var power:=Powers.mode(unit.id,move)
	if move.kind=="attack": power+=" · 基础威力 %d"%move.power
	if move.get("hits",1)>1: power+=" × %d"%move.hits
	var level:="Lv.%d 自动解锁"%Ultimate.LEVEL
	if not catalog: level="已解锁" if unit.level>=Ultimate.LEVEL else "Lv.%d 解锁"%Ultimate.LEVEL
	var specs:="%s系 · %s    /    %s"%[move.element,power,level]
	caption(specs,Vector2(246,451),fit_px(specs,370,17),TIDE)
	_description(move.desc)
	caption("每方共用能量，攒满 %d 点后全部消耗。"%Ultimate.MAX_CHARGE,Vector2(246,549),17,SUB,regular)
	caption("占一次行动，免 EP，无需装入主动槽。",Vector2(246,576),17,SUB,regular)
	command(PLAY,"Enter","预览终极技",true,PLAY.has_point(pointer),20)


func _description(text:String) -> void:
	# 在中文标点处换行，避免把百分数、EP 或技能名切到两行。
	var cut:=floori(text.length()*0.5)
	var best:=text.length()
	for i in range(1,text.length()):
		if text[i-1] not in ["。","，","、"]: continue
		var n:=maxi(i,text.length()-i)
		if n<best:
			cut=i
			best=n
	var lines:=[text.left(cut),text.substr(cut)]
	var px:=mini(fit_px(lines[0],361,19),fit_px(lines[1],361,19))
	for n in 2: caption(lines[n],Vector2(246,485+27*n),px,TEXT)


func _recommendations() -> void:
	caption("推荐配招",Vector2(580,155),25,TEXT,title_face)
	badge(Rect2(658,136,154,38),"定位 · "+Growth.role_name(unit),MINT,17,TIDE)
	caption("保留 0 EP 招式，接力单独配置",Vector2(1030,155),17,SUB,regular)
	for i in 4:
		var skill:Dictionary=skills[plan.moves[i]]
		var y:=212+56*i
		tile(Rect2(504,y-25,711,50),false,false,PALE if i<3 else GLASS)
		cap(Rect2(517,y-14,29,29),str(i+1))
		var label := Growth.skill_label(skill)
		caption(label,Vector2(606,y),fit_px(label,113,19),TEXT)
		badge(Rect2(669,y-14,70,29),"%d EP"%skill.cost,MINT if skill.cost==0 else WASH,16,TIDE)
		caption("Lv.%d"%skill.level,Vector2(778,y),16,SUB)
		caption(plan.reasons[i],Vector2(1012,y),fit_px(plan.reasons[i],382,17,regular),TEXT,regular)
	divider(506,420,706)
	caption("推荐装备",Vector2(580,450),25,TEXT,title_face)
	caption("任选一件  ·  在装备工坊购买",Vector2(1074,450),17,SUB,regular)
	for i in 2:
		var item:Dictionary=plan.gear[i]
		var y:=510+69*i
		tile(Rect2(504,y-30,711,60),false,false,FOAM)
		badge(Rect2(517,y-18,139,36),item.name,MINT if i==0 else GLASS,18,TIDE)
		caption(item.desc,Vector2(879,y),fit_px(item.desc,416,17,regular),TEXT,regular)
		caption("%d 金币"%item.price,Vector2(1152,y),17,RUST)
	var focus:String=plan.focus
	if focus.is_empty(): focus="技能消耗以当前伙伴为准。采用推荐后保留装备、接力和配招组。"
	if plan.timing.is_empty():
		badge(Rect2(504,628,711,38),focus,GLASS,17,TIDE)
	else:
		badge(Rect2(504,620,77,25),"配招",GLASS,16,TIDE)
		badge(Rect2(504,650,77,25),"终极技",SUN,16,RUST)
		caption(focus,Vector2(900,632),fit_px(focus,611,17),TEXT)
		caption(plan.timing,Vector2(900,662),fit_px(plan.timing,611,17),TEXT)
