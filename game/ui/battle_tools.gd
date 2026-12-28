extends RefCounted
## 一场战斗的可见事件和独立的演出偏好。战报只收录已播完的行动。
const DeepSea = preload("res://ui/deep_sea.gd")
const LOG := DeepSea.LOG
const OPTIONS := DeepSea.OPTIONS
const CLOSE := Rect2(956,109,128,45)
const LOG_TAB := Rect2(207,104,253,56)
const PREFS_TAB := Rect2(483,104,249,56)
const DETAILS_TAB := Rect2(754,104,178,56)
const ULTIMATE_TAB := Rect2(834,0,196,45)
const STATS := Rect2(1018,349,221,52)
const RESULT_LOG := Rect2(1018,281,221,52)
const MOVIES:=["完整","首次完整","简化"]
var ultimate_mode:=0
const ROWS := ["简化技能演出","伤害数字","命中停顿","镜头震动","战斗倍速","终极技演出"]
const DESC := ["跳过专属特写与首领入场，缩短常规出招","在命中位置显示实际伤害","重击瞬间短暂停留","重击时短暂震动镜头","1× 至 4×，加快演出与读条","每场同一招首次播全，之后精简"]
const KEYS := ["simple","numbers","freeze","shake"]
var prefs := {"simple":false,"numbers":true,"freeze":true,"shake":true}
var path := ""
var page := ""
var entries: Array[String] = []
var cursor := 0
var save_ok := true
var pointer := Vector2(-1,-1)
var flash := PackedStringArray()
var flash_left := 0.0
var _flashed := {}
# 战报只保留 8 行，评选单独记录全场已完成的行动。
var assists := {}
var last_ko := {}
var ultimates := [{},{}]


func reset() -> void:
	entries.clear()
	page = ""
	pointer = Vector2(-1,-1)
	flash.clear()
	flash_left = 0
	_flashed = {}
	assists.clear()
	last_ko.clear()
	ultimates=[{},{}]


static func visible_text(text: String) -> String:
	# 旧版首领事件末尾包含下一招。即时提示和历史记录都只展示已经发生的动作。
	for cue in ["下击","下次将","下一击将","双角过载将至","独角落雷将至"]:
		if text.contains(cue): text=text.get_slice(cue,0).strip_edges().trim_suffix("，")
	return text.replace("巨龟改用水系回潮连撞！","巨龟进入第二阶段！").replace("下一击失衡！","巨鹿失衡！").trim_suffix("已接地 ·")


static func gear_lines(e: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	var effects = e.get("gear_lines")
	if not (effects is Array or effects is PackedStringArray): return lines
	for value in effects:
		var line := str(value).strip_edges()
		if not line.is_empty(): lines.append(line)
	return lines


func feedback(delta: float, event: Dictionary, impact: bool) -> void:
	flash_left = maxf(0,flash_left-delta)
	if not impact or is_same(event,_flashed): return
	_flashed = event
	var lines := gear_lines(event)
	if not lines.is_empty():
		flash = lines
		flash_left = 1.8


static func has_stats(state: Dictionary) -> bool:
	var stats = state.get("stats")
	if not stats is Array or stats.size()!=2: return false
	for side in 2:
		if not stats[side] is Array or stats[side].size()!=state.teams[side].size(): return false
	return true


func load_settings(root: Window, screen) -> void:
	var file := ConfigFile.new()
	var base := str(root.get_meta("journey_file","user://prairie-v1.json"))
	if base.is_empty(): return
	path = base+".display.cfg"
	if not FileAccess.file_exists(path) or file.load(path)!=OK: return
	for k in KEYS:
		var v = file.get_value("display",k,prefs[k])
		if v is bool: prefs[k]=v
	var mode=file.get_value("display","ultimate",2 if prefs.simple else 0)
	if mode is int and mode in [0,1,2]: ultimate_mode=mode
	var speed = file.get_value("display","speed",1)
	if speed is int and speed in [1,2,3,4]: screen.battle_speed=speed


func save(screen) -> void:
	if path.is_empty() or screen._preview_show(): return
	var file := ConfigFile.new()
	file.set_value("display","ultimate",ultimate_mode)
	for k in KEYS: file.set_value("display",k,prefs[k])
	file.set_value("display","speed",screen.battle_speed)
	save_ok = file.save(path)==OK


func _record_highlights(e: Dictionary, before: Dictionary) -> void:
	if e.side!=0 or before.is_empty(): return
	var slot: int=before.active[0]
	if e.get("ko",false):
		last_ko={"owner":slot,"target":before.teams[1][before.active[1]].name,"move":e.name}
	# 统计表的治疗按受益者入账。评选则把有效援护记给施放者，扣除自疗和溢出。
	var aid:=0
	if (e.kind=="item" and e.item=="group") or (e.get("ultimate",false) and e.kind=="support" and e.get("heals",[]).size()>slot):
		aid=e.total_heal-e.heals[slot]
	elif e.kind in ["relay","item"] and e.slot!=slot:
		aid=e.heal
	if e.get("tactic","")=="震退" and before.bars[1]==0: return
	if aid==0 and e.kind!="relay" and e.get("tactic","") not in ["灼伤","破绽","震退"]: return
	var contribution: Dictionary=assists.get(slot,{"actions":0,"healing":0,"relays":0,"tactics":0})
	contribution.actions+=1
	contribution.healing+=aid
	if e.kind=="relay": contribution.relays+=1
	elif e.kind=="attack": contribution.tactics+=1
	assists[slot]=contribution


func highlights(state: Dictionary) -> Array:
	if not has_stats(state): return []
	var scorer:=-1
	var helper:=-1
	var stats: Array=state.stats[0]
	for slot in stats.size():
		var row: Dictionary=stats[slot]
		if row.get("damage",0)>0 and (scorer<0 or row.damage>stats[scorer].damage or (
				row.damage==stats[scorer].damage and row.kos>stats[scorer].kos)):
			scorer=slot
		if slot not in assists: continue
		var aid: Dictionary=assists[slot]
		if helper<0 or aid.actions>assists[helper].actions or (
				aid.actions==assists[helper].actions and aid.healing>assists[helper].healing):
			helper=slot
	var awards:=[]
	if scorer>=0:
		awards.append({"title":"MVP","slot":scorer,"note":"伤害 %d  ·  击倒 %d"%[stats[scorer].damage,stats[scorer].kos]})
	if not last_ko.is_empty():
		awards.append({"title":"关键击杀","slot":last_ko.owner,"note":last_ko.move+" → "+last_ko.target})
	if helper>=0:
		var aid: Dictionary=assists[helper]
		var note:="支援 %d 次  ·  队友 +%d HP"%[aid.actions,aid.healing]
		if aid.healing==0:
			if aid.relays==0: note="施加减益 %d 次"%aid.tactics
			elif aid.tactics==0: note="接力支援 %d 次"%aid.relays
			else: note="接力 %d 次  ·  减益 %d 次"%[aid.relays,aid.tactics]
		awards.append({"title":"最佳辅助","slot":helper,"note":note})
	return awards


func append_event(e: Dictionary, before: Dictionary={}) -> void:
	if e.is_empty(): return
	_record_highlights(e,before)
	var line := visible_text(str(e.get("text","")))
	if e.kind=="capture" and e.has("chance"): line+="  捕获率 %d%%"%e.chance
	if e.get("ultimate",false):
		line="终极 · "+line
		if not before.is_empty():
			var slot:int=before.active[e.side]
			ultimates[e.side][slot]=ultimates[e.side].get(slot,0)+1
	elif e.kind=="attack" and not line.contains("伤害"):
		line = "%s · %d 点  "%[e.name,e.damage]+line
	# 同次行动的双方装备各占一段，始终只占最近八次行动中的一行。
	for text in gear_lines(e): line += "\n"+text
	add_line(e.side,line)


func add_line(side: int, line: String) -> void:
	entries.append(("我方" if side==0 else "对手")+"   "+line)
	if entries.size()>8: entries.pop_front()


func _box(i: int) -> Rect2:
	return Rect2(215,182+66*i,851,55)


func change(i: int, c, step:=1) -> void:
	cursor = i
	if i==4: c._cycle_speed()
	elif i==5:
		if c._preview_show(): return
		ultimate_mode=posmod(ultimate_mode+step,MOVIES.size())
		save(c)
	else:
		prefs[KEYS[i]] = not prefs[KEYS[i]]
		save(c)


func ultimate_tab(c) -> Rect2:
	return Rect2(ULTIMATE_TAB.position.x,c.ocean.back_box(c,page).position.y,ULTIMATE_TAB.size.x,49)


func handle(event: InputEvent,c) -> bool:
	var key := KEY_NONE
	var click := false
	var at := Vector2.ZERO
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.keycode
		pointer = Vector2(-1,-1)
	if event is InputEventMouseMotion: pointer = event.position
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		click=true
		at=event.position
		pointer = at
	var result: bool = c.runner.phase=="result"
	var stats := result and has_stats(c.state)
	var status: bool = not result and not c.runner.paused
	var tab := click and page in ["log","prefs"] and DETAILS_TAB.has_point(at)
	var main := click and page.is_empty()
	var badge: bool = main and status and (DeepSea.STATUS.has_point(at) or c.ocean.status_boxes.any(func(b): return b.has_point(at)))
	if key==KEY_L or key==KEY_O:
		var target := "log" if key==KEY_L else "prefs"
		page = target if page!=target else ""
	elif page in ["status","ultimate"] and DeepSea.has_ultimate(c.state) and (key==KEY_TAB or (click and ultimate_tab(c).has_point(at))):
		page="ultimate" if page=="status" else "status"
	elif status and (key==KEY_H or badge or tab): page="" if page in ["status","ultimate"] else "status"
	elif stats and (key==KEY_B or (main and STATS.has_point(at)) or tab): page="" if page=="stats" else "stats"
	elif result and main and RESULT_LOG.has_point(at): page="log"
	elif main and status and (LOG.has_point(at) or OPTIONS.has_point(at)):
		page = "log" if LOG.has_point(at) else "prefs"
	elif page.is_empty(): return false
	elif page in ["status","stats","ultimate"]:
		if key in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or (click and c.ocean.back_box(c,page).has_point(at)): page=""
		elif event is InputEventMouseMotion: c.queue_redraw()
	elif key==KEY_ESCAPE or (click and CLOSE.has_point(at)): page=""
	elif key==KEY_TAB: page="prefs" if page=="log" else "log"
	elif click and LOG_TAB.has_point(at): page="log"
	elif click and PREFS_TAB.has_point(at): page="prefs"
	elif page=="prefs":
		if key in [KEY_UP,KEY_W]: cursor=posmod(cursor-1,ROWS.size())
		elif key in [KEY_DOWN,KEY_S]: cursor=(cursor+1)%ROWS.size()
		elif key in [KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]: change(cursor,c,-1 if key==KEY_LEFT else 1)
		elif key>=KEY_1 and key<=KEY_6: change(key-KEY_1,c)
		elif click:
			for i in ROWS.size():
				if _box(i).has_point(at): change(i,c)
	if key!=KEY_NONE or click: c.queue_redraw()
	return true


func draw(c) -> void:
	if page.is_empty(): return
	c.draw_rect(c.VIEW,Color("04172dd4"))
	if page in ["status","stats","ultimate"]:
		c.ocean.draw_report(c,page)
		return
	c.panel(Rect2(163,72,954,574),Color("0d2c46"),c.TEAL)
	var log_open := page=="log"
	for box in [LOG_TAB,PREFS_TAB]:
		var is_log: bool = box==LOG_TAB
		var on: bool = is_log==log_open
		c.panel(box,c.SEA if on else c.BLUE,c.GOLD if on else c.TEAL,false)
		c.key_hint("L" if is_log else "O","最近行动" if is_log else "战斗设置",box.get_center())
	var result: bool = c.runner.phase=="result"
	if (result and has_stats(c.state)) or (not result and not c.runner.paused):
		c.panel(DETAILS_TAB,c.BLUE,c.TEAL,false)
		c.key_hint("B" if result else "H","战斗统计" if result else "状态详情",DETAILS_TAB.get_center())
	c.key_hint("Esc","关闭",CLOSE.get_center())
	if log_open:
		c.ocean.draw_entries(c,entries)
		c.caption("仅显示已完成的行动    ·    最近 8 条",Vector2(640,603),17,c.TEAL)
	else:
		for i in ROWS.size():
			var box := _box(i)
			var y := box.get_center().y
			c.panel(box,c.SEA if cursor==i else c.BLUE,c.GOLD if cursor==i else Color("326076"),false)
			c.caption(str(i+1),Vector2(257,y),18,c.GOLD)
			c.caption(ROWS[i],Vector2(380,y),21,c.WHITE)
			var desc:String=DESC[i]
			var label:String
			if i==5:
				var mode:int=0 if c._preview_show() else ultimate_mode
				desc=["每次播放特写与完整招式",DESC[5],"省略特写，只保留关键动作"][mode]
				if c._preview_show(): desc="试映与试战固定完整演出"
				label=MOVIES[mode]
			else: label="%d×"%c.battle_speed if i==4 else ("开启" if prefs[KEYS[i]] else "关闭")
			c.caption(desc,Vector2(695,y),17,c.PAPER)
			c.plaque(Rect2(939,y-19,94,38),c.TEAL if label!="关闭" else c.QUIET,8)
			c.caption(label,Vector2(986,y),19,c.INK)
		c.caption("↑ ↓ 选择    ·    Enter 切换    ·    自动记忆" if save_ok else "设置保存失败，本次游戏仍然有效",Vector2(640,603),17,c.TEAL if save_ok else c.GOLD)
