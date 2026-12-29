extends "station_skin.gd"
signal answer(index:int)
signal closed
const Art=preload("res://art/life/sprites.gd")
const BACK=Rect2(1013,349,138,43)
var node:={}
var note:=""
var location:=""
var choices:=[]
var index:=0
var arrow:=0.


func setup(point:Dictionary,z:String)->void:
	node=point
	location=z
	choices=node.options.duplicate()
	if choices.is_empty(): choices.append("告别" if node.done else "继续")
	queue_redraw()


func _box(i:int)->Rect2:
	var w:=minf(324.,840./choices.size())
	return Rect2(741-w*.5*choices.size()+w*i+4,586,w-8,56)


func _process(dt:float)->void:
	arrow+=dt
	queue_redraw()


func handle(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: closed.emit()
			KEY_LEFT,KEY_UP,KEY_A,KEY_W: index=posmod(index-1,choices.size())
			KEY_RIGHT,KEY_DOWN,KEY_D,KEY_S,KEY_TAB: index=posmod(index+1,choices.size())
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: answer.emit(index)
			_:
				if e.keycode>=KEY_1 and e.keycode<KEY_1+choices.size():
					index=e.keycode-KEY_1
					answer.emit(index)
	elif e is InputEventMouse:
		var click:bool=e is InputEventMouseButton and e.pressed
		if click and (e.button_index==MOUSE_BUTTON_RIGHT or BACK.has_point(e.position)):
			closed.emit()
			return
		for i in choices.size():
			if _box(i).has_point(e.position):
				index=i
				if click and e.button_index==MOUSE_BUTTON_LEFT: answer.emit(i)
				return


func _draw()->void:
	if node.is_empty(): return
	draw_rect(VIEW,Color("0718265f"))
	draw_rect(Rect2(0,0,1280,37),Color("081f32f8"))
	draw_rect(Rect2(0,683,1280,37),Color("081f32f8"))
	panel(Rect2(90,326,1100,343),Color("fff5db"),TEAL)
	plaque(Rect2(109,347,189,301),Color("155165"),10)
	for i in 8:
		draw_line(Vector2(119,388+30*i),Vector2(288,388+30*i),Color("246379"),2)
	var fig:=Art.person(node.art)
	var size_px:=fig.get_size()*(232./fig.get_height())
	draw_texture_rect(fig,Rect2(Vector2(203-size_px.x/2.,362+roundf(1.5*sin(arrow*3.))),size_px),false)
	plaque(Rect2(121,592,165,46),INK,6)
	caption(node.speaker,Vector2(203,615),21,PAPER)
	var title:String="重逢   /   "+node.title+"   ·   "+location
	var w:=heavy.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
	diamond(Vector2(340,371),8,BRASS)
	caption(title,Vector2(362+w/2.,370),23,SEA)
	plaque(BACK,BLUE,6)
	caption("Esc   稍后",BACK.get_center(),17,WHITE)
	draw_line(Vector2(328,403),Vector2(1150,403),Color("b9cec2"),2.)
	for i in node.lines.size():
		var s:String=node.lines[i]
		var px:=mini(24,floori(800./maxi(s.length(),1)))
		var width:=regular.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		caption(s,Vector2(341+width*.5,474+(i-(node.lines.size()-1)*.5)*34),px,INK,regular)
	caption(note if note!="" else "已回访" if node.done else "第 %d / %d 段     ·     "%[node.step+1,node.total]+node.hint,Vector2(742,557),18,CORAL if note!="" else SEA)
	for i in choices.size():
		var box:=_box(i)
		var on:=index==i
		panel(box,GOLD if on else WHITE,BRASS if on else SEA,false)
		var s:String=(str(i+1)+"   " if choices.size()>1 else "Enter   ")+choices[i]
		caption(s,box.get_center(),mini(20,floori((box.size.x-17)/s.length())),INK)
