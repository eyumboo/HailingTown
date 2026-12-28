extends SceneTree
## 0.2.6 竞技场。真实控制器、地图点位和绘制回调，进度为内存字典。
const Explorer := preload("res://core/explorer.gd")
const Residents := preload("res://world/residents.gd")
const Alcove := preload("res://world/alcove.gd")
const Interior := preload("res://world/room_life.gd")
const Hall := preload("res://world/cup_hall.gd")
const TownLife := preload("res://ui/town_life.gd")
const START := Vector2(764,444)
const DOOR := Vector2(570,666)
const WALK := [START,Vector2(764,376),Vector2(368,376),Vector2(368,748),Vector2(751,748),
	Vector2(751,661),Vector2(650,661),Vector2(650,666),DOOR]
const KEYS := ["W24","A142","S135","D138","W31","A68"]
const AXES := {"W":Vector2.UP,"A":Vector2.LEFT,"S":Vector2.DOWN,"D":Vector2.RIGHT}
const DT := 1.0/60.0
var ex := Explorer.new()
var people := Residents.new()
var trip := {"zone":"town","marks":{},"cooldowns":{}}
var checks := 0
var errors := 0
var frames := 0
var draws := 0


class Visitor:
	var journey: Dictionary
	var explorer: Explorer
	var registrations := 0
	var line := ""

	func _cup() -> void:
		registrations+=1

	func _notice(value: String) -> void:
		line=value


func _initialize() -> void:
	_run.call_deferred()


func _check(value: bool, title: String) -> void:
	checks+=1
	if value: return
	errors+=1
	if errors<20: printerr("FAIL ",title)


func _run() -> void:
	root.add_child(ex)
	ex.start("a1")
	ex.set_physics_process(false)
	ex.add_child(people)
	ex.move_child(people,ex.player.get_index())
	people.setup("town",trip)
	_check(_entrance()==true,"入口及 M 定位")
	for hero: String in ["a1","c2"]:
		ex.start(hero)
		_check(_keys(hero)==true,hero+" 连续按键")
		ex.visit_zone("town",START,{},false)
		_check(_walk(WALK) and people.nearby(ex.player.position).get("id")=="arena",hero+" 走到门口")
		_check(await _visit(hero)==true,hero+" 进出场馆")
		var reverse := WALK.duplicate()
		reverse.reverse()
		_check(_walk(reverse) and ex.player.position.distance_to(START)<.1,hero+" 原路返回")
		_check(await _visit_again()==true,hero+" 重访与场景清理")
	ex.free()
	print("WALK frames=",frames," draw callbacks=",draws)
	print("P13_02 checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _entrance() -> bool:
	var life := TownLife.new()
	life.residents=people
	var view := {"places":ex.home.landmarks(),"journey":trip}
	life.map_places(view)
	life.map_places(view)
	var marks: Array=view.places.filter(func(place): return place.get("site")=="arena")
	_check(marks.size()==1 and marks[0].pos==DOOR and marks[0].title=="海铃竞技场","M 唯一标记")
	_check(people.nearby(START).is_empty(),"广场无误触")
	_check(ex._can_stand(DOOR) and people.nearby(DOOR).get("kind")=="door","入口可站")
	for item in Residents.sites("town"):
		if item.id=="arena": continue
		var drift: float = Residents.STRIDE[item.art].length() if item.kind=="npc" else 0.0
		_check(item.pos.distance_to(DOOR)-drift>2*Residents.REACH,"远离 "+item.id)
		_check(people.nearby(item.pos).get("id")==item.id,"保留 "+item.id)
	_check(people.nearby(Vector2(635,666)).get("id")=="arena","门口范围边界")
	_check(people.nearby(Vector2(636,666)).is_empty(),"超过范围")
	for x in range(500,645,4):
		for y in [706,728,733,750,770]:
			_check(people.nearby(Vector2(x,y)).is_empty(),"花墙和海滨步道无误触")
	return true


func _keys(hero: String) -> bool:
	for hz: int in [30,60,120]:
		ex.visit_zone("town",START,{},false)
		for cmd: String in KEYS:
			for i in roundi(int(cmd.substr(1))*hz/60.0):
				ex._advance(AXES[cmd[0]],1.0/hz)
				if not ex._can_stand(ex.player.position): return false
		_check(people.nearby(ex.player.position).get("id")=="arena",hero+" 按键实走 "+str(hz))
		if hz==60: _check(ex.player.position.distance_to(DOOR)<1,hero+" 抵达门阶")
		print("KEYS ",hero," ",hz," Hz ",ex.player.position)
	return true


func _walk(path: Array) -> bool:
	for target: Vector2 in path:
		var delta := target-ex.player.position
		var dir := delta.sign()
		if absf(delta.x)<.1: dir.x=0
		if absf(delta.y)<.1: dir.y=0
		var length := delta.length()
		while length>.01:
			var step := minf(Explorer.MOVE_SPEED*DT,length)
			ex._advance(dir,step/Explorer.MOVE_SPEED)
			if not ex._can_stand(ex.player.position): return false
			length-=step
			frames+=1
		if ex.player.position.distance_to(target)>.1: return false
	return true


func _visit(hero: String) -> bool:
	var at_door := ex.player.position
	var room := Alcove.new()
	room.setup("arena")
	people.hide()
	ex.enter_room(room,"arena")
	ex.camera.zoom=Vector2.ONE
	ex.camera.force_update_scroll()
	var props := Interior.new()
	room.add_child(props)
	props.setup("arena",room.points(),trip)
	var life := TownLife.new()
	life.room="arena"
	life.props=props
	var visitor := Visitor.new()
	visitor.explorer=ex
	visitor.journey=trip
	_check(TownLife.Jobs.ROOMS.get("arena")=="海铃竞技场","总控房间名称")
	room.draw.connect(func(): draws+=1)
	props.draw.connect(func(): draws+=1)
	var start := ex.player.position
	_check(start==room.spawn_position() and ex._can_stand(start) and props.nearby(start)=="","入馆不误触")
	_check(ex.current_zone=="arena" and ex.town==room,"进入场馆")
	_check(not Geometry2D.triangulate_polygon(room._floor.points).is_empty(),"看台和出口轮廓")
	_check(props.pins.size()==6 and props.pins.has_all(["exit","counter","fan1","fan2","fan3","fan4"]),"交互接口")
	var copy:=room.points()
	copy.counter=Vector2.ZERO
	_check(room.points().counter==props.pins.counter and props.pins.counter!=Vector2.ZERO,"外部不改动坐标")
	for p in [Vector2(768,479),Vector2(456,451),Vector2(1080,451),Vector2(251,674),
			Vector2(1285,674),Vector2(90,650),Vector2(768,958),Vector2(525,903)]:
		_check(not room.can_walk(p),"柜台、人物背后和墙外不可走 "+str(p))
	for key: String in props.pins:
		var point: Vector2=props.pins[key]
		_check(ex._can_stand(point) and start.distance_to(point)>110,key+" 互动脚印")
		_check(props.label(key)!="" and props.offered(key) and props.nearby(point)==key,key+" 可交互")
		for other: String in props.pins:
			if key!=other: _check(point.distance_to(props.pins[other])>212,key+" 交互圈分开 "+other)
		var via := Vector2(point.x,start.y)
		_check(_walk([via,point]) and props.nearby(ex.player.position)==key,key+" 可实走到")
		if key!="exit":
			visitor.line=""
			_check(life.interact(visitor),key+" 进入房间交互分支")
			if key=="counter": _check(visitor.registrations==1,"报名入口被调用")
			else: _check(visitor.line!="" and visitor.line==props.chat(key),key+" 显示对应对话")
		_check(_walk([via,start]),key+" 可原路返回")
	_check(visitor.registrations==1,"交谈不误触报名")
	_check(props.nearby(props.pins.counter+Vector2(0,106))=="counter","柜台边界")
	_check(props.nearby(props.pins.counter+Vector2(0,107))=="","柜台外")
	_check(props.nearby(props.pins.exit-Vector2(0,76))=="","出口外")
	_check(props.nearby(props.pins.exit-Vector2(0,75))=="exit","出口内")
	_check(props.chat("unknown")=="" and props.label("unknown")=="" and not props.offered("unknown"),"无效交互")
	_check(_walk([props.pins.counter+Vector2(0,60)]) and props.nearby(ex.player.position)=="counter","直行报名")
	ex._advance(Vector2.UP,1)
	_check(ex._can_stand(ex.player.position) and ex.player.position.y>492 and props.nearby(ex.player.position)=="counter","推住柜台可报名")
	_check(await _talk(room,props)==true,"现场更新对白和战绩")
	_check(_walk([props.pins.exit-Vector2(0,24)]) and props.nearby(ex.player.position)=="exit","柜台直行离开")
	ex._advance(Vector2.DOWN,1)
	_check(ex._can_stand(ex.player.position) and props.nearby(ex.player.position)=="exit","南墙出口")
	ex.visit_zone("town",at_door,{},false)
	people.show()
	_check(ex.town==ex.home and ex.player.position==at_door and people.nearby(at_door).get("id")=="arena","原门外落点")
	var before:=props.clock
	props._process(1)
	_check(props.clock==before,"隐藏时暂停")
	room.free()
	print("VISIT ",hero," ",at_door," -> ",start," -> counter, 4 fans, exit")
	return true


func _talk(room: Alcove, props: Interior) -> bool:
	trip.marks.clear()
	var lines := {}
	var font := people._font
	for key in Hall.CAST:
		_check(props._hall.people.get(key)!=null,key+" 人物贴图")
	for k in 13:
		if k>0: trip.marks["cup_win_"+str(k-1)]=true
		var before: Dictionary=trip.marks.duplicate()
		var stage := floori(k/3.0)
		_check(Hall.stage(trip.marks)==stage,"第 "+str(k)+" 场胜场")
		for key: String in Hall.LINES:
			var text := props.chat(key)
			var index := key+str(stage)
			if index in lines: _check(text==lines[index],key+" 同段保持")
			else:
				_check(text!="" and text not in lines.values(),key+" 五段各不相同")
				_check(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x<=800,key+" 对白一行")
				lines[index]=text
		_check(trip.marks==before,"只读赛果")
		var prior:=draws
		room._process(.2)
		props._process(.2)
		await process_frame
		await process_frame
		_check(draws>=prior+2,"室内和观众绘制 "+str(k))
	_check(lines.size()==20,"四人共二十句")
	return true


func _visit_again() -> bool:
	var room:=Alcove.new()
	room.setup("arena")
	ex.enter_room(room,"arena")
	var props:=Interior.new()
	room.add_child(props)
	props.setup("arena",room.points(),trip)
	_check(props.chat("fan1").contains("冠军"),"重访保留赛果")
	trip.marks.clear()
	_check(not props.chat("fan1").contains("冠军"),"清空后恢复开场")
	for id in ["station","lab","smith","grove","grotto"]:
		room.setup(id)
		props.setup(id,room.points(),trip)
		_check(props.chat("fan1")=="" and not props.pins.has("fan1") and props._hall==null,id+" 没有场馆残留")
		await process_frame
	ex.visit_zone("town",START,{},false)
	room.free()
	return true
