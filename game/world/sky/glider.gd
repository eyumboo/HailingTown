extends Node2D
## 翼帆挂在人身后，起落只移动图层。相机、交互、伙伴脚印仍取真实脚底。
const RIM := Color("153355")
const SAIL := Color("ffffe4")
const TEAL := Color("38c4bb")
const GOLD := Color("ffbd59")
var phase := 0.0
var lift := 0.0
var heading := Vector2.ZERO


func update_sail(body: Sprite2D,shadow: Polygon2D,dir: Vector2,amount: float,time: float) -> void:
	if amount<=0.0:
		if visible:
			hide()
			body.position.y = -46
			shadow.scale = Vector2.ONE
		return
	phase = time
	lift = amount
	heading = dir
	var rise := roundf(amount*(10+1.5*sin(phase*5)))
	body.position.y = -46-rise
	body.frame_coords.x = 0
	position = Vector2(0,-33-rise)
	shadow.scale = Vector2(1-.44*amount,1-.24*amount)
	show()
	queue_redraw()


func _draw() -> void:
	var bank := heading.x*.092+.018*sin(phase*3)
	for side in [-1,1]:
		draw_set_transform(Vector2.ZERO,bank,Vector2((.22+.78*lift)*side,.72+.28*lift))
		var wing := PackedVector2Array([Vector2(3,3),Vector2(10,-9),Vector2(27,-14),Vector2(50,-10),
			Vector2(43,-3),Vector2(34,-2),Vector2(39,1),Vector2(30,7),Vector2(22,6),Vector2(25,10),
			Vector2(17,13),Vector2(3,3)])
		draw_colored_polygon(wing,SAIL)
		draw_colored_polygon(PackedVector2Array([Vector2(7,0),Vector2(27,-11),Vector2(47,-9),
			Vector2(25,-5),Vector2(15,6)]),TEAL)
		draw_polyline(wing,RIM,2)
		draw_line(Vector2(9,7),Vector2(28,-12),GOLD,2)
		draw_line(Vector2(6,12),Vector2(36,-6),RIM,1)
		draw_rect(Rect2(25,-14,6,6),GOLD)
		draw_rect(Rect2(27,-13,2,2),SAIL)
		for j in 3:
			var u := fposmod(phase*2.7+j*.33,1.)
			var p := Vector2(27+7*j,-6)-heading*Vector2(side,1)*u*30
			draw_circle(p.round(),1.5,Color(SAIL,1-u))
	draw_set_transform_matrix(Transform2D.IDENTITY)
