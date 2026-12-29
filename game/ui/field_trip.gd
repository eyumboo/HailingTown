extends RefCounted
## 每处交互独立结算。野生个体复用当前地图的出现、冷却、珍稀与战斗规则。
const Details=preload("res://world/field_detail.gd")
const Sites=Details.Sites
const Power=preload("res://core/field_power.gd")
const Supplies=preload("res://core/supplies.gd")
const Species=preload("res://battle/species.gd")
const Ridge=preload("res://world/ridge_layout.gd")
const FIND:={"meadow":"oat","shore":"crag","rail":"ex17","yard":"ex47","rust":"ex33","flats":"bay05","sanctum":"bay08"}
const FISH:={"shore":"ex07","magnet":"ex19","flats":"bay02"}
const NEST:={"meadow":"ex50","magnet":"ex25","mangrove":"bay03","belfry":"bay06","cloudfield":"sky02","boltisle":"sky15"}
const LURE:={"meadow":"ex14","forest":"ex11","loft":"","cloudfield":"sky05","invertwood":"sky06"}
const BLOOM:={"forest":"ex18","cold":"","mangrove":"bay09","coral":"bay01","invertwood":"sky08"}
const REWARD:={"tree":"potion","grass":"net","fish":"net","shell":"cleanse","rock":"tonic","bloom":"lure","trail":"net","nest":"lure","camp":"revive","bell":"chest","tablet":"tonic"}
const WORDS:={
	"mine":"石壁刻着两张小小的叶子票，合在一起才是一片完整的叶。",
	"coral":"鲸群的歌声绕着珊瑚走了三圈，最后一次，从天上传来。",
	"belfry":"钟匠手记　把最后一声留给海面，好让风找得到回程。",
	"arcade":"水镜里的树倒着生长。那不是根，枝上挂着白色的信。",
	"skytemple":"昼羽护身，夜羽催蚀。欲见晨光，可先破其一翼。"}
const NOTES:={
	"forest":"青岚留了张字条，双钟一前一后，最后才是汽笛。",
	"yard":"旧值班簿上有两行爪印。从那天起，小的那行就没再回来。",
	"dock":"水手把网兜系在沉船上。起竿时往回收，能捞出旧补给。",
	"windgorge":"背风面刻着弯曲的藤蔓，敲响长绸风铃也能唤醒它。"}
const VERBS:={"tree":"摇落树果","grass":"拨开草丛","rock":"敲开岩石","nest":"察看巢穴","bloom":"触碰花蕊","fish":"抛竿","shell":"挖掘","bell":"奏响风铃","tablet":"读碑","vine":"编织藤桥","camp":"读营地便笺","trail":"追踪足迹"}
var layer
var page
var chips:={}
var chosen:=-1
var waiting:=""
var traveler_id:=0


func bind(c)->void:
	var z:String=c.journey.zone
	if traveler_id!=c.journey.get_instance_id():
		chips.clear()
		traveler_id=c.journey.get_instance_id()
	layer=null
	if z not in Sites.SITES or c.life.room!="": return
	layer=c.explorer.town.get_node_or_null("FieldDetails")
	if layer==null:
		layer=Details.new()
		layer.name="FieldDetails"
		c.explorer.town.add_child(layer)
	layer.prepare(z,c.journey.marks)
	layer.track=""
	for row in Sites.SITES[z]:
		var k:=Details.key(z,row[0])
		c.places.append({"pos":row[1],"title":row[2],"tag":"已访" if c.journey.marks.has(k) else "探索","field":k})


func tick(c,dt:float)->void:
	if layer==null: return
	var feet:Vector2=c.explorer.player.position
	layer.tick(dt,feet)
	if layer.track=="": return
	var z:String=c.journey.zone
	var target:String=layer.track
	var p:Dictionary=c.explorer.town.positions
	if target in p: layer.destination=p[target]
	if feet.distance_to(layer.destination)>78: return
	layer.track=""
	var note:String="足迹通往"+Species.DATA[target][0]+"的栖息地"
	if z=="meadow":
		note="盐穗牛背上的麦穗正垂到洞口。去东南看麦穗软巢。"
	elif z=="shore":
		note="砾堡蟹背上护着一棵嫩芽。去西边看看潮纹石。"
	_note(c,note+_award(c,"trail"))


func near(c)->int:
	if layer==null or c.life.room!="" or layer.zone!=c.journey.zone: return -1
	return layer.find(c.explorer.player.position)


func _row(c,n:int)->Array:
	return Sites.SITES[c.journey.zone][n]


func prompt(c,n:int)->String:
	var row:=_row(c,n)
	var k:String=row[0]
	var done:bool=c.journey.marks.has(Details.key(c.journey.zone,k))
	if done:
		match k:
			"vine": return "沿桥通过 · 已连通"
			"nest": return "回访 · 诱出精灵"
			"rock":
				if c.journey.zone=="shore": return "看潮纹石的浅槽"
				return row[2]+" · 已探索"
			"grass","bloom": return "循香引来精灵" if _species(c,k)!="" else "查看"+row[2]
			"tree","shell": return row[2]+" · 已探索"
	if k=="trail" and layer.track!="": return "停止追踪"
	return VERBS[k]+" · "+row[2] if row[2].length()<6 else row[2]


func _species(c,k:String)->String:
	var z:String=c.journey.zone
	var id:String={"nest":NEST,"fish":FISH,"grass":LURE,"bloom":BLOOM}.get(k,{}).get(z,"")
	if id=="" or not c.explorer.town.positions.has(id): return ""
	return id


func _note(c,text:String,key:="confirm")->void:
	c._notice(text)
	c._cue(key)
	c.grace=maxf(c.grace,1.25)
	c._save()


func _award(c,kind:String)->String:
	var t=c.journey
	var k:=Details.key(t.zone,kind)
	if t.marks.has(k): return ""
	var item:String=REWARD[kind]
	var n:=2 if kind=="tree" else 1
	if not t._receive({item:n}): return "　·　背包数量已满，稍后再试"
	_mark(c,k)
	return "　·　"+Supplies.name_of(item)+" ×"+str(n)


func _mark(c,k:String)->void:
	c.journey.marks[k]=true
	for item in c.places:
		if item.get("field","")==k: item.tag="已访"
	if is_instance_valid(layer):
		layer.burst=chosen
		layer.flash=.85
		layer.queue_redraw()


func _meet(c,id:String)->void:
	if id=="": return
	if c.journey.cooldowns.has(id) or not c.explorer.town.is_present(id):
		c._notice("附近的"+Species.DATA[id][0]+"正在休息。稍后再来吧。")
		return
	c._start_match(id)


func use(c,n:int)->void:
	if page!=null or n<0 or near(c)!=n or c.mode!=c.Mode.WALK: return
	chosen=n
	var row:=_row(c,n)
	var t=c.journey
	var z:String=t.zone
	var kind:String=row[0]
	var k:=Details.key(z,kind)
	var done:bool=t.marks.has(k)
	var id:=_species(c,kind)
	if kind=="nest" and id=="":
		c._notice("巢里的精灵出门觅食了。")
		return
	match kind:
		"fish","nest","bell":
			waiting=z
			c._switch(c.Mode.LIFE)
			page=load("res://ui/field_games.gd").new()
			c.life.panel=page
			c.add_child(page)
			page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			page.cue.connect(c._cue)
			page.done_action.connect(_after.bind(c,kind,id),CONNECT_ONE_SHOT)
			var tide: int = c.explorer.town.tide if z=="mangrove" else 1
			page.open(kind,row[2],id,done,done and kind=="nest",t.marks,tide)
		"trail":
			if layer.track!="":
				layer.track=""
				c._notice("已收起追踪指引。")
				return
			var species:String=FIND[z]
			layer.origin=row[1]
			layer.track=species
			layer.destination=c.explorer.town.positions.get(species,Ridge.SIGHTINGS.get(z,row[1]))
			_note(c,"循着金色脚印找过去。遇到障碍可以绕行。","sonar")
		"tree":
			if done: c._notice("枝梢还挂着青果。留给附近的精灵吧。")
			else: _note(c,"收起熟果，配成了药汁"+_award(c,kind),"chest")
		"grass","bloom":
			if done and id!="": _meet(c,id)
			elif done: c._notice("花叶间的气味淡了下来。")
			else:
				var text:="草茎上挂着一枚旧铃" if kind=="grass" else "花粉沾在铃上，散出甜香"
				if id!="": text+="，再调查可引来"+Species.DATA[id][0]
				_note(c,text+_award(c,kind),"switch")
		"rock":
			if done:
				c._notice(_groove(t) if z=="shore" else "碎石下的暗格已经取空了。")
				return
			chips[k]=int(chips.get(k,0))+1
			if chips[k]<3 and Power._helper(t,"土").is_empty():
				c._cue("hit")
				c._notice("石缝越来越宽了　%d / 3　·　土系伙伴可直接震开"%chips[k])
				return
			var rock: String = _groove(t) if z=="shore" else "石壁裂开，露出藏在后面的暗格"
			_note(c,rock+_award(c,kind),"break")
		"shell":
			if done: c._notice("沙坑里只剩几道浅浅的水纹。")
			else: _note(c,"挖出贝壳下的小瓶"+_award(c,kind),"water")
		"tablet","camp":
			_note(c,(WORDS if kind=="tablet" else NOTES).get(z,row[2])+_award(c,kind),"click")
		"vine":
			if done:
				c._notice("沿着藤桥走到另一头，可随时折返。")
				return
			var where:="rust" if z=="loft" else z
			if Power._helper(t,"木").is_empty() and not t.marks.has(Details.key(where,"bell")):
				c._notice("带木系伙伴来，或奏响"+("锈轨峡谷的回声铃" if z=="loft" else "峡谷的长绸风铃")+"。")
				return
			_mark(c,k)
			c.explorer.bridge_path=Details.bridge(z,t.marks)
			_note(c,"藤蔓织成了桥。沿桥走过去，这条近路会一直保留。","switch")


static func _groove(t)->String:
	if t.marks.has("field_shore_trail"):
		return "浅槽里的湿沙护着一棵芽，跟砾堡蟹背上的一样。"
	return "暗格旁有道浅槽。朝东找找礁间爪印。"


func _after(result:String,c,kind:String,id:String)->void:
	page.hide()
	page.queue_free()
	page=null
	c.life.panel=null
	c._switch(c.Mode.WALK)
	c.grace=1.5
	if result=="" or waiting!=c.journey.zone or chosen!=near(c): return
	var key:=Details.key(waiting,kind)
	var done:bool=c.journey.marks.has(key)
	match result:
		"bell":
			var hint:String={"rust":"远处的风鸣栈桥有了回音。去桥端唤醒藤蔓吧。","windgorge":"藤蔓在风中摆动。去峡谷北侧唤醒藤桥。","rail":"枕木下有回应，一点啄敲回了四声。","belfry":"海面的回音里，夹着一阵很轻的风铃。"}.get(waiting,"风铃的余音渐渐散去。")
			_note(c,hint+_award(c,kind),"chest" if not done else "confirm")
		"feed":
			_note(c,"它接住了果实！再来巢边就能诱它出来。"+_award(c,kind),"capture")
		"lure":
			if done: _meet(c,id)
		"fish":
			if id=="" or not done:
				_note(c,("水下的网兜已经空了。" if done else "收线带回了一只网兜")+_award(c,kind)+("　·　再抛竿可遇到"+Species.DATA[id][0] if id!="" else ""),"water")
			else: _meet(c,id)
