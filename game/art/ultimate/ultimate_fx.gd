extends RefCounted
## 两批终形共用演出接口。只依赖战斗给出的连续进度，不开计时器，不消耗战斗随机序列。
const Ink := preload("ink.gd")
const Amber := preload("res://ui/amber_ultimate.gd")
const Bloom := preload("res://ui/bloom_ultimate.gd")
const Book := preload("folio.gd")
const Voyage := preload("voyage.gd")
const Roster := preload("res://art/duel/roster.gd")
const FILMS := {
	"ember":preload("furnace.gd"),
	"tide":preload("echo.gd"),
	"ex18":preload("drum.gd"),
	"ex44":preload("toll.gd"),
	"ex45":preload("petals.gd"),
}
const HIT := .64
const OPEN := .08
const CLOSE := .58


static func _family(id: String) -> String:
	return id.trim_suffix("_2")


static func available(id: String) -> bool:
	var key := _family(id)
	return Amber.available(key) or Bloom.available(key) or FILMS.has(key) or Book.get_film(key)!=null


# 场上直接在调用方的镜头坐标中作画。简化档略去整屏特写和蓄势的背景压暗。
static func paint(c: Control, id: String, p: float, side: int, source: Vector2, target: Vector2, small: bool = false) -> void:
	var key := _family(id)
	if p <= 0 or p >= 1: return
	if Amber.available(key):
		Amber.paint(c,key,p,side,source,target,small)
		return
	if Bloom.available(key):
		Bloom.paint(c,key,p,side,source,target,small)
		return
	if not FILMS.has(key):
		var next: Book = Book.get_film(key)
		if next==null: return
		if not small:
			var shade := Ink.pulse(0,.082,.18,p)+Ink.pulse(.49,.60,.72,p)
			if shade>.005: c.draw_rect(Ink.SKY,Color(next.dark,shade*.51))
		Voyage.field(c,next,p,source,target,1.0 if side==0 else -1.0,small)
		return
	var film = FILMS[key]
	var hue: Color = film.COLOR
	var focus := source if key=="tide" else target
	if not small:
		var darken := Ink.pulse(0,.082,.18,p)+Ink.pulse(.49,.60,.72,p)
		if darken>.005: c.draw_rect(Ink.SKY,Color(film.DARK,darken*.46))
	var charge := smoothstep(0,.067,p)*(1-smoothstep(.46,.61,p))
	if charge>0:
		for j in (7 if small else 20):
			var t := fposmod(2.4*p+j*.343,1)
			var ray := Vector2.from_angle(j*2.4+p*1.7)
			var at := source+ray*(57+142*(1-t))
			Ink.spike(c,at,at-ray*(9+31*t),3+j%5,Color(hue,charge*sin(PI*t)))
	film.field(c,p,source,focus,1.0 if side==0 else -1.0,small)


# 横切格按真实图集 UV 取眼部，镜像时不翻转文字。首尾各约 0.1 秒做开闭场转接。
static func _strip(c: Control, texture: AtlasTexture, left: bool, eye: Vector2, color: Color, open: float) -> void:
	var extent := texture.region.size
	var half := 9.0+open*143
	var span := Vector2(.42-open*.084,0)
	span.y = span.x*extent.x/extent.y
	var rim := span*Vector2(.5,(half+61)/1280.0)
	var mid := eye.clamp(rim,Vector2.ONE-rim)
	var pts := PackedVector2Array([Vector2(-1,420-half),Vector2(1281,300-half),Vector2(1281,300+half),Vector2(-1,420+half)])
	var uv := PackedVector2Array()
	for pt in pts:
		var offset := (pt-Vector2(640,360))/1280.0
		if left: offset.x = -offset.x
		uv.append((texture.region.position+extent*(mid+offset*span))/texture.atlas.get_size())
	c.draw_colored_polygon(pts,Ink.INK)
	c.draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,texture.atlas)
	for i in [0,2]:
		c.draw_line(pts[i],pts[i+1],Ink.INK,18)
		c.draw_line(pts[i],pts[i+1],color,7)
		c.draw_line(pts[i],pts[i+1],Ink.PAPER,2)


static func cutin(c: Control, id: String, p: float, side: int) -> void:
	var key := _family(id)
	if Amber.available(key):
		Amber.cutin(c,key,p,side)
		return
	if Bloom.available(key):
		Bloom.cutin(c,key,p,side)
		return
	if p <= OPEN or p >= CLOSE: return
	var u := (p-OPEN)/(CLOSE-OPEN)
	var film = FILMS.get(key)
	var next: Book = null if film else Book.get_film(key)
	if not next and not film: return
	var dark: Color = next.dark if next else film.DARK
	var color: Color = next.hot if next else film.COLOR
	var base := Transform2D.IDENTITY if side==0 else Transform2D(Vector2.LEFT,Vector2.DOWN,Vector2(1280,0))
	c.draw_set_transform_matrix(base)
	if u<.087:
		var art := key+"_2" if key in ["ember","tide"] else key
		c.draw_rect(Ink.SKY,Color(dark,.97*smoothstep(0,.085,u)))
		if next:
			_strip(c,Roster.texture(next.art),true,next.eye,color,smoothstep(0,.087,u))
		else:
			_strip(c,Roster.texture(art),key.begins_with("ex"),film.EYE,color,smoothstep(0,.087,u))
	elif u<.928:
		if next: Voyage.shot(c,base,next,(u-.087)/.841)
		else: film.shot(c,base,(u-.087)/.841)
		var exposure := 1-smoothstep(.087,.145,u)
		if exposure>.01: c.draw_rect(Ink.SKY,Color(color,.39*exposure))
	if u>.864:
		var shutter := Ink.pulse(.864,.928,1,u)
		var y := 398*shutter
		var a := Vector2(-4,y)
		var b := Vector2(1284,y-74)
		for sign_y in [-1,1]:
			var shift := Vector2(0,720) if sign_y<0 else Vector2.ZERO
			var scale := Vector2(1,sign_y)
			var low := a*scale+shift
			var high := b*scale+shift
			Ink.quad(c,low,high,high-Vector2(0,488*sign_y),low-Vector2(0,488*sign_y),dark)
			for i in 11:
				var k := fposmod((u-.86)*7+i*.382,1.0)
				var at := low.lerp(high,k*1.48-.43)-Vector2(0,sign_y*(11+3*i*i))
				Ink.spike(c,at,at+(high-low)*(.23+.056*(i%4)),7+i%4*3,Color(color,.67-i*.056))
			c.draw_line(low,high,color,5)
			Ink.spike(c,low,high,8,Ink.PAPER)
			Ink.gleam(c,low.lerp(high,Ink.phase(.872,.99,u)),186*shutter,Ink.PAPER,-.057*sign_y,.24)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
