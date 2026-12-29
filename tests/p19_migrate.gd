extends SceneTree
## 独立进程分别以 0.2.11 --write、0.2.18 --upgrade 和 0.2.18 --read 执行。
const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
var checks:=0
var errors:=0
var path:=""


func _check(ok:bool, name:String) -> void:
	checks+=1
	if ok: return
	printerr("FAIL "+name)
	errors+=1


func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or not args[1].is_valid_int() or args[0] not in ["--write","--upgrade","--read"]:
		quit(2)
		return
	path="user://hunt-migration-"+args[1]+".json"
	var j=Journey.new()
	j.file_path=path
	if args[0]=="--write": _old(j)
	else: _current(j,args[0]=="--upgrade")
	print("P19_MIGRATE ",args[0]," checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _old(j) -> void:
	_check(j.VERSION==13 and not FileAccess.file_exists(path),"使用 V13 程序创建新样本")
	if errors: return
	j.hero="c2"
	j.coins=993
	j.bag.net=6
	j.party[0].nickname="白桦"
	j.marks.isle_boss=true
	j.travel_to("forest")
	j.feet=Vector2(906,372)
	j.cooldowns.ex26=4.25
	for id in Species.WILD:
		var unit:=Species.make(id)
		Growth.ensure(unit)
		Growth.award(unit,125)
		unit.favorite=true
		unit.loan=false
		if j.party.size()<6: j.party.append(unit)
		else: j.storage.append(unit)
	_check(j.save_preset(1) and j.save(),"写入 58 族原件")
	var file:=FileAccess.open(path+".expected",FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string(path))
	file.close()


func _current(j,upgrade:bool) -> void:
	j.restore(path)
	_check(j.loaded and j.VERSION==17 and j.error=="","读取成功")
	if errors: return
	_check(j.zone=="forest" and j.hero=="c2" and j.feet==Vector2(906,372) and j.cooldowns.ex26==4.25,"地图与冷却")
	_check(j.coins==993 and j.bag.net==6 and j.marks.isle_boss and j.party[0].nickname=="白桦","货币道具与任务")
	_check(j.presets[1].size()==6 and j.party[1].loan and j.party[0].loan,"借用身份与阵容")
	_check(j.storage.size()==54 and j.storage.all(func(u):return u.favorite and not u.get("rare",false)),"旧个体保持普通")
	var original:=FileAccess.get_file_as_string(path+".expected")
	if upgrade:
		_check(j.hunt.target=="" and j.hunt.caught.is_empty() and j.hunt.event.is_empty(),"旧进度无赠送")
		_check(j.save(),"第一次保存")
		var converted:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(converted.version==17 and converted.has("hunt") and converted.cooldowns.size()==43,"V17 保留寻踪数据")
		converted.erase("hunt")
		for z in j.ZONES.slice(20):
			_check(converted.cooldowns.get(z)=={} and not converted.positions.has(z) and not converted.marks.has("visit_"+z),"新区无进度 "+z)
			converted.cooldowns.erase(z)
		converted.version=13
		var previous:Dictionary=JSON.parse_string(original)
		for key in previous: _check(converted.get(key)==previous[key],"保留原字段 "+key)
		j.hunt.select("ex26")
		j.hunt.progress.ex26=12
		j.hunt.start_event("ex26")
		_check(j.save(),"保存事件")
	else:
		_check(j.hunt.target=="ex26" and j.hunt.rate("ex26")==10 and j.hunt.is_event("forest","ex26"),"再次启动")
	_check(FileAccess.get_file_as_string(path+".p18.bak")==original,"原件逐字一致")
