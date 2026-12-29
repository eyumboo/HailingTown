extends Node2D
## 可互动的前景和场景底图分开，已经打开的宝箱与已完成的奇遇不再出现。
const Jobs = preload("res://core/commissions.gd")
const Roster = preload("res://art/duel/roster.gd")
const Habitats = preload("res://core/habitats.gd")
const Resident = preload("res://world/hidden_life.gd")
const Presence := preload("res://world/rare_presence.gd")
const Hall = preload("res://world/cup_hall.gd")
const SHEET := "res://art/life/sprites.gd"
const LABELS := {"station":"潮汐站长","lab":"研究员","smith":"装备匠人","treasure":"开启宝箱","exit":"返回室外"}
var pins := {}
var area := ""
var actors
var trip
var clock := 0.0
var _wilds := {}
var _hall: Hall
var _rare := Presence.new()


func setup(id:String, points:Dictionary, data) -> void:
	area=id
	pins=points.duplicate()
	trip=data
	clock=0.0
	_wilds.clear()
	_rare.visible.clear()
	for family: String in Habitats.members(area):
		_wilds["wild_"+family]=Resident.new(family)
	_update_positions()
	if ResourceLoader.exists(SHEET): actors=load(SHEET)
	_hall=Hall.new(actors) if area=="arena" else null
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()


func _update_positions() -> void:
	# 坐标与画面同帧刷新，水边可隔岸交互。冷却只影响可见性，计时由探索层处理。
	for key in _wilds:
		pins[key]=_wilds[key].move(clock)


func set_hunt(hunt, feet: Vector2) -> void:
	for key in pins:
		if key!="secret" and key not in _wilds: continue
		var id: String = Jobs.RARE[area] if key=="secret" else _wilds[key].family
		if not offered(key):
			_rare.visible.erase(id)
			continue
		_rare.scan(hunt,area,id,feet.distance_squared_to(pins[key])<=190*190,clock)


func offered(key:String) -> bool:
	if _hall: return pins.has(key)
	if key.begins_with("wild_"): return key in _wilds and not trip.cooldowns.has(_wilds[key].family)
	if key=="treasure": return not trip.marks.has(area+"_box")
	if key=="secret": return not trip.marks.has(area+"_wild")
	return true


func label(key:String) -> String:
	if _hall: return Hall.LABELS.get(key,"")
	if key in _wilds:
		return ("珍稀 · " if _rare.visible.has(_wilds[key].family) else "靠近")+_wilds[key].title
	if key=="counter": return LABELS[area]
	if key=="secret":
		var id: String = Jobs.RARE[area]
		return ("珍稀 · " if _rare.visible.has(id) else "靠近")+Jobs.Species.DATA[id][0]
	return LABELS.get(key,"")


func chat(key:String) -> String:
	return Hall.chat(key,trip.marks) if _hall else ""


func nearby(feet:Vector2) -> String:
	var best:=""
	var limit:=106.0
	for k in pins:
		var distance:=feet.distance_to(pins[k])
		if offered(k) and distance<=limit and (k!="exit" or distance<76):
			limit=distance
			best=k
	return best


func _process(dt:float) -> void:
	if not is_visible_in_tree(): return
	var before:=int(clock*12)
	clock+=dt
	if int(clock*12)!=before:
		_update_positions()
		queue_redraw()


func _draw() -> void:
	if _hall: _hall.draw(self,trip.marks,clock)
	for k in pins:
		if not offered(k): continue
		if _hall and k!="exit": continue
		if k in _wilds:
			_wilds[k].draw(self,_rare.visible.get(_wilds[k].family,{}))
			continue
		var at:Vector2=pins[k]
		var card: Dictionary = _rare.visible.get(Jobs.RARE[area],{}) if k=="secret" else {}
		var tex:Texture2D
		var size_px:=48.0
		var float_y:=roundf(3*sin(clock*3))
		if k=="counter":
			if actors: tex=actors.person(Jobs.STAFF[area])
			size_px=58
		elif k=="treasure":
			if actors: tex=actors.prop("chest")
		elif k=="secret":
			if not card.is_empty(): Presence.ground(self,card,at,clock)
			tex=Roster.texture(Jobs.RARE[area]) if card.is_empty() else card.tex
			size_px=57
		else:
			for i in 2:
				var p:=at+Vector2(0,-17+i*12+float_y)
				var shape:=PackedVector2Array([p+Vector2(-15,-5),p+Vector2(0,4),p+Vector2(15,-5)])
				draw_polyline(shape,Color("0e3c53"),9)
				draw_polyline(shape,Color("fff4c9"),5)
			continue
		draw_set_transform(at,0,Vector2(21,6))
		draw_circle(Vector2.ZERO,1,Color("132c4859"))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if tex:
			var dims:=tex.get_size()
			dims=(dims*minf(size_px/dims.y,92.0/dims.x)).round()
			size_px=dims.y
			if not card.is_empty():
				var origin := at-Vector2(0,float_y)
				draw_set_transform(origin,0,Vector2(Presence.mirror(card,at.x<768),1))
				draw_texture_rect(tex,Rect2(-dims*Vector2(.5,1),dims),false)
				draw_set_transform_matrix(Transform2D.IDENTITY)
				Presence.glimmer(self,card,origin,dims,clock)
			else:
				draw_texture_rect(tex,Rect2(at-Vector2(roundf(dims.x*.5),dims.y+(float_y if k=="secret" else 0)),dims),false)
		if not card.is_empty(): continue
		var p:=at-Vector2(0,size_px+19+float_y)
		for r in [13,10,6]:
			var a:=Vector2(r,0)
			var b:=Vector2(0,r)
			draw_colored_polygon(PackedVector2Array([p+a,p+b,p-a,p-b]),Color("163c52") if r==13 else (Color("fff9df") if r==10 else (Color("ff8238") if k!="secret" else Color("34c5ad"))))
