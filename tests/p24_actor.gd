extends SceneTree
## 用法见 协作/0216-动作.md。使用内存中的演示队伍，覆盖动画、正式协作面板与旧地图能力点，不读写旅行档。
const Actor := preload("res://art/life/pair_actor.gd")
const Catalog := preload("res://art/rare/catalog.gd")
const Forms := preload("res://core/forms.gd")
const Work := preload("res://core/pair_work.gd")
const Field := preload("res://core/field_power.gd")
const Species := preload("res://battle/species.gd")
const TIMES := [0.0,.21,.353,.48,.55,.64,.69,.79,.9,1.04,1.17,1.3,1.44,1.55,.9]
const MOVES := ["水","火","无","雷","冰","光","木","风","暗","土","maple","burrow","sprout","chime","dew","rotor"]
var errors:=0
var checks:=0
var output:=""
var shots:=0


class Board extends Node2D:
	var painter:=Actor.new()
	var clock:=0.0
	var slot:=0
	var stamps:=0
	var faults:=0
	var bg:Texture2D=preload("res://art/sky_world/cloudfield.png")
	func _draw() -> void:
		draw_rect(Rect2(0,0,1280,720),Actor.INK)
		for i in MOVES.size():
			var move:String=MOVES[i]
			var id:String=Work.EXAMPLE.get(move,Actor.UNIQUE.get(move,""))
			var stage:=mini(slot%3,Forms.count_for(id)-1)
			var unit:={"id":id,"stage":stage,"rare":slot>=3,"art":"stale","ep":7}
			var before:=unit.duplicate()
			var flip:=slot>=3
			var origin:=Vector2(320*(i%4),180*(i/4))
			var feet:=origin+Vector2(225 if flip else 95,150)
			draw_texture_rect_region(bg,Rect2(origin+Vector2(1,1),Vector2(318,178)),Rect2(472,408,318,178))
			painter.draw(self,unit,move,feet,clock,1.64,flip)
			if 0<clock and clock<Actor.DURATION:
				if painter._move!=move or painter._canvas!=null or not painter._pose.is_finite(): faults+=1
				if painter._stage!=stage or painter._id!=id or painter._rare!=flip: faults+=1
				if not is_equal_approx(painter._time,clock) or (painter._base.x.x<0)!=flip: faults+=1
			if unit!=before: faults+=1
			draw_rect(Rect2(origin+Vector2(1,1),Vector2(3,3)),Actor.MINT)
			stamps+=1


class FieldBoard extends Node2D:
	# 游戏由 Journey.field_cast 持有伙伴。测试也须在整帧提交前保留画面里的所有贴图。
	var casts: Array=[]
	var count:=0
	var faults:=0
	var bg:Texture2D=preload("res://art/sky_world/cloudfield.png")
	func _draw() -> void:
		count=0
		casts.clear()
		draw_rect(Rect2(0,0,1280,720),Actor.INK)
		for zone in Field.POINTS:
			for site in Field.POINTS[zone]:
				var kind:=Field.element(zone,site)
				var origin:=Vector2(256*(count%5),180*(count/5))
				var flip:=count>=10
				var at:=origin+Vector2(103 if flip else 153,119)
				var feet:=at+Vector2(-20 if flip else 20,0)
				draw_texture_rect_region(bg,Rect2(origin+Vector2(1,1),Vector2(254,178)),Rect2(472,408,254,178))
				var key:="rt_%s_%s"%[zone,site]
				var unit:={"id":Work.EXAMPLE[kind],"rare":flip,"stage":1}
				var cast:={"key":key,"start":0.,"helper":unit}
				var trip:={"zone":zone,"party":[unit],"marks":{key:true},"feet":feet,"field_cast":cast}
				var sites:={}
				for entry in Field.POINTS[zone]: sites[entry]=at if site==entry else null
				Field.draw(self,trip,sites,.96)
				casts.append(cast)
				var actor:Actor=cast.get("actor")
				if not actor or actor._move!=kind or actor._rare!=flip: faults+=1
				elif actor._base*Actor.TARGET!=at-Vector2(0,14) or (actor._base.x.x<0)!=flip: faults+=1
				count+=1


func _initialize() -> void:
	if "--shots" in OS.get_cmdline_user_args():
		if DisplayServer.get_name()=="headless":
			quit(2)
			return
		output=ProjectSettings.globalize_path("user://actor/")
		DirAccess.make_dir_recursive_absolute(output)
		print("FRAMES ",output)
	_run.call_deferred()


func _check(ok: bool,label: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=15: printerr("FAIL ",label)


func _catalog() -> void:
	var actor:=Actor.new()
	var count:=0
	for id: String in Catalog.ORDER:
		for stage in Forms.count_for(id):
			var doc:=Catalog.get_form(id,stage)
			for rare in [false,true]:
				var unit:={"id":id,"stage":stage,"rare":rare,"art":"stale"}
				var label:="%s/%d/%s"%[id,stage,rare]
				_check(actor._select(unit),label)
				var tex:AtlasTexture=doc.rare if rare else doc.normal
				var actual:=actor._tex as AtlasTexture
				_check(actual.atlas==tex.atlas and actual.region==tex.region,label+" 裁框")
				_check(actor._size.x<=72 and actor._size.y<=50 and actor._size.x>0 and actor._size.y>0,label+" 大小")
				if rare:
					_check(actor._eye==doc.eye and actor._left==doc.left,label+" 珍稀朝向")
				actor._time=.38
				actor._move=Species.DATA[id][1]
				actor._locate()
				_check(actor._nose.x>0 and actor._nose.is_finite(),label+" 出手方向")
				count+=1
	_check(Catalog.ORDER.size()==120 and count==688,"全图集 344 阶 × 2")
	_check(not actor._select({"id":"missing"}),"跳过无效 ID")
	var order:=[]
	for key: String in Work.IDS:
		var roles:Array=Work.SITES[key].roles
		if roles.size()==2:
			for role in roles:
				_check(role in Actor.ELEMENTS and Species.DATA[Work.EXAMPLE[role]][1]==role,key+" 属性")
				order.append(role)
		else:
			_check(roles==[Actor.UNIQUE[key]],key+" 对应家族")
			order.append(key)
	_check(order==MOVES,"04 的 11 处机关、16 个动作")


func _sample(board: Board,label:String) -> int:
	board.queue_redraw()
	await process_frame
	await process_frame
	if output.is_empty(): return 0
	await RenderingServer.frame_post_draw
	var pixels:=root.get_texture().get_image()
	_check(pixels.get_size()==Vector2i(1280,720),label+" 尺寸")
	for i in MOVES.size():
		_check(pixels.get_pixel(320*(i%4)+2,180*(i/4)+2).is_equal_approx(Actor.MINT),label+" 绘制变换归位")
	if not label.is_empty():
		_check(pixels.save_png(output+label+".png")==OK,label+" 截图")
		shots+=1
	return hash(pixels.get_data())


func _panels() -> void:
	# 只读接入 04 的正式面板，以内存中的极小队伍检查时长、落点与实际接力顺序。
	var view:=preload("res://ui/pair_panel.gd").new()
	root.add_child(view)
	view.set_process(false)
	_check(view.ACTION_SECONDS==Actor.DURATION,"面板动作时长")
	for key: String in Work.IDS:
		var row:Dictionary=Work.SITES[key]
		var trip:=preload("res://core/journey.gd").new()
		trip.zone=row.zone
		trip.party.clear()
		for role in row.roles:
			var id:=Work.family(role)
			trip.party.append({"id":id,"stage":Forms.count_for(id)-1,"level":30,"rare":role in ["火","光","暗","sky11","bay08"]})
		var crew:=trip.party.duplicate(true)
		view.setup(trip,key)
		_check(-1 not in view.slots and not view.finished and view.scene!=null,key+" 伙伴与场景")
		# 用真实首通触发施放，回访只展示修复后的装置。
		for n in 48:
			if view.board.solved(): break
			view._press(view.board.suggestion())
		view._accept()
		_check(view.finished and view.cast==0. and not view.message.is_empty() and trip.marks.has("pair_done_"+key),key+" 首通演出")
		var before:=[crew,trip.marks.duplicate(true)]
		for i in view.slots.size():
			var role:String=row.roles[i]
			var kind:=role if role in Actor.ELEMENTS else key
			var t:=1.075 if key in ["maple","sprout","burrow"] else .79
			view.cast=Actor.DURATION*i+t
			view.seconds=view.cast
			view.queue_redraw()
			await process_frame
			await process_frame
			var actor:Actor=view.actors[i]
			_check(actor._move==kind and is_equal_approx(actor._time,t),key+" 施放 "+kind)
			_check(actor._base*Actor.TARGET==view.CENTER+Vector2(68 if row.roles.size()==1 else 0,-38),key+" 作用点对齐")
			if not output.is_empty():
				await RenderingServer.frame_post_draw
				var pixels:=root.get_texture().get_image()
				_check(pixels.save_png(output+"panel_%s_%d.png"%[key,i])==OK,key+" 面板截图")
				shots+=1
		_check([trip.party,trip.marks]==before,key+" 无队伍写入")
	view.free()


func _run() -> void:
	_catalog()
	var board:=Board.new()
	board.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(board)
	for slot in 6:
		board.slot=slot
		var signatures:={}
		for t:float in TIMES:
			var label:=""
			if t in [.48,.69,.9,1.17] and not signatures.has(t) or (slot==0 and t in [.21,1.44]):
				label="slot%d_%03d"%[slot,roundi(t*100)]
			var old_stamps:=board.stamps
			board.clock=t
			var result:=await _sample(board,label)
			_check(board.stamps>=old_stamps+16,"16 种动作取帧 "+str(t))
			if signatures.has(t): _check(signatures[t]==result,"任意顺序重播同帧")
			if not output.is_empty() and t>0 and t<Actor.DURATION:
				_check(signatures[0.0]!=result,"出场、施放、收回可见 "+str(t))
			signatures[t]=result
		_check(signatures[0.0]==signatures[Actor.DURATION],"出入场边界不残留")
	_check(board.faults==0,"连续换伙伴、方向、时间及唯读状态")
	var total:=board.stamps
	board.free()
	await _panels()
	var field:=FieldBoard.new()
	root.add_child(field)
	await process_frame
	await process_frame
	_check(field.count==20 and field.faults==0 and Field.DURATION==Actor.DURATION,"旧 20 点方向与落点")
	if not output.is_empty():
		await RenderingServer.frame_post_draw
		var pixels:=root.get_texture().get_image()
		for cast in field.casts:
			var actor:Actor=cast.actor
			var center:=Vector2i(actor._base*actor._pose.origin)
			var whites:=0
			for dx in range(-12,13,3):
				for dy in range(-12,13,3):
					if pixels.get_pixelv(center+Vector2i(dx,dy))==Color.WHITE: whites+=1
			_check(whites<70,cast.key+" 渲染期保留贴图")
		_check(pixels.save_png(output+"field.png")==OK,"旧能力点实际调用")
		shots+=1
	field.free()
	print("P24_ACTOR checks=",checks," errors=",errors," draws=",total," shots=",shots)
	quit(1 if errors else 0)
