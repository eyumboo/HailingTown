extends RefCounted
## 探索层只保留当前现身的外观。判定、刷新和发现记录由旅行档的 hunt 管理。
const Catalog := preload("res://art/rare/catalog.gd")
const Garden := preload("res://world/rare_garden.gd")
const GOLD := Color("ffdb77")
const INK := Color("142b48")
const LIGHT := Color("fffce4")
static var _sprites := {}
var visible := {}


static func sprite(id: String, stage: int) -> Dictionary:
	var key := "%s_%d" % [id,stage]
	if _sprites.has(key): return _sprites[key]
	var card := Catalog.get_form(id,stage)
	if card.is_empty(): return {}
	# 原始图裁到当前格再建多级采样，避免小尺寸下闪烁，也不把图集相邻格带到地图。
	var tex: Texture2D = card.rare
	var pixels := tex.get_image()
	if pixels != null and not pixels.is_empty() and not pixels.is_compressed():
		if pixels.has_mipmaps() or pixels.generate_mipmaps() == OK:
			tex = ImageTexture.create_from_image(pixels)
	var art := {"id":id, "stage":stage, "tex":tex, "left":card.left, "accent":card.accent,
		"theme":Garden.theme(id), "title":card.title}
	if _sprites.size() >= 16: _sprites.erase(_sprites.keys()[0])
	_sprites[key] = art
	return art


func scan(hunt, zone: String, id: String, near: bool, clock: float) -> void:
	if hunt == null or not hunt.is_rare(zone,id):
		visible.erase(id)
		return
	if not visible.has(id):
		var art := sprite(id,0).duplicate()
		if art.is_empty(): return
		art.spotted = -1.0
		visible[id] = art
	var view: Dictionary = visible[id]
	view.event = hunt.is_event(zone,id)
	if near and view.spotted < 0:
		view.spotted = clock
		hunt.observe(zone,id)


static func mirror(art: Dictionary, right: bool) -> float:
	return -1.0 if right == art.left else 1.0


static func ground(c: CanvasItem, art: Dictionary, at: Vector2, t: float) -> void:
	if art.event: Garden.draw(c,art,at,t)


static func glimmer(c: CanvasItem, art: Dictionary, base: Vector2, size: Vector2, t: float, pet := false, nameplate := false) -> void:
	var tint: Color = art.accent
	var period := 2.1 if pet else 1.4
	for i in (3 if pet else 5):
		var phase := fposmod(t/period+i*.382,1.0)
		var alpha := sin(phase*PI)
		var side := -1.0 if i%2==0 else 1.0
		var drift := Vector2(side*(size.x*.44+3+4*sin(i*2+phase*TAU)),2-(size.y+6)*phase)
		var point := (base+drift).round()
		if art.theme in ["reef","tide","chime"] and i%2==0:
			c.draw_circle(point,1.25+phase*1.6,Color(tint.lightened(.6),alpha),false,1.0)
		elif art.theme in ["bloom","seed","wind"] and i%2==0:
			var tip := Vector2.from_angle(phase*TAU+i)*2
			c.draw_line(point-tip,point+tip,Color(tint,alpha),2)
			c.draw_line(point,point+tip,Color(LIGHT,alpha),1)
		else:
			var r := roundf(alpha*(2.0 if pet else 3.0))
			c.draw_rect(Rect2(point-Vector2(r,0),Vector2(r*2+1,1)),Color(tint,alpha))
			c.draw_rect(Rect2(point-Vector2(0,r),Vector2(1,r*2+1)),Color(tint,alpha))
			c.draw_rect(Rect2(point,Vector2.ONE),Color(LIGHT,alpha))
	if pet or art.spotted < 0.0: return
	var age: float = t-art.spotted
	if age < 0.0 or age > 2.0: return
	var mark := base+Vector2(0,-size.y-13)
	# 室外名称牌占据头顶，短暂的发现提示放到左侧，避免遮挡信息或右侧性情标志。
	if nameplate: mark = base+Vector2(-size.x*.5-12,-size.y*.58)
	mark.y -= 4*sin(minf(1.0,age*2.8)*PI)
	var fade := 1.0-smoothstep(1.5,2.0,age)
	# 星芒只在第一次靠近时升起，与普通稀有种的金色十字、伙伴的菱形区分。
	for r in [10,8,5]:
		var points := PackedVector2Array()
		for i in 8:
			var spoke := Vector2.from_angle(i*TAU/8.0)
			points.append(mark+spoke*(r if i%2==0 else r*.45))
		c.draw_colored_polygon(points,Color(INK if r==10 else GOLD if r==8 else LIGHT,fade))
	c.draw_rect(Rect2(mark-Vector2.ONE,Vector2(2,2)),Color(tint,fade))
