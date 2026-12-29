extends SceneTree
const Journey:=preload("res://core/journey.gd")
const Legends:=preload("res://core/legends.gd")
const Board:=preload("res://ui/legend_board.gd")
const Trip:=preload("res://ui/legend_trip.gd")
const Habitats:=preload("res://core/habitats.gd")
var checks:=0
var errors:=0


func _check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<20: push_error("P26_02 "+msg)


func _initialize()->void:
	if not OS.get_environment("APPDATA").replace("\\","/").contains("/.tools/runtime-p26"):
		push_error("P26_02 requires .tools/runtime-p26 isolation")
		quit(1)
		return
	for clip:String in Board.GAMES:
		var board:=Board.new()
		board.reset(clip)
		var steps:=[]
		for i in 24:
			if board.solved(): break
			var before:=board.value.duplicate()
			var k:=board.guide()
			if k<0:break
			board.press(k)
			board.undo()
			_check(board.value==before,clip+" 撤回")
			board.press(k)
			steps.append(k+1)
		_check(board.solved() and steps.size()>=3,clip+" 盘面可解")
		print(clip," ",steps)
	for hero in ["a1","c2"]: _core(hero)
	print("P26_02 checks=",checks," errors=",errors)
	quit(int(errors>0))


func _core(hero:String)->void:
	var t:=Journey.new()
	t.hero=hero
	var ctrl:=Trip.new()
	_check(ctrl.rows(t).size()==10 and not Legends.row(t,"sun19").open,"初始锁")
	for item in Legends.IDS:
		var start:=t.bag.duplicate(true)
		var id:String=item
		var info:=Legends.row(t,id)
		t.travel_to(info.zone)
		Legends.track(t,id)
		_check(ctrl.pin(t)==id and not Legends.can_watch(t,id),id+" 独立追踪")
		_check(Legends.recruit(t,id,true)=="",id+" 禁止抢领奖励")
		_check(Legends.resolve(t,id,id)!="" and Legends.can_watch(t,id),id+" 正篇解锁")
		_check(Legends.resolve(t,id,id)=="",id+" 重播不结算")
		if not info.limited:
			var item_id:String=info.gift.keys()[0]
			_check(t.bag[item_id]==start.get(item_id,0)+info.gift[item_id] and ctrl.pin(t)=="",id+" 回报")
			continue
		_check(not id in Habitats.members(info.zone) and not t.Hunt.valid_site(info.zone,id),id+" 不可野捕")
		t.hunt.start_event(id)
		_check(t.hunt.event.is_empty(),id+" 无异动")
		var unit:Dictionary=(t.party+t.storage).back()
		_check(unit.id==id and unit.stage==0 and not unit.get("rare",false) and unit.locked,id+" 首次加入")
		if id in Legends.AWAKEN:
			unit.nickname="留声"
			unit.level=40
			t.Growth.ensure(unit)
			t.collect_evolutions()
			var old_iv=unit.iv.duplicate()
			_check(unit.stage==0 and not Legends.done(t,id) and t.Forms.crystal_level(id,0)==0,id+" 正篇前不可进化")
			_check(Legends.recruit(t,id,true)=="",id+" 觉醒前无珍稀")
			t.file_path="user://legend-before-"+hero+"-"+id+".json"
			_check(t.save(),id+" 觉醒前存档")
			var paused:=Journey.new()
			paused.restore(t.file_path)
			var original:Array=(paused.party+paused.storage).filter(func(p):return p.id==id)
			_check(paused.loaded and Legends.second(paused,id) and original.size()==1 and original[0].stage==0 and original[0].iv==old_iv,id+" 高等级幼体读档保留")
			t.travel_to(Legends.SECOND[id].zone)
			var clip:=id+"_rise"
			_check(Legends.resolve(t,id,clip)!="" and Legends.resolve(t,id,clip)=="",id+" 额外事件仅一次")
			_check(Legends.can_watch(t,clip) and unit.stage==1 and unit.nickname=="留声" and unit.iv==old_iv and unit.name==Legends.FINAL[id],id+" 原位变化")
		else:
			if id in ["sun17","sun20"]:
				unit.level=10
				t.Growth.ensure(unit)
				t.collect_evolutions()
				_check(unit.stage==1,id+" 十级进化")
			unit.level=maxi(20,unit.level)
			t.Growth.ensure(unit)
			t.collect_evolutions()
			_check(unit.stage==(2 if id in ["sun17","sun20"] else 0),id+" 正确终形")
		t.travel_to(info.zone)
		_check(Legends.recruit(t,id,true)!="" and Legends.recruit(t,id,true)=="",id+" 仅一次珍稀")
		var shiny:Dictionary=(t.party+t.storage).back()
		_check(shiny.get("rare",false) and not is_same(shiny,unit) and t.hunt.caught[id]==shiny.stage and shiny.stage==t.Forms.count_for(id)-1,id+" 独立珍稀")
		_check(t.seen.has(id) and t.collection().has(id) and ctrl.pin(t)=="",id+" 登记并取消导航")
	_check(t.party.size()==6 and t.storage.size()==8 and t.hunt.caught.size()==6 and Legends.can_watch(t,"end"),"全篇")
	t.file_path="user://legend-02-"+hero+".json"
	_check(t.save(),"V17 写入")
	var read:=Journey.new()
	read.restore(t.file_path)
	_check(read.loaded and read.hero==hero and read.marks==t.marks and read.hunt.caught==t.hunt.caught and read.collection()==t.collection() and read.bag==t.bag,"V17 读回")
	_check(Legends.count(read)==10,"十篇记录")
	var full:=Journey.new()
	full.travel_to("meadow")
	full.bag.group=full.MAX_COUNT
	_check(Legends.resolve(full,"ember","ember")=="" and not Legends.done(full,"ember"),"背包溢出不丢奖励")
