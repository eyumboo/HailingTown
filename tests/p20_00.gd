extends SceneTree
## V14 原件保全、两种形态、所有新栖息地、实际 V17 进度校验。
const J:=preload("res://core/journey.gd")
const H:=preload("res://core/habitats.gd")
const L:=preload("res://world/bay/layout.gd")
const C:=preload("res://art/rare/catalog.gd")
const A:=preload("res://art/tidal/atlas.gd")
const Skills:=preload("res://battle/ultimate.gd")
const Motion:=preload("res://art/ultimate/ultimate_fx.gd")
const Guide:=preload("res://ui/guide_route.gd")
var errors:=0
var checks:=0
var path:="user://bay-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]


func _check(value:bool,item:String)->void:
	checks+=1
	if value: return
	errors+=1
	push_error("P20 "+item)


func _store(p:String,contents:String)->void:
	var f:=FileAccess.open(p,FileAccess.WRITE)
	f.store_string(contents)
	f.close()


func _capture(j,id:String,rare:bool,rank:int)->Dictionary:
	var rival:=J.Species.make(id)
	rival.level=rank
	if rare: rival.rare=true
	J.Growth.ensure(rival)
	var s:={"outcome":"caught","teams":[j.party.duplicate(true),[rival]],"used":[0],"wild":true}
	var note:String=j.finish(s)
	_check(note.contains("加入队伍") or note.contains("送入仓库"),id+" 野战结算")
	return j.storage.back() if not j.storage.is_empty() else j.party.back()


func _old()->void:
	var j=J.new()
	j.file_path=path
	j.travel_to("meadow")
	j.marks.rt_hangar_boss=true
	j.hunt.start_event("ember")
	_capture(j,"ember",true,2)
	j.discover("ex26")
	j.hunt.select("ex26")
	j.hunt.progress.ex26=12
	j.hunt.start_event("ex26")
	_check(j.save(),"旧档前置")
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	raw.version=14
	for flag in ["rare_intro","fast_wild","tide_phase","tide_left"]: raw.erase(flag)
	for u in raw.party:
		for flag in ["captured","locked","favorite"]: u.erase(flag)
	for area in J.ZONES.slice(20): raw.cooldowns.erase(area)
	var previous:=JSON.stringify(raw)
	_store(path,previous)
	var now=J.new()
	now.restore(path)
	_check(now.loaded and now.zone=="meadow" and now.marks.has("rt_hangar_boss"),"天牛通关")
	_check(now.hunt.is_event("forest","ex26") and now.hunt.progress.ex26==12,"已发生的异动和寻踪")
	_check(now.party[2].rare and now.party[2].locked and now.party[2].favorite and not now.party[2].has("captured"),"旧珍稀自动收藏，不伪造捕获履历")
	_check(now.rare_intro and not now.fast_wild and now.tide_phase==0,"选项默认")
	_check(now.save() and FileAccess.get_file_as_string(path+".p19.bak")==previous,"V14 原件逐字一致")
	var restored=J.new()
	restored.restore(path)
	_check(restored.loaded and restored.hunt.pack()==now.hunt.pack() and restored.party[2].locked,"再启动")
	var v17:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(v17.version==17 and v17.cooldowns.size()==43,"43 地区")
	var base:=v17.duplicate(true)
	base.version=16
	for zone in J.AMBER_ZONES: base.cooldowns.erase(zone)
	var prior:=JSON.stringify(base)
	var older:=path+".v16"
	_store(older,prior)
	var upgraded=J.new()
	upgraded.restore(older)
	_check(upgraded.loaded and upgraded.hunt.pack()==now.hunt.pack() and upgraded.party[2].locked,"V16 继承旧进度")
	_check(not FileAccess.file_exists(older+".p25.bak") and upgraded.save(),"首次保存才升级 V16")
	_check(FileAccess.get_file_as_string(older+".p25.bak")==prior and upgraded.save() and FileAccess.get_file_as_string(older+".p25.bak")==prior,"V16 升级后逐字保留原件")
	var fresh:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(older))
	_check(fresh.version==17 and fresh.cooldowns.size()==43,"V16 升级到 43 区")
	for zone in J.AMBER_ZONES:
		_check(fresh.cooldowns.get(zone)=={} and not fresh.positions.has(zone) and not fresh.marks.has("visit_"+zone),"沙海地区未提前解锁 "+zone)
	for bad in [{"tide_left":-1},{"tide_left":91},{"tide_phase":4},{"fast_wild":"开"},{"rare_intro":1}]:
		var broken:=v17.duplicate(true)
		broken.merge(bad,true)
		_store(path+".invalid",JSON.stringify(broken))
		_check(not J.new()._load_file(path+".invalid"),"拦截异常保存 "+str(bad))


func _bay()->void:
	var j=J.new()
	j.file_path=path+".bay"
	j.marks.rt_hangar_boss=true
	var elements:={}
	var sites:=0
	var stages:=0
	var bay_families:={}
	var additions:=["bud03","bud05","bud07","bud08","bud09","bud11"]
	for zone in J.BAY_ZONES:
		j.travel_to(zone)
		_check(zone in L.NAMES and zone in L.SITES and L.SITES[zone].has("valve"),zone)
		_check(H.members(zone).size()==L.NESTS[zone].size(),"栖息点数 "+zone)
		for id in L.NESTS[zone]:
			sites+=1
			if id.begins_with("bay"): bay_families[id]=true
			else: _check(id in additions,id+" 新族分布")
			_check(H.zones(id).size()==(1 if id in additions else 2) and j.hunt.valid_site(zone,id),id+" 栖息地")
			_check(Guide.point(id,zone)==L.NESTS[zone][id] and Guide.sheet(zone)!=null,id+" 两本图鉴")
			var rare:bool=H.zone(id)==zone
			if rare: j.hunt.start_event(id)
			var unit:=_capture(j,id,rare,15)
			_check(unit.captured.zone==zone and unit.captured.level==15 and unit.captured.date.length()==10,"捕获履历")
			_check(unit.get("rare",false)==rare and unit.get("locked",false)==rare and unit.get("favorite",false)==rare,"珍稀锁定")
			_check(unit.stage==1 and J.Growth.free_points(unit)==0 and J.Growth.skills(unit)[8].level==5,"进化与加点")
			_check(J.Relay.pool(id).size()>=3 and Motion.available(id) and not Skills.info(id).is_empty(),id+" 接力与觉醒")
			if not rare: continue
			elements[unit.element]=true
			for stage in 3:
				stages+=1
				var form:=C.get_form(id,stage)
				_check(form.ready and form.normal==A.texture(id,stage) and form.rare==A.texture(id,stage,true),"形态绑定")
				_check(not form.normal.region.intersects(form.rare.region) and form.name==J.Forms.title(id,stage),"取图互斥")
	_check(bay_families.size()==10 and elements.size()==10 and stages==48 and sites==26 and j.hunt.caught.size()==16 and j.hunt.caught.has_all(additions),"原十属性三阶段二十处及腹地六处")
	j.tide_phase=3
	j.tide_left=58.25
	j.fast_wild=true
	j.rare_intro=false
	j.feet=L.SPAWN.sanctum
	j.marks.bay_door=true
	_check(j.save(),"新族保存")
	var restored=J.new()
	restored.restore(j.file_path)
	_check(restored.loaded and restored.tide_phase==3 and restored.tide_left==58.25 and restored.zone=="sanctum","神殿读档")
	_check(restored.hunt.pack()==j.hunt.pack() and restored.collection().size()==16,"普通珍稀合并家族")
	_check(restored._pack(restored.storage)==j._pack(j.storage),"仓库逐个体一致")
	_check(restored.fast_wild and not restored.rare_intro,"演出选项保留")


func _initialize()->void:
	seed(2001)
	_old()
	_bay()
	print("P20_00 checks=",checks," errors=",errors)
	quit(1 if errors else 0)
