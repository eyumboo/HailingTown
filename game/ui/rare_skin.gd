extends "res://ui/porcelain.gd"
## 展柜、珠贝铭牌和海面折光均为界面装饰。展品只使用图册返回的原始纹理。
const NIGHT := Color("081d33")
const BAY := Color("123c54")
const AZURE := Color("1d5268")
const EDGE := Color("438594")
const LAGOON := Color("49d4bc")
const LIGHT := Color("aed6df")
const SUNSET := Color("ff957f")
const BRIGHT := Color("fff6de")
const BORDER := Color("294f66")
const SEALS := [Color("bed4d8"),Color("85e4b4"),Color("ffae8e")]
const ELEMENTS := {"火":Color("ff9578"),"水":Color("78d9ff"),"木":Color("b1e77a"),"雷":Color("ffdd68"),
	"冰":Color("a4f4ff"),"风":Color("81f2cd"),"土":Color("ffc384"),"光":Color("fff1aa"),
	"暗":Color("cca8fb"),"无":Color("e3e3db")}
var pointer := Vector2(-1,-1)


func _line_text(s: String, box: Rect2, px: int, tone: Color, face: Font = null, centered := true) -> void:
	if s=="": return
	if not face: face = heavy
	var f := fit_px(s,box.size.x,px,face)
	var w := face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x
	if w>box.size.x:
		s = s.left(floori(box.size.x/maxf(w,1)*s.length()))
		while s!="" and face.get_string_size(s+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,f).x>box.size.x: s = s.left(-1)
		s += "…"
		w = face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x
	var at := box.get_center()
	if not centered: at.x = box.position.x+w*.5
	caption(s,at,f,tone,face)


func _button(box: Rect2, key: String, label: String, active := false, color := MINT, px := 18) -> void:
	var hover := box.has_point(pointer)
	var pale := active or hover
	var fill := color if active else (GLASS if hover else BAY)
	var line := FOAM if hover else (color.lightened(.28) if active else EDGE)
	_bevel(Rect2(box.position+Vector2(0,3),box.size),Color("06172a"),8)
	_bevel(box,line,8)
	_bevel(box.grow(-1),fill,7)
	draw_rect(Rect2(box.position+Vector2(8,1),Vector2(box.size.x-16,2)),Color("ffffff36"))
	if key=="":
		_line_text(label,box.grow(-6),px,TEXT if pale else FOAM)
		return
	var kw := maxf(26,heavy.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+10)
	var f := fit_px(label,box.size.x-kw-24,px)
	var w := heavy.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x
	var center := box.get_center()
	var key_box := Rect2(roundf(center.x-(kw+w+8)*.5),center.y-12,kw,24)
	_bevel(key_box,DEEP if pale else Color("08293e"),5)
	caption(key,key_box.get_center(),14,FOAM if pale else color)
	caption(label,Vector2(key_box.end.x+8+w*.5,center.y),f,TEXT if pale else FOAM)


func _ground() -> void:
	draw_rect(VIEW,NIGHT)
	for i in 18:
		draw_rect(Rect2(0,i*40,1280,40),Color("0f344d").lerp(NIGHT,i/17.0))
	for i in 14:
		var x := (i*187+42)%1360
		var w := (i*23)%72+8
		draw_colored_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+w,0),
			Vector2(x-202+w*2,720),Vector2(x-214,720)]),Color("78f5ee06"))
	for i in 55:
		var a := Vector2(16+(i*191)%1248,82+(i*73)%621)
		if i%7==0: star(a,4,Color("91e6d144"))
		else: draw_circle(a,1+i%2,Color("c8fff036"))
	draw_rect(Rect2(0,0,1280,74),Color("071e33"))
	draw_rect(Rect2(0,73,1280,1),EDGE)
	draw_rect(Rect2(0,75,1280,1),Color("041729"))
	for i in 9:
		var x := 640+(i-4)*14
		diamond(Vector2(x,74),5 if i==4 else 2,GOLD if i==4 else MINT)


func _pearl(center: Vector2) -> void:
	# 用同心铜圈和贝壳的棱线围住一枚珠子。
	draw_circle(center,24,Color("103d50"))
	draw_arc(center,22,0,TAU,44,EDGE,2)
	for i in range(-3,4):
		var top := Vector2.from_angle(i*.40-PI*.5)
		var end := center+Vector2(0,10)+top*23
		_line_shell(center+Vector2(0,11),end,TEAL if i%2 else MINT)
	draw_circle(center+Vector2(0,6),9,NIGHT)
	draw_circle(center+Vector2(0,6),7,GOLD)
	draw_circle(center+Vector2(-2,4),4,FOAM)
	for x in [-1,1]: diamond(center+Vector2(11*x,13),3,TEAL)
	star(center+Vector2(16,-16),5,BRIGHT)


func _line_shell(a: Vector2,b: Vector2,tone: Color) -> void:
	draw_line(a,b,tone,3)
	draw_circle(b,2,tone)


func _pool(rect: Rect2, tint: Color, lit: bool) -> void:
	# 玻璃展柜在中间留净空，避免纹理和分隔线穿过透明展品。
	var c := rect.get_center()
	var water := Color("123952").lerp(tint,.10 if lit else .045)
	draw_rect(rect,water)
	for i in 12:
		var y := floorf(rect.size.y*i/12.0)
		var h := ceilf(rect.size.y*(i+1)/12.0)-y
		draw_rect(Rect2(rect.position+Vector2(0,y),Vector2(rect.size.x,h)),water.lerp(NIGHT,.39*i/11.0))
	var depth := minf(rect.size.y*.45,rect.size.x*.31)
	draw_circle(c,depth,Color("b5ffff08"))
	draw_arc(c,depth,-PI*.78,PI*.72,98,Color("82f3e41b"),1)
	draw_arc(c,depth-7,PI*.58,PI*1.44,60,Color("82f3e415"),1)
	for x: int in [-1,1]:
		for i in 4:
			var start := c.x+x*(rect.size.x*.22+i*13)
			var width := 4 if i%2 else 7
			var y := rect.position.y
			draw_colored_polygon(PackedVector2Array([Vector2(start,y),Vector2(start+width,y),
				Vector2(start-x*56+width+3,y+rect.size.y*.66),Vector2(start-x*56-3,y+rect.size.y*.66)]),Color("ffffff07"))
		for i in 10:
			var pos := Vector2(c.x+x*rect.size.x*(.28+((37*i)%14)*.01),rect.position.y+13+(i*53+int(x)*9+13)%int(rect.size.y-26))
			if i in [2,7]: star(pos,4,Color("bdf8ea66") if lit else Color("bdf8ea44"))
			else: draw_circle(pos,1+i%2,Color("bdf8ea41"))
	var p := Vector2(c.x,rect.end.y-16)
	var span := Vector2(minf(rect.size.x*.37,rect.size.y*.68),12)
	draw_set_transform(p,0,span)
	draw_circle(Vector2.ZERO,1.0,Color("05182abc"))
	draw_arc(Vector2.ZERO,1.0,0,TAU,100,Color("76c7ca77"),-1)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	diamond(p+Vector2.DOWN*11,3,GOLD if lit else EDGE)


func _picture(tex: Texture2D, bounds: Rect2) -> void:
	if not tex or minf(tex.get_width(),tex.get_height())<=0: return
	var scale_px := minf(bounds.size.x/tex.get_width(),bounds.size.y/tex.get_height())
	var sz := (tex.get_size()*scale_px).round()
	draw_texture_rect(tex,Rect2((bounds.get_center()-.5*sz).round(),sz),false)


func _magnifier(at: Vector2, tone: Color) -> void:
	draw_arc(at-Vector2(2,2),7.0,0,TAU,24,tone,2.2)
	draw_line(at+Vector2(3,3),at+Vector2(10,10),tone,3.0)
	draw_line(at-Vector2(6,2),at+Vector2(2,-2),tone,2.0)
	draw_line(at-Vector2(2,6),at+Vector2(-2,2),tone,2.0)


func _seal(at: Vector2, value: int, r := 5.0) -> void:
	if value==0:
		draw_arc(at,r,0,TAU,24,Color("90bcc2"),2)
	elif value==1:
		draw_circle(at,r,SEALS[1])
		draw_polyline(PackedVector2Array([at+Vector2(-3,0),at+Vector2(-1,2),at+Vector2(3,-2)]),TEXT,1.6)
	else:
		diamond(at,r+1,SEALS[2])
		draw_rect(Rect2(at-Vector2(1,2),Vector2(2,4)),RUST)
