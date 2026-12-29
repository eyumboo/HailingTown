extends RefCounted
## 当前地图的一帧生态。只在明雷走完、接触已经判定后读取脚底，绝不推进遭遇的随机数。
const Habits := preload("habits.gd")
const Tide := preload("bay/ecology.gd")
const Paint := preload("biology_paint.gd")
const CYCLE := 8.0
const SPECIAL := {
	"oat":"抖落麦穗","ex50":"接穗藏粮","ex14":"登高放哨","ex01":"抱果避险","lamp":"灯囊应答",
	"reed":"衔苇筑巢","spark":"引砂起跳","ex16":"燕群列阵","ex17":"逐风追籽","ember":"拨炭取暖",
	"ex02":"弹籽播种","crag":"砾石划界","ex10":"击石争滩","tide":"托珠送泡","ex06":"拨弦还音",
	"ray":"引鱼伴泳","ex07":"跃水捕虫","ex25":"顶贝嬉戏","ex11":"拾枫铺窝","ex04":"振翅摇枫",
	"ex18":"蝌群应雷","ex26":"合叶拟竹","ex42":"吐丝缀月","ex19":"招钳敲石","ex31":"推石回潮",
	"ex39":"循磁定向","ex29":"伏地扑叶","bay02":"泉眼托贝","bay03":"育苗开花","bay05":"推沙堆堤",
	"bay09":"墨斑伏礁","sky05":"合瓣拟兰","sky15":"引日聚辉","sky16":"折光回羽","sky07":"鼻角引雷",
	"sky19":"鼓喉回声",
}
# 每一对只绘一次传递物，取双方当帧真实位置。离开了同伴所在地图也有独处动作。
const PAIRS := {
	"oat":"ex50","tide":"ex06","crag":"ex10","ex04":"ex11",
	"ex19":"ex31","sky15":"sky16",
}


class Actor:
	var id: String
	var gait: String
	var nest: Vector2
	var at: Vector2
	var pace := 0.0
	var stride := 0.0
	var t := 0.0
	var phase := 0.0
	var alert := false
	var approach := 0.0
	var noticed := -100.0
	var alarm := -100.0
	var bright := false
	var resting := false
	var right := false
	var turn_at := 0.0
	var peer := ""
	var calling := false
	var bearing := Vector2.RIGHT
	var lift := 0.0
	var lean := 0.0
	var stretch := 0.0
	var fold := 0.0

	func _init(key: String, home: Vector2, start: Vector2) -> void:
		id = key
		gait = Habits.gait(key)
		nest = home
		at = start
		stride = (key.hash()%71)*.08

	func track(land, dt: float) -> void:
		t = land._clock
		var foot: Vector2 = land.positions[id]
		var travel := at.distance_to(foot)
		if dt>0:
			pace = move_toward(pace,clampf(travel/(dt*32.0),0.0,1.0),dt*6.0)
			stride += minf(travel,38.0)*(.14 if gait=="重" else .23)
		at = foot
		resting = land._motion.has(id) and not land._motion[id].activity.is_empty()
		bright = id in Tide.PLAN and land.tide==Tide.PLAN[id][0]
		var close: bool = land._aware.get(id,false) or at.distance_to(land._last_feet)<(112 if alert else 86)
		if close and not alert: noticed = t
		alert = close
		approach = move_toward(approach,1.0 if close else 0.0,dt*(3.8 if close else 1.35))
		if at.distance_squared_to(land._last_feet)>1 and land._last_feet.is_finite():
			bearing = at.direction_to(land._last_feet)
		phase = fposmod(t/CYCLE+float(id.hash()%41)/41.0,1.0)
		peer = ""
		alarm = -100.0
		calling = false

	func pose(dt: float, facing: bool, friend: Actor) -> void:
		# 只在递接动作期间看向伙伴。接近时立即交还原朝向，视觉转身也保留最短间隔。
		var turn := facing
		if friend and not alert and phase>.095 and phase<.86 and absf(friend.at.x-at.x)>16:
			turn = friend.at.x>at.x
		if turn != right and t >= turn_at:
			right = turn
			turn_at = t+.32
		var side := 1.0 if right else -1.0
		var beat := sin(stride)
		var breath := sin(2.9*t+stride*.24)
		var flinch := sin(PI*clampf((t-noticed)/.52,0,1))
		lean = .018*breath
		stretch = .025*breath + flinch*.08
		lift = flinch*4
		match gait:
			"翼":
				lift += (1.0+sin(5*t+stride*.18))*1.7*pace
				lean += .055*beat*pace
			"游":
				lean += .085*sin(4.5*t+stride*.42)*pace
				lift += (1+breath)*pace
			"跃":
				stretch += .065*pace*beat
				lift += 3*maxf(0,beat)*pace
			"爬":
				lean += .043*pace*beat
				stretch += .036*pace*beat
			_:
				lift += absf(beat)*pace*(1.5 if gait=="重" else 2.5)
				lean += .043*beat*pace
		var u := phase
		var tuck := 0.0
		if friend:
			var pitch := sin(PI*smoothstep(.14,.33,u))
			var catch := sin(PI*smoothstep(.43,.63,u))
			var mirror := catch if calling else pitch
			var spring := pitch if calling else catch
			lift += spring*7
			lean += side*(spring*.15-mirror*.11)
			stretch += spring*.08-mirror*.08
		match id:
			"ex14":
				var stand := maxf(approach,1.0-smoothstep(1.3,2.6,alarm)) if alarm>=0 else approach
				stretch += stand*.19
				lift += stand*3
			"lamp","ex01":
				if alarm>0: tuck = smoothstep(0,.25,alarm)*(1-smoothstep(1.0,2.1,alarm))
			"oat","bay05","bay03":
				lean += side*.24*sin(PI*smoothstep(.05,.30,u))
			"ex16","ray","ex18":
				lift += sin(PI*u)*3.5+approach*3
			"ex26","bay09","sky05":
				tuck = maxf(approach,smoothstep(.19,.37,u)*(1-smoothstep(.65,.86,u)))
			"ex07","ex17","ex29","ex25":
				var leap := sin(PI*smoothstep(.25,.54,u))
				lift += leap*(17 if id=="ex07" else 10)
				lean += side*(u-.39)*leap*2.3
				stretch -= .12*sin(PI*smoothstep(.13,.25,u))
			"reed","ex11","ex42":
				lean += side*.23*sin(PI*smoothstep(.52,.71,u))
			"sky19","sky07","ember","bay02":
				stretch += .12*sin(PI*smoothstep(.17,.46,u))
				lean -= side*.12*sin(PI*smoothstep(.29,.56,u))
		fold = move_toward(fold,tuck,dt*4)
		stretch = clampf(stretch-fold*.22,-.24,.26)
		lean = clampf(lean,-.32,.32)


var actors: Dictionary[String,Actor] = {}


func step(land, dt: float) -> void:
	for id: String in land.positions:
		if not land.is_present(id):
			actors.erase(id)
			continue
		if not actors.has(id):
			actors[id] = Actor.new(id,land._nests[id],land.positions[id])
			actors[id].right = land._facing_right.get(id,false)
		actors[id].track(land,dt)
	for id: String in PAIRS:
		var other: String = PAIRS[id]
		if not actors.has(id) or not actors.has(other): continue
		var a := actors[id]
		var b := actors[other]
		if a.alert or b.alert or a.at.distance_squared_to(b.at)>335*335: continue
		a.peer = other
		a.calling = true
		b.peer = id
		a.phase = fposmod(a.t/CYCLE,1.0)
		b.phase = a.phase
	if actors.has("ex14"):
		var watch := actors["ex14"]
		# 玩家惊动哨兵时立刻重发警报；远处每圈有一次巡哨。应答沿视线错开。
		var elapsed := fposmod(watch.t-(watch.noticed if watch.noticed>=0 else 1.25),CYCLE)
		watch.alarm = elapsed
		for id: String in ["ex01","lamp"]:
			if actors.has(id):
				var neighbor := actors[id]
				neighbor.alarm = elapsed-(.58 if id=="ex01" else .89)
	for id: String in actors:
		var a := actors[id]
		a.pose(dt,land._facing_right.get(id,false),actors.get(a.peer))


func label(id: String) -> String:
	if not actors.has(id) or not SPECIAL.has(id): return ""
	var a := actors[id]
	if id in ["lamp","ex01","ex14"] and a.alarm>=0 and a.alarm<=2.4: return SPECIAL[id]
	if a.phase<.12 or a.phase>.84: return ""
	if (id in PAIRS or id in PAIRS.values()) and a.peer.is_empty(): return ""
	if id in ["lamp","ex01","ex14"]: return ""
	return SPECIAL[id]


## 原贴图沿用自己的左右基准与珍稀朝向，所有绘制都以脚底为锚点。
func paint(c, id: String, tex: Texture2D, at: Vector2, size: Vector2, flip: float,
		rise: float, tilt: float, rest: String, age: float) -> Vector2:
	var a: Actor = actors.get(id)
	var right: bool = c._facing_right.get(id,false)
	var scale := Vector2.ONE
	if a:
		if a.right!=right: flip = -flip
		right = a.right
		rise += a.lift
		tilt += a.lean
		scale = Vector2(1.0-.45*a.stretch,1.0+a.stretch)
		Paint.ground(c,a,actors,size)
	var origin := at-Vector2(0,roundf(rise))
	c.draw_set_transform(origin,tilt,Vector2(flip,1)*scale)
	c.draw_texture_rect(tex,Rect2(Vector2(-size.x*.5,-size.y),size),false)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if a: Paint.front(c,a,origin,size*scale)
	if not rest.is_empty() and label(id).is_empty():
		Habits.breathe(c,at,size,rest,age,right)
	return origin
