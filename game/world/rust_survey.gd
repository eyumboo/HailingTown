extends Node2D
## 旅行层绑定交互物和奇遇伙伴。单独绘制，地图的逻辑坐标和菜单进度共用同一来源。
const Path=preload("res://core/rust_line.gd")
const Roster=preload("res://art/duel/roster.gd")
const Forms=preload("res://core/forms.gd")
const Presence:=preload("res://world/rare_presence.gd")
const Layout=preload("ridge_layout.gd")
const Flyers=["ex28","ex48","ex09","ex24"]
var t
var hero:Node2D
var sites:={}
var zone:=""
var wild:=""
var at:=Vector2.ZERO
var clock:=0.0
var face:=1.0
var reveal:=0.0
var appear:Texture2D
var active:=false
var _rare:=Presence.new()
var _hunt


func prepare(team,world,player:Node2D)->void:
	_rare.visible.clear()
	_hunt=null
	zone=team.zone
	t=team
	hero=player
	active=zone in Path.IDS
	sites=world.sites if active else Path.Power.spots(zone)
	wild=Path.PICKS.get(zone,"")
	if active and not t.marks.has(Path.flag(zone,"wild")):
		at=Layout.SIGHTINGS[zone]
		appear=Roster.texture(Forms.art(wild,Forms.count_for(wild)-1))
	else:
		wild=""
	reveal=0.0
	queue_redraw()


func set_hunt(hunt)->void:
	_hunt=hunt


func tick(delta:float,time:float)->void:
	clock=time
	if wild!="":
		var dist:=hero.position.distance_to(at)
		if dist<208 or reveal>0:
			reveal=move_toward(reveal,1.0,delta*2.8)
			_rare.scan(_hunt,zone,wild,reveal>.8,clock)
			if reveal>.8: t.discover(wild)
			if hero.position.x>at.x+40: face=1
			elif hero.position.x<at.x-40: face=-1
	if is_visible_in_tree(): queue_redraw()


func _draw()->void:
	if not t or t.zone!=zone: return
	Path.Power.draw(self,t,sites,clock)
	if wild=="": return
	var a:=at
	var card: Dictionary=_rare.visible.get(wild,{})
	if not card.is_empty(): Presence.ground(self,card,a,clock)
	var hover:=wild in Flyers
	var fl:=sin(clock*2.8)
	draw_set_transform(at,0,Vector2(1,.37))
	draw_circle(Vector2.ZERO,31,Color("0a273982"))
	draw_arc(Vector2.ZERO,38+fl*3,0,TAU,42,Color("fff5b3cc"),3.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if reveal<1.0:
		for i in 3:
			var pos:=a+Vector2((i-1)*14,-12-i*7+fl*4)
			draw_circle(pos,8,Color("223346"))
			draw_circle(pos,5,Color("ffca69"))
	if reveal>.01:
		var tex: Texture2D=appear if card.is_empty() else card.tex
		var sz:=tex.get_size()
		sz*=minf(94/sz.x,84/sz.y)*(.45+.55*reveal)
		var center:=a+Vector2(12*sin(clock*1.1),-sz.y*.5-(26+6*fl if hover else absf(sin(clock*3.7))*5))
		var flip:=face if card.is_empty() else Presence.mirror(card,face>0)
		draw_set_transform(center,0,Vector2(flip,1))
		draw_texture_rect(tex,Rect2(-sz/2,sz),false,Color(1,1,1,reveal))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if not card.is_empty(): Presence.glimmer(self,card,center+Vector2(0,sz.y*.5),sz,clock)
	for j in 5:
		var pt:=a+Vector2(cos(clock+j*1.26)*48,-fposmod(clock*17+j*22,85))
		var r:=1.8+sin(clock*3+j)
		draw_rect(Rect2(pt-Vector2(r,1),Vector2(2*r,2)),Color("fff1a6"))
		draw_rect(Rect2(pt-Vector2(1,r),Vector2(2,2*r)),Color("fff1a6"))
