extends RefCounted
## 《漂流信》《一张叶子票》共用镜头。角色全身帧以脚底为轴，道具可直接附在手或嘴上。
const Art := preload("res://art/life/sprites.gd")
const SCREEN := Rect2(0,0,1280,720)
const FEET := Vector2(.5,1.)
const CENTER := Vector2(.5,.5)
var tex: Dictionary[String, Texture2D] = {}
var c
var cam := Transform2D.IDENTITY
var light: GradientTexture2D
var shade: GradientTexture2D


func _init(dir: String, files: Array) -> void:
	for file: String in files:
		tex[file]=Art._sheet("res://art/story/"+dir+"/"+file+".png")
	light=_ramp(false)
	shade=_ramp(true)


func _ramp(edge: bool) -> GradientTexture2D:
	var g:=GradientTexture2D.new()
	g.width=256
	g.height=256
	g.gradient=Gradient.new()
	g.gradient.offsets=PackedFloat32Array([0.,.28,.57,.78,1.])
	var opacity:=[0.,0.,.05,.18,.52] if edge else [1.,.54,.17,.04,0.]
	var colors:=PackedColorArray()
	for a: float in opacity: colors.append(Color(1,1,1,a))
	g.gradient.colors=colors
	g.fill=GradientTexture2D.FILL_RADIAL
	g.fill_from=CENTER
	g.fill_to=Vector2(1.,1. if edge else .5)
	return g


func view(focus:=Vector2.ZERO, zoom:=1., screen_point:=Vector2.ZERO) -> void:
	cam=Transform2D(0.,Vector2.ONE*zoom,0.,screen_point-focus*zoom)
	c.draw_set_transform_matrix(cam)


func finish(color: Color) -> void:
	view()
	c.draw_texture_rect(shade,SCREEN,false,color)
	c=null


func pose(key: String, region: Rect2, pos: Vector2, h: float, angle:=0., anchor:=FEET,
		scale:=Vector2.ONE, tint:=Color.WHITE) -> Transform2D:
	var size:=Vector2(h*region.size.aspect(),h)
	var local:=Transform2D(angle,scale,0.,pos)
	c.draw_set_transform_matrix(cam*local)
	c.draw_texture_rect_region(tex[key],Rect2(-anchor*size,size),region,tint)
	c.draw_set_transform_matrix(cam)
	# 由原图像素直接求出动作帧上的接触点（世界坐标）。
	return local*Transform2D(0.,size,0.,-anchor*size)


func lit(p: Vector2, size: Vector2, color: Color) -> void:
	c.draw_texture_rect(light,Rect2(p-size*.5,size),false,color)


func ground(p: Vector2, radius: float, alpha:=.66, tint:=Color("29192f")) -> void:
	lit(p,Vector2(radius*2.65,radius*.46),Color(tint,alpha))
	lit(p,Vector2(radius*1.6,radius*.16),Color(tint,alpha*.76))


func glint(p: Vector2, r: float, tint: Color) -> void:
	if r<.72: return
	p=p.round()
	lit(p,Vector2.ONE*r*4.,Color(tint,.52*tint.a))
	c.draw_rect(Rect2(p-Vector2(1,r),Vector2(2,2*r)),tint)
	c.draw_rect(Rect2(p-Vector2(.8*r,1),Vector2(1.6*r,2)),tint)
	c.draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),Color(Color.WHITE,tint.a))


func beat(t: float, at: float, width: float) -> float:
	return 1.-smoothstep(0.,width,absf(t-at))


func strip(points: PackedVector2Array, color: Color) -> void:
	c.draw_colored_polygon(points,color)
