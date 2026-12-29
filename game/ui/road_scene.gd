extends Node2D
## 六秒的地图动作只借用入场坐标。不参与碰撞、遇敌、计奖或存档。
const MEETINGS := ["meadow","forest","yard","port"]
const ROADS := ["shore","vault","train","magnet","rail","pump","grid","rust","loft","mine","dock","flats","mangrove","coral"]
const CLOUDS := ["cloudfield","invertwood","windgorge","boltisle","skycity","skytemple"]
const DURATION := 6.
# 声响跟动作而走，玩家离开现场就不再触发。
const CUES := {
	"meadow":[[1.18,"click"],[2.50,"click"],[3.82,"click"]],
	"shore":[[2.47,"water"],[4.68,"water"]],
	"forest":[[1.55,"sonar"],[3.62,"sonar"]],
	"vault":[[1.28,"sonar"],[3.74,"sonar"]],
	"train":[[1.32,"switch"]], "magnet":[[2.14,"sonar"],[4.31,"switch"]],
	"rail":[[.87,"click"],[2.28,"click"],[3.69,"click"]],
	"pump":[[1.83,"water"],[4.56,"click"]], "grid":[[1.98,"skill"]],
	"yard":[[1.48,"click"],[2.27,"click"],[3.76,"switch"]],
	"rust":[[3.67,"click"]], "loft":[[3.83,"switch"]],
	"mine":[[2.97,"click"]], "dock":[[4.31,"water"]],
	"port":[[1.19,"water"],[3.15,"switch"]], "flats":[[2.16,"water"]],
	"mangrove":[[2.04,"click"],[2.54,"click"]], "coral":[[.62,"sonar"],[1.87,"sonar"],[3.12,"sonar"]],
	"cloudfield":[[2.4,"click"]], "invertwood":[[2.5,"switch"]],
	"windgorge":[[2.3,"switch"]], "boltisle":[[2.76,"skill"]],
	"skycity":[[1.33,"sonar"],[3.75,"sonar"]], "skytemple":[[3.15,"switch"]],
}
signal cue(key:String)
var sec := 0.
var hero := ""
var zone := ""
var at := Vector2.ZERO
var artist


static func available(id:String)->bool:
	return id in MEETINGS or id in ROADS or id in CLOUDS


func begin(id:String, feet:Vector2, who:String)->void:
	zone=id
	hero=who
	at=feet
	name="RoadScene"
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var source:="meetings" if id in MEETINGS else ("clouds" if id in CLOUDS else "roads")
	artist=load("res://art/story/"+source+".gd").new()
	queue_redraw()


func tick(dt:float, feet:Vector2)->void:
	var last:=sec
	sec+=dt
	if at.distance_squared_to(feet)<160.*160.:
		for hit in CUES[zone]:
			if last<hit[0] and sec>=hit[0]: cue.emit(hit[1])
	if sec>=DURATION:
		finish()
	else:
		queue_redraw()


func finish()->void:
	hide()
	queue_free()


func _draw()->void:
	if artist and sec<DURATION:
		artist.draw(self,zone,at,sec,hero)
		draw_set_transform_matrix(Transform2D.IDENTITY)
