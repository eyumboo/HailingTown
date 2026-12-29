extends RefCounted
## 两条支路的明雷。坐标取精灵下缘，水生精灵留在水里，玩家站在岸上就够得着。
const Forms = preload("res://core/forms.gd")
const Roster = preload("res://art/duel/roster.gd")
const Habitats = preload("res://core/habitats.gd")
const Presence := preload("res://world/rare_presence.gd")
# 栖息中心与初形在原画幅下的高度。
const SITES := {
	"ex40": [Vector2(768, 418), 52], "ex43": [Vector2(303, 497), 47],
	"ex44": [Vector2(1248, 530), 62], "ex45": [Vector2(1029, 707), 53],
	"ex23": [Vector2(465, 640), 58], "ex24": [Vector2(443, 390), 47],
	"ex27": [Vector2(1048, 652), 54], "ex36": [Vector2(831, 433), 48],
}

var family: String
var title: String
var texture: Texture2D
var _size: Vector2
var _at: Vector2
var _time := 0.0
var _right := false
var _tilt := 0.0


func _init(id: String) -> void:
	family = id
	title = Forms.title(id, 0)
	texture = Roster.texture(Forms.art(id, 0))
	_size = (texture.get_size() * float(SITES[id][1]) / texture.get_height()).round()


func move(t: float) -> Vector2:
	_time = t
	var offset := Vector2.ZERO
	match family:
		"ex40": # 横渡瀑布下的回水湾，随涌浪点头。
			offset = Vector2(48 * sin(t * 0.68), 6 * sin(t * 1.36))
			_right = cos(t * 0.68) > 0
			_tilt = 0.06 * cos(t * 1.36) * (1 if _right else -1)
		"ex43": # 灯珠亮起时快速探向西岸，悬停后退回。
			var beat := fmod(t, 3.6)
			var dart := smoothstep(0.0, 0.4, beat) - smoothstep(1.1, 3.0, beat)
			offset = Vector2(28 * dart - 14, 7 * sin(t * 2.4))
			_right = true
			_tilt = -0.10 * dart
		"ex44": # 伞缘收缩时上浮，舒展后缓慢落回。
			var beat := fmod(t, 2.8)
			var pulse := smoothstep(0.0, 0.56, beat) - smoothstep(0.56, 2.8, beat)
			offset = Vector2(11 * sin(t * 0.86), 15 - 32 * pulse)
			_tilt = 0.085 * cos(t * 0.86)
		"ex45": # 贴着南侧礁台游八字，折返时压低一边圆鳍。
			offset = Vector2(38 * sin(t * 0.93), 6 * sin(t * 1.86))
			_right = cos(t * 0.93) > 0
			_tilt = 0.13 * sin(t * 0.93)
		"ex23": # 卧在草坡上，呼气时稍稍低头。
			offset = Vector2(3 * sin(t * 0.8), 2 * sin(t * 1.6))
			_tilt = 0.04 * sin(t * 0.8)
		"ex24": # 顺着树根放丝、收线。
			offset = Vector2(12 * sin(t * 1.5), 17 * sin(t * 0.87))
			_tilt = 0.12 * sin(t * 1.5)
		"ex27": # 顺风绕过花丛，用翼尖试风。
			offset = Vector2(41 * sin(t * 0.86), 11 * cos(t * 0.86) + 4 * sin(t * 5))
			_right = cos(t * 0.86) > 0
			_tilt = 0.12 * sin(t * 0.86)
		"ex36": # 沿泉边两次短跳，停下来低头照水。
			var beat := fmod(t, 6.0)
			var hops := smoothstep(0.0, 0.45, beat) + smoothstep(0.66, 1.11, beat)
			hops -= smoothstep(3.0, 3.45, beat) + smoothstep(3.66, 4.11, beat)
			offset = Vector2(28 * (hops - 1), -8 * absf(sin(hops * PI)))
			_right = beat < 3.0
			_tilt = maxf(0, -sin(beat * TAU / 3.0)) * (0.18 if _right else -0.18)
	_at = (SITES[family][0] + offset).round()
	return _at


func draw(c: CanvasItem, card: Dictionary = {}) -> void:
	var water := Habitats.zone(family) == "grotto"
	var size := _size
	if not card.is_empty():
		var image: Texture2D = card.tex
		size = (image.get_size()*float(SITES[family][1])/image.get_height()).round()
		Presence.ground(c,card,SITES[family][0],_time)
	if family == "ex24":
		var root := Vector2(453, 286)
		var thread := _at - Vector2(0, size.y - 5)
		c.draw_line(root, thread, Color("366a87a0"), 3)
		c.draw_line(root, thread, Color("e3fff9"), 1)
		_glint(c, root.lerp(thread, fmod(_time * 0.48, 1)), 3, Color("c4ffff"))
	else:
		var base := Vector2(_at.x, 678) if family == "ex27" else _at
		c.draw_set_transform(base, 0, Vector2(1, 0.25))
		c.draw_circle(Vector2.ZERO, size.x * 0.43, Color("12294665"))
		if water:
			for i in 2:
				var age := fmod(_time * 0.56 + i * 0.5, 1)
				var radius := size.x * 0.36 + 20 * age
				c.draw_arc(Vector2.ZERO, radius, 0.14, PI - 0.14, 24, Color("beffff", 1 - age), 4)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)

	if not card.is_empty():
		c.draw_set_transform(_at,_tilt,Vector2(Presence.mirror(card,_right),1))
		c.draw_texture_rect(card.tex,Rect2(-size*Vector2(.5,1),size),false)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		Presence.glimmer(c,card,_at,size,_time)
		return
	# 发光处与鳍、灯珠、喙尖共用同一朝向和旋转中心。
	c.draw_set_transform(_at, _tilt, Vector2(-1 if _right else 1, 1))
	c.draw_texture_rect(texture, Rect2(-_size * Vector2(0.5, 1), _size), false)
	match family:
		"ex40":
			_glint(c, Vector2(-29, -7), 3 + 2 * sin(_time * 3), Color("fff4a0"))
			for i in 3:
				var age := fmod(_time * 0.67 + i / 3.0, 1)
				var pt := Vector2(-41 - 10 * age, -31 - 24 * age)
				c.draw_circle(pt, 2 + 2 * age, Color("ddffff", 1 - age), false, 1.5)
		"ex43":
			var bulb := Vector2(-25, -36)
			var glow := 0.5 + 0.5 * cos((_time - 0.42) * TAU / 3.6)
			c.draw_circle(bulb, 9 + 7 * glow, Color("60ffac", 0.3 * glow))
			_glint(c, bulb, 3 + 3 * glow, Color("ecffb6"))
			for i in 3:
				var approach := fmod(_time / 1.8 + i / 3.0, 1)
				var spark := bulb + Vector2.from_angle(2.3 + i * 0.98) * (29 - 24 * approach)
				_glint(c, spark, 2, Color("caffad", sin(approach * PI)))
		"ex44":
			var age := fmod(_time, 2.8) / 2.8
			var gem := Vector2(0, -9)
			c.draw_circle(gem, 8 + 15 * age, Color("6bffd4", 0.28 * (1 - age)))
			c.draw_circle(gem, 5 + 21 * age, Color("b3fff7", 1 - age), false, 1.5)
		"ex45":
			for side in [-1, 1]:
				var crest := Vector2(26, -20 + side * 13)
				var tail := crest + Vector2(17, 4 * sin(_time * 4 + side))
				c.draw_line(crest, tail, Color("ffb6c8ce"), 2)
				_glint(c, tail, 2, Color("fff9dc"))
		"ex23":
			# 草尖被卷到鼻边，呼出的白雾留在冰晶下方。
			var bite := maxf(0, -sin(_time * 1.6))
			var stem := Vector2(-13, -5) + Vector2(6, -12) * bite
			c.draw_line(stem, stem + Vector2(-7, -3), Color("4d8b42"), 3)
			c.draw_line(stem, stem + Vector2(-3, -5), Color("cdf580"), 2)
			for i in 3:
				var age := fmod(_time * 0.54 + 2 - i * 0.12, 2)
				if age < 1:
					c.draw_circle(Vector2(-4 - 32 * age, -18 - 9 * age), 2 + 4 * age, Color("e1ffff", 0.8 * (1 - age)))
			_glint(c, Vector2(15, -34), 3 + 2 * cos(_time * 2), Color("c0fcff"))
		"ex27":
			for i in 3:
				var age := fmod(_time * 0.63 + i / 3.0, 1)
				var seed := Vector2(19 + 29 * age, -37 - 9 * sin(4 * age))
				c.draw_line(seed, seed + Vector2(-3, 5), Color("e3feb6", 1 - age), 2)
				c.draw_circle(seed, 2, Color("fff9e2", 1 - age))
		"ex36":
			var shine := maxf(0, -sin(_time * TAU / 3))
			_glint(c, Vector2(-19, -12), 6 * shine, Color("f6ffff", shine))
			var colors := ["ffaf85", "fcffa3", "adffff"]
			for i in 3:
				var flash := Vector2(-1 + 7 * i, -20 + 4 * i)
				_glint(c, flash, 3 * shine, Color(colors[i], shine))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _glint(c: CanvasItem, p: Vector2, size: float, color: Color) -> void:
	var r := roundf(size)
	c.draw_rect(Rect2(p - Vector2(r, 0), Vector2(2 * r, 2)), color)
	c.draw_rect(Rect2(p - Vector2(0, r), Vector2(2, 2 * r)), color)
