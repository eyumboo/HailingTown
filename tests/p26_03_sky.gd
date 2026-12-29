extends SceneTree
## 检查战斗建队与航图交界，进度、玩家和主地图回调均在内存，不调用读写档。
const SkyTrip := preload("res://ui/sky_trip.gd")
const Amber := preload("res://ui/amber_trip.gd")
const Journey := preload("res://core/journey.gd")
const Growth := preload("res://battle/growth.gd")
const Forms := preload("res://core/forms.gd")
const Species := preload("res://battle/species.gd")
var checks := 0
var errors := 0


class Route:
	var sky := SkyTrip.new()
	var amber := Amber.new()
	var journey := Journey.new()
	var life := {"room":"","panel":null}
	var explorer := {"player":{"position":Vector2.ZERO}}
	var gates := []

	func _go(zone: String, pos: Vector2) -> void:
		journey.travel_to(zone)
		journey.feet = pos
		explorer.player.position = pos
		journey.marks["visit_"+zone] = true

	func _notice(_message: String) -> void:
		pass


func _check(ok: bool, msg: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors<=16: printerr("FAIL ",msg)


func _initialize() -> void:
	var c := Route.new()
	for id: String in Species.WILD:
		for rank in [1,5,9,10,19,20,25,40]:
			var u := c.sky.fighter(id,rank)
			var stage := 0
			for step in Forms.sequence(id):
				var gate := Forms.threshold(id,step.from)
				if gate>0 and rank>=gate: stage = step.to
			_check(u.stage==stage and u.name==Forms.title(id,stage),"%s Lv.%d 阶段 %d 应为 %d"%[id,rank,u.stage,stage])
			_check(u.level==rank and u.hp==u.max_hp and Growth.free_points(u)==0 and Growth.valid_moves(u,u.moves),id+" 建队")
			_check((8 in u.moves)==(rank>=5) and (9 in u.moves)==(rank>=25),id+" 配招")
	c._go("skytemple",SkyTrip.Layout.SITES.skytemple.altar)
	c.amber.cross(c)
	_check(c.journey.zone=="skytemple" and not c.journey.marks.has("amber_portal"),"祭坛未重启")
	c.journey.marks.sky_altar = true
	c.amber.cross(c)
	_check(c.journey.zone=="sands" and c.journey.marks.has("amber_portal") and c.amber.active(c),"跨越")
	c.explorer.player.position = Amber.Layout.SITES.sands.portal
	c.amber.interact(c,"portal")
	_check(c.journey.zone=="skytemple" and c.sky.near(c)=="altar" and c.sky.active(c),"回风祭坛")
	c.amber.travel(c,"sands")
	_check(c.journey.zone=="sands" and c.journey.feet==Amber.Layout.SPAWN.sands,"航图返回已开通地图")
	print("P26_03_SKY checks=",checks," errors=",errors)
	quit(1 if errors else 0)
