extends SceneTree
## --public 检查公共分流与珍稀展演。--require-art 强制检查全部 108 个外观。
const Amber := preload("res://ui/amber_ultimate.gd")
const Tidal := preload("res://ui/deep_sea_tidal.gd")
const Forms := preload("res://core/forms.gd")
const Atlas := preload("res://art/tidal/atlas.gd")
const Catalog := preload("res://art/rare/catalog.gd")
const Performer := preload("res://art/rare/performance.gd")
const Growth := preload("res://battle/growth.gd")
const Ultimate := preload("res://battle/ultimate.gd")
const PublicFilms := preload("res://art/ultimate/ultimate_fx.gd")
const FRAMES := [0.,.056,.081,.114,.185,.248,.315,.419,.42,.453,.51,.55,.579,.58,.625,.64,.67,.702,.756,.84,.942,.99,1.]
var checks := 0
var errors := 0


class Board:
	extends Control
	var key := ""
	var side := 0
	var p := 0.
	var use_public := false
	var event := {}
	var runner := {"event":{}}
	var forms := []
	var frames := 0

	func _draw() -> void:
		if key.is_empty(): return
		var src := Vector2(248,432) if side==0 else Vector2(1010,237)
		var dst := Vector2(1010,237) if side==0 else Vector2(248,432)
		var aim := src if key=="sun07" else dst
		Tidal.paint(self,key,event,p,src,dst)
		var blocked := event.duplicate()
		blocked.damage = 0
		Tidal.paint(self,key,blocked,p,src,dst)
		if use_public:
			PublicFilms.paint(self,key,p,side,src,aim,true)
			PublicFilms.paint(self,key,p,side,src,aim)
			PublicFilms.cutin(self,key,p,side)
			var action := "ultimate" if side else "signature"
			for form in forms:
				Performer.draw(self,Rect2(0,0,896,504),form,action,p*Performer.duration(action))
		else:
			Amber.paint(self,key,p,side,src,aim,true)
			Amber.paint(self,key,p,side,src,aim)
			Amber.cutin(self,key,p,side)
		frames += 1


func _check(ok: bool, why: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors < 16: printerr("FAIL ",why)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var board := Board.new()
	board.size = Vector2(1280,720)
	board.use_public = "--public" in OS.get_cmdline_user_args()
	root.add_child(board)
	var require_art := "--require-art" in OS.get_cmdline_user_args()
	var ready := 0
	var routed := 0
	_check(not Amber.available("bud") and not Amber.available("sun21") and not Amber.available("sky01"),"不占用练习和旧族")
	var preview := Control.new()
	_check(Amber._event(preview,"sun09").hits==3,"无战斗控制器时按基础段数试播")
	preview.free()
	for i in range(1,21):
		var id := "sun%02d"%i
		board.key = id
		var n := Forms.count_for(id)
		_check(Amber.available(id) and Amber.available(Forms.art(id,0)) and Amber.available(Forms.art(id,n-1)),id+" 终极入口")
		var spec := Ultimate.info(id)
		if PublicFilms.available(id): routed += 1
		if board.use_public:
			_check(PublicFilms.available(id),id+" 公共路由")
			board.forms.clear()
			for stage in n:
				if not require_art and not Atlas.texture(id,stage): continue
				var form := Catalog.get_form(id,stage)
				_check(form.get("ready",false) and form.rare==Atlas.texture(id,stage,true) and form.normal==Atlas.texture(id,stage),id+" 珍稀与普通图集对应")
				_check(Performer.title(form,"signature")==Growth.SIGNATURES[id][0] and Performer.title(form,"ultimate")==spec.name,id+" 珍稀用同一招名")
				board.forms.append(form)
		for k in 2*n:
			var tex := Atlas.texture(id,k%n,k>=n)
			var valid := tex!=null and tex.atlas!=null and tex.region.has_area() and Rect2(Vector2.ZERO,tex.atlas.get_size()).encloses(tex.region)
			if valid: ready += 1
			if require_art or tex: _check(valid,id+" 立绘 "+str(k))
		for side in 2:
			board.side = side
			board.event = {"side":side,"signature":true,"damage":40,"element":spec.element,
				"hits":1 if side==0 else 2,"ko":side==1}
			var hits: int = spec.get("hits",1)
			if side==1 and i==9: hits = 5
			board.event.cue = "星曜·追风" if i==18 else "蓝签"
			board.event.hits = {2:2,4:3,9:4,11:3,12:2,16:2,17:2,18:2,19:2}.get(i,1)
			board.runner.event = {"family":id,"ultimate":true,"hits":hits,"rare":side==1,
				"form_stage":0 if side==0 else n-1,"cue":"红签" if side==1 else "蓝签"}
			_check(Amber._event(board,id).get("hits",1)==hits,id+" 战场动态段数")
			var copy := board.event.duplicate()
			var old_event: Dictionary = board.runner.event.duplicate()
			for p in FRAMES:
				board.p = p
				var old := board.frames
				board.queue_redraw()
				await process_frame
				if board.frames==old: await process_frame
				_check(board.frames>old and board.event==copy and board.runner.event==old_event,id+" 无副作用 "+str(p))
	_check((ready==108 or not require_art) and board.frames>=20*2*FRAMES.size(),"全套画面")
	print("AMBER_FX frames=",board.frames," textures=",ready," public=",routed)
	print("P26_03_FX checks=",checks," errors=",errors)
	quit(1 if errors else 0)
