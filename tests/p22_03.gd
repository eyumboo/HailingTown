extends SceneTree
## 开关绘制状态，喂给两张地图完全相同的走路、停步、擦肩和换潮输入。
const Life := preload("res://world/biology.gd")
const Habits := preload("res://world/habits.gd")
const Habitats := preload("res://core/habitats.gd")
const Hidden := preload("res://world/hidden_life.gd")
const Bay := preload("res://world/bay/land.gd")
const Amber := preload("res://world/amber/land.gd")
const SkyLand := preload("res://world/sky/land.gd")
const MAIN := {"meadow":preload("res://world/meadow.gd"),"shore":preload("res://world/shore.gd"),
	"forest":preload("res://world/forest.gd"),"magnet":preload("res://world/magnet.gd"),"rail":preload("res://world/rail.gd")}
const FAR := Vector2(-450,-400)
var checks := 0
var errors := 0
var steps := 0
var contacts := 0
var visible := {}
var specials := {}
var pairs := {}


class Plain:
	extends "res://world/biology.gd"
	func step(_land, _dt: float) -> void:
		pass


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<16: printerr("FAIL ",label)


static func field(zone: String):
	if zone in MAIN: return MAIN[zone].new()
	if zone in Bay.Layout.NESTS: return Bay.new(zone)
	if zone in Amber.Layout.NESTS: return Amber.new(zone)
	return SkyLand.new(zone)


static func zones() -> Array:
	var list := MAIN.keys()
	for source in [Bay.Layout.NESTS,SkyLand.Layout.NESTS,Amber.Layout.NESTS]:
		for key: String in source:
			if not source[key].is_empty(): list.append(key)
	return list


func _run() -> void:
	_check(Life.SPECIAL.size()==36 and Habits.RHYTHM.size()==120 and Habits.RHYTHM.has_all(Habitats.IDS),"120 族节律与 36 族生态")
	_check(zones().size()==22,"五个旧野区、六个遗湾、五个浮岛和六个沙海野区")
	for zone: String in zones(): _compare(zone)
	_check(visible.size()==106,"常规场地应遇到 106 族")
	for id: String in Hidden.SITES:
		var resident := Hidden.new(id)
		var points := {}
		for j in 60: points[resident.move(j*.1)] = true
		_check(not visible.has(id) and points.size()>=4 and resident.texture!=null,id+" 原支路动作与贴图")
		visible[id]=true
	_check(visible.size()==114 and Habitats.IDS.all(func(id): return visible.has(id)==(id not in Habitats.TALES)),"含两条室内支路的 114 野外族，六族仅列传")
	_check(specials.size()==36 and specials.has_all(Life.SPECIAL.keys()),"36 族在真实栖息地有对应动作")
	_check(pairs.size()==6 and pairs.has_all(Life.PAIRS.keys()),"所有同伴能在同一区域同时现身")
	_check(contacts>=80,"直接接触覆盖")
	_reactions()
	_tides()
	_rare()
	print("P22_03 checks=",checks," errors=",errors," families=",visible.size()," special=",specials.size(),
			" pairs=",pairs.size()," steps=",steps," contacts=",contacts)
	quit(int(errors>0))


func _frame(land, baseline, feet: Vector2, delta: float, enabled: bool) -> String:
	var hit: String = land.advance(delta,feet,enabled)
	var old: String = baseline.advance(delta,feet,enabled)
	steps+=1
	if not hit.is_empty(): contacts+=1
	_check(hit==old and land.positions==baseline.positions and land.hidden_for==baseline.hidden_for
			and land._aware==baseline._aware and land._facing_right==baseline._facing_right
			and land._traces.visible==baseline._traces.visible and land._traces.elapsed==baseline._traces.elapsed,
			land._zone+" 遭遇、冷却、脚底、转身和痕迹与关掉生态时相同")
	return hit


func _compare(zone: String) -> void:
	var land = field(zone)
	var base = field(zone)
	base._biology = Plain.new()
	var flip_at := {}
	var facing := {}
	var pose_range := {}
	var rests := {}
	var seed_before := 547378
	seed(seed_before)
	var value := randi()
	seed(seed_before)
	for i in 270:
		_frame(land,base,FAR,.05,true)
		for id: String in land.positions:
			var a: Life.Actor = land._biology.actors.get(id)
			if not a:
				_check(land._traces.spots.has(id) and not land.is_present(id),"痕迹不可提前现身 "+id)
				continue
			if not pose_range.has(id): pose_range[id]=[a.stretch,a.stretch]
			pose_range[id][0]=minf(pose_range[id][0],a.stretch)
			pose_range[id][1]=maxf(pose_range[id][1],a.stretch)
			if a.resting: rests[id]=true
			if facing.get(id,a.right)!=a.right:
				_check(a.t-flip_at.get(id,-1)>.3199,id+" 视觉朝向避抖")
				flip_at[id]=a.t
			facing[id]=a.right
			if a.calling and a.phase>.25 and a.phase<.49:
				var buddy: Life.Actor=land._biology.actors[a.peer]
				_check(buddy.peer==id and buddy.phase==a.phase and buddy.at==land.positions[a.peer],id+" 同帧递接")
				pairs[id]=true
			if land._biology.label(id)!="": specials[id]=true
			if a.at!=land.positions[id] or not is_finite(a.lean) or a.lift<0 or a.lift>27 or a.stretch<-.245 or a.stretch>.261:
				_check(false,"姿态 "+id)
	_check(randi()==value,zone+" 绘制状态不占随机序列")
	for id: String in pose_range:
		_check(poses_moved(pose_range[id]) and rests.has(id),zone+"/"+id+" 有步态、停留和呼吸")
	for id: String in land.positions:
		var pos: Vector2 = land._nests[id]
		if id in land._traces.spots:
			var spot := pos+Vector2(72,0)
			_frame(land,base,spot,.01,true)
			for j in 18: _frame(land,base,spot,.05,true)
			_check(not land._biology.actors.has(id) and not land.is_present(id),zone+" 观察未满一秒 "+id)
			for j in 3: _frame(land,base,spot,.05,true)
			_check(land._biology.actors.has(id) and land.is_present(id),zone+" 静观后同帧出现 "+id)
			if id in Life.SPECIAL:
				for j in 85:
					_frame(land,base,spot,.05,true)
					if land._biology.label(id)!="": specials[id]=true
		if not land.is_present(id):
			_check(false,zone+" 未现身 "+id)
			continue
		visible[id]=true
		_check(_frame(land,base,land.positions[id],.016,true)==id,id+" 直接接触保持")
		for j in 9: _frame(land,base,pos+Vector2(-67+16*j,24),.07,true)
		land.hidden_for[id]=.25
		base.hidden_for[id]=.25
		_frame(land,base,pos,.10,false)
		_check(not land._biology.actors.has(id) and land.activity(id)=="",id+" 冷却清场")
		for j in 4: _frame(land,base,pos,.1,false)
		_check(not land.is_present(id) and not land._biology.actors.has(id),id+" 玩家仍在巢边不刷新")
		_frame(land,base,FAR,.1,true)
		_check(land.is_present(id)==(id not in land._traces.spots),id+" 离开后恢复原规则")
	land.free()
	base.free()


func poses_moved(span: Array) -> bool:
	return span[1]-span[0]>.025


func _reactions() -> void:
	var meadow = field("meadow")
	for j in 21: meadow.advance(.05,FAR,true)
	var watch: Vector2=meadow.positions.ex14+Vector2(56,0)
	meadow.advance(.05,watch,true)
	var group: Dictionary=meadow._biology.actors
	_check(group.ex14.alarm==0 and group.ex01.alarm<0 and group.lamp.alarm<0,"靠近触发巡哨，邻居尚未响应")
	for j in 14: meadow.advance(.05,watch,true)
	_check(group.ex01.alarm>0 and group.lamp.alarm<0,"小熊猫先抱果")
	for j in 10: meadow.advance(.05,watch,true)
	_check(group.lamp.alarm>0 and group.ex01.fold>.85 and group.lamp.fold>.45,"灯囊后亮")
	meadow.hidden_for.ex14=6
	meadow.advance(.05,FAR,true)
	_check(group.ex01.alarm<0 and group.lamp.alarm<0,"哨兵离场后不再传递")
	for i in 20: meadow.advance(.05,FAR,true)
	_check(group.oat.peer=="ex50" and group.ex50.peer=="oat","麦穗传递双向")
	meadow.hidden_for.ex50=2
	meadow.advance(.05,FAR,true)
	_check(group.oat.peer=="" and not group.oat.calling,"收穗方消失立即中断")
	for j in 45: meadow.advance(.05,FAR,true)
	_check(group.oat.peer=="ex50","冷却完成可再次互动")
	meadow._biology.actors.clear()
	meadow.free()
	for item in [["cloudfield","sky05"],["mangrove","bay09"],["forest","ex26"]]:
		var map = field(item[0])
		var id: String=item[1]
		for j in 12: map.advance(.05,map.positions[id]+Vector2(72,0),true)
		_check(map._biology.actors[id].fold>.86 and map.is_present(id),id+" 靠近合拢，仍可接触")
		var open := false
		for j in 170:
			map.advance(.05,FAR,true)
			if map._biology.actors[id].fold<.1: open=true
		_check(open,id+" 可重新展开")
		map.free()


func _tides() -> void:
	var land:=Bay.new("flats")
	var base:=Bay.new("flats")
	base._biology=Plain.new()
	for level in [0,1,2,0]:
		var p := land.set_tide(level,land.anchor)
		_check(base.set_tide(level,base.anchor)==p,"潮位回退位置")
		_frame(land,base,p,.02,true)
		_check(land._biology.actors.bay02.bright==(level==2),"托贝泉只在高潮增强")
	land.free()
	base.free()


class Hunt:
	extends RefCounted
	var count := 0
	func is_rare(_zone: String,id: String) -> bool: return id=="ex37"
	func is_event(_zone: String,_id: String) -> bool: return false
	func observe(_zone: String,_id: String) -> void: count+=1


func _rare() -> void:
	var land = field("meadow")
	var hunt := Hunt.new()
	var p: Vector2=land._nests.ex37+Vector2(-45,42)
	for j in 24:
		land.set_hunt(hunt,p)
		land.advance(.05,p,true)
		if j<19: _check(hunt.count==0 and not land._rare.visible.has("ex37"),"静观前保密")
	_check(land._rare.visible.has("ex37") and hunt.count==1,"珍稀只发现一次")
	land.hidden_for.ex37=30
	land.advance(.02,p,true)
	_check(not land._rare.visible.has("ex37") and not land._biology.actors.has("ex37"),"珍稀冷却不残留")
	land.free()
