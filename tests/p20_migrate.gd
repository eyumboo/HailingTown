extends SceneTree
## 分别由 0.2.12 Windows 程序 --write、0.2.18 --upgrade 和 0.2.18 --read 启动。
var errors:=0
var checks:=0


func _check(ok:bool,item:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL "+item)


func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or not args[1].is_valid_int() or args[0] not in ["--write","--upgrade","--read"]:
		quit(2)
		return
	var path:="user://hailing-bay-migrate-"+args[1]+".json"
	var j=load("res://core/journey.gd").new()
	j.file_path=path
	if args[0]=="--write":
		_check(j.VERSION==14 and not FileAccess.file_exists(path),"独立 V14 样本")
		if not errors:
			j.hero="c2"
			j.marks.rt_hangar_boss=true
			j.party[0].nickname="枫叶"
			j.coins=908
			j.travel_to("forest")
			j.feet=Vector2(906,372)
			j.cooldowns.ex26=4.25
			j.bag.net=11
			for id in j.Species.WILD:
				var u:Dictionary=j.Species.make(id)
				u.rare=true
				u.loan=false
				u.stage=0
				j.Growth.ensure(u)
				j.storage.append(u)
			j.hunt.select("ex26")
			j.hunt.progress.ex26=13
			j.hunt.start_event("ex26")
			_check(j.save_preset(0) and j.save(),"旧档写入")
			var back:=FileAccess.open(path+".snapshot",FileAccess.WRITE)
			back.store_string(FileAccess.get_file_as_string(path))
			back.close()
	else:
		j.restore(path)
		_check(j.loaded and j.VERSION==17 and j.error=="","V17 恢复")
		if not errors:
			_check(j.hero=="c2" and j.party[0].nickname=="枫叶" and j.coins==908 and j.bag.net==16,"人物和道具")
			_check(j.marks.has("rt_hangar_boss") and j.storage.size()==58 and j.hunt.caught.size()==58 and j.hunt.title()=="群星共鸣","航线与旧收藏里程碑")
			_check(j.hunt.target=="ex26" and j.hunt.progress.ex26==13 and j.hunt.is_event("forest","ex26"),"寻踪和异动")
			_check(j.presets[0].size()==2 and j.party[1].loan,"借用和队伍预设")
			_check(not j.marks.has("bay_portal") and not j.marks.has("bay_boss"),"未经挑战不自动定位星门")
			for z in j.ZONES.slice(27):
				_check(not j.positions.has(z) and not j.marks.has("visit_"+z),"跨版未到访 "+z)
			for unit in j.storage:
				_check(unit.rare and unit.favorite and unit.locked and not unit.has("captured"),"旧珍稀 "+unit.id)
			if args[0]=="--upgrade":
				_check(j.zone=="forest" and j.feet==Vector2(906,372) and j.cooldowns.ex26==4.25,"旧地图落点与冷却")
				j.travel_to("port")
				j.feet=Vector2(282,449)
				j.tide_phase=2
				j.tide_left=14.75
				_check(j.save(),"跨区保存")
				var converted: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
				_check(converted.version==17 and converted.cooldowns.size()==43,"升级到 43 区")
				for z in j.ZONES.slice(27): _check(converted.cooldowns.get(z)=={},"新冷却为空 "+z)
			else:
				_check(j.zone=="port" and j.feet==Vector2(282,449) and j.positions.forest==Vector2(906,372),"两岸探索位置")
				_check(j.tide_phase==2 and j.tide_left==14.75,"潮汐时间")
			_check(FileAccess.get_file_as_string(path+".p19.bak")==FileAccess.get_file_as_string(path+".snapshot"),"原件字节完全保留")
	print("P20_MIGRATE ",args[0]," checks=",checks," errors=",errors)
	quit(1 if errors else 0)
