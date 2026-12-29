extends RefCounted
## 航图、潮钟、遗湾站点与结算。潮钟只在遗湾的自由行走状态推进。
const Layout=preload("res://world/bay/layout.gd")
const Hud=preload("coast_hud.gd")
const Growth=preload("res://battle/growth.gd")
const Species=preload("res://battle/species.gd")
const Forms=preload("res://core/forms.gd")
const TICKET:=Rect2(985,201,272,48)
const ROUTE:=["port","flats","mangrove","coral","belfry","arcade","sanctum"]
const LEVEL:={"flats":11,"mangrove":12,"coral":13,"belfry":14,"arcade":15,"sanctum":16}
const TITLES:={"ferry":"回海铃镇","shop":"港口商店与治疗","board":"潮汐调查站","valve":"调潮闸",
	"box":"潮汐宝箱","seal":"回声潮印","door":"神殿水门","elite":"守礁人","boss":"千腕灯母","portal":"星界门"}
const SIGILS:={"flats":"盐镜","mangrove":"红树","coral":"珊瑚","belfry":"沉钟"}
const TASKS:=["归港的灯","潮间手记","深海回音"]
const PAY:=[320,480,800]
const CYCLE:=[0,1,2,1]
var battle:=""
var _warned:=false


func active(c)->bool:
	return c.life.room=="" and c.journey.zone in Layout.NAMES


func level(t)->int:
	return CYCLE[t.tide_phase]


func count(t)->int:
	var n:=0
	for z in SIGILS:
		if t.marks.has("bay_seal_"+z): n+=1
	return n


func samples(t)->int:
	var n:=0
	for id:String in t.collection():
		if id.begins_with("bay"): n+=1
	return n


func needs(t)->String:
	for z in SIGILS:
		if not t.marks.has("bay_seal_"+z): return z
	return ""


func objective(t)->String:
	if t.marks.has("bay_portal"): return "星界门已定位    ·    F4 跨界航图    /    在星界门按 Enter 前往浮空群岛"
	if t.marks.has("bay_boss"): return "潮汐神殿   ·   走到灯母身后的星界门，记录另一片世界的坐标"
	var z:=needs(t)
	if t.zone in SIGILS and not t.marks.has("bay_seal_"+t.zone): z=t.zone
	if z!="": return "寻回潮印  %d / 4    ·    %s   %s时激活    /    在调潮闸按 Enter 切换潮位"%[count(t),Layout.NAMES[z],Layout.TIDES[Layout.SEAL_TIDE[z]]]
	if not t.marks.has("bay_elite"): return "珊瑚墓园   ·   在东侧迎战守礁人，取回神殿门钥"
	if not t.marks.has("bay_door"): return "海底回廊   ·   前往东北角的水门，嵌入四枚潮印"
	return "潮汐神殿   ·   迎战千腕灯母    /    低潮时触手较脆"


func can_visit(t,z:String)->bool:
	return z in Layout.NAMES and t.marks.has("rt_hangar_boss") and (z=="port" or t.marks.has("visit_"+z)) and (z!="sanctum" or t.marks.has("bay_door"))


func apply(c,feet:Vector2)->void:
	var ex=c.explorer
	var was:Vector2=ex.player.position
	ex.player.position=ex.town.set_tide(level(c.journey),feet)
	if was!=ex.player.position:
		ex._follow_player()
		ex.camera.force_update_scroll()
		ex.set_companion(c.journey.party[0],c.journey.following,true)


func advance(c,seconds:float,manual:=false)->void:
	if not active(c): return
	var t=c.journey
	t.tide_left-=seconds
	if not manual and t.tide_left>0: return
	t.tide_phase=(t.tide_phase+1)%4
	t.tide_left=t.TIDE_SECONDS
	var here:Vector2=c.explorer.player.position
	apply(c,here)
	c.hud.prepare(c)
	c.grace=maxf(1.2,c.grace)
	c._cue("switch")
	var note:String="潮路已收回，返回岸边" if here!=c.explorer.player.position else Layout.ROADS[level(t)]+("直通宝箱" if level(t)==Layout.BOX_TIDE[t.zone] else "通往浅滩")
	c._notice("%s   ·   %s    /    90 秒后转%s"%[Layout.TIDES[level(t)],note,Layout.TIDES[CYCLE[(t.tide_phase+1)%4]]])
	c._save()


func refresh(c)->void:
	battle=""
	_warned=false
	if not active(c): return
	var t=c.journey
	c.places.clear()
	for id in Layout.SITES[t.zone]:
		var done:bool=t.marks.has("bay_"+id+"_"+t.zone) or t.marks.has("bay_"+id)
		var tag: String = "已完成" if done else "互动"
		if not done and id in ["seal","box"]: tag=Layout.TIDES[Layout.BOX_TIDE[t.zone]]
		c.places.append({"pos":Layout.SITES[t.zone][id],"title":TITLES[id],"site":id,"tag":tag})
	for g in c.gates:
		c.places.append({"pos":g.pos,"title":"往"+Layout.NAMES[g.to],"site":g.to,"gate":true})
	for id in Layout.NESTS[t.zone]:
		c.places.append({"pos":Layout.NESTS[t.zone][id],"title":Species.DATA[id][0],"species":id})


func near(c)->String:
	var feet:Vector2=c.explorer.player.position
	for id in Layout.SITES[c.journey.zone]:
		if feet.distance_to(Layout.SITES[c.journey.zone][id])<=48: return id
	for g in c.gates:
		if feet.distance_to(g.pos)<=48: return g.to
	return ""


func label(c,id:String)->String:
	var t=c.journey
	if id in Layout.NAMES: return "前往"+Layout.NAMES[id]
	if id=="valve": return "调至"+Layout.TIDES[CYCLE[(t.tide_phase+1)%4]]
	if id=="box" or id=="seal":
		if t.marks.has("bay_"+id+"_"+t.zone): return "已开宝箱" if id=="box" else "潮印已点亮"
		return TITLES[id]+" · "+Layout.TIDES[Layout.BOX_TIDE[t.zone]]
	return TITLES.get(id,"")


func go(c,g:Dictionary)->void:
	if g.to=="sanctum" and not c.journey.marks.has("bay_door"):
		if not _warned: c._notice("水门未开   ·   "+objective(c.journey))
		_warned=true
		return
	c._go(g.to,g.arrival)


func interact(c,id:String)->void:
	var t=c.journey
	var z:String=t.zone
	if id=="" or near(c)!=id: return
	if id in Layout.NAMES:
		for g in c.gates:
			if g.to==id: go(c,g)
		return
	var key:="bay_"+id+"_"+z
	var msg:=""
	match id:
		"ferry": c._travel(); return
		"valve": advance(c,0,true); return
		"shop":
			t.heal()
			c._save()
			c.life.outfit(c,true)
			return
		"boss","elite","board": open(c,id); return
		"portal":
			if not t.marks.has("bay_boss"): msg="镜中只有漆黑的海水。灯母挡住了门后的星光。"
			else:
				if t.marks.has("bay_portal"):
					c._go("skydock",c.sky.Layout.SPAWN.skydock)
					return
				t.marks.bay_portal=true
				msg="星界门已定位   ·   再按 Enter 穿过云海，或按 F4 查看航图。"
		"door":
			if count(t)<4 or not t.marks.has("bay_elite"): msg=objective(t)
			else:
				t.marks.bay_door=true
				msg="石门浮起，十万盏水灯同时熄灭。东侧通往潮汐神殿。"
		"seal","box":
			if t.marks.has(key): msg=label(c,id)
			elif Layout.BOX_TIDE[z]!=level(t): msg="须在"+Layout.TIDES[Layout.BOX_TIDE[z]]+"时开启，可在调潮闸改变潮位。"
			elif id=="box":
				if t._receive({"crystal":1,"revive":1,"potion":3}):
					t.marks[key]=true
					msg="潮汐宝箱    ·    潮晶 ×1    复活药 ×1    回血药 ×3"
				else: msg="背包物品已达上限"
			else:
				t.marks[key]=true
				msg=SIGILS[z]+"潮印亮起   ·   已找回 %d / 4 枚"%count(t)
	c._cue("chest" if id in ["box","seal"] and t.marks.has(key) else "switch")
	refresh(c)
	c._notice(msg)
	c._save()


func open(c,tab:="map")->void:
	var page=preload("bay_chart.gd").new()
	c._switch(c.Mode.LIFE)
	c.life.panel=page
	c.add_child(page)
	page.open(self,c.journey,tab,c.testing.original!=null)
	page.done.connect(_picked.bind(c))


func _picked(result:String,c)->void:
	var panel=c.life.panel
	panel.hide()
	panel.queue_free()
	c.life.panel=null
	c._switch(c.Mode.WALK)
	c.grace=1.2
	c._save()
	if result in ROUTE and can_visit(c.journey,result):
		c._go(result,Layout.SPAWN[result])
	elif result in ["boss","hard","elite"]: fight(c,result)
	elif result=="town": c._travel()
	elif result=="camp":
		c.journey.heal()
		c._save()
		c._notice("港口诊所   ·   所有精灵已恢复")
	elif result=="claim": claim(c)


func task_data(t)->Array:
	return [[int(t.marks.has("bay_seal_flats"))+int(t.marks.has("bay_seal_mangrove")),2],
		[samples(t),5],[int(t.marks.has("bay_portal")),1]]


func claim(c)->void:
	var t=c.journey
	var rows:=task_data(t)
	var payment:=0
	for i in rows.size():
		if rows[i][0]<rows[i][1] or t.marks.has("bay_job_"+str(i)): continue
		if t.grant(PAY[i]):
			t.marks["bay_job_"+str(i)]=true
			payment+=PAY[i]
	c._notice("调查站发放  %d 金币"%payment if payment else "尚无可结清的调查项目")
	c._save()


func fighter(id:String,rank:int)->Dictionary:
	var u:=Species.make(id)
	u.stage=0
	u.level=rank
	for step in Forms.sequence(id):
		if rank>=Forms.threshold(id,step.from): u.stage=step.to
	Growth.ensure(u)
	Growth.auto_spend(u)
	Growth.equip(u,3,Growth.SIGNATURE_INDEX)
	u.hp=u.max_hp
	return u


func fight(c,id:String)->void:
	var t=c.journey
	if c.duel or not active(c): return
	if id=="elite":
		if t.zone!="coral": return
	elif t.zone!="sanctum" or not t.marks.has("bay_door") or (id=="hard" and not t.marks.has("bay_boss")): return
	battle=id
	var allies:Array=t.party.duplicate()
	c._save()
	c._create_duel()
	var finish:=_settle.bind(c,id,allies)
	if id=="elite":
		c.duel.contest_id="bay_elite"
		c.duel.contest_title="守礁人 · 迟舟"
		c.duel.trainer_finished.connect(finish)
		c.duel.start_trainer(allies,[fighter("bay05",14),fighter("bay07",15),fighter("bay08",15)])
	else:
		c.duel.contest_id="medusa_hard" if id=="hard" else "medusa"
		c.duel.contest_title="千腕灯母 · 狂潮" if id=="hard" else "千腕灯母"
		c.duel.boss_finished.connect(finish)
		c.duel.start_medusa(allies,id=="hard",level(t))


func _settle(state:Dictionary,c,id:String,lineup:Array)->void:
	var t=c.journey
	if id!=battle or state.has("_bay_paid") or not t._valid_party(state): return
	if not state.outcome in ["won","lost"] or state.winner!=(0 if state.outcome=="won" else 1): return
	state._bay_paid=true
	t.last_report=""
	t.unlock_report=""
	var note:="在岸边重整队伍，伙伴已恢复。"
	var flag:="bay_"+id
	if state.outcome=="won":
		t._grant(state,90 if id=="elite" else 150)
		note="再战获胜   ·   队伍已恢复"
		if not t.marks.has(flag):
			var amount:int={"elite":400,"boss":1000,"hard":1600}[id]
			if t.grant(amount):
				t.marks[flag]=true
				note={"elite":"取得神殿门钥","boss":"获得碧阙灯芯","hard":"获得狂潮勋章"}[id]+"   ·   %d 金币"%amount
			else: note="金币已满，腾出余量后可再战领取。"
	t.heal()
	c.duel.summary=note
	c._settlement(lineup)
	if id=="boss" and t.marks.has(flag): c.duel.route_report="狂潮挑战已开启   ·   前往北侧记录星界门"


func sandbox(c,z:="port")->void:
	c.testing.begin(c)
	if c.life.room!="": c.life.exit_room(c)
	var t=c.journey
	t.marks.rt_hangar_boss=true
	for place in ROUTE: t.marks["visit_"+place]=true
	if z=="sanctum":
		for s in SIGILS: t.marks["bay_seal_"+s]=true
		t.marks.bay_elite=true
		t.marks.bay_door=true
	if not t.marks.has("bay_trial"):
		t.marks.bay_trial=true
		t.storage.append_array(t.party)
		t.party=[]
		for name in ["bay04","bay07","bay03","bay01","bay05","bay09"]: t.party.append(fighter(name,19))
		t.bag.potion=20
		t.bag.revive=12
		t.bag.net=30
		for u in t.party: t.discover(u.id)
	c._go(z,Layout.SPAWN[z])
	c._set_view(true)
	c._notice("临时航线   ·   K 选区   /   F2 → 0 再按一次直达神殿   /   F2 → 退格还原")


func shortcut(c,key:int,point:=Vector2(-1,-1))->bool:
	if c.life.room!="": return false
	if key!=KEY_K and (not c.journey.marks.has("rt_hangar_boss") or not TICKET.has_point(point)): return false
	open(c)
	return true


func draw(c)->void:
	var t=c.journey
	if not t.marks.has("rt_hangar_boss"): return
	Hud.frame(c,TICKET,Hud.GLASS if TICKET.has_point(c.pointer) else Hud.IVORY,Hud.DEEP)
	var text:="潮汐遗湾  ·  航图"
	if active(c):
		text="%s  %d 秒   ·   潮印 %d/4"%[Layout.TIDES[level(t)],ceili(t.tide_left),count(t)]
	Hud.key(c,"K",text,TICKET.get_center())
