extends "res://ui/rare_skin.gd"
## 全收集纪念场景。每颗星与一个家族对应，回看的是已收集到的最高阶段。
signal closed()
const Catalog = preload("res://art/rare/catalog.gd")
const PREV := Rect2(34,642,148,44)
const NEXT := Rect2(194,642,148,44)
const AUTO := Rect2(938,642,154,44)
const BACK := Rect2(1104,642,142,44)
const CENTER := Vector2(640,337)
var collected := {}
var current := 0
var elapsed := 0.0
var age := 0.0
var tour := true
var form := {}


func _ready() -> void:
	super()
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


var order:=Catalog.ORDER.duplicate()


func display(records:Dictionary) -> void:
	order=Catalog.ORDER.filter(func(id):return records.has(id))
	if order.is_empty(): order=Catalog.ORDER.duplicate()
	collected=records.duplicate()
	_set_star(0)


func _set_star(index:int) -> void:
	current=posmod(index,order.size())
	var id:String=order[current]
	form=Catalog.get_form(id,collected.get(id,0))
	age=0
	queue_redraw()


func _process(delta:float) -> void:
	elapsed+=delta
	age+=delta
	if tour and age>=4: _set_star(current+1)
	queue_redraw()


func _point_for(i:int) -> Vector2:
	var a:=TAU*i/order.size()-PI/2
	return (CENTER+Vector2(cos(a)*514,sin(a)*232)).round()


func handle_input(e:InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE,KEY_BACKSPACE: closed.emit()
			KEY_LEFT,KEY_A,KEY_Q: _set_star(current-1)
			KEY_RIGHT,KEY_D,KEY_E: _set_star(current+1)
			KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:
				tour=not tour
				age=0
	elif e is InputEventMouse:
		pointer=e.position
		if not e is InputEventMouseButton or not e.pressed: return
		if e.button_index==MOUSE_BUTTON_RIGHT: closed.emit()
		if e.button_index!=MOUSE_BUTTON_LEFT: return
		if BACK.has_point(pointer): closed.emit()
		elif PREV.has_point(pointer): _set_star(current-1)
		elif NEXT.has_point(pointer): _set_star(current+1)
		elif AUTO.has_point(pointer):
			tour=not tour
			age=0
		else:
			for i in order.size():
				if _point_for(i).distance_to(pointer)<14:
					_set_star(i)
					tour=false
					break


func _draw() -> void:
	_ground()
	if form.is_empty(): return
	var tone:Color=form.accent.lightened(.28)
	var glow:=sin(elapsed*2.4)*.5+.5
	for i in 24:
		draw_circle(CENTER,262-i*8,Color(tone,.011+.001*i))
	for i in 7:
		var angle:=i*TAU/7+elapsed*.06
		var a:=Vector2.from_angle(angle)
		draw_colored_polygon(PackedVector2Array([CENTER,CENTER+a*214,CENTER+(a+a.orthogonal()*.16)*210]),Color(tone,.055))
	for i in 78:
		var t:=fposmod(i*.389+elapsed*.085,1)
		var p:=Vector2(68+i*467%1144,567-466*t)
		var opacity:=sin(t*PI)
		if i%9==0: star(p,5*opacity,Color(tone,opacity))
		else: draw_circle(p,1+i%2,Color(MINT,.55*opacity))
	for i in order.size():
		var p:=_point_for(i)
		var active:=i==current
		var hot:=p.distance_to(pointer)<14
		var wave:=(1.0+sin(elapsed*2.2+i*.66))*.5
		draw_line(p,_point_for(i+1),Color(EDGE,.68),1.5,true)
		draw_circle(p,12+4*wave,Color(GOLD if active else MINT,.25 if hot or active else .07))
		if active:
			draw_line(CENTER,p,Color(tone,.55),1.5,true)
			draw_arc(p,16+glow*4,0,TAU,32,Color(GOLD,.9),1.6,true)
		star(p,13 if active or hot else 4+wave*4,GOLD if active else (FOAM if hot else MINT))
		draw_circle(p,2,BRIGHT)
	_picture(form.rare,Rect2(404,163,472,312))
	_line_text("%s  ·  %s"%[form.name,form.title],Rect2(370,482,540,45),30,BRIGHT,title_face)
	_line_text("%02d   /   %d"%[current+1,order.size()],Rect2(548,124,184,32),19,MINT)
	_pearl(Vector2(46,36))
	_line_text("海铃镇    /    珍稀收藏纪念",Rect2(87,8,330,54),21,LIGHT,null,false)
	_line_text("群 星 共 鸣",Rect2(410,7,460,55),34,GOLD.lerp(MINT,glow),title_face)
	_line_text("%d 族  ·  %s"%[order.size(),"已全部相遇" if order.size()==Catalog.ORDER.size() else "一路相伴"],Rect2(949,13,300,47),21,BRIGHT)
	_line_text(form.story,Rect2(94,588,1092,33),19,GLASS,regular)
	_button(PREV,"Q","上一族")
	_button(NEXT,"E","下一族")
	_button(AUTO,"空格","暂停" if tour else "连播",tour)
	_button(BACK,"Esc","返回")
	_line_text("点亮星辰，重温每一次相遇",Rect2(385,642,510,44),17,LIGHT)
