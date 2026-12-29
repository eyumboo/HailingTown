extends Node2D
## 地图只显示装置，旅行层负责交互圈、图标和存档。面板复用同一套像素画。
const Work := preload("res://core/pair_work.gd")
const FRAMES := 8
static var _frames := {}
var site := ""
var complete := false
var seconds := 0.0


func setup(t, zone: String) -> void:
	site = ""
	seconds = 0
	complete = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for key in Work.IDS:
		if Work.SITES[key].zone==zone:
			site=key
			complete=Work.info(t,key).done
			break
	queue_redraw()


func tick(dt: float) -> void:
	if not site: return
	var before := floori(seconds*6)
	seconds = fposmod(seconds+dt,FRAMES/6.)
	if before!=floori(seconds*6): queue_redraw()


func _draw() -> void:
	if site: paint(self,site,Work.SITES[site].at,seconds,complete)


static func paint(c, id: String, feet: Vector2, time: float, done: bool, zoom:=1.) -> void:
	var frame := posmod(floori(time*6),FRAMES)
	var key := "%s_%d_%d"%[id,int(done),frame]
	if not _frames.has(key):
		var image := Brush.new().draw_site(id,done,frame)
		image.resize(image.get_width()*3,image.get_height()*3,Image.INTERPOLATE_NEAREST)
		_frames[key]=ImageTexture.create_from_image(image)
	c.draw_texture_rect(_frames[key],Rect2((feet-Vector2(Brush.ANCHOR)*zoom).round(),Vector2(Brush.SIZE)*zoom),false)


class Brush extends "res://world/field_prop.gd":
	# 与现有野外物件共用调色板和像素笔刷。机关烘焙八个相位，待机和修复后各一组。
	var live := false
	var phase := 0
	var angle := 0.
	var wave := 0

	func draw_site(id: String, done: bool, frame: int) -> Image:
		live=done
		phase=frame
		angle=TAU*frame/FRAMES
		wave=roundi(sin(angle)*2)
		_img=_canvas()
		match id:
			"steam": _kettle()
			"magnetite": _compass()
			"prism": _prism()
			"canopy": _organ()
			"eclipse": _orrery()
			"maple": _mailbox()
			"burrow": _horn()
			"sprout": _nursery()
			"chime": _bells()
			"dew": _fountain()
			"rotor": _mast()
		var object:=_img
		_img=_canvas()
		_oval(0,0,22,5,Color("15304877"))
		_oval(0,0,15,3,Color("13234799"))
		var ink:=_canvas()
		ink.fill(INK)
		var rect:=Rect2i(Vector2i.ZERO,SIZE)
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			_img.blit_rect_mask(ink,object,rect,d)
		_img.blit_rect_mask(object,object,rect,Vector2i.ZERO)
		if live:
			_star(-20+wave,-24-phase*2,2+phase%2,AQUA)
		else:
			_star(19,-33+wave,2+int(phase in [2,3]),GOLD)
		return _img

	func _stud(x: int, y: int, on:=false) -> void:
		_oval(x,y,3,3,INK)
		_oval(x,y,2,2,TEAL if on else AMBER)
		_box(x-1,y-2,3,2,AQUA if on else GOLD)
		_box(x-1,y-2,1,1,CREAM)

	func _rim(x: int, y: int, w: int, col:=AMBER) -> void:
		_box(x-w,y-1,w*2+1,6,BARK)
		_box(x-w,y,w*2+1,3,col)
		_box(x-w+1,y,w*2-2,1,STRAW)
		_box(x-w+3,y,3,2,CREAM)
		_box(x+w-3,y+2,3,1,WOOD)

	func _plinth(w: int) -> void:
		_box(-w,-6,2*w+1,7,SLATE)
		_box(-w+1,-5,2*w-1,2,STEEL)
		_rim(0,-9,w-1)
		for s in [-1,1]: _stud(s*(w-4),-4,live)
		_box(-5,-5,11,2,AQUA if live else INK)

	func _kettle() -> void:
		_stroke(-11,-12,-18,-17,6,SLATE)
		_box(-21,-34,7,19,SLATE)
		_box(-20,-33,2,16,SILVER)
		_rim(-18,-36,6)
		_box(5,-37,7,15,WOOD)
		_box(6,-37,3,11,GOLD)
		_rim(8,-38,6)
		_oval(0,-17,15,14,BARK)
		_oval(0,-19,14,11,RUST)
		_oval(-3,-20,10,9,AMBER)
		_oval(-7,-24,4,2,GOLD)
		_rim(0,-30,11)
		_oval(4,-18,8,8,SLATE)
		_oval(4,-18,6,6,CREAM)
		_stroke(4,-18,8 if live else 0,-21+wave/2,2,CORAL)
		_stud(4,-18,live)
		_plinth(16)
		if live:
			for i in 4:
				var n: int=(phase+i*2)%8
				var x:=8+roundi(sin(n)*4)
				_oval(x,-41-2*n,1+n/2,2+n/3,ICE)
				_box(x-1,-42-2*n,3,2,CREAM)
			_box(-19,-29,3,11,AQUA)

	func _compass() -> void:
		_oval(0,-17,21,17,BARK)
		_oval(0,-19,20,16,AMBER)
		_oval(0,-19,18,14,STRAW)
		_oval(0,-19,16,12,PINE if live else SLATE)
		for i in 12:
			var a:=TAU*i/12.
			_box(roundi(cos(a)*14)-1,roundi(sin(a)*10)-20,2,2,GOLD if i%3==0 else SILVER)
		for i in 3:
			var x:=i*8-8
			var side:= -1 if live and i!=1 else 1
			var dx:=0 if live else roundi(2*sin(angle+i))
			_stroke(x,-19,x-dx,-19-7*side,3,ICE)
			_stroke(x,-19,x+dx,-19+7*side,3,CORAL)
			_box(x-1,-20,3,3,GOLD)
		_plinth(17)
		for i in 6:
			var x: int=(19+i%3*3)*(-1 if i<3 else 1)
			_box(x,-5-i%3*(4 if live else 1),3,3,STEEL)

	func _prism() -> void:
		_oval(0,-5,22,5,OCEAN)
		_oval(0,-7,20,4,AQUA if live else STEEL)
		for i in [-1,1]:
			_stroke(i*10,-7,i*18,-28,6,SLATE)
			_stroke(i*10,-7,i*18,-28,3,GOLD)
			_stud(i*17,-25,live)
			_gem(i*14,-6,5,17,TEAL if live else SLATE,ICE if live else SILVER,CREAM)
		var y:= -12+wave if live else -7
		_gem(0,y,10,31,PURPLE if live else OCEAN,AQUA if live else STEEL,ICE)
		_stroke(-10,y-18,0,y-9,2,ICE)
		_stroke(9,y-18,0,y-9,2,LILAC)
		_stud(0,-6,live)
		if live:
			for i in 4:
				var tone: Color=[ROSE,GOLD,AQUA,LILAC][i]
				_stroke(-3,-31+wave,-26,-49+4*i+wave,2,tone)

	func _organ() -> void:
		for x in [-17,17]: _post(x,-34)
		_rim(0,-36,21)
		for j in 3:
			var x:= (j-1)*10
			var y: int=[-12,-4,-19][j]
			if live: y+=roundi(sin(j*2+angle)*2)
			_box(x-3,-33,7,y+35,PINE)
			_box(x-2,-33,4,y+33,LEAF if live else WOOD)
			_box(x-2,-32,1,y+30,LIME if live else TAN)
			_rim(x,y-3,4)
			_oval(x,y+1,3,1,INK)
		for d in [-1,1]:
			_leaf(d*8,-36,d,5+wave,live)
			if live: _leaf(d*13,-35,-d,10-wave)
		if live:
			for i in 3:
				var x:= (i-1)*11
				_oval(x,-45+wave+i,2,2,ICE)
				_stroke(x+2,-46+wave+i,x+2,-52+wave+i,1,ICE)

	func _orrery() -> void:
		_post(0,-24)
		_oval(0,-24,18,18,AMBER)
		_oval(0,-24,16,16,SLATE)
		_oval(0,-24,13,13,LILAC if live else STEEL)
		_oval(0,-24,12,12,INK)
		_oval(0,-24,9,9,STRAW)
		_oval(0,-24,7,7,CORAL)
		_oval(-1 if live else -6,-25,7,7,PURPLE if live else SLATE)
		for i in 4:
			var a:=PI*.5*i+(angle*.5 if live else .35)
			_stud(roundi(17*cos(a)),roundi(17*sin(a))-24,live)
		if live: _star(1,-24,4+wave,GOLD)
		_plinth(14)

	func _mailbox() -> void:
		_post(0,-20)
		_box(-14,-33,29,21,WINE)
		_box(-13,-32,23,17,CORAL)
		_box(-12,-28,18,2,ROSE)
		_box(-10,-26,21,5,BARK)
		_box(-10,-22,21,1,GOLD)
		for i in 8:
			_box(-17+i,-32-i,35-i*2,2,AMBER if i%2 else RUST)
		_rim(0,-34,17)
		_stroke(15,-18,18,-42 if live else -25,3,WOOD)
		_stud(15,-18,live)
		if live:
			_box(17,-44,8,6,CORAL)
			_box(-8,-25,17,11,CREAM)
			for d in [-1,1]: _stroke(d*8,-25,0,-18,1,AMBER)
			_stud(0,-19)
		for i in [-1,0,1]:
			_stroke(0,-39,8*i+wave,-48+absi(i)*4,4,WINE)
			_stroke(0,-40,8*i+wave,-50+absi(i)*4,2,CORAL if live else TAN)

	func _horn() -> void:
		_post(-6,-24)
		_stroke(-7,-9,13,-9,6,BARK)
		_stroke(12,-9,12,-22,6,AMBER)
		_stroke(-6,-10,12,-10,3,TAN)
		for i in 15:
			_box(-20+i,-26+i/2,2,20-i,AMBER if i%4 else RUST)
		_oval(-19,-17,6,12,GOLD)
		_oval(-20,-17,4,10,WOOD)
		_oval(12,-26,10,10,AMBER)
		_oval(12,-26,8,8,INK)
		_oval(12,-26,5,5,TEAL if live else SLATE)
		_stroke(12,-26,15,-29,2,AQUA if live else SILVER)
		_plinth(17)
		if live:
			for i in 6:
				var x:=i*4-11
				var h:=4+roundi(8*absf(sin(angle+i)))
				_box(x,-34-h,2,h,GOLD)
				_box(x,-34-h,2,2,ICE)
			_gem(16,1,5,12,RUST,AMBER,CREAM)

	func _nursery() -> void:
		for d in [-1,1]: _post(d*18,-19)
		_rim(0,-18,20)
		for i in 3:
			var x:=14*i-14
			_box(x-5,-11,11,12,BARK)
			_box(x-4,-10,7,10,WOOD)
			_rim(x,-12,6,TEAL if live else TAN)
			_oval(x,-12,4,2,BARK)
			var y:= -15 if not live else -32-absi(i-1)*(-7)
			_stroke(x,-12,x+wave,y,3,JADE)
			_stroke(x-1,-14,x+wave-1,y,1,LIME)
			if live:
				for side in [-1,1]: _leaf(x,y+4,side,5+side*wave)
				_oval(x+wave,y-5,5,4,WINE)
				_oval(x+wave,y-6,4,3,ROSE)
				_box(x+wave-1,y-6,3,3,STRAW)
			else: _leaf(x,-15,1 if i%2 else -1,3,false)

	func _bells() -> void:
		for x in [-21,21]: _post(x,-39)
		_rim(0,-41,23)
		for i in 3:
			var x: int=(i-1)*13
			var y: int=[-20,-12,-24][i]
			var dx:=roundi(sin(angle+2*i)*2) if live else 0
			var col: Color=[CREAM,GOLD,AQUA][i] if live else SILVER
			_stroke(x,-38,x+dx,y,2,WOOD)
			_oval(x+dx,y,5,7,SLATE)
			_oval(x+dx,y,4,6,col)
			_box(x+dx-3,y-3,2,5,CREAM)
			_rim(x+dx,y+2,6)
			_oval(x+dx*2,y+7,2,2,col)
		_gem(0,-38,5,12,TEAL if live else SLATE,AQUA if live else STEEL,ICE)

	func _fountain() -> void:
		_post(0,-42)
		for i in [-1,1]:
			_leaf(0,-40,i,8+wave,live)
			var x: int=i*11
			var y:= -28 if i==-1 else -21
			_box(x-7,y,15,-y-7,TEAL)
			_box(x-6,y+1,13,-y-9,ICE)
			if live:
				_box(x-6,y+4,13,-y-12,AQUA)
				_box(x-6,-14,13,6,OCEAN)
			_box(x-5,y+2,2,-y-11,CREAM)
			_rim(x,y,8)
			if live: _oval(x,-39+phase*(1 if i<0 else 2),2,3,AQUA)
		_rim(0,-41,15)
		_stud(0,-40,live)
		_plinth(21)

	func _mast() -> void:
		_post(-4,-43)
		_stroke(-15,-4,-4,-22,4,WOOD)
		_stroke(-4,-20,16,-5,4,WOOD)
		for i in 3:
			var w:= 9-i*2
			_rim(-4 if not live else 11,-11-i*5,w,AMBER if i!=1 else TEAL)
		if live:
			for i in 17:
				_box(1,-46+i,18-i/3+wave,1,CORAL if i%6<4 else CREAM)
		for i in 3:
			var a:=TAU*i/3.+(angle if live else wave*.05)
			var x:=-5+roundi(cos(a)*14)
			var y:=-34+roundi(sin(a)*14)
			_stroke(-5,-34,x,y,5,PINE)
			_stroke(-5,-34,x,y,3,AQUA if live else SILVER)
			_oval(x,y,2,2,STRAW)
		_stud(-5,-34,live)
		_plinth(20)
