extends "res://ui/porcelain.gd"
## 海铃杯场馆导览。对手所在组决定比赛场地，浏览其他组只看风景。
signal dismissed
const ART := [preload("res://art/arena/venue_A.png"),preload("res://art/arena/venue_B.png"),preload("res://art/arena/venue_C.png")]
const TITLES:=["钟楼花庭","落日帆船","鲸歌穹顶"]
const DESCS:=["跨海列车经过钟楼时，花庭里就响起开场铃。","灯塔亮起，最后一艘帆船在晚霞里入港。","游铃鲸从玻璃穹顶游过，花铃逐盏亮起。"]
const FULL:=Rect2(64,105,802,451)
const ACCEPT:=Rect2(856,608,362,65)
const LEAVE:=Rect2(65,608,193,65)
var pointer:=Vector2(-1,-1)
var style:=0
var zoomed:=false


static func active(division:int) -> int:
	return clampi(division-1,0,2)


func _ready() -> void:
	super()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter=Control.MOUSE_FILTER_IGNORE


func _rect(i:int) -> Rect2:
	return Rect2(889,105+i*155,330,141)


func handle(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key:Key=event.keycode
		pointer=Vector2(-1,-1)
		match key:
			KEY_LEFT,KEY_UP: style=posmod(style-1,3)
			KEY_RIGHT,KEY_DOWN: style=posmod(style+1,3)
			KEY_1,KEY_2,KEY_3: style=key-KEY_1
			KEY_Z,KEY_SPACE: zoomed=not zoomed
			KEY_ENTER,KEY_KP_ENTER: dismissed.emit()
			KEY_V,KEY_ESCAPE:
				if zoomed: zoomed=false
				else: dismissed.emit()
	elif event is InputEventMouse:
		pointer=event.position
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP: style=posmod(style-1,3)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: style=posmod(style+1,3)
			elif zoomed: zoomed=false
			elif event.button_index==MOUSE_BUTTON_RIGHT: dismissed.emit()
			elif LEAVE.has_point(pointer): zoomed=true
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if ACCEPT.has_point(pointer): dismissed.emit()
				elif FULL.has_point(pointer): zoomed=true
				else:
					for i in 3:
						if _rect(i).has_point(pointer): style=i
	queue_redraw()


func _draw() -> void:
	var tex:Texture2D=ART[style]
	if zoomed:
		draw_texture_rect(tex,VIEW,false)
		return
	var dark:=Color("0a3044")
	draw_rect(VIEW,dark)
	draw_texture_rect(tex,VIEW,false,Color("ffffff23"))
	plaque(Rect2(37,29,1206,553),Color("092738eb"),16)
	caption("海铃杯  ·  场馆导览",Vector2(241,66),31,GOLD,title_face)
	caption("1 – 3  预览      Z  放大      比赛场地随组别切换",Vector2(987,66),18,TEAL)
	draw_rect(FULL.grow(3),GOLD)
	draw_texture_rect(tex,FULL,false)
	for i in 3:
		var rect:=_rect(i)
		var at:=rect.position
		tile(rect,i==style,rect.has_point(pointer),IVORY)
		draw_texture_rect(ART[i],Rect2(at+Vector2(14,23),Vector2(169,95)),false)
		caption(TITLES[i],at+Vector2(252,54),23,DEEP)
		caption(["青铜 · 白银","黄金","大师"][i],at+Vector2(252,92),17,RUST)
	command(LEAVE,"Z","放大",false,LEAVE.has_point(pointer))
	caption(DESCS[style],Vector2(560,640),18,WHITE)
	command(ACCEPT,"Enter","返回报名台",true,ACCEPT.has_point(pointer),20)
