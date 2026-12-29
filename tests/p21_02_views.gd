extends SceneTree
## 对照明雷、跟随和展馆的真实图集、尺寸、出生地、脚印与取景边界。
const Land := preload("res://world/sky/land.gd")
const Layout := preload("res://world/sky/layout.gd")
const Trail := preload("res://world/rare_trail.gd")
const Walk := preload("res://world/rare_walk.gd")
const Catalog := preload("res://art/rare/catalog.gd")
const Presence := preload("res://world/rare_presence.gd")
const Roster := preload("res://art/duel/roster.gd")
const Forms := preload("res://core/forms.gd")
var checks := 0
var errors := 0
var ready := 0
var samples := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, note: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=25: printerr("FAIL ",note)


func _run() -> void:
	var sky_samples:=0
	for zone: String in Layout.NESTS:
		if Layout.NESTS[zone].is_empty(): continue
		var land := Land.new(zone)
		var backdrop := Walk._background(zone)
		_check(backdrop and backdrop.get_size()==Vector2(1536,1024),zone+" preview")
		for id: String in land.positions:
			for stage in 3:
				_group(land,id,stage)
				if id.begins_with("sky"): sky_samples+=1
		land.free()
	_check(samples==78 and sky_samples==60, "20 + 6 families / 3 stages")
	_check(ready==78,"all art")
	print("P21-02-VIEWS ",checks," checks ",errors," failed  ",ready," real forms")
	quit(1 if errors else 0)


func _group(land: Land,id: String,stage: int) -> void:
	samples+=1
	var group := "%s-%d "%[id,stage]
	var card := Catalog.get_form(id,stage)
	_check(not card.is_empty(),group+" missing art")
	if card.is_empty(): return
	ready+=1
	_check(card.stage==stage and card.id==id and card.count==3,group+" metadata")
	_check(Roster.texture(Forms.art(id,stage))==card.normal,group+" normal")
	_check(Presence.sprite(id,stage).tex!=null,group+" rare")
	var feet_ok := true
	var view_ok := true
	var note := ""
	for i in 384:
		var q := Trail.sample(card,Walk.CYCLE*i/384)
		var view := Walk._view(q,Vector2(896,504))
		if view.size!=Vector2(448,252): view_ok=false
		var clear := view.grow_individual(0,0,0,-23)
		if i==0:
			_check(q.origin==land.positions[id] and q.zone==land.zone,group+" actual habitat")
			_check(q.pet_size.x<=61 and q.pet_size.y<=51 and q.wild_size.x<=53 and q.wild_size.y<=40,group+" fit")
		for foot in [q.pair.leader,q.pair.pet,q.wild.feet]:
			if not land._can_stand(foot) or land.gliding(foot):
				feet_ok=false
				if note.is_empty(): note=str(foot)
		for sprite in [[q.pair.leader,Vector2(48,48),-2,0.0],[q.pair.pet,q.pet_size,q.pair.lift,q.pair.tilt],[q.wild.feet,q.wild_size,q.wild.lift,q.wild.tilt]]:
			var foot: Vector2 = sprite[0]-Vector2(0,sprite[2])
			var rect := Transform2D(sprite[3],foot.round())*Rect2(-sprite[1]*Vector2(.5,1),sprite[1])
			if not clear.encloses(rect): view_ok=false
	_check(feet_ok,group+"feet "+note)
	_check(view_ok,group+"framing")
