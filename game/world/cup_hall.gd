extends RefCounted
## 海铃杯场馆。交互脚印在柜台、看台栏杆的玩家一侧，不随人物的动作漂移。
const PINS := {
	"counter": Vector2(768,500), "exit": Vector2(768,904),
	"fan1": Vector2(456,480), "fan2": Vector2(1080,480),
	"fan3": Vector2(304,680), "fan4": Vector2(1232,680),
}
const FLOOR := [
	272,464, 630,464, 638,492, 898,492, 906,464, 1264,464,
	1320,514, 1320,586, 1248,612, 1248,750, 1320,784, 1320,824,
	1256,858, 908,858, 888,880, 888,942, 648,942, 648,880,
	628,858, 280,858, 216,824, 216,784, 288,750, 288,612,
	216,586, 216,514,
]
const LABELS := {
	"counter":"海铃杯报名", "exit":"返回海铃镇",
	"fan1":"看台上的孩子", "fan2":"速写画师", "fan3":"举旗的渔夫", "fan4":"背包游客",
}
# 现有居民也来观赛。若另有获选的专用人物，用同名透明图替换。
const CAST := {"counter":7,"fan1":3,"fan2":4,"fan3":0,"fan4":5}
const FEET := {
	"counter":Vector2(768,462),
	"fan1":Vector2(456,451), "fan2":Vector2(1080,451),
	"fan3":Vector2(251,674), "fan4":Vector2(1285,674),
}
const LINES := {
	"fan1":[
		"我得先学会喊六个名字。等等，这场只上三只？",
		"第一段最后那一下，我跳起来的时候鞋都飞了！",
		"过了两段啦！旁边那双小爪子也跟着拍了六回。",
		"最后三场让我喊开头，你的伙伴接着喊，好吗？",
		"冠军！你听，全场都学会了你伙伴的名字！",
	],
	"fan2":[
		"我画了六张小像。六选三的时候，你会圈哪三只？",
		"替补席上的表情最难画，眼睛都盯着场上，耳朵却朝着你。",
		"我用箭头画接力。画到一半，两只伙伴刚好在纸上碰了个头。",
		"再赢一段就能画冠军了。我先把画框擦干净。",
		"奖杯挤到画外去啦。画框刚好装得下你和伙伴们。",
	],
	"fan3":[
		"接力要留两点 EP。像收网，得给下一双手留一截绳。",
		"换人也得花一次行动。看好下一位是谁，再挥旗。",
		"同一只伙伴一场只能接力一次。我每用一次，就把一面旗卷好。",
		"药能给后备伙伴用，也得花一次行动。别光顾着盯前排。",
		"今天我把四面旗都升起来了。海风一吹，连码头都看得见！",
	],
	"fan4":[
		"自由赛里伙伴们暂时都是二十级。出场馆还和来时一样。",
		"闯关用伙伴自己的等级。我把最爱打的三只写在票背面了。",
		"我带了六只打满员赛，最小的那只偏要第一个上。",
		"你也打到最后一段啦？我把回程车票改到明天了。",
		"冠军，借我看看你的票根吧。我的那张背面写满了换人的顺序。",
	],
}
const INK := Color("163f50")
const MINT := Color("9fe6d5")
const PAPER := Color("fff6db")
const GOLD := Color("ffd367")
const CORAL := Color("ff8157")

var people := {}
var _font := SystemFont.new()


func _init(actors) -> void:
	_font.font_names = ["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	_font.font_weight = 700
	for key: String in CAST:
		var path := "res://art/arena/%s.png" % key
		if ResourceLoader.exists(path): people[key] = load(path)
		elif actors: people[key] = actors.person(CAST[key])


static func stage(marks: Dictionary) -> int:
	for n in range(4,0,-1):
		if marks.get("cup_win_"+str(3*n-1),false): return n
	return 0


static func chat(key: String, marks: Dictionary) -> String:
	if not LINES.has(key): return ""
	return LINES[key][stage(marks)]


# 没有选定内景图时按实际通行多边形绘制场地和围栏。导入正式底图后整层让位。
static func layout(c, floor_points: PackedVector2Array) -> void:
	c.draw_rect(Rect2(0,0,1536,1024),INK)
	for side in [0,1]:
		var x := 216 if side==0 else 920
		for row in 4:
			var y := 158+row*72
			c.draw_rect(Rect2(x,y,400,56),Color("245b69"))
			c.draw_rect(Rect2(x,y+45,400,5),MINT)
			for i in 8:
				c.draw_rect(Rect2(x+8+i*49,y+19,41,23),Color("327583"))
		var outer := 124 if side==0 else 1252
		c.draw_rect(Rect2(outer,598,160,164),Color("286274"))
		for i in 3:
			c.draw_rect(Rect2(outer+6,614+i*54,148,6),MINT)
	c.draw_colored_polygon(floor_points,Color("bfddd5"))
	c.draw_polyline(floor_points+PackedVector2Array([floor_points[0]]),Color("4f9b98"),7)
	c.draw_rect(Rect2(668,493,200,447),Color("5baba7"))
	for x in [678,854]:
		c.draw_rect(Rect2(x,494,4,445),PAPER)
	for row in 3:
		c.draw_rect(Rect2(701,855+row*22,134,6),MINT)
	for pos in [Vector2(489,658),Vector2(1047,658)]:
		c.draw_arc(pos,89,0,TAU,48,PAPER,5)
		c.draw_arc(pos,74,0,TAU,48,MINT,4)
		c.draw_line(pos-Vector2(88,0),pos+Vector2(88,0),PAPER,5)
		c.draw_circle(pos,25,PAPER)
		c.draw_circle(pos,17,Color("5baba7"))
	for row in 3:
		var y := 605+row*36
		c.draw_polyline(PackedVector2Array([Vector2(747,y+10),Vector2(768,y),Vector2(789,y+10)]),PAPER,5)
	c.draw_rect(Rect2(630,444,276,48),INK)
	c.draw_rect(Rect2(630,444,276,8),GOLD)
	c.draw_rect(Rect2(638,456,260,30),Color("245b69"))


func draw(c, marks: Dictionary, t: float) -> void:
	var round_won := stage(marks)
	for key: String in CAST:
		var pos: Vector2 = FEET[key]
		var desk := key=="counter"
		var idx: int = CAST[key]
		var wave := fposmod(t*1.7-idx*.38,5.0)
		var cheer := maxf(0,sin(wave*TAU)) if wave<1.0 else 0.0
		var lift := 0 if desk else roundi((3+round_won)*cheer)
		var height := 62 if desk else (44 if key=="fan1" else 54)
		var tex: Texture2D = people.get(key)
		if tex:
			var size := (tex.get_size()*minf(float(height)/tex.get_height(),72.0/tex.get_width())).round()
			c.draw_rect(Rect2(pos-Vector2(15,2),Vector2(30,4)),Color("132c4859"))
			c.draw_texture_rect(tex,Rect2(pos-Vector2(roundf(size.x*.5),size.y+lift),size),false)
		if desk:
			# 前台同时显示四组战绩，每个房间直接读取旅行档，不缓存赛果。
			_desk(c,marks,t,round_won)
		else:
			_bubble(c,pos-Vector2(0,height+14+lift),idx,t,round_won)
			if key=="fan3": _flag(c,pos-Vector2(18,20+lift),t,round_won)


func _desk(c, marks: Dictionary, t: float, won: int) -> void:
	c.draw_rect(Rect2(694,378,148,22),INK)
	c.draw_rect(Rect2(695,379,146,20),GOLD if won==4 else MINT,false,1)
	c.draw_string(_font,Vector2(700,395),LABELS.counter,HORIZONTAL_ALIGNMENT_CENTER,136,16,PAPER)
	c.draw_rect(Rect2(657,466,222,20),INK)
	for index in 12:
		var light := Vector2(665+index*17+floori(index/3.0)*6,471)
		var earned: bool = marks.get("cup_win_"+str(index),false)
		c.draw_rect(Rect2(light,Vector2(10,10)),GOLD if earned else Color("497483"))
		if earned:
			var glow := .55+.45*sin(t*3-index*.6)
			c.draw_rect(Rect2(light+Vector2(1,1),Vector2(5,3)),Color(PAPER,glow))
		if index%3==2:
			c.draw_rect(Rect2(light-Vector2(2,2),Vector2(14,14)),PAPER,false,1)


func _bubble(c, pos: Vector2, idx: int, t: float, won: int) -> void:
	c.draw_rect(Rect2(pos-Vector2(13,8),Vector2(26,16)),INK)
	c.draw_rect(Rect2(pos-Vector2(11,6),Vector2(22,12)),GOLD if won==4 else PAPER)
	c.draw_rect(Rect2(pos+Vector2(-6,8),Vector2(5,3)),INK)
	for j in 3:
		var hop := 2 if (int(t*4)+idx)%7==j else 0
		c.draw_rect(Rect2(pos+Vector2(6*j-7,-1-hop),Vector2(3,3)),INK)


func _flag(c, at: Vector2, t: float, won: int) -> void:
	c.draw_rect(Rect2(at-Vector2(2,39),Vector2(3,49)),PAPER)
	for stripe in 8:
		var wave := roundf(3*sin(t*5-stripe*.55))
		c.draw_rect(Rect2(at-Vector2(5+stripe*3,37-wave),Vector2(3,17-stripe)),GOLD if won==4 else CORAL)
