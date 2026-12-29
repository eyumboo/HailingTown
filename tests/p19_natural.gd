extends SceneTree
## 不启动事件、不登记寻踪，寻找一次自然判定为珍稀的开局，通过真实战斗验证逃跑和击倒。
const Journey=preload("res://core/journey.gd")
var path:="user://hunt-natural-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
var ui
var checks:=0
var errors:=0


func _initialize() -> void:
	root.set_meta("journey_file",path)
	root.set_meta("audio_file","")
	_run.call_deferred()


func _check(ok:bool,why:String) -> void:
	checks+=1
	if ok:return
	push_error(why)
	errors+=1


func _tap(key:int) -> void:
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=key
	ui._input(e)


func _turn() -> void:
	for i in 300:
		if ui.duel.intro_left<=0 and ui.duel.runner.phase in ["choice","result"]: return
		ui.duel._process(.09)
	_check(false,"等待行动超时")


func _contact() -> void:
	ui.explorer.player.position=ui.explorer.town.positions.ember
	ui.grace=0
	ui._process(.01)
	_check(ui.duel!=null,"真实接触")
	if ui.duel==null: return
	ui.duel.set_process(false)
	_check(ui.duel.state.teams[1][0].get("rare",false),"野战显示珍稀")
	_turn()


func _run() -> void:
	# 选择可复现的野生出生种子。没有直接注入个体、掉率或战果。
	seed(19125)
	var j:=Journey.new()
	var sample:=0
	for n in range(1,5001):
		var h:=Journey.Hunt.new()
		h._seed=n
		if h.is_rare("meadow","ember"):
			sample=n
			break
	j.hunt._seed=sample
	j.file_path=path
	j.lead(1)
	Journey.Growth.award(j.party[0],100000)
	Journey.Growth.auto_spend(j.party[0])
	j.collect_evolutions()
	j.heal()
	_check(sample>0 and j.hunt._live.is_empty() and j.hunt.rate("ember")==1 and j.save(),"首登前未生成")
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_tap(KEY_ENTER)
	_tap(KEY_G)
	var trip=ui.journey
	_check(trip.hunt.event.is_empty() and trip.hunt.target.is_empty() and trip.hunt._live.get("meadow/ember",false),"自然判定")
	var initial:int=trip.hunt.left
	_contact()
	if ui.duel!=null:
		_tap(KEY_F)
		_turn()
		_check(ui.duel.state.outcome=="escaped","正常逃跑")
		_tap(KEY_ENTER)
		_check(trip.hunt.left==initial and trip.cooldowns.has("ember"),"逃跑不刷计数")
		_tap(KEY_G)
		_tap(KEY_G)
		_check(trip.hunt.is_rare("meadow","ember"),"回镇后仍为同一只")
		var reloaded:=Journey.new()
		reloaded.restore(path)
		_check(reloaded.loaded and reloaded.hunt.is_rare("meadow","ember"),"读档身份稳定")
		_contact()
		if ui.duel!=null:
			for i in 6:
				if ui.duel.state.outcome=="won": break
				_tap(KEY_1)
				_turn()
			_check(ui.duel.state.outcome=="won" and ui.duel.state.teams[1][0].hp==0,"能由真实伤害击倒")
			_check(trip.hunt.caught.is_empty() and trip.hunt.seen.has("ember"),"只见未获")
			_check(trip.hunt.left==initial-1 and not trip.hunt._live.has("meadow/ember") and trip.cooldowns.has("ember"),"击败移除且只计一次")
			_tap(KEY_ENTER)
			_check(not ui.explorer.town.is_present("ember"),"回到原地图无该个体")
	print("P19_NATURAL checks=",checks," errors=",errors," seed=",sample)
	quit(1 if errors else 0)
