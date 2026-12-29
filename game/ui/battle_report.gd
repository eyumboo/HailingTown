extends "res://ui/deep_sea.gd"
## 战时按 H 查正在生效的状态，战后按 B 核对原队列。沿用战斗面板的字体、肖像和图集。
const COLUMNS := ["伤害","承伤","治疗","击倒"]
const KEYS := ["damage","taken","healing","kos"]
const POSITIONS := [271,350,429,506]
const PANEL := Color("0b2943")
const ROW := Color("143953")


func _member_name(unit: Dictionary) -> String:
	var nick: String=unit.get("nickname","")
	return unit.name if nick.is_empty() else nick


func draw_highlights(c) -> void:
	var awards: Array=c.tools.highlights(c.state)
	if awards.is_empty(): return
	view=c
	for i in awards.size():
		var entry: Dictionary=awards[i]
		var hero: Dictionary=c.state.teams[0][entry.slot]
		var tint:=GOLD if entry.title=="MVP" else (CORAL if entry.title=="关键击杀" else AQUA)
		var y:=350.0+123.0*(i-(awards.size()-1)*.5)
		_cut(Rect2(31,y-55,225,110),PANEL,tint,11)
		_portrait(hero,0,Vector2(71,y-13),24)
		_txt(entry.title,171,y-29,18,tint,124)
		_txt(_member_name(hero),171,y-1,19,WHITE,131)
		c.draw_line(Vector2(48,y+16),Vector2(239,y+16),EDGE)
		_txt(entry.note,143,y+34,16,FOAM,202)
	view=null


func draw_entries(c, entries: Array[String]) -> void:
	view=c
	if entries.is_empty(): c.caption("行动结束后，战斗记录会出现在这里。",Vector2(640,370),22,c.WHITE)
	for i in entries.size():
		var y := 197+i*52
		var lines := entries[i].split("\n")
		var text := lines[0].substr(5)
		var items := lines.size()-1
		var tone := AQUA if lines[0].begins_with("我方") else GOLD
		c.plaque(Rect2(207,y-24,866,49),ROW if i%2==0 else Color("193f58"),6)
		_txt(lines[0].left(2),254,y,17,tone,62)
		c.draw_line(Vector2(300,y-12),Vector2(300,y+12),EDGE)
		if items==0:
			_wrap(text,684,y,736,17,GOLD if text.begins_with("终极") else WHITE,21)
			continue
		var long_text: bool = c.heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>736
		if long_text: _wrap(text,684,y-8,736,14,WHITE,15)
		else: _txt(text,684,y-10,17,WHITE,736)
		var span := minf(260,736.0/items)
		for j in items:
			var line := lines[j+1]
			var x := 684+(j-(items-1)*.5)*span
			var cy := y+(16 if long_text else 12)
			var px := 13 if long_text else 15
			var width := minf(span-26,c.heavy.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
			_item(_gear_for_line(line),Vector2(x-width*.5,cy),18 if long_text else 22)
			_txt(line,x+13,cy,px,GOLD,span-26)
	view=null


func _rows(c, page: String) -> int:
	if page in ["stats","ultimate"]: return maxi(c.state.teams[0].size(),c.state.teams[1].size())
	return maxi(1,maxi(labels_of(c._visible_unit(0)).size(),labels_of(c._visible_unit(1)).size()))


func _height(c, page: String) -> int:
	return 266+mini(378,_rows(c,page)*(63 if page in ["stats","ultimate"] else 54))


func back_box(c, page: String) -> Rect2:
	return Rect2(1054,360-_height(c,page)*.5+16,151,49)


func draw_report(c, page: String) -> void:
	view=c
	var stats := page=="stats"
	var ultimate := page=="ultimate"
	var h := _height(c,page)
	var y := 360-h*.5
	var box := Rect2(42,y,1196,h)
	c.panel(box,PANEL,EDGE)
	for d in [-1,1]:
		var length:=165 if not stats and has_ultimate(c.state) and d==1 else 291
		c.draw_line(Vector2(640+d*99,y+43),Vector2(640+d*length,y+43),EDGE)
		c.diamond(Vector2(640+d*99,y+43),4,BRASS)
		c.star(Vector2(640+d*113,y+43),6,GOLD)
	c.caption("战斗统计" if stats else ("全队觉醒" if ultimate else "出战状态"),Vector2(640,y+42),30,WHITE,c.title_face)
	if not stats and has_ultimate(c.state):
		var tab:Rect2=c.tools.ultimate_tab(c)
		_cut(tab,ROW,BRASS)
		_button(tab,"Tab","出战状态" if ultimate else "全队觉醒",GOLD,tab.has_point(c.tools.pointer))
	_txt("共行动 %d 次"%c.state.turns if stats else "战斗已暂停",164,y+42,18,FOAM,176)
	var back := back_box(c,page)
	_cut(back,ROW,AQUA if back.has_point(c.tools.pointer) else EDGE)
	_button(back,"Esc","返回",FOAM,false)
	var count := _rows(c,page)
	for side in 2:
		var x := 72+590*side
		if stats: _table(side,x,y,count)
		elif ultimate: _awakening(side,x,y)
		else: _conditions(side,x,y,count)
	var footer := "按出战前的队伍顺序排列    ·    治疗按实际受益者统计    ·    L  最近行动    ·    Enter  返回结算" if stats else "按对应的行动或受击扣除次数    ·    H  返回战斗"
	if ultimate:
		_txt("行动和承伤积累能量，换人保留。每场重新积累。",640,box.end.y-57,17,AQUA,1080)
		footer="15 级自动解锁    ·    U  释放出战者终极技    ·    消耗 100 能量和 1 次行动    ·    H  返回战斗"
	elif stats:
		var summary:=PackedStringArray()
		for award in c.tools.highlights(c.state):
			summary.append(award.title+"  "+_member_name(c.state.teams[0][award.slot]))
		if not summary.is_empty():
			_txt("我方    "+ "      ·      ".join(summary),640,box.end.y-52,17,GOLD,1090)
	_txt(footer,640,box.end.y-30,16,FOAM,1030)
	view=null


func _awakening(side: int, x: int, y: float) -> void:
	var snapshot:Dictionary=view._field_state()
	var team:Array=snapshot.teams[side]
	var tone:=GOLD if side else AQUA
	var charge:int=snapshot.charge[side]
	var lock:int=snapshot.charge_lock[side]
	_cut(Rect2(x,y+87,546,49),ROW,tone)
	_txt(("对手" if side else "我方")+" · 共用能量",x+94,y+111,18,tone,162)
	_track(Rect2(x+191,y+105,215,12),float(charge)*.01,tone if lock==0 else Color("ad8ae9"))
	_txt("%d / 100"%charge,x+476,y+111,19,WHITE,111,true)
	for i in team.size():
		var u:Dictionary=team[i]
		var move:Dictionary=Ultimate.DATA.get(u.id,{})
		var active:bool=view._visible_slot(side)==i
		var at:=y+172+i*63
		var row:=Rect2(x,at-28,546,56)
		if active: _cut(row,Color("14455c"),tone)
		else: view.plaque(row,ROW if i%2==0 else Color("12324d"),6)
		_portrait(u,side,Vector2(x+36,at),21)
		_txt(_member_name(u),x+130,at-10,18,WHITE,125)
		_txt(("出战" if active else "替补")+" · Lv.%d"%u.get("level",1),x+130,at+13,14,tone if active else FOAM,128)
		if move.is_empty():
			_txt("暂无终极技",x+285,at,17,MUTE,152)
		else:
			_txt(move.name,x+285,at-10,18,view.ELEMENT_COLORS[move.element],145)
			_txt(move.role,x+285,at+13,14,FOAM,145)
		var unavailable:bool=u.hp<=0 or move.is_empty() or u.get("level",1)<Ultimate.LEVEL
		var status:="满能量" if active else "上场后可用"
		if u.hp<=0: status="已倒下"
		elif side and snapshot.wild: status="野生不释放"
		elif move.is_empty(): status="未开放"
		elif u.get("level",1)<Ultimate.LEVEL: status="15 级解锁"
		elif charge<100: status="还差 %d 能量"%(100-charge)
		elif active and move.kind=="attack" and (u.get("bell_bound",false) or u.get("seal","")=="roots"): status="受束缚"
		elif active and side==0 and view.ultimate_move.get("enabled",false): status="可释放"
		_txt(status,x+454,at-10 if lock else at,17,MUTE if unavailable else tone,159)
		if lock: _txt("封锁积累 · %d 动"%lock,x+454,at+13,14,CORAL,150)


func _conditions(side: int, x: int, y: float, count: int) -> void:
	# 命中前及替补登场前分别取当前画面角色，避免泄露未播出的行动结果。
	var unit: Dictionary = view._visible_unit(side)
	var tone := GOLD if side else AQUA
	var labels := labels_of(unit)
	var gear: String = unit.get("gear","")
	var at := y+113
	_cut(Rect2(x,at-33,546,66),ROW,EDGE)
	_portrait(unit,side,Vector2(x+39,at),25)
	_txt("对手" if side else "我方",x+101,at,17,tone,53)
	if unit.get("rare",false):
		_txt(unit.name,x+203,at-11,20,GOLD,143)
		_txt(RareActor.appearance(unit).title,x+203,at+13,15,FOAM,143)
	else:
		_txt(unit.name,x+203,at,21,WHITE,143)
	_txt("HP  %d / %d"%[view._display_hp(side,view._visible_slot(side)),unit.max_hp],x+360,at,17,FOAM,148,true)
	_txt("EP  %d / 5"%unit.ep,x+486,at,17,GOLD,100,true)
	at+=70
	view.plaque(Rect2(x,at-29,546,58),Color("163648"),7)
	if Gear.DATA.has(gear):
		_item(gear,Vector2(x+34,at),43)
		_txt(Gear.name_of(gear),x+121,at,18,GOLD,116)
		_wrap(Gear.DATA[gear].desc,x+361,at,340,16,WHITE)
	else:
		_txt("未装备",x+273,at,17,MUTE,130)
	var step := minf(54,378.0/count)
	if labels.is_empty():
		_txt("暂无生效中的状态",x+273,y+218+count*step*.5,17,MUTE,403)
	for i in labels.size():
		var info := _active_effect(labels[i],unit,side)
		var color := CORAL if info.bad else AQUA
		at=y+218+(i+.5)*step
		view.plaque(Rect2(x,at-step*.5+2,546,step-4),Color("422d3b") if info.bad else ROW,6)
		_badge_icon(info,Vector2(x+29,at),mini(35,int(step-7)))
		_txt(info.title,x+85,at,17,color,73)
		_txt(info.remain,x+161,at,15,FOAM,77)
		_txt(info.desc,x+369,at,16,WHITE,321)


func _table(side: int, x: int, y: float, count: int) -> void:
	var team: Array = view.state.teams[side]
	var stats: Array = view.state.stats[side]
	var tone := GOLD if side else AQUA
	var sum := [0,0,0,0]
	_cut(Rect2(x,y+87,546,49),ROW,BRASS if side else EDGE)
	_txt(("对手" if side else "我方")+"    ·    %d 只"%team.size(),x+107,y+111,18,tone,188)
	for j in COLUMNS.size(): _txt(COLUMNS[j],x+POSITIONS[j],y+111,17,WHITE,70)
	for i in team.size():
		var unit: Dictionary = team[i]
		var record: Dictionary = stats[i] if i<stats.size() and stats[i] is Dictionary else {}
		var at := y+172+i*63
		view.plaque(Rect2(x,at-28,546,56),ROW if i%2==0 else Color("12324d"),7)
		_txt(str(i+1),x+17,at,15,MUTE,21,true)
		_portrait(unit,side,Vector2(x+56,at),21)
		var used:int=view.tools.ultimates[side].get(i,0)
		_txt(_member_name(unit),x+142,at-10 if used else at,18,WHITE,116)
		if used: _txt("终极 × %d"%used,x+142,at+13,14,GOLD,116)
		var gear: String = unit.get("gear","")
		if Gear.DATA.has(gear): _item(gear,Vector2(x+219,at),29)
		for j in KEYS.size():
			var n: int = record.get(KEYS[j],0)
			sum[j]+=n
			var color := WHITE if n else MUTE
			if j==2 and n: color=AQUA
			if j==3 and n: color=GOLD
			_txt(str(n) if record.has(KEYS[j]) else "—",x+POSITIONS[j],at,20,color,70,true)
	var bottom := y+172+count*63
	if count-team.size()>=2:
		# 双方人数不等时，用对手原画填充空位，避免画出并不存在的队员。
		var unit: Dictionary = team[0]
		var art: String = unit.get("art",unit.id)
		var tex:=UnitPortrait.texture(unit) if unit.get("rare",false) else _art(art)
		if tex:
			var gap := 63*(count-team.size())
			var size := tex.get_size()*minf(310.0/tex.get_width(),(gap-24.0)/tex.get_height())
			var center := Vector2(x+273,bottom-31-gap*.5)
			view.draw_texture_rect(tex,Rect2(center-size*.5,size),false,Color(1,1,1,.32))
	_cut(Rect2(x,bottom-26,546,52),Color("324046") if side else Color("114554"),BRASS if side else EDGE)
	_txt("合计",x+107,bottom,18,tone,135)
	for j in sum.size(): _txt(str(sum[j]),x+POSITIONS[j],bottom,21,tone,70,true)
