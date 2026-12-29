extends "res://ui/porcelain.gd"
## 图鉴里的实机演出。只推进演出时钟，不开战、不生成对手数据，也不访问队伍和存档。
signal closed
const FX := preload("res://art/ultimate/ultimate_fx.gd")
const Ultimate := preload("res://battle/ultimate.gd")
const Forms := preload("res://core/forms.gd")
const Roster := preload("res://art/duel/roster.gd")
const Motion := preload("res://ui/motion_set.gd")
const COURT := preload("res://ui/pier.png")
const CONTROLS := Rect2(40,586,1200,112)
const BACK := Rect2(1074,620,143,51)
const PAUSE := Rect2(695,620,186,51)
const REPLAY := Rect2(891,620,171,51)
const FEET := [Vector2(298,464),Vector2(976,427)]
var family:=""
var art:=""
var move:Dictionary
var elapsed:=0.0
var paused:=false
var pointer:=Vector2(-1,-1)
var actor:Texture2D
var rival:Texture2D


func open(id:String) -> bool:
	var info:=Ultimate.info(id)
	if info.is_empty() or not FX.available(id): return false
	family=id
	move=info
	art=Forms.art(id,Forms.count_for(id)-1)
	actor=Roster.texture(art)
	# 陪练使用开局已见的伙伴，不透出其他家族的外形。
	rival=Roster.texture("tide" if id=="ember" else "ember")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_restart()
	return true


func _restart() -> void:
	elapsed=0.0
	paused=false
	set_process(true)
	queue_redraw()


func _pause() -> void:
	if elapsed>=Ultimate.DURATION:
		_restart()
		return
	paused=not paused
	set_process(not paused)
	queue_redraw()


func _process(delta:float) -> void:
	if paused or family.is_empty(): return
	elapsed=minf(elapsed+delta,Ultimate.DURATION)
	if elapsed>=Ultimate.DURATION: set_process(false)
	queue_redraw()


func handle(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key:int=event.keycode if event.keycode else event.physical_keycode
		match key:
			KEY_ESCAPE,KEY_BACKSPACE,KEY_U: closed.emit()
			KEY_R,KEY_ENTER,KEY_KP_ENTER: _restart()
			KEY_SPACE: _pause()
	elif event is InputEventMouse:
		pointer=event.position
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT: closed.emit()
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if BACK.has_point(pointer): closed.emit()
				elif REPLAY.has_point(pointer): _restart()
				elif PAUSE.has_point(pointer) or pointer.y<CONTROLS.position.y: _pause()
		queue_redraw()


func _actor(tex:Texture2D,side:int,p:float) -> Vector2:
	var dims:=tex.get_size()
	var limits:=Vector2(276,244) if side==0 else Vector2(212,192)
	dims=(dims*minf(limits.x/dims.x,limits.y/dims.y)).round()
	var anchor:Vector2=FEET[side]
	var animated:=side==0 and art in Motion.IDS
	var clip:="physical" if move.physical else "special"
	var rise:=0.0
	var tint:=Color.WHITE
	if side==0:
		anchor.x+=79*(smoothstep(.09,.23,p)-smoothstep(.34,.75,p))-19*sin(PI*clampf(p/.19,0,1))
		rise=22*sin(PI*clampf((p-.07)/.43,0,1))
		if animated:
			dims=Vector2(272,218)
			rise=Motion.lift(art,clip,p,elapsed)
	elif move.kind!="support" and p>=FX.HIT:
		var t:=clampf((p-FX.HIT)/.24,0.0,1.0)
		anchor.x+=45*(smoothstep(0,.31,t)-smoothstep(.36,1,t))
		rise=18*4*t*(1-t)
		tint=Color(2.2,1.72,1.3).lerp(Color.WHITE,smoothstep(0,.38,t))
	var foot:=(anchor-Vector2(0,rise)).round()
	var center:=foot-Vector2(0,dims.y*0.5)
	draw_set_transform(anchor,0,Vector2(1,0.15))
	draw_circle(Vector2.ZERO,dims.x*0.39,Color("10345757"))
	if animated:
		Motion.body(self,art,Transform2D(0,foot),clip,p,elapsed)
	else:
		var flip:=side==1 or family.begins_with("ex") or (family.begins_with("bay") or family.begins_with("sky") or (family.length() >= 5 and (family.begins_with("bud") or family.begins_with("sun")))) or family in Roster.WILD
		draw_set_transform(center,0,Vector2(-1 if flip else 1,1))
		draw_texture_rect(tex,Rect2(-dims*0.5,dims),false,tint)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	return center


func _draw() -> void:
	if family.is_empty(): return
	var p:=elapsed/Ultimate.DURATION
	draw_texture_rect(COURT,VIEW,false)
	var source:=_actor(actor,0,p)
	var target:=_actor(rival,1,p)
	FX.paint(self,family,p,0,source,source if move.kind=="support" else target,false)
	# 正常播放时保留整幅特写。暂停或鼠标移到下沿时，把操作栏提到最前。
	var show_controls:=paused or CONTROLS.has_point(pointer)
	if show_controls: FX.cutin(self,family,p,0)
	shell(CONTROLS)
	badge(Rect2(65,609,117,34),"终极技预览",MINT,17,TIDE)
	caption(move.name,Vector2(272,626),fit_px(move.name,163,26,title_face),TEXT,title_face)
	var title:=Forms.title(family,Forms.count_for(family)-1)
	caption(title,Vector2(446,626),fit_px(title,157,19),TIDE)
	caption("%.1f / %.1f 秒"%[elapsed,Ultimate.DURATION],Vector2(595,626),17,SUB)
	bar(Rect2(65,658,599,12),p,SPRING)
	var pause_label:="播放" if p>=1 else ("继续" if paused else "暂停")
	command(PAUSE,"Space",pause_label,false,PAUSE.has_point(pointer))
	command(REPLAY,"R","重播",p>=1,REPLAY.has_point(pointer))
	command(BACK,"Esc","返回",false,BACK.has_point(pointer))
	if not show_controls: FX.cutin(self,family,p,0)
