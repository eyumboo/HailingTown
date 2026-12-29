extends "porcelain.gd"
## 只派发有限的游戏内测试操作。正式旅行一直保留，关闭菜单不等于退出测试。
signal chosen(tab:int,index:int,level:int)
signal closed
const Trip=preload("res://core/test_trip.gd")
const Roster=preload("res://art/duel/roster.gd")
const Species=preload("res://battle/species.gd")
const Habitats=preload("res://core/habitats.gd")
const TABS:=["地点跳转","测试指令","精灵试用"]
const BLOOM:=Rect2(504,585,138,38)
const AMBER:=Rect2(650,585,138,38)
const LEGENDS:=Rect2(796,585,138,38)
const RIDGE:=Rect2(547,52,142,43)
const RARE:=Rect2(697,52,133,43)
const SEEK:=Rect2(938,488,202,38)
const HELP:=["主线起点与补给","道岔与可驾驶矿车","风铃支路","移动升降台","打捞与守卫","冰晶支路","配电与断电","天牛与档案","直接备战","恢复全部站点","试用对应属性","开放过载挑战"]
const NOTES:=["喷泉广场","风车与暖石坡","贝壳浅湾","青岚与花径","双钟与巨龟","乘客与委托","站台电源","黑砂与暗洞","扳道与风车","两条检修路","接地与精英","轰雷巨鹿","海铃杯","雾礁岛专列","鉴定与收养","装备选购","隐藏水道","隐秘林冠"]
const SIM:=Rect2(653,119,167,45)
const SCREENING:=Rect2(832,119,181,45)
const CUSTOM:=Rect2(1025,119,167,45)
const EXIT:=Rect2(842,52,229,44)
const BACK:=Rect2(1086,52,112,44)
const APPLY:=Rect2(954,588,219,62)
const PREV:=Rect2(789,122,74,43)
const NEXT:=Rect2(1080,122,74,43)
const LESS:=Rect2(928,194,48,42)
const MORE:=Rect2(1102,194,48,42)
var trip
var at:=""
var page:=0
var selected:=0
var lvl:=15
var cursor:=Vector2(-1,-1)
var origin:=Vector2.ZERO
var current_zone:=""
var taken:=false


func open(ctx) -> void:
	trip=ctx.testing
	at=ctx.area
	current_zone=ctx.journey.zone
	origin=ctx.explorer.player.position
	page=trip.page
	selected=trip.index
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


func _total() -> int:
	return [Trip.REGIONS.size(), Trip.TOOLS.size(), Habitats.IDS.size(),12][page]


func _cell(i:int) -> Rect2:
	match page:
		3: return Rect2(92+(i%3)*363,183+(i/3)*93,348,82)
		0: return Rect2(92+(i%3)*363,182+(i/3)*62,348,54)
		1: return Rect2(94+(i%2)*539,200+(i/2)*85,522,72)
	return Rect2(92+(i%4)*202,184+(i/4)*73,192,66)


func _tab(i:int) -> Rect2:
	return Rect2(92+187*i,119,175,45)


func _choose(i:int) -> void:
	page=i
	selected=0
	queue_redraw()


func _send(i:int) -> void:
	if taken: return
	if i==-1 and trip.original==null: return
	taken=true
	trip.page=page
	trip.index=selected
	if i==-7: chosen.emit(8,selected,lvl)
	elif i<=-2: chosen.emit(1-i,0,lvl)
	elif i==-1: chosen.emit(1,6,lvl)
	elif page==3: chosen.emit(6,i,lvl)
	else: chosen.emit(page,i,lvl)


func _family_page(by:int) -> void:
	var first:=posmod((selected/20)+by,ceili(_total()/20.0))*20
	selected=mini(first+selected%20,_total()-1)


func handle(event:InputEvent) -> void:
	if taken: return
	if event is InputEventKey and event.pressed and not event.echo:
		var key:int=event.keycode
		var stride:int=[3,2,4,3][page]
		match key:
			KEY_F1:
				taken=true
				chosen.emit(11,0,40)
			KEY_F9: _send(-12)
			KEY_F6: _send(-13)
			KEY_F7: _send(-11)
			KEY_F4: _send(-9)
			KEY_0,KEY_KP_0: _send(-8)
			KEY_F2,KEY_ESCAPE: closed.emit()
			KEY_4,KEY_KP_4: _send(-2)
			KEY_5,KEY_KP_5: _send(-3)
			KEY_6,KEY_KP_6: _send(-4)
			KEY_7,KEY_KP_7: _choose(3)
			KEY_8,KEY_KP_8,KEY_R: _send(-6)
			KEY_9,KEY_KP_9:
				if page==2: _send(-7)
			KEY_TAB: _choose(posmod(page+(-1 if event.shift_pressed else 1),4))
			KEY_LEFT,KEY_A: selected=posmod(selected-1,_total())
			KEY_RIGHT,KEY_D: selected=posmod(selected+1,_total())
			KEY_UP,KEY_W: selected=posmod(selected-stride,_total())
			KEY_DOWN,KEY_S: selected=posmod(selected+stride,_total())
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _send(selected)
			KEY_BACKSPACE: _send(-1)
			KEY_Q,KEY_PAGEUP:
				if page==2: _family_page(-1)
			KEY_E,KEY_PAGEDOWN:
				if page==2: _family_page(1)
			KEY_MINUS,KEY_KP_SUBTRACT: lvl=maxi(1,lvl-1)
			KEY_EQUAL,KEY_PLUS,KEY_KP_ADD: lvl=mini(Trip.Growth.MAX_LEVEL,lvl+1)
			_:
				if key>=KEY_1 and key<=KEY_3: _choose(key-KEY_1)
		cursor=Vector2(-1,-1)
	elif event is InputEventMouse:
		cursor=event.position
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT: closed.emit()
			if event.button_index!=MOUSE_BUTTON_LEFT: return
			if BACK.has_point(cursor): closed.emit()
			elif RIDGE.has_point(cursor): _choose(3)
			elif RARE.has_point(cursor): _send(-6)
			elif page==2 and SEEK.has_point(cursor): _send(-7)
			elif EXIT.has_point(cursor): _send(-1)
			elif AMBER.has_point(cursor): _send(-12)
			elif LEGENDS.has_point(cursor): _send(-13)
			elif BLOOM.has_point(cursor): _send(-11)
			elif APPLY.has_point(cursor): _send(selected)
			elif page!=2 and SIM.has_point(cursor): _send(-2)
			elif page!=2 and SCREENING.has_point(cursor): _send(-3)
			elif page!=2 and CUSTOM.has_point(cursor): _send(-4)
			elif page==2 and PREV.has_point(cursor): _family_page(-1)
			elif page==2 and NEXT.has_point(cursor): _family_page(1)
			elif page==2 and LESS.has_point(cursor): lvl=maxi(1,lvl-1)
			elif page==2 and MORE.has_point(cursor): lvl=mini(Trip.Growth.MAX_LEVEL,lvl+1)
			else:
				for i in 3:
					if _tab(i).has_point(cursor):
						_choose(i)
						return
				var base:=selected/20*20
				for i in mini(20,_total()-base):
					if _cell(i).has_point(cursor):
						selected=base+i
						_send(selected)
						break
	queue_redraw()


func _draw() -> void:
	if trip==null: return
	draw_rect(VIEW,Color("062134be"))
	shell(Rect2(58,30,1164,654))
	bell(Vector2(112,74),3)
	caption("开发者控制台",Vector2(252,72),32,TEXT,title_face)
	var active:bool=trip.original!=null
	badge(Rect2(380,53,157,38),"临时测试中" if active else "正式旅行",SUN if active else MINT,17,RUST if active else TIDE)
	tab_key(RIDGE,"7   锈潮群山",page==3,17)
	tab_key(RARE,"8   珍稀馆",false,17)
	if active: command(EXIT,"退格","返回正式档",true,EXIT.has_point(cursor),16)
	else: badge(EXIT,"执行后自动进入测试",GLASS,16)
	command(BACK,"F2","关闭",false,BACK.has_point(cursor),15)
	for i in 3: tab_key(_tab(i),str(i+1)+"    "+TABS[i],page==i)
	var location:="%s   %d, %d"%[at,origin.x,origin.y]
	var base:=selected/20*20
	if page==2:
		command(PREV,"Q","‹",false,PREV.has_point(cursor))
		command(NEXT,"E","›",false,NEXT.has_point(cursor))
		caption("图鉴   %d / %d"%[base/20+1,ceili(_total()/20.)],Vector2(970,144),18,TIDE)
		tile(Rect2(908,181,262,356),false,false,GLASS)
		tab_key(LESS,"−",false)
		tab_key(MORE,"+",false)
		caption("Lv. %02d"%lvl,Vector2(1039,215),22,TEXT)
		var id:String=Habitats.IDS[selected]
		var sample:=Species.make(id)
		sample.level=lvl
		sample.stage=Trip.sample_stage(id,lvl)
		Trip.Growth.ensure(sample)
		CoastHud.icon(self,sample,Vector2(1039,340),Vector2(219,166))
		caption(sample.name,Vector2(1039,453),23,TEXT)
		command(SEEK,"9","专属列传" if id in Habitats.TALES else "珍稀遭遇",true,SEEK.has_point(cursor),17)
	else:
		tab_key(SIM,"4    模拟对战",false)
		tab_key(SCREENING,"5    终极技试映",false)
		tab_key(CUSTOM,"6    远征调试",false)
	for i in mini(_total()-base,20):
		var r:=_cell(i)
		var idx:=base+i
		var on:=selected==idx
		tile(r,on,r.has_point(cursor),FOAM)
		var p:=r.get_center()
		if page==2:
			var id:String=Habitats.IDS[idx]
			CoastHud.icon(self,{"id":id,"art":Trip.Forms.art(id,0)},p+Vector2(-59,0),Vector2(53,48))
			caption(Species.DATA[id][0],p+Vector2(30,0),17,TEXT)
		elif page==3:
			var text:String=Trip.RangeMap.NAMES[idx] if idx<8 else Trip.TRIALS[idx-8]
			caption(text,p-Vector2(0,14),21,TEXT)
			caption(HELP[idx],p+Vector2(0,17),16,TIDE)
		else:
			badge(Rect2(r.position+Vector2(11,(r.size.y-32)/2),Vector2(42,32)),"%02d"%(idx+1),FOAM if on else GLASS,16)
			var title:String=Trip.LABELS[idx] if page==0 else Trip.TOOLS[idx]
			caption(title,p+Vector2(-41,0),19,RUST if page==1 and idx==6 else TEXT)
			if page==0: caption(NOTES[idx],p+Vector2(95,0),15,TIDE)
			elif on: badge(Rect2(r.end-Vector2(119,52),Vector2(99,32)),"已选择",FOAM,16)
	divider(92,568,1080)
	var line:String="跳转至 "+Trip.LABELS[selected]+"   ·   忽略解锁条件" if page==0 else Trip.DESCRIPTIONS[selected] if page==1 else "临时加入首发，满队时最后一位转入测试仓库。"
	if page==3: line="跳转会补齐前置条件。重置只影响测试副本中的群山与能力点。"
	if page==2: line="Enter 普通试用，9 打开列传体验" if Habitats.IDS[selected] in Habitats.TALES else "− / + 调级，Enter 试用，9 体验珍稀"
	caption(line,Vector2(286,604),fit_px(line,398,18),TEXT)
	caption(location+"    ·    0 遗湾  /  F4 群岛  /  F1 重逢全开   ·   Backspace 还原",Vector2(503,640),16,SUB)
	command(BLOOM,"F7","巨兽腹地",false,BLOOM.has_point(cursor),15)
	command(AMBER,"F9","琥珀沙海",false,AMBER.has_point(cursor),15)
	command(LEGENDS,"F6","精灵列传",false,LEGENDS.has_point(cursor),15)
	command(APPLY,"Enter",["跳转","执行","试用","执行"][page],true,APPLY.has_point(cursor),20)
