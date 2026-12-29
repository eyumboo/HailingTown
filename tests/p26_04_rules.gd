extends SceneTree
## 不依赖地图渲染或最终 Boss 的快速回归。按行解锁，逐一移除前置，验证两类入口都得遵守。
const Journey := preload("res://core/journey.gd")
const Trip := preload("res://ui/amber_trip.gd")
const SkyTrip := preload("res://ui/sky_trip.gd")
const Duel := preload("res://battle/duel.gd")
const Station := preload("res://ui/amber_panel.gd")
const Chart := preload("res://ui/sky_chart.gd")
const ANSWERS := {"sands":[2],"bonefield":[3,1,2],"jadepool":[1,3],"sandrift":[2,1,2,3],"sunken":[2,1,3]}
var t := Journey.new()
var a := Trip.new()
var sky := SkyTrip.new()
var checks := 0
var errors := 0
var picked := []
var shots := "--shots" in OS.get_cmdline_user_args()


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, text: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	push_error("P26_04_RULES "+text)


func key(page, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	page.handle(event)


func shot(label: String) -> void:
	if not shots: return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("user://rule_"+label+".png") == OK,label)


func _locks() -> void:
	check(Trip.ROUTES == Journey.AMBER_ZONES,"八区")
	for z in Trip.ROUTES:
		t.marks["visit_"+z] = true
		check(not a.can_visit(t,z),z+" 未重启")
	t.marks.sky_altar = true
	check(not a.can_visit(t,"sands") and a.site(t) == ["skytemple","altar"],"未定位")
	t.marks.amber_portal = true
	for pair in Trip.STEPS:
		var z: String = pair[0]
		var id: String = pair[1]
		t.zone = z
		check(a.site(t) == pair and a.objective(t)!="",z+" 当前目标 "+id)
		check(a.can_visit(t,z),z+" 允许已访")
		t.marks.erase("visit_"+z)
		check(a.can_visit(t,z) == (z=="sands"),z+" 首访")
		t.marks["visit_"+z] = true
		for i in range(Trip.ROUTES.find(z)+1,Trip.ROUTES.size()):
			check(not a.can_visit(t,Trip.ROUTES[i]),"未完成 "+id+" 跳关")
		t.marks[a.flag(z,id)] = true
	for pair in Trip.STEPS:
		var effect := a.flag(pair[0],pair[1])
		t.marks.erase(effect)
		if pair[0] != "hourtemple": check(not a.can_visit(t,"hourtemple"),"缺少 "+effect)
		t.marks[effect] = true
	check(a.count(t) == 5 and a.can_visit(t,"hourtemple"),"终点")
	check(a.pin(t,"mirage")!="" and a.pinned(t)=="mirage","沙海航标")
	t.marks.bay_portal = true
	sky.pin(t,"skycity")
	check(sky.pinned(t)=="skycity" and a.pinned(t)=="","跨界清除航标")
	check("天空王城" in a.objective(t),"沙海内显示群岛航标")
	a.pin(t,"mirage")
	check(a.pinned(t)=="mirage" and sky.pinned(t)=="","跨界反向清除")
	t.zone = "skydock"
	check("万镜王城" in sky.objective(t),"群岛内显示沙海航标")


func _puzzles() -> void:
	for z in ANSWERS:
		t.zone = z
		t.marks[a.flag(z,"past")] = true
		t.marks.erase(a.flag(z,"dial"))
		var page := Station.new()
		root.add_child(page)
		page.open(a,t,"dial")
		picked.clear()
		page.done.connect(picked.append)
		check(page.puzzle,z+" 机关")
		key(page,KEY_ENTER)
		check(picked.is_empty() and not page.feedback.is_empty(),z+" 错误不通过")
		key(page,KEY_R)
		check(page.steps==0 and page.feedback.is_empty() and page.gates==[false,true,false],z+" 重置")
		var seq: Array = ANSWERS[z]
		for i in seq.size():
			key(page,KEY_1+seq[i]-1)
			check(page.cursor==seq[i]-1 and picked.is_empty(),z+" 选择不提交")
			if i==seq.size()-1: await shot(z)
			key(page,KEY_ENTER)
		key(page,KEY_ENTER)
		check(picked == ["dial"] and not t.marks.has(a.flag(z,"dial")),z+" 面板只反馈一次")
		page.free()
		t.marks[a.flag(z,"dial")] = true
		if z in ["jadepool","sunken"]:
			var step := "well" if z=="jadepool" else "bridge"
			t.marks.erase(a.flag(z,step))
			check(a.site(t)==[z,"dial"],z+" 先切回现世")
			t.marks.erase(a.flag(z,"past"))
			check(a.site(t)==[z,step],z+" 现世目标")
			t.marks[a.flag(z,step)] = true


func _teams() -> void:
	var c := {"journey":t,"sky":sky}
	for z in ["bonefield","sandrift"]:
		for past in [false,true]:
			if past: t.marks[a.flag(z,"past")] = true
			else: t.marks.erase(a.flag(z,"past"))
			var team := a.elite_team(c,z)
			var gear := ("watch" if past else "ballast") if z=="bonefield" else ("pact" if past else "fury")
			var duel := Duel.new()
			check(duel.start_trainer([sky.fighter("sun01",40)],team),z+" 训练师")
			var state := duel.snapshot()
			check(state.teams[1].size()==(3 if z=="bonefield" else 4),gear+" 队长")
			for i in team.size():
				var foe: Dictionary = state.teams[1][i]
				check(foe.id==Trip.DECKS[z][i] and foe.gear==gear and foe.stage==2,gear+" 队员")
				check(Station.Roster.texture(foe.id)!=null,foe.id+" 守卫预览图")
				check(foe.level==(34 if z=="bonefield" else 36)+i and foe.hp==foe.max_hp,gear+" 练度")
				if gear=="ballast": check(foe.speed==roundi(team[i].speed*0.88),"锚链降速")
			check(state.teams[1][0].ep==(3 if gear=="pact" else 2),gear+" 首发 EP")


func _run() -> void:
	_locks()
	await _puzzles()
	_teams()
	t.zone = "hourtemple"
	var page := Chart.new()
	root.add_child(page)
	page.open(sky,t,"map",false)
	check(page.world==2 and page.current==7,"F4 沙海")
	await shot("chart")
	key(page,KEY_E)
	check(page.mainland,"E 到海铃")
	key(page,KEY_E)
	check(page.world==1,"E 到群岛")
	key(page,KEY_TAB)
	check(page.mainland,"保留原 Tab")
	page.free()
	print("P26_04_RULES checks=",checks," errors=",errors)
	quit(1 if errors else 0)
