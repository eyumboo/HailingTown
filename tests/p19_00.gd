extends SceneTree
## 覆盖真实存档、旧档迁移、刷新判定、野战结算和重复奖励。实战输入另见 p19_trip。
const Journey = preload("res://core/journey.gd")
const Hunt = preload("res://core/rare_hunt.gd")
const Habitats = preload("res://core/habitats.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Forms = preload("res://core/forms.gd")
const Tales = preload("res://core/legends.gd")
const Trip = preload("res://core/test_trip.gd")
var checks:=0
var errors:=0
var path:="user://hunt19-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]


func _check(ok:bool, why:String) -> void:
	checks+=1
	if not ok:
		errors+=1
		push_error("Hunt "+why)


func _initialize() -> void:
	seed(919)
	_rates()
	_states()
	_catches()
	_migrate()
	print("P19_00 checks=",checks," errors=",errors)
	quit(0 if errors==0 else 1)


func _rates() -> void:
	var h:=Hunt.new()
	h._seed=175
	var results:=0
	for id in Habitats.IDS:
		var z:=Habitats.zone(id)
		if id in Habitats.TALES:
			h.select(id)
			h.start_event(id)
			_check(h.rate(id)==0 and not h.valid_site(z,id) and not h.is_rare(z,id) and h.target=="" and h.event.is_empty(),"限定族不进寻踪和野生池 "+id)
			for i in 1000:
				_check(not h.is_rare(z,id) and not h._live.has(z+"/"+id),"限定族不生成可捕获的野外个体 "+id)
			continue
		_check(h.rate(id)==1,"基础概率 "+id)
		for i in 1000:
			var rare:=h.is_rare(z,id)
			results+=int(rare)
			_check(h.is_rare(z,id)==rare,"判定缓存 "+id)
			h._next(z+"/"+id)
		for region in Habitats.zones(id):
			_check(h.valid_site(region,id),"原生态 "+id)
		if id=="sky20": _check(results>=735 and results<=1025,"原 88 族 88000 次抽样约 1%")
		if id=="bud12": _check(results>=855 and results<=1145,"原百族抽样约 1%")
	print("P19_CHANCES ",results," / 114000")
	_check(results>=985 and results<=1295,"114 族共 114000 次抽样约 1%")
	for region in Hunt.Ridge.PICKS: _check(h.valid_site(region,Hunt.Ridge.PICKS[region]),"群山 "+region)
	for region in Hunt.Jobs.RARE: _check(h.valid_site(region,Hunt.Jobs.RARE[region]),"隐区 "+region)
	_check(not h.is_rare("town","ember") and not h.is_rare("meadow","crab"),"非野生")
	h=Hunt.new()
	h.select("ember")
	for i in 21:
		_check(h.rate("ember")==[2,5,10,20,100][i/5] and h.rate("tide")==1,"寻踪阶梯 %d"%i)
		if i==20: break
		h.resolve("meadow","ember","won",false,{},{})
		h.select("tide")
		h.resolve("meadow","reed","won",false,{},{})
		h.select("ember")
	_check(h.is_rare("meadow","ember"),"满 20 后新个体必为珍稀")
	h.resolve("meadow","ember","caught",true,{},{})
	_check(h.rate("ember")==2 and not h.progress.has("ember"),"捕获清空寻踪")


func _states() -> void:
	var h:=Hunt.new()
	h._seed=6535
	h.select("ember")
	h.left=15
	var places:={"town":Vector2.ZERO,"shore":Vector2.ZERO}
	for i in 14:
		h.resolve("meadow","reed","won",false,{},places)
		_check(h.event.is_empty() and h.left==14-i,"事件计数")
	h.resolve("meadow","reed","escaped",false,{},places)
	_check(h.left==1,"逃跑不刷事件")
	h.resolve("meadow","reed","caught",false,{},places)
	_check(h.event.get("zone")=="shore" and h.left==0,"已开放地区")
	var id:String=h.event.id
	h.observe("shore",id)
	_check(h.discovery==id and h.seen.has(id),"靠近记发现")
	h.discovery=""
	h.observe("shore",id)
	_check(h.discovery=="" and h.caught.is_empty(),"去重且未捕获")
	var copy:=Hunt.new()
	_check(copy.unpack(JSON.parse_string(JSON.stringify(h.pack()))) and copy.pack()==h.pack(),"事件完整存取")
	for outcome in ["escaped","lost"]:
		copy.resolve("shore",id,outcome,true,{},places)
		_check(copy.is_event("shore",id) and copy.is_rare("shore",id),"不重抽 "+outcome)
	copy.resolve("shore",id,"won",true,{},places)
	_check(copy.event.is_empty() and copy.left>=15 and copy.left<=25 and copy.caught.is_empty() and not copy._live.has("shore/"+id),"击败即消失")
	_check(not h.event.is_empty(),"副本隔离")
	for bad in [{"target":"crab"},{"seed":-1},{"live":{"town/ember":true}},{"progress":{"tide":21}},
		{"event":{"zone":"forest","id":"ember"}},{"caught":{"tide":-1}},{"seen":{"ember":"yes"}},{"left":0.5}]:
		var data:=h.pack()
		data.merge(bad,true)
		_check(not Hunt.new().unpack(data),"拒绝非法记录 "+str(bad))


func _result(j,id:String,outcome:String,rare:bool,level:=1) -> Dictionary:
	var rival:=Species.make(id)
	rival.level=level
	if rare: rival.rare=true
	Growth.ensure(rival)
	return {"wild":true,"teams":[j.party.duplicate(true),[rival]],"used":[0],"outcome":outcome}


func _catches() -> void:
	var j:=Journey.new()
	j.file_path=path
	j.travel_to("meadow")
	j.hunt.select("ember")
	j.hunt.start_event("ember")
	j.hunt.observe("meadow","ember")
	_check(j.save(),"首次写档")
	var t:=Journey.new()
	t.restore(path)
	_check(t.loaded and t.hunt.is_event("meadow","ember") and t.hunt.target=="ember","途中恢复")
	t.finish(_result(t,"ember","won",true))
	_check(t.hunt.event.is_empty() and t.hunt.caught.is_empty() and t.party.size()==2 and t.cooldowns.ember==32.0,"不保命不保留")
	t.finish(_result(t,"ember","caught",true))
	_check(t.party[2].rare and not t.party[2].loan and t.hunt.caught.ember==0 and not t.party[0].get("rare",false),"同族借用伙伴不转换")
	t.party[2].level=8
	Growth.ensure(t.party[2])
	t.bag.crystal=1
	t.use_item("crystal",2)
	_check(t.hunt.caught.ember==1 and t.evolutions.back().rare,"珍稀潮晶进化")
	var forms:=0
	for id in Habitats.IDS:
		var zone:=Habitats.zone(id)
		t.travel_to(Habitats.route(id))
		var funds:int=t.coins
		if id in Habitats.TALES:
			t.marks["tale_join_"+id]=true
			t.marks["tale_done_"+id]=true
			_check(Tales.recruit(t,id,true)!="" and Tales.rare(t,id),"列传珍稀奖励 "+id)
			_check(Tales.recruit(t,id,true)=="","列传珍稀不能重复领取 "+id)
		else:
			t.finish(_result(t,id,"caught",true,20),zone)
		var unit:Dictionary=t.storage.back() if not t.storage.is_empty() else t.party.back()
		for stage in Forms.count_for(id):
			_check(unit.rare and unit.id==id and t.hunt.caught[id]>=stage,"捕获及进化 "+id)
			forms+=1
		if id=="sky20": _check(forms==254 and t.hunt.caught.size()==88 and t.hunt.title()=="星界收藏家" and t.coins==funds+1760,"88 族收藏")
		if id=="bud12": _check(forms==290 and t.hunt.caught.size()==100 and t.hunt.title()=="百族观测家" and t.marks.has("rare_gift_100") and t.coins==funds+2000,"100 族收藏奖励")
		if id=="sun20": _check(t.marks.has("rare_gift_120") and t.coins==funds+2400,"三界收藏奖励")
	_check(forms==344 and t.hunt.caught.size()==120 and t.hunt.title()=="三界寻星者","全收藏")
	_check(t.party.size()==6 and t.storage.size()==117 and t.bag.net==5 and t.bag.lure==5,"满队入仓与奖励")
	_check(t.save(),"全收藏保存 "+t.error)
	j.restore(path)
	_check(j.storage.size()==117 and j.hunt.caught==t.hunt.caught and j.hunt.pack()==t.hunt.pack(),"收藏全量读档")
	_check(j.storage.all(func(u):return u.rare) and j.party[0].loan and j.party[1].loan,"仓库保留独立标记")
	var funds_before:int=j.coins
	j.finish(_result(j,"ex50","caught",true))
	_check(j.save() and j.coins==funds_before and j.bag.net==5 and j.bag.lure==5,"重复不发奖")
	var shadow=Trip.new()._copy(j)
	shadow.hunt.caught.clear()
	shadow.hunt.select("")
	_check(j.hunt.caught.size()==120 and j.hunt.target=="ember","控制台副本不污染旅行")


func _migrate() -> void:
	var j:=Journey.new()
	j.file_path=path+"-old"
	j.hero="c2"
	j.party[0].nickname="暖炉"
	j.coins=579
	j.travel_to("forest")
	j.cooldowns.ex26=12.0
	_check(j.save(),"准备原版")
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(j.file_path))
	data.version=13
	data.erase("hunt")
	var contents:=JSON.stringify(data)
	var file:=FileAccess.open(j.file_path,FileAccess.WRITE)
	file.store_string(contents)
	file.close()
	var t:=Journey.new()
	t.restore(j.file_path)
	_check(t.loaded and t.hero=="c2" and t.coins==579 and t.party[0].nickname=="暖炉" and t.cooldowns.ex26==12.0,"旧档继承")
	_check(t.hunt.caught.is_empty() and t.hunt.target=="" and not t.party[0].get("rare",false),"旧档不追送珍稀")
	_check(t.save() and FileAccess.get_file_as_string(j.file_path+".p18.bak")==contents,"旧档逐字备份")
	t.hunt.start_event("ex26")
	_check(t.save() and t.hunt.is_rare("forest","ex26"),"新活动可存")
	data=JSON.parse_string(FileAccess.get_file_as_string(j.file_path))
	data.party[0].rare=true
	file=FileAccess.open(j.file_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	j.restore(t.file_path)
	_check(j.loaded and j.error.contains("备用") and not j.party[0].get("rare",false),"损坏时回退")
