extends RefCounted
## 站台上等车的两位乘客只属于故事，不占野生精灵名额。
const Roster=preload("res://art/duel/roster.gd")
const Forms=preload("res://core/forms.gd")
const Letters=preload("res://art/story/letters.gd")
const Tray=preload("res://art/story/letters/arms.png")
const Tokens=preload("res://art/story/letters/tokens.png")


static func _guest(c,foot:Vector2,step:int)->void:
	var art:=Roster.texture(Forms.art("ex47",step))
	var size:=Vector2(art.get_size().aspect(),1.)*(39 if step==0 else 55)
	c.draw_set_transform(foot,0,Vector2(1.,.26))
	c.draw_circle(Vector2.ZERO,size.x*.39,Color("44313b75"))
	c.draw_set_transform(foot,0,Vector2(-1 if step==0 else 1,1))
	c.draw_texture_rect(art,Rect2(Vector2(-size.x*.5,-size.y),size),false)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _bun(c,at:Vector2)->void:
	# 图集第一枚整面包在手上，只取上半圆，桌下半圆用同一块旋转采样。
	c.draw_circle(at+Vector2(0,2),11,Color("57342a"))
	for side:int in [1,-1]:
		var rim:=PackedVector2Array([at])
		var uv:=PackedVector2Array([Vector2(276,941)/Tray.get_size()])
		for i in 17:
			var d:=Vector2.from_angle(PI+i*PI/16.)
			rim.append(at+d*10.5*side)
			uv.append((Vector2(276,941)+d*94.)/Tray.get_size())
		c.draw_polygon(rim,PackedColorArray([Color.WHITE]),uv,Tray)


static func platform(c,marks:Dictionary)->void:
	var together:=marks.has("rt_hangar_boss")
	_guest(c,Vector2(574,423),0)
	if together: _guest(c,Vector2(632,423),1)
	var p:=Vector2(603,416) if together else Vector2(591,419)
	c.draw_texture_rect_region(Tokens,Rect2(p-Vector2(12,12),Vector2(24,24)),Letters.REGIONS[Letters.LEAF])
	for dx:int in [-3,3]:
		c.draw_circle(p+Vector2(dx,1),1.5,Color("54322c"))
	if together and marks.has("story_bread"):
		for x:int in [590,616]:
			c.draw_rect(Rect2(x-12,430,24,6),Color("754129"))
			_bun(c,Vector2(x,422))
			c.draw_rect(Rect2(x-12,430,24,2),Color("fdd887"))


static func counter(c,p:Vector2)->void:
	c.draw_rect(Rect2(p+Vector2(-26,-19),Vector2(52,19)),Color("542b24"))
	for y in [-16,-10]:
		for x in range(-24,22,6):
			c.draw_rect(Rect2(p+Vector2(x,y),Vector2(5,5)),Color("a05434") if (x+y)%12==0 else Color("d0884a"))
			c.draw_rect(Rect2(p+Vector2(x,y),Vector2(5,1)),Color("f3b55d"))
	c.draw_rect(Rect2(p+Vector2(-28,-23),Vector2(56,8)),Color("ffcb77"))
	for dx:int in [-12,12]:
		_bun(c,p+Vector2(dx,-28))
	c.draw_rect(Rect2(p+Vector2(-28,-19),Vector2(56,3)),Color("87421f"))
	c.draw_rect(Rect2(p+Vector2(-7,-17),Vector2(14,12)),Color("d1352b"))
	c.draw_rect(Rect2(p+Vector2(-4,-14),Vector2(8,6)),Color("fcec92"))
