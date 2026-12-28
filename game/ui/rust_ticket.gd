extends "porcelain.gd"
## 机库的候场卡，读取实际临时队伍或旅行队伍。
signal manage
signal close
signal start
const Log=preload("res://core/rust_line.gd")
const Roster=preload("res://art/duel/roster.gd")
const EXIT:=Rect2(155,531,155,59)
const PARTY:=Rect2(329,531,183,59)
const BEGIN:=Rect2(836,527,289,64)
var player
var ticket:=""
var line:=""
var rivals:=[]
var hover:=Vector2(-1,-1)
var elapsed:=0.0


func open(t,id:String,text:String)->void:
	player=t
	ticket=id
	line=text
	rivals=Log.Story.lineup(t,id)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func handle(ev:InputEvent)->void:
	var press:bool=ev is InputEventKey and ev.pressed and not ev.echo
	var key:int=ev.keycode if press else 0
	if ev is InputEventMouse: hover=ev.position
	var button:int=ev.button_index if ev is InputEventMouseButton and ev.pressed else 0
	if key==KEY_ESCAPE or button==2 or button==1 and EXIT.has_point(hover): close.emit()
	elif key==KEY_P or button==1 and PARTY.has_point(hover): manage.emit()
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or button==1 and BEGIN.has_point(hover): start.emit()


func _process(delta:float)->void:
	if visible:
		elapsed+=delta
		queue_redraw()


func _draw()->void:
	if ticket=="": return
	draw_rect(VIEW,Color("031824b8"))
	shell(Rect2(126,94,1028,522))
	var boss:=ticket in ["boss","hard"]
	var rank:int=(20 if ticket=="hard" else 17) if boss else rivals[0].level
	plaque(Rect2(151,121,604,380),Color("103143"),11)
	for i in 16:
		draw_rect(Rect2(170,142+i*22,565,1),Color("35556c7a"))
	for i in 24: draw_rect(Rect2(180+i*24,133,1,353),Color("35556c6e"))
	badge(Rect2(171,140,164,40),"锈潮群山  /  "+("首领" if boss else "试炼"),MINT,17,TIDE)
	caption(Log.named(player.zone)+"    Lv.%d"%rank,Vector2(599,160),19,IVORY)
	if boss:
		preload("beetle_stage.gd").exhibit(self,Rect2(177,178,551,278),elapsed)
	else:
		for i in rivals.size():
			var p:=Vector2(453+(i-(rivals.size()-1)*.5)*136,310)
			var u:Dictionary=rivals[i]
			CoastHud.icon(self,u,p,Vector2(137,133))
			caption(u.name,p+Vector2(0,90),18,IVORY)
	caption(line,Vector2(453,465),fit_px(line,556,19),MINT)
	caption(Log.Story.TITLES[ticket],Vector2(945,165),fit_px(Log.Story.TITLES[ticket],334,31,title_face),TEXT,title_face)
	divider(786,200,324)
	var tips:Array
	if boss:
		tips=["雷系   ·   双触角可击破","冲锋蓄力时断角打断","卸甲后速度提升，抓住破绽","生命降至三成，进入过载"]
	else:
		tips=["训练师   ·   %d 位对手"%rivals.size(),"注意接力和终极技充能","胜负结算后全队恢复","可在此调整首发和配招"]
	for i in tips.size():
		var y:=237+42*i
		diamond(Vector2(805,y),5,TIDE)
		caption(tips[i],Vector2(964,y),19,TEXT)
	badge(Rect2(781,398,344,41),"外部供电已切断  ·  装甲削弱" if boss and player.marks.has("rt_works_power") else "装甲通电  ·  可在维修区断电" if boss else "复战可继续获取经验",SUN if boss else GLASS,17,RUST if boss else TIDE)
	caption("首发   "+player.party[0].name+"    Lv.%d"%player.party[0].level,Vector2(949,474),18,TEXT)
	command(EXIT,"Esc","离开",false,EXIT.has_point(hover))
	command(PARTY,"P","备战",false,PARTY.has_point(hover))
	command(BEGIN,"Enter","开始战斗",true,BEGIN.has_point(hover))
