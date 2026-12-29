extends RefCounted
## 巨兽腹地与岸上共用同一份旅程。存档的脚下坐标始终是干礁，洞内进度由机关记号还原。
const LANDING := Vector2(406,620)
const TITLE := "巨兽腹地"
const NAMES := {"elite":"守桥的三只精灵","boss":"悬蜜双生兰","hard":"悬蜜双生兰 · 盛放"}
const PAY := {"elite":850,"boss":2000,"hard":2800}
const EXP := {"elite":460,"boss":740,"hard":880}
const BUDS := ["bud01","bud02","bud03","bud04","bud05","bud06","bud07","bud08","bud09","bud10","bud11","bud12"]


static func entry(t)->Dictionary:
	var m:Dictionary=t.marks
	var opened:=m.has("sky_altar")
	var finished:=m.has("bloom_net")
	var line:="珊瑚墓园只剩两声鲸歌。沿星贝向西，去干礁看看。"
	if m.has("bloom_0_left") or m.has("bloom_0_right"): line="找齐两处水痕，沿侧鳃浅滩深入。"
	if m.has("bloom_0_left") and m.has("bloom_0_right"): line="到萤菌共生林，借着呼气把孢子送向卷叶。"
	if m.has("bloom_elite"): line="穿过叶桥，去蜜脉巢室找守巢的双生兰。"
	if m.has("bloom_boss"): line="到巢室右侧解开旧网，让水重新流进来。"
	if finished: line="第三声鲸歌越过了礁石。回到巢室，可挑战盛放的双生兰。"
	var found:=0
	for i in 3:
		if m.has("bloom_chest_%d"%i): found+=1
	return {"kind":"bloom","id":"gill","title":TITLE,"zone":"coral","at":LANDING,
		"open":opened,"done":finished,"lock":"在苍穹神殿重启回风祭坛，再循鲸歌返回珊瑚墓园。",
		"state":"盛放已胜" if m.has("bloom_hard") else "可挑战" if finished else "可探索" if opened else "待开启",
		"hint":line,"detail":"特别篇  ·  三处洞室    /    宝箱 %d / 3"%found,
		"bottom":"建议 Lv.36 以上    ·    离开后可从已开启的洞室继续。"}


static func available(c,kind:String)->bool:
	var m:Dictionary=c.journey.marks
	if not c.bloom.active or c.journey.zone!="coral" or not m.has("sky_altar") or c.duel!=null: return false
	match kind:
		"elite": return c.bloom.room==1 and not m.has("bloom_elite")
		"boss": return c.bloom.room==2 and m.has("bloom_elite") and not m.has("bloom_boss")
		"hard": return c.bloom.room==2 and m.has("bloom_net") and m.has("bloom_boss")
	return false


static func fight(c,kind:String)->bool:
	if not available(c,kind): return false
	var units:Array=c.journey.party.duplicate()
	if units.is_empty(): return false
	c._save()
	c._create_duel()
	var view=c.duel
	view.contest_id="bloom_"+kind
	view.contest_title=NAMES[kind]
	var finish:=settle.bind(c,kind,units,view.get_instance_id())
	if kind=="elite":
		view.trainer_finished.connect(finish)
		var rivals:=[c.sky.fighter("bud04",34),c.sky.fighter("bud05",35),c.sky.fighter("bud08",36)]
		view.start_trainer(units,rivals)
	else:
		view.boss_finished.connect(finish)
		if not view.start_orchid_boss(units,kind=="hard"):
			view.hide()
			view.queue_free()
			c.duel=null
			c._switch(c.Mode.WALK)
			return false
	c.bloom.pending=kind
	return true


static func settle(state:Dictionary,c,kind:String,lineup:Array,view_id:int)->void:
	var t=c.journey
	if c.duel==null or c.duel.get_instance_id()!=view_id or not c.bloom.active or c.bloom.pending!=kind: return
	if state.has("_bloom_paid") or not t._valid_party(state): return
	if state.outcome not in ["won","lost"] or state.winner!=(0 if state.outcome=="won" else 1): return
	state._bloom_paid=true
	t.last_report=""
	t.unlock_report=""
	var note:="伙伴已恢复。可以再战，或退回珊瑚墓园。"
	if state.outcome=="won":
		var key:="bloom_"+kind
		var first:bool=not t.marks.has(key)
		t._grant(state,EXP[kind] if first else 180)
		note="再次获胜  ·  伙伴已恢复"
		if first:
			t.marks[key]=true
			var amount:int=mini(PAY[kind],t.MAX_COUNT-t.coins)
			t.grant(amount)
			note={"elite":"叶桥已安静下来","boss":"双生兰让开了网结","hard":"盛放挑战完成"}[kind]
			note+="    ·    %d 金币"%amount if amount>0 else "    ·    金币已满"
		c.duel.route_report=entry(t).hint
	t.heal()
	c.duel.summary=note
	c._settlement(lineup)


static func sandbox(c)->void:
	c.testing.begin(c)
	if c.life.room!="": c.life.exit_room(c)
	var t=c.journey
	for flag in ["isle_pass","isle_power","isle_boss","rt_hangar_boss","bay_door","bay_boss","bay_portal","sky_door","sky_boss","sky_altar"]:
		t.marks[flag]=true
	if not t.marks.has("bloom_trial"):
		t.marks.bloom_trial=true
		t.storage.append_array(t.party)
		t.party=[]
		for id in ["bud06","bud01","bud07","bud03","bud11","bud02","bud04","bud05","bud08","bud09","bud10","bud12"]:
			var u:Dictionary=c.sky.fighter(id,38)
			if t.party.size()<6: t.party.append(u)
			else: t.storage.append(u)
			t.discover(id)
		for item in ["tonic","revive","net"]:
			t.bag[item]=maxi(15,t.bag.get(item,0))
	c._go("coral",LANDING)
	var spot:Dictionary=c.homecoming.locate(entry(t))
	c.explorer.player.position=spot.at
	c.explorer._follow_player()
	c.explorer.camera.force_update_scroll()
	c._bloom_enter()
