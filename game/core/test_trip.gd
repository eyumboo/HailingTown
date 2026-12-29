extends RefCounted
## 开发者控制台仅在内存中工作。复制个体后按索引重建预设，不让两次旅行共享可变对象。
const Journey=preload("journey.gd")
const Cup=preload("cup.gd")
const Species=preload("res://battle/species.gd")
const Growth=preload("res://battle/growth.gd")
const Forms=preload("forms.gd")
const Habitats=preload("habitats.gd")
const REGIONS := ["town","meadow","shore","forest","vault","train","depot","magnet","rail","pump","grid","core","arena","station","lab","smith","grotto","grove"]
const LABELS := ["海铃镇","滨海草原","退潮石滩","海岸森林","潮钟遗窟","跨海列车","雾礁岛车站","磁砂海岸","高架铁路","发电所泵房","配电层","深海机组","海铃竞技场","潮汐站","研究所","装备工坊","潮池洞穴","林中秘境"]
const TOOLS := ["恢复全队","补给与金币","满级六人队","解锁列车","重置发电所","解锁困难首领","回到正式档","深海远征"]
const DESCRIPTIONS := ["恢复队伍与仓库的 HP。","补足药品、捕获铃、金币和装备。","快速组建六只 40 级终形队伍。原队员转入测试仓库。","模拟青岚与潮钟巨龟首胜，可测试购票和完整岛上流程。","清除测试中的岛屿机关与首胜记录，回到车站。","解锁发电所和困难挑战，前往机组。","舍弃全部测试变化，恢复原来的冒险进度。","解锁巨鹿与潜艇，直达远征准备页。可先生成满级队。"]
# 药店等事务在成功保存后才确认扣费。测试副本无需持久化，也绝不触碰正式档。
class TempJourney extends Journey:
	func save() -> bool:
		return file_path.is_empty()


const SAMPLES:=["ember","tide","ex18","ex44","ex45"]
const BOSSES:=["灯塔寄居蟹","潮钟巨龟","轰雷巨鹿","深渊涡轮鲸","磁轨天牛"]
const DEPTHS:=["普通","困难","大师"]
var lineups:=[]
var depth:=0
var boss:=3
var charged:=false
var presets:=[]
var sample_team:=true
var original
var return_room:=""
var return_pos:=Vector2.ZERO
var return_choice:=0
var return_wide:=false
var world_zoom:=false
var page:=0
var index:=0
var family_page:=0


func _copy(t):
	var shadow:=TempJourney.new()
	shadow.file_path=""
	for key in ["tide_phase","tide_left","rare_intro","fast_wild","zone","hero","coins","tracked","following","wide","feet","loaded","boss_won","trainer_won"]:
		shadow.set(key,t.get(key))
	for key in ["party","storage","bag","gear_bag","marks","records","seen","positions","_by_zone","vault","dive_stats"]:
		shadow.set(key,t.get(key).duplicate(true))
	shadow.presets=shadow._unpack_presets(t._pack_presets(),shadow.party+shadow.storage)
	shadow.hunt.unpack(t.hunt.pack())
	return shadow


func begin(c) -> void:
	if original!=null: return
	return_room=c.life.room
	return_pos=c.explorer.player.position
	if return_room!="": c.journey.feet=c.life.at_door
	return_choice=c.choice
	return_wide=c.wide_view
	world_zoom=c.life.room_zoom
	original=c.journey
	var copy=_copy(original)
	copy.feet=return_pos if return_room=="" else c.life.at_door
	c.journey=copy
	# 旧地图的计时器、居民与机关持有原档引用，立即换绑。
	if return_room!="": c.life.exit_room(c)
	c._visit(copy.feet)
	c._enter_map()
	if return_room!="":
		if return_room=="cavern": c.rail.enter_cave(c)
		else: c.life.enter_room(c,return_room)
		c.explorer.player.position=return_pos
		c.explorer._follow_player()
		c.explorer.camera.force_update_scroll()


func finish(c) -> void:
	if original==null: return
	if c.life.room!="": c.life.exit_room(c)
	c.journey=original
	original=null
	lineups=[]
	depth=0
	boss=3
	charged=false
	presets.clear()
	sample_team=true
	c.choice=return_choice
	c.explorer.start(c.HEROES[c.choice])
	c.life.focus=""
	c.life.route_time=0
	c._visit(return_pos if return_room=="" else c.journey.feet)
	c._set_view(return_wide)
	c._enter_map()
	if return_room!="":
		if return_room=="cavern": c.rail.enter_cave(c)
		else: c.life.enter_room(c,return_room)
		c.explorer.player.position=return_pos
		c.explorer._follow_player()
		c.explorer.camera.force_update_scroll()
		if world_zoom:
			if return_room=="cavern": c.rail.cave_input(c,KEY_Z,false)
			else: c.life.key_room(c,KEY_Z,false)
	c._notice("已回到正式旅行，测试内容已丢弃")


func jump(c,id:String) -> void:
	if id not in REGIONS: return
	begin(c)
	if c.life.room!="": c.life.exit_room(c)
	if id in Journey.ZONES:
		c._go(id,Vector2(-100,-100))
		if id in Journey.ISLAND_ZONES: c._set_view(true)
	else:
		var zone:String=Habitats.PARENT.get(id,"town")
		if id=="grove": c.journey.marks.rune3=true
		for s in preload("res://world/residents.gd").sites(zone):
			if s.id!=id: continue
			c._go(zone,s.pos)
			c.life.enter_room(c,id)
			break
	c.grace=2.0
	c._notice("测试旅行   ·   "+LABELS[REGIONS.find(id)]+"    F2  切换地点或还原")


static func showcase_ids() -> Array:
	var ids:=SAMPLES+["ex12","ex23","ex26","ex31","ex38","ex50"]
	for id in Habitats.IDS:
		if id not in ids: ids.append(id)
	return ids


static func star(id:String) -> Dictionary:
	var unit:=Species.make(id)
	unit.iv=[1,1,1,1,1,1]
	unit.trait={"name":"坚韧"}
	return Cup.player(unit,true)


static func cast_team(first:int=0, pool:Array=SAMPLES) -> Array:
	var members:=[]
	for i in mini(pool.size(),5):
		members.append(star(pool[(first+i)%pool.size()]))
	return members


func prepare_dive(c) -> void:
	begin(c)
	if sample_team:
		var t=c.journey
		# 在测试档重组时保留原有个体引用及其阵容。
		for u in t.party:
			if not u.get("_demo",false): t.storage.append(u)
		t.party=cast_team()
		for u in t.party:
			u._demo=true
			t.discover(u.id)
	tool(c,7)


func tool(c,i:int) -> void:
	if i==6:
		finish(c)
		return
	begin(c)
	var t=c.journey
	match i:
		0: t.heal()
		1:
			t.coins=maxi(t.coins,10000)
			for id in ["potion","revive","tonic","group","cleanse","net","lure","crystal","chest"]:
				t.bag[id]=maxi(99,t.bag.get(id,0))
			for id in Journey.Gear.IDS: t.gear_bag[id]=maxi(6,t.gear_bag.get(id,0))
		2:
			t.storage.append_array(t.party)
			t.party=[]
			for id in ["ex45","ex23","ex44","ex07","ex31","ex11"]:
				t.party.append(Cup.player(Species.make(id),true))
				t.discover(id)
		3:
			t.trainer_won=true
			for id in ["bell_a","bell_b","elite","boss"]: t.vault[id]=true
			jump(c,"station")
		4:
			for id in t.marks.keys():
				if id.begins_with("isle_") or id.trim_prefix("visit_") in Journey.ISLAND_ZONES: t.marks.erase(id)
			jump(c,"depot")
		5:
			for id in ["isle_power","isle_rail_switch","isle_pump","isle_grid","isle_elite","isle_boss"]: t.marks[id]=true
			jump(c,"core")
		7:
			for id in ["isle_power","isle_rail_switch","isle_pump","isle_grid","isle_elite","isle_boss","isle_crystal_left","isle_crystal_right","isle_cave"]:
				t.marks[id]=true
			jump(c,"magnet")
			c.explorer.player.position=c.explorer.town.sites.cave
			c.rail.enter_cave(c)
			c.explorer.player.position=c.rail.cave.POINTS.hull
			c.explorer._follow_player()
			c.explorer.camera.force_update_scroll()
			c.dive.enter(c)
			return
	c.explorer.set_companion(t.party[0],t.following,true)
	c._notice("测试旅行   ·   "+TOOLS[i]+"    F2  返回控制台")


const RangeMap=preload("rust_line.gd")
const TRIALS:=["满级队挑战天牛","重置群山机关","当前地图能力队","通关全部主线"]


func mountain(c,index:int)->void:
	begin(c)
	if c.life.room!="": c.life.exit_room(c)
	var t=c.journey
	for flag in ["isle_boss","isle_power","visit_depot","isle_pass"]: t.marks[flag]=true
	t.vault.boss=true
	var z:String=RangeMap.IDS[index] if index<8 else "yard"
	if index==9:
		for key in t.marks.keys():
			if key.begins_with("rt_"): t.marks.erase(key)
		t.field_cast.clear()
	elif index==10:
		z=t.zone
		if not RangeMap.Power.POINTS.has(z):
			z="yard"
			c._go(z,Vector2(-100,-100))
		for id in RangeMap.Power.POINTS[z]:
			var element:=RangeMap.Power.element(z,id)
			for member in Habitats.IDS:
				if Species.DATA[member][1]==element:
					summon(c,member,Growth.MAX_LEVEL)
					break
		c._enter_map()
		c._notice("测试旅行   ·   已加入本图需要的属性伙伴")
		return
	else:
		if index==8:
			z="hangar"
			tool(c,2)
		if index==11: z="hangar"
		var upto:String={"loft":"rust","cold":"dock"}.get(z,z)
		for row in RangeMap.Story.STEPS:
			if row[0]==upto and index!=11 and not (index==8 and row[1]=="log") and z==upto: break
			t.marks[RangeMap.flag(row[0],row[1])]=true
			t.marks["rt_visit_"+row[0]]=true
			if z!=upto and row[0]==upto and row[1] in ["lever","winch"]: break
	c._go(z,Vector2(-100,-100))
	c._set_view(true)
	if index==8: c.ridge.interact(c,"boss")
	else: c._notice("测试旅行   ·   "+RangeMap.named(z)+"    F2  切换地点或还原")


func rare_encounter(c,id:String) -> void:
	if not id in Habitats.DATA: return
	if id in Habitats.TALES:
		c.legend.sandbox(c,id)
		return
	var region:=Habitats.zone(id)
	if region in Journey.AMBER_ZONES:
		begin(c)
		if c.life.room!="": c.life.exit_room(c)
		for key in ["rt_hangar_boss","bay_door","bay_boss","bay_portal","sky_door","sky_boss","sky_altar","amber_portal"]:
			c.journey.marks[key]=true
		for step in c.amber.STEPS:
			if step[0]==region: break
			c.journey.marks[c.amber.flag(step[0],step[1])]=true
		c._go(region,c.amber.Layout.SPAWN[region])
	elif region in Journey.SKY_ZONES:
		begin(c)
		if c.life.room!="": c.life.exit_room(c)
		c.journey.marks.bay_portal=true
		if region=="skytemple": c.journey.marks.sky_door=true
		c._go(region,c.sky.Layout.SPAWN[region])
	elif region in Journey.BAY_ZONES:
		begin(c)
		if c.life.room!="": c.life.exit_room(c)
		c.journey.marks.rt_hangar_boss=true
		if region=="sanctum": c.journey.marks.bay_door=true
		c._go(region,c.bay.Layout.SPAWN[region])
	else: jump(c,region)
	var t=c.journey
	t.cooldowns.erase(id)
	t.hunt.event.clear()
	t.hunt.start_event(id)
	t.hunt.bulletin=""
	t.hunt.select(id)
	t.discover(id)
	c.grace=2.0
	c._notice("测试异动  ·  %s  %s  ·  %s" % [Habitats.spot(id),Forms.title(id,0),
		"在痕迹前静观" if Habitats.trace(id) else ("靠近按 Enter" if region in Habitats.PARENT else "接触开战")])


# 临时首发和模拟战使用自然进化阶段，列传觉醒由对应章节触发。
static func sample_stage(id:String,level:int) -> int:
	var stage:=0
	for step in Forms.sequence(id):
		var gate:=Forms.threshold(id,step.from)
		if gate>0 and level>=gate: stage=step.to
	return stage


func summon(c,id:String,level:int) -> void:
	if id not in Habitats.IDS: return
	begin(c)
	var t=c.journey
	var u:=Species.make(id)
	u.level=clampi(level,1,Growth.MAX_LEVEL)
	u.stage=sample_stage(id,u.level)
	Growth.ensure(u)
	Growth.auto_spend(u)
	if u.level>=Growth.SIGNATURE_LEVEL: Growth.equip(u,3,Growth.SIGNATURE_INDEX)
	u.hp=u.max_hp
	if t.party.size()==Journey.LIMIT: t.storage.append(t.party.pop_back())
	t.party.push_front(u)
	t.discover(id)
	c.explorer.set_companion(u,t.following,true)
	c._notice("测试首发   ·   "+u.name+"   Lv."+str(u.level)+"     P  查看队伍")
