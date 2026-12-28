extends "porcelain.gd"
## 车票和战前确认共用一张可操作的打孔票根，其他面板不得接收当前输入。
signal closed
signal accepted
signal manage
const Railway=preload("res://core/railway.gd")
const People=preload("res://art/life/sprites.gd")
const Roster=preload("res://art/duel/roster.gd")
const BACK=Rect2(174,506,157,52)
const PREP=Rect2(349,506,175,52)
const GO=Rect2(836,490,258,74)
var ticket:=""
var t
var hover:=Vector2(-10,-10)
var scene:Texture2D
var rivals:=[]
var available:=true


func open(trip,id:String) -> void:
	t=trip
	ticket=id
	available=t.vault.boss if id=="train" else (id!="hard" or t.marks.has("isle_boss"))
	rivals=Railway.team(id)
	if id in ["boss","hard"]:
		scene=load("res://art/reactor/arrival.png")
	elif id=="train": scene=load("res://art/isle/train.png")
	else: scene=load("res://world/rail.png" if id=="rail" else "res://world/magnet.png")
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func handle(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: closed.emit()
			KEY_P:
				if ticket!="train": manage.emit()
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				if available: accepted.emit()
	elif event is InputEventMouse:
		hover=event.position
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT: closed.emit()
			if event.button_index!=MOUSE_BUTTON_LEFT: return
			if BACK.has_point(hover): closed.emit()
			elif ticket!="train" and PREP.has_point(hover): manage.emit()
			elif available and GO.has_point(hover): accepted.emit()
		queue_redraw()


func _draw() -> void:
	if ticket=="": return
	draw_rect(VIEW,Color("041d2cb6"))
	shell(Rect2(131,105,1018,509))
	plaque(Rect2(151,125,645,468),FOAM,10)
	plaque(Rect2(819,125,309,468),GLASS,12)
	for i in 30: draw_rect(Rect2(807,136+15*i,2,7),RIM)
	for y in [113,608]: draw_circle(Vector2(808,y),13,Color("154152"))
	var board:=ticket=="train"
	var boss:=ticket in ["boss","hard"]
	bell(Vector2(201,165),3)
	caption("雾礁线   /   "+("临时通行证" if board else "机组检修" if boss else "沿途挑战"),Vector2(363,164),23,TIDE)
	badge(Rect2(590,144,180,40),"单程  ·  免费" if board else "建议   Lv. %d"%Railway.RANKS[ticket],MINT if available else SUN,18)
	var header:String="海铃镇     →     雾礁岛" if board else Railway.TITLES[ticket]
	caption(header,Vector2(472,237),40,TEXT,title_face)
	divider(187,283,568)
	var desc:String
	var detail:String
	if board:
		desc="雾礁岛的灯一盏接一盏灭了。我们只能开出这一列检修车。请去找岛上的值班员，先让站台重新亮起来。"
		if t.marks.has("isle_boss"):
			desc="站台又能听见报站铃了。今天的第一班车给你留了靠窗的座位，海峡那头已经亮灯了。"
		elif not available: desc="海峡的浪还没平息。先去海岸森林，沿听潮花径进潮钟遗窟，击败潮钟巨龟后回来登车。"
		detail="车内可自由走动，右端车门通往雾礁岛。" if available else "击败普通潮钟巨龟后开放，不要求海铃杯名次。"
	else:
		desc=Railway.CLUES[ticket]
		if not available: desc="过载模式暂时锁定。先到机组中央击败轰雷巨鹿，解除停电危机。"
		detail="战后全队自动恢复，背包药品按实际用量扣除。"
	var y:=327
	while not desc.is_empty():
		var span:=mini(25,desc.length())
		if span<desc.length():
			for idx in range(span-1,12,-1):
				if desc[idx] in ["。","，","！","？"]:
					span=idx+1
					break
		caption(desc.left(span),Vector2(472,y),21,TEXT)
		y+=34
		desc=desc.substr(span)
	plaque(Rect2(177,431,589,46),WASH,8)
	caption(detail,Vector2(471,454),18,TIDE)
	command(BACK,"Esc","返回",false,BACK.has_point(hover))
	if not board: command(PREP,"P","备战",false,PREP.has_point(hover))
	caption("H A I L I N G    /    0 7",Vector2(660,535),15,SUB)
	if scene!=null:
		var size:=scene.get_size()
		var src:=Vector2(size.y*282.0/184.0,size.y)
		if src.x>size.x: src=Vector2(size.x,size.x*184.0/282.0)
		draw_texture_rect_region(scene,Rect2(833,141,282,184),Rect2((size-src)*0.5,src))
	if board:
		caption("潮汐站   ·   1 号站台",Vector2(975,370),21,TEXT)
		caption("复电后可用世界地图快旅",Vector2(975,420),18,SUB)
	elif boss:
		caption("雷   /   本体与双角",Vector2(975,369),21,TEXT)
		badge(Rect2(863,400,218,42),"已接地   ·   削弱生效" if t.marks.has("isle_grounded") else "可先去配电层接地",MINT if t.marks.has("isle_grounded") else SUN,17)
	else:
		for i in rivals.size():
			CoastHud.icon(self,rivals[i],Vector2(973+68*(i-(rivals.size()-1)*0.5),392),Vector2(66,77))
		caption("%d 只伙伴    ·    单打轮换"%rivals.size(),Vector2(973,452),17,TIDE)
	if available: command(GO,"Enter","登车" if board else "迎战",true,GO.has_point(hover),22)
	else: badge(GO,"暂未开放",SUN,20,RUST)
