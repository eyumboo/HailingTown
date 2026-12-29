extends SceneTree
## 隔离测试。只用内存队伍和对战，不加载旅行档。

const Boss := preload("res://battle/medusa.gd")
const Duel := preload("res://battle/duel.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Runner := preload("res://battle/runner.gd")
var checks := 0
var failures := 0


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	if failures <= 12: printerr("FAIL ",label)


func _unit(id: String, level := 18) -> Dictionary:
	var u := Species.make(id)
	u.stage = Growth.Forms.count_for(id)-1
	u.level = level
	u.iv = [2,2,2,2,2,2]
	u["trait"] = {"name":"坚韧"}
	Growth.ensure(u)
	Growth.auto_spend(u)
	Growth.equip(u,3,Growth.SIGNATURE_INDEX)
	u.hp = u.max_hp
	return u


func _parts(hard: bool,tide: int) -> void:
	var boss := Boss.new(hard,tide)
	_check(boss.body.level == (20 if hard else 18),"等级")
	_check(not boss.select_part(2) and boss.parts[2].hp==0,"幻象未出现")
	var first: int = boss.body.hp
	for i in 3:
		var skill := boss.move()
		_check(skill==boss.move() and not boss.charging,"预览不推进")
		boss.finish_action()
	_check(boss.charging and boss.move().name=="千灯雷暴","首轮蓄雷")
	_check(boss.select_part(1),"可攻触手")
	boss.take_hit(1)
	_check(boss.charging and not boss.staggered,"未击破不打断")
	boss.take_hit(boss.parts[1].hp)
	_check(boss.part==0 and not boss.select_part(1) and boss.body.hp==first,"破腕不溢出")
	_check(not boss.charging and boss.staggered and boss.move().name=="余光荡漾","破腕反制")
	boss.finish_action()
	boss.take_hit(ceili(first*.30))
	_check(boss.stage==2 and boss.parts[2].hp>0,"幻象激活")
	var attack := {}
	_check(boss.preview(101,attack)==51 and attack.mirrored==50,"单数伤害取整")
	boss.finish_action()
	boss.finish_action()
	_check(boss.select_part(2) and boss.preview(101,{})==101,"幻象不保护自身")
	boss.take_hit(999)
	_check(boss.part==0 and boss.staggered and not boss.charging and not boss.select_part(2),"幻象破灭")
	boss.finish_action()
	boss.take_hit(ceili(first*.39))
	_check(boss.stage==3 and boss.move().name=="引潮蓄雷","雷暴阶段")
	boss.finish_action()
	boss.take_hit(boss.remaining-1)
	_check(boss.charging and boss.remaining==1,"蓄力计数")
	boss.take_hit(1)
	_check(not boss.charging and boss.staggered and boss.remaining==0,"命中本体打断")
	boss.finish_action()
	boss.finish_action()
	_check(boss.charging and boss.move().power==81+(15 if tide==2 else 0),"高潮雷暴和破腕")
	boss.finish_action()
	_check(not boss.charging and boss.remaining==0,"雷暴释放")
	boss.take_hit(9999)
	_check(boss.body.hp==0 and not boss.charging,"击倒")


func _response(force_replace: bool) -> void:
	var d := Duel.new()
	_check(d.start_medusa([_unit("tide"),_unit("bay05"),_unit("bay08")],true,2),"进入战斗")
	d.enable_replacements(true)
	d._boss._beats = 2
	for i in 3: d._battle.set_speed(0,i,1)
	if force_replace: d._teams[0][0].hp=1
	d._battle.shift_bar(1,100)
	var event := d.resolve_auto(1)
	_check(event.name=="引潮蓄雷" and d.snapshot().charging,"手动预备")
	if force_replace:
		_check(d.snapshot().pending_replacement and d.forecast(2)[0]==0 and d.replace_with(2),"替补也能应对")
	_check(d.snapshot().ready==0,"极慢队员可反制")
	var unguarded: int = d.options(1)[0].damage
	_check(d.resolve(0,2).kind=="guard","可防御")
	_check(d.options(1)[0].damage<=ceili(unguarded*.5),"落雷可减伤")


func _fight(hard: bool,tide: int,ids: Array,expected: String) -> void:
	var team := []
	for id in ids: team.append(_unit(id,20 if hard else 18))
	if expected=="lost": team[0].hp=1
	var start := team.duplicate(true)
	var runner := Runner.new()
	_check(runner.start_medusa(team,hard,tide),"开始")
	runner.enable_replacements(true)
	var stages: Array = []
	for i in 900:
		var state := runner.snapshot()
		if state.stage not in stages: stages.append(state.stage)
		if runner.phase=="result": break
		if runner.phase in ["choice","replace"]:
			_check(runner.submit_auto(),"自动行动")
		else: runner.advance(3)
	var result := runner.snapshot()
	print("medusa ",hard,"/",tide,"  ",result.outcome," turns ",result.turns," stages ",stages," rival ",result.parts[0].hp)
	_check(runner.phase=="result" and result.outcome==expected,"战斗结束 "+expected)
	_check(team==start,"不写回队伍")
	_check(runner.start_medusa(team,hard,tide) and runner.snapshot().stage==1 and runner.snapshot().parts[2].hp==0,"重赛")


func _initialize() -> void:
	seed(213)
	var group := ["ember","tide","ex18","bay04","bay07","bay03"]
	for hard in [false,true]:
		for tide in 3:
			_parts(hard,tide)
			_fight(hard,tide,group,"won")
	_response(false)
	_response(true)
	_fight(true,2,["bay05"],"lost")
	print("P20_03 checks=",checks," errors=",failures)
	quit(1 if failures else 0)
