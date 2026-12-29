extends "porcelain.gd"
## F4 在航图上换世界。陆地、列车与航船仍各自检查原先的通行条件。
signal done(action:String)
const Layout=preload("res://world/sky/layout.gd")
const RouteView=preload("guide_route.gd")
const SunBird=preload("res://art/sky_boss/actor.gd")
const Amber=preload("amber_trip.gd")
const Dunes=preload("res://world/amber/backdrop.gd")
const WORLDS:=["海铃世界","浮空群岛","琥珀沙海"]
const AMBER_HINTS:=["从落日投影找回第一粒时砂。","查阅驿信，在补给铺治疗。","试试两种时相下的守卫战。","过去分水，现世唤醒深泉。",
	"顺着稳固的石脊走过流沙。","合起两枚水印，打开镜门。","看清倒影，升起现世渡桥。","让沙海的钟继续走。"]
const EXIT:=Rect2(1078,55,119,43)
const FLY:=Rect2(877,552,303,54)
const TRACK:=Rect2(877,467,303,46)
const HOME:=Rect2(94,551,181,52)
const AUTO:=Rect2(290,551,227,52)
const SYNC:=Rect2(532,551,316,52)
const AUX:=Rect2(672,548,188,53)
const COLORS:=[Color("ffd584"),Color("9cdaef"),Color("c9ed9f"),Color("ffb885")]
const PLACES:=["星界门","风羽镇","云牧草原","倒悬森林","逐风峡谷","雷暴浮岛","天空王城","苍穹神殿"]
const HINTS:=["一步跨过海面和云端。","风车停了，去风邮局问问。","沿金羽滑向南方的拾羽台。","倒悬的树冠中藏着第二缕风。","松手悬停，前进或折返都可。","取得巡风使的羽印。","空行赛冠军可以开启东门。","战胜吞日神鸟，重启回风祭坛。"]
const DESK:=["海铃镇","海铃世界","锈潮群山","潮汐遗湾"]
const ACTIONS:=["town","old","ridge","bay"]
const INTRO:=["风邮局 · 禾羽","「你从海铃镇来？我往那儿寄过一只漂流瓶！」","你刚想回答，一封信又从古树上掉进禾羽怀里。","「神鸟遮住夕阳以后，风车停了，信也飞不远了。」","「我来解开挂住的信。能请你校准四座风标吗？」","禾羽递来一枚铜羽，羽尖指向东边的云牧草原。"]
const ENDING:=["风羽镇的回信","黑日裂开一道金边。一根白羽落在你的手心。","你把白羽放上祭坛。海那边传来第一声风铃。","古树上，禾羽松开最后一根细枝。信群越过屋檐。","一封信兜了个圈，落在你手上。封口是枚铜羽印。","「下次来，我请你吃刚出炉的风车面包。——禾羽」"]
const NOTES:=["牧草倒向晨光","树影垂向云海","山风吹往落日","雷光升向星河"]
const WIND:=["北","东","南","西"]
var t
var driver
var tab:=""
var current:=0
var world:=1
var mainland:bool:
	get: return world==0
var amber:=Amber.new()
var demo:=false
var strong:=false
var hover:=Vector2(-1,-1)
var info:=""
var phase:=0.
var pictures:={}
var vane:=0
var wanted:=0


func open(bay,trip,section:String,temp:bool)->void:
	driver=bay
	t=trip
	tab=section
	demo=temp
	current=maxi(0,driver.ROUTES.find(t.zone))
	if tab=="map": _world(2 if t.zone in Amber.ROUTES else 1)
	if tab=="beacon":
		wanted=[1,2,3,0][driver.BEACONS.find(t.zone)]
		vane=(wanted+2)%4
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta:float)->void:
	phase+=delta
	queue_redraw()


func _pic(z:String)->Texture2D:
	if not pictures.has(z):
		if z in Amber.ROUTES: pictures[z]=Dunes.texture(z)
		elif z in Layout.NAMES: pictures[z]=RouteView.sheet(z)
		else: pictures[z]=load(z) if ResourceLoader.exists(z) else RouteView.sheet("skydock")
	return pictures[z]


func _cell(i:int)->Rect2:
	if mainland: return Rect2(107+(i%2)*368,162+(i/2)*179,342,152)
	return Rect2(105+(i%4)*182,161+(i/4)*178,169,151)


func _tab_box(i:int)->Rect2:
	return Rect2(239+i*160,53,151,46)


func _world(index:int)->void:
	world=posmod(index,3)
	current=0 if mainland else maxi(0,(Amber.ROUTES if world==2 else driver.ROUTES).find(t.zone))
	info=""


func _world_key(k:int,click:bool)->bool:
	if k in [KEY_Q,KEY_TAB,KEY_E] or (click and HOME.has_point(hover)):
		_world(world+(1 if k==KEY_E else -1))
		return true
	if click:
		for i in 3:
			if _tab_box(i).has_point(hover):
				_world(i)
				return true
	return false


func _locate()->bool:
	return world==2 and not t.marks.has("amber_portal") and t.marks.has("sky_altar") and driver.can_visit(t,"skytemple")


func _choose()->void:
	match tab:
		"map":
			if mainland: done.emit(ACTIONS[current]); return
			if world==2:
				var dest:String=Amber.ROUTES[current]
				if _locate(): done.emit("skytemple")
				elif amber.can_visit(t,dest): done.emit(dest)
				else: info=amber.lock_reason(t,dest)
				return
			var z:String=driver.ROUTES[current]
			if driver.can_visit(t,z): done.emit(z)
			else: info="先击败千腕灯母，到神殿北侧定位星界门。" if not t.marks.has("bay_portal") else ("先从王城打开神殿风门。" if z=="skytemple" else "首次到访需沿风道前往，之后即可直达。")
		"beacon":
			if vane==wanted: done.emit("beacon")
			else: info="铜羽发出低沉的回音。按左右键，让箭头朝向"+WIND[wanted]+"方。"
		"boss": done.emit("hard" if strong else "boss")
		"altar": done.emit("cross" if t.marks.has("sky_altar") else "altar")
		"board": done.emit("claim")
		_: done.emit(tab)


func _toggle(key:String)->void:
	if t.marks.has(key): t.marks.erase(key)
	else: t.marks[key]=true


func handle(ev:InputEvent)->void:
	var k:int=ev.keycode if ev is InputEventKey and ev.pressed and not ev.echo else 0
	var click:bool=ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT
	if ev is InputEventMouse: hover=ev.position
	if k in [KEY_ESCAPE,KEY_F4] or (click and EXIT.has_point(hover)) or (ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_RIGHT):
		done.emit("")
		return
	if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or (click and FLY.has_point(hover)):
		_choose()
		return
	var step:=int(k in [KEY_D,KEY_RIGHT,KEY_DOWN])-int(k in [KEY_A,KEY_LEFT,KEY_UP])
	if tab=="map":
		if _world_key(k,click): return
		elif not mainland and (k==KEY_T or (click and TRACK.has_point(hover))):
			info=amber.pin(t,Amber.ROUTES[current]) if world==2 else driver.pin(t,driver.ROUTES[current])
			return
		elif k==KEY_V or (click and AUTO.has_point(hover)):
			_toggle("wild_assist")
			info="只自动对战已收集的普通野怪。首次遇见与珍稀个体始终手动。"
			return
		elif k==KEY_H or (click and SYNC.has_point(hover)):
			if not preload("res://core/sync_challenge.gd").unlocked(t.marks):
				info="击败普通千腕灯母后可开启等级同步。"
				return
			_toggle("legacy_sync")
			info="第一世界五位首领跟随存活队员最高等级，只上调，不改变奖励。"
			return
		elif step:
			current=posmod(current+step*(2 if mainland else 4) if k in [KEY_UP,KEY_DOWN] else current+step,4 if mainland else 8)
		elif k>=KEY_1 and k<=(KEY_4 if mainland else KEY_8): current=k-KEY_1
		elif click:
			for i in (4 if mainland else 8):
				if _cell(i).has_point(hover): current=i
		else: return
		info=""
	elif tab=="board":
		if k==KEY_H or (click and AUX.has_point(hover)): done.emit("heal")
	elif tab=="altar" and t.marks.has("sky_altar"):
		if k==KEY_H or (click and AUX.has_point(hover)): done.emit("altar")
	elif tab=="boss" and t.marks.has("sky_boss"):
		if k==KEY_H or step or (click and AUX.has_point(hover)): strong=not strong
	elif tab=="beacon":
		if click and AUX.has_point(hover): step=1
		if step:
			vane=posmod(vane+step,4)
			info=""


func _draw()->void:
	if not t: return
	draw_rect(VIEW,Color("051f34c4"))
	shell(Rect2(56,31,1168,654))
	bell(Vector2(107,78),3)
	var title:String={"map":"星界航图    /    "+("海铃世界" if mainland else "浮空群岛"),"intro":"风羽镇    /    没有回音的信","board":"风邮局    /    调查委托","elite":"雷暴浮岛    /    巡风使","duel":"天空王城    /    空行赛","boss":"苍穹神殿    /    "+driver.BOSSTITLE,"beacon":"风向仪    /    "+Layout.NAMES.get(t.zone,""),"altar":"回风祭坛    /    信风归来"}[tab]
	if tab=="map":
		caption("跨界航图",Vector2(179,77),22,TEXT,title_face)
		for i in 3:
			var r:=_tab_box(i)
			tab_key(r,("%02d  "%(i+1))+WORLDS[i],i==world,17)
			if r.has_point(hover): diamond(r.position+Vector2(10,23),4,TIDE)
		var meter:String=["海铃镇与旧航线","风标 %d / 4"%driver.count(t),"日晷 %d / 5"%amber.count(t)][world]
		badge(Rect2(733,54,319,44),("临时旅行" if demo else "Q / E 换界")+"   ·   "+meter,GLASS,17,TIDE)
	else:
		caption(title,Vector2(332,78),27,TEXT,title_face)
		badge(Rect2(646,54,181,44),"临时旅行" if demo else "第 02 世界",MINT,18,TIDE)
		badge(Rect2(846,54,206,44),"风标   %d / 4"%driver.count(t),GLASS,19,TIDE)
	command(EXIT,"Esc","返回",false,EXIT.has_point(hover),17)
	if tab=="map": _chart()
	elif tab=="beacon": _wind()
	elif tab=="board": _board()
	else: _story()
	var tip:String=info if info!="" else driver.objective(t)
	if tab=="map" and info=="" and world==2:
		var selected:String=Amber.ROUTES[current]
		tip=amber.objective(t) if amber.can_visit(t,selected) else amber.lock_reason(t,selected)
	if tab=="map" and info=="" and mainland: tip="Enter 确认目的地   ·   仍需满足当地通行条件"
	if tab=="beacon" and info=="": tip="← / →  转动指针    ·    让箭头顺着线索指向风的去处"
	caption(tip,Vector2(640,648),fit_px(tip,1070,18),RUST if info!="" else TIDE)


func _chart()->void:
	_bevel(Rect2(84,125,769,397),Color("10304a"),12)
	for i in 48:
		var pt:=Vector2(105+posmod(i*159,730),138+posmod(i*i*47,370))
		diamond(pt,1.+absf(sin(phase+i)) * 1.8,Color("509bbb"))
	var old_pics:=["res://world/harbor.png","res://world/forest.png","res://world/rail.png","res://art/bay/port.png"]
	for i in (4 if mainland else 8):
		var z:String=Amber.ROUTES[i] if world==2 else driver.ROUTES[i]
		var b:=_cell(i)
		var ok:bool=amber.can_visit(t,z) if world==2 else mainland or driver.can_visit(t,z)
		_bevel(b.grow(4 if i==current else 1),GOLD if i==current else Color("458998"),6)
		_bevel(b,Color("135063") if ok else Color("253a50"),5)
		var frame:=Rect2(b.position+Vector2(6,6),Vector2(b.size.x-12,102))
		var picture:=_pic(old_pics[i] if mainland else z)
		if picture: draw_texture_rect(picture,frame,false,Color.WHITE if ok else Color("8799ae"))
		if not ok: draw_rect(frame,Color("081e3461"))
		badge(Rect2(frame.position+Vector2(4,4),Vector2(29,27)),str(i+1),GOLD if i==current else GLASS,16,TEXT)
		if not mainland and (amber.pinned(t) if world==2 else driver.pinned(t))==z: badge(Rect2(frame.end-Vector2(58,29),Vector2(56,27)),"航标",GOLD,14,TEXT)
		if ok and not mainland and t.zone==z: badge(Rect2(frame.end-Vector2(58,29),Vector2(56,27)),"当前",MINT,14,TIDE)
		if world==2 and amber.past(t,z): badge(Rect2(frame.position+Vector2(42,4),Vector2(49,27)),"过去",SUN,14,RUST)
		var name_text:String=Amber.Layout.NAMES[z] if world==2 else (DESK[i] if mainland else Layout.NAMES[z])
		caption(name_text,b.get_center()+Vector2(0,54),18,FOAM if ok else Color("adbed1"))
	var z:String=Amber.ROUTES[current] if world==2 else driver.ROUTES[current]
	var label:String=Amber.Layout.NAMES[z] if world==2 else (DESK[current] if mainland else Layout.NAMES[z])
	var desc:String=["直达海铃镇，全队恢复。","打开铁路、海岛与城镇地图。","查看群山站点与修复进度。","查看潮钟和遗湾调查。"][current] if mainland else HINTS[current]
	if world==2:
		desc=AMBER_HINTS[current]
		if z in Amber.DIALS and t.marks.has(amber.flag(z,"dial")):
			desc="已修复   ·   "+("宝箱已开" if t.marks.has(amber.flag(z,"box")) else ("过去可取宝箱" if z in Amber.PAST_BOX else "现世可取宝箱"))
		if z=="hourtemple" and t.marks.has("amber_altar"): desc="沙钟又走了，可以强化再战。"
	elif not mainland:
		if z=="plumetown" and t.marks.has("sky_altar"): desc="信风回来了，看看风邮局的回信。"
		elif z in driver.BEACONS and t.marks.has("sky_beacon_"+z):
			desc="南侧风路已开，沿金羽寻宝。"
			if t.marks.has("sky_box_"+z): desc="风标已亮，拾羽宝箱已收取。"
			if z=="boltisle" and not t.marks.has("sky_elite"): desc="在东边的风标旁挑战巡风使。"
		elif z=="skycity" and t.marks.has("sky_door"): desc="风门已开，向东是苍穹神殿。"
		elif z=="skytemple" and t.marks.has("sky_altar"): desc="东侧回风祭坛可通往琥珀沙海。"
		elif z=="skytemple" and t.marks.has("sky_boss"): desc="回风祭坛在东，天穹挑战已开启。"
	caption(label,Vector2(1028,163),27,TEXT,title_face)
	var large:=_pic(old_pics[current] if mainland else z)
	if large: draw_texture_rect(large,Rect2(877,197,303,202),false)
	caption(desc,Vector2(1028,434),fit_px(desc,313,18),TEXT)
	var allowed:bool=amber.can_visit(t,z) if world==2 else mainland or driver.can_visit(t,z)
	var status:="选择入口后仍遵守原通行规则" if mainland else ("可直达" if allowed else "航线未开")
	if world==2 and z in Amber.LEVEL: status+="  ·  Lv.%d   %d 族"%[Amber.LEVEL[z],Amber.Layout.NESTS[z].size()]
	elif not mainland and z in driver.LEVEL: status+="    ·    Lv.%d    %d 族"%[driver.LEVEL[z],Layout.NESTS[z].size()]
	if mainland: badge(TRACK,status,GLASS,17,TIDE)
	else:
		var marked:bool=(amber.pinned(t) if world==2 else driver.pinned(t))==z
		var pin_label:String="取消航标" if marked else "设航标"
		command(TRACK,"T",pin_label+"  /  "+status,marked,TRACK.has_point(hover),fit_px(pin_label+"  /  "+status,238,16))
	command(HOME,"Tab",WORLDS[posmod(world-1,3)],false,HOME.has_point(hover),16)
	command(AUTO,"V","普通野战自动  "+("开" if t.marks.has("wild_assist") else "关"),false,AUTO.has_point(hover),16)
	command(SYNC,"H","旧世界首领等级同步  "+("开" if t.marks.has("legacy_sync") else "关"),false,SYNC.has_point(hover),16)
	command(FLY,"Enter","去苍穹神殿定位" if _locate() else "前往"+label,allowed or _locate(),FLY.has_point(hover),18)


func _wind()->void:
	var center:=Vector2(369,335)
	_bevel(Rect2(105,130,522,418),Color("0d314d"),12)
	for i in 3:
		draw_arc(center,84+i*31,0,TAU,96,Color("89c9ca"),2.)
	for i in 32:
		var v:=Vector2.UP.rotated(i*TAU/32.)
		draw_line(center+v*129,center+v*(146 if i%4==0 else 136),GOLD,2.)
	for i in 4:
		caption(WIND[i],center+Vector2.UP.rotated(i*PI/2)*175,24,FOAM)
	var d:=Vector2.UP.rotated(vane*PI/2)
	var n:=d.orthogonal()
	draw_colored_polygon(PackedVector2Array([center+129*d,center+26*n-33*d,center-55*d,center-26*n-33*d]),GOLD)
	draw_circle(center,12.,IVORY)
	var text:String=NOTES[driver.BEACONS.find(t.zone)]
	caption("风路校准",Vector2(901,216),32,TEXT,title_face)
	caption("「"+text+"」",Vector2(901,302),26,TIDE)
	caption("刻痕指示    日出在东，云海在南",Vector2(901,386),19,SUB)
	caption("落日在西，星河在北",Vector2(901,425),19,SUB)
	command(AUX,"→","转动",false,AUX.has_point(hover))
	command(FLY,"Enter","点亮风标",true,FLY.has_point(hover))


func _board()->void:
	var data:Array=driver.task_data(t)
	for i in 3:
		var y:=133+i*130
		var paid:bool=t.marks.has("sky_job_"+str(i))
		var ok:bool=data[i][0]>=data[i][1]
		tile(Rect2(108,y,1063,113),ok,false,MINT if paid else FOAM)
		diamond(Vector2(153,y+54),16,TIDE if ok else OCEAN)
		caption(driver.TASKS[i],Vector2(325,y+54),23,TEXT)
		caption(["点亮四座风标","捕获八个浮空家族","重启回风祭坛"][i],Vector2(586,y+54),18,SUB)
		caption("%d / %d"%data[i],Vector2(785,y+54),22,TIDE)
		badge(Rect2(908,y+34,210,44),"已交付" if paid else "%d 金币"%driver.PAY[i],MINT if paid else SUN,18,TIDE if paid else RUST)
	command(AUX,"H","全队治疗",false,AUX.has_point(hover))
	command(FLY,"Enter","领取奖励",true,FLY.has_point(hover))


func _story()->void:
	var lines:Array
	match tab:
		"intro": lines=INTRO
		"altar": lines=["从风里落下的沙","一粒金沙在铜羽上滚动，滚向没有刻度的地方。","你把它拨回去。它又固执地滚了过去。","「是从沙海寄来的。那边的钟停了。」","按 Enter 定位沙海，从落金沙丘出发。"] if t.marks.has("sky_altar") else ["回风祭坛","黑日边缘裂开一道细细的金线。","一根白羽落在你的手心，羽尖朝向风羽镇。","远处传来一声很轻的风铃。","把白羽放进石台上的凹槽，让风再出发。"]
		"elite": lines=["巡风使 · 棠叶","「昨天，有根黑羽落在这里，整座岛都打起了雷。」","环印雷鸮  ·  汲霜猛犸  ·  升阳孔雀","三只伙伴，等级 26–28。","胜利后可参加天空王城的空行赛。"]
		"duel": lines=["卫冕者 · 望舒","「想进神殿，得先接住神鸟掀起的风。」","六对六轮换   ·   等级 30–32","前半程当心旋风与汲取，后半程留心护盾。","夺冠并集齐四座风标，便能打开东门。"]
		"boss": lines=[driver.BOSSTITLE+("   ·   天穹" if strong else ("   ·   再战" if t.marks.has("sky_boss") else "   ·   初见")),"石台还烫着，落叶的影子却越来越淡。","天穹挑战   Lv.40" if strong else "普通挑战   Lv.35","Q 本体    W 白昼翼    E 黑夜翼","日蚀蓄力时击破一翼，或集中攻击本体。"]
	var tex:=_pic("plumetown" if tab=="altar" else t.zone)
	if tab=="altar" and t.marks.has("sky_altar") and _pic("sands"): tex=_pic("sands")
	var card:=Rect2(110,163,469,327)
	var eclipse:=tab=="boss"
	_bevel(card.grow(7),Color("c78237") if eclipse else TIDE,9)
	draw_texture_rect(tex,card,false,Color("615272") if eclipse else Color.WHITE)
	if eclipse:
		SunBird.draw_fit(self,Rect2(card.position+Vector2(7,7+3*sin(phase*1.6)),card.size-Vector2(14,14)))
	for i in lines.size():
		var pos:=Vector2(892,186 if i==0 else 230+i*47)
		caption(lines[i],pos,fit_px(lines[i],562,28 if i==0 else 19),TEXT if i==0 else TIDE,title_face if i==0 else heavy)
	if tab=="boss" and t.marks.has("sky_boss"): command(AUX,"H","换难度",false,AUX.has_point(hover))
	if tab=="altar" and t.marks.has("sky_altar"):
		command(AUX,"H","重看回信",false,AUX.has_point(hover))
		command(FLY,"Enter","前往琥珀沙海",true,FLY.has_point(hover))
		return
	command(FLY,"Enter","继续" if tab in ["intro","altar"] else "开始挑战",true,FLY.has_point(hover))
