extends SceneTree
## 只依赖战斗图集和效果脚本。--public 还要求公共终极入口已接好。
const Bloom := preload("res://ui/bloom_ultimate.gd")
const Tidal := preload("res://ui/deep_sea_tidal.gd")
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
		var aim := src if key=="bud08" else dst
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
			Bloom.paint(self,key,p,side,src,aim,true)
			Bloom.paint(self,key,p,side,src,aim)
			Bloom.cutin(self,key,p,side)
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
	var ready := 0
	var routed := 0
	_check(not Bloom.available("bud") and not Bloom.available("bud13") and not Bloom.available("sky01"),"不占用练习和旧族")
	var preview := Control.new()
	_check(Bloom._hits(preview,"bud06")==3,"无战斗控制器时按基础段数试播")
	preview.free()
	for i in range(1,13):
		var id := "bud%02d"%i
		board.key = id
		_check(Bloom.available(id) and Bloom.available(id+"_2"),id+" 终极入口")
		var spec := Ultimate.info(id)
		if PublicFilms.available(id): routed += 1
		if board.use_public:
			_check(PublicFilms.available(id),id+" 公共路由")
			board.forms.clear()
			for stage in 3:
				var form := Catalog.get_form(id,stage)
				_check(form.get("ready",false) and form.rare==Atlas.texture(id,stage,true) and form.normal==Atlas.texture(id,stage),id+" 珍稀与普通图集对应")
				_check(Performer.title(form,"signature")==Growth.SIGNATURES[id][0] and Performer.title(form,"ultimate")==spec.name,id+" 珍稀用同一招名")
				board.forms.append(form)
		for k in 6:
			var tex := Atlas.texture(id,k%3,k>=3)
			var valid := tex!=null and tex.atlas!=null and tex.region.has_area() and Rect2(Vector2.ZERO,tex.atlas.get_size()).encloses(tex.region)
			if valid: ready += 1
			_check(valid,id+" 立绘 "+str(k))
		for side in 2:
			board.side = side
			board.event = {"side":side,"signature":true,"damage":40,"element":spec.element,
				"hits":1 if side==0 else 2,"ko":side==1}
			var hits: int = spec.get("hits",1)
			if side==1 and i==6: hits = 1
			if side==1 and i==7: hits = 3
			board.runner.event = {"family":id,"ultimate":true,"hits":hits}
			_check(Bloom._hits(board,id)==hits,id+" 战场动态段数")
			var copy := board.event.duplicate()
			for p in FRAMES:
				board.p = p
				var old := board.frames
				board.queue_redraw()
				await process_frame
				if board.frames==old: await process_frame
				_check(board.frames>old and board.event==copy,id+" 无副作用 "+str(p))
	_check(ready==72 and board.frames>=12*2*FRAMES.size(),"全套画面")
	print("BLOOM_FX frames=",board.frames," textures=",ready," public=",routed)
	print("P25_03_FX checks=",checks," errors=",errors)
	quit(1 if errors else 0)
