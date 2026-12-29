extends SceneTree
## 可选跨版本直升。--read 核验旧的 V1–12 流程，--read-all 追加直至上一版。
const ARCHIVES := [3,4,5,6,9,10,11,12,13,14,15,16,18,19,20,25]
var base := ""
var checks := 0
var errors := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()<2 or not args[1].is_valid_int():
		quit(2)
		return
	base = "user://p17-04-legacy-"+args[1]+"-v"
	var script = load("res://core/journey.gd")
	seed(171204)
	if args[0]=="--write" and args.size()==3 and args[2].is_valid_int() and int(args[2]) in range(1,ARCHIVES.size()+1):
		_check(_write(script,int(args[2])),"写入 V"+args[2])
	elif args[0] in ["--read","--read-all"] and args.size()==2 and script.VERSION in [14,15,16,17]:
		for v in range(1,script.VERSION if args[0]=="--read-all" else 13): _check(_migrate(script,v),"迁移 V"+str(v))
	else:
		quit(2)
		return
	print("P17_04_LEGACY %s checks=%d errors=%d" % [args[0],checks,errors])
	quit(0 if errors==0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _write(script, v: int) -> bool:
	var path := base+str(v)+".json"
	for suffix in ["",".tmp",".bak",".p%d.bak"%ARCHIVES[v-1]]:
		if FileAccess.file_exists(path+suffix): return false
	var j = script.new()
	j.restore(path)
	j.hero = "c2"
	j.meadow = true
	j.feet = Vector2(240.5+v,434.25)
	j.cooldowns.ray = v+.125
	j.party[0].hp = 11
	j.party[1].hp = 21
	if v>=2: j.boss_won = true
	if v>=3: j.trainer_won = true
	if v>=4:
		j.bag.crystal = 7
		j.bag.chest = 3
	if v>=6: j.party[0].nickname = "小风"
	if v>=7: j.marks.job_mail = true
	if v>=9 and not j.save_preset(0): return false
	if v>=10: j.marks.isle_boss = true
	if v>=15:
		j.marks.bay_boss = true
		j.marks.bay_portal = true
		j.tide_phase = 2
		j.tide_left = 22.25
	if v>=11:
		j.marks.isle_cave = true
		var run = load("res://core/dive_run.gd")
		if not run.start(j,170412): return false
	j.save()
	if not FileAccess.file_exists(path): return false
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	return raw.version==v and raw.hero=="c2" and raw.meadow and raw.x==240.5+v


func _migrate(script, v: int) -> bool:
	var path := base+str(v)+".json"
	var backup := path+".p%d.bak"%ARCHIVES[v-1]
	if not FileAccess.file_exists(path) or FileAccess.file_exists(backup): return false
	var original := FileAccess.get_file_as_string(path)
	var raw: Dictionary = JSON.parse_string(original)
	var label := "V%d "%v
	if raw.version!=v: return false
	if v==16:
		_check(raw.cooldowns.size()==35 and raw.cooldowns.has("skytemple") and not raw.cooldowns.has("hourtemple"),label+"旧档只有前三十五个地区")
	var j = script.new()
	j.restore(path)
	if not j.loaded or not j.error.is_empty(): return false
	_check(not FileAccess.file_exists(backup) and FileAccess.get_file_as_string(path)==original,label+"读档不触发归档或写回")
	_check(j.hero=="c2" and j.zone=="meadow" and j.feet==Vector2(240.5+v,434.25)
			and j.cooldowns.ray==v+.125,label+"主角、位置和冷却")
	_check(j.party[0].hp==11 and j.party[1].hp==21 and j.party[0].loan and j.party[1].loan,label+"原队不变")
	_check(j.boss_won==(v>=2) and j.trainer_won==(v>=3) and j.marks==raw.get("marks",{}),label+"保留原标记")
	_check(j.bag.crystal==(10 if v==4 else (7 if v>4 else 0)),label+"只折算 V4 的旧箱")
	if v>=6: _check(j.party[0].nickname=="小风",label+"昵称")
	if v>=9: _check(is_same(j.presets[0][0],j.party[0]),label+"预设")
	if v>=11: _check(j.dive.seed==170412 and j.dive.chart==mini(1,v-11),label+"旧航图")
	if v>=15: _check(j.marks.bay_portal and j.marks.bay_boss and j.tide_phase==2 and j.tide_left==22.25,label+"星门和潮汐")
	if not j.save() or not FileAccess.file_exists(backup): return false
	var fresh: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(fresh.version==script.VERSION and fresh.cooldowns.size()==script.ZONES.size() and FileAccess.get_file_as_string(backup)==original,
			label+"现版与专属原件")
	for z in script.ZONES.slice(12):
		_check(fresh.cooldowns[z]=={} and not fresh.positions.has(z) and not fresh.marks.has("rt_visit_"+z)
				and not fresh.marks.has("visit_"+z),label+z)
	var copy = script.new()
	copy.restore(path)
	_check(copy.loaded and copy.error.is_empty() and copy.bag==j.bag and copy.dive==j.dive and copy.marks==j.marks,label+"重新读取")
	copy.coins += 1
	return copy.save() and FileAccess.get_file_as_string(backup)==original
