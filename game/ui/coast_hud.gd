extends RefCounted
## 探索用瓷白 / 海玻璃。地图由各场景的实际通行区域生成，进度改变时更新。
const IVORY := Color("faf5e9")
const LIGHT := Color("ffffff")
const GLASS := Color("ddf7ef")
const MINT := Color("9fe6d5")
const RIM := Color("51b5a9")
const DEEP := Color("267d80")
const INK := Color("083e4c")
const SUB := Color("406970")
const ACCENT := Color("ff713d")
const RUST := Color("b64225")
const SEA := Color("135064")
const SAND := Color("ffda9b")
const DROP := Color("04283555")
const MINI := Rect2(22,20,190,137)
const PARTY := Rect2(779,22,164,50)
const BAG := Rect2(953,22,144,50)
const MENU := Rect2(1107,22,151,50)
const CONTEXT := Rect2(499,537,282,55)
const CHOICES := [Rect2(260,319,266,56),Rect2(260,392,266,56),Rect2(260,465,266,56)]
const GUIDE := Rect2(589,218,213,54)
const FOLLOW := Rect2(813,218,218,54)
const TRIP := Rect2(589,282,213,54)
const EAST := Rect2(813,282,218,54)
const LEADER := Rect2(589,346,213,54)
const SPAR := Rect2(813,346,218,54)
const GALLERY := Rect2(589,410,213,54)
const LAB := Rect2(813,410,218,54)
const ZOOM := Rect2(589,474,213,54)
const MAP := Rect2(813,474,218,54)
const TOOLS := [GUIDE,FOLLOW,TRIP,EAST,LEADER,SPAR,GALLERY,LAB,ZOOM,MAP]
const KEYS := ["F","Y","G","L","J","N","Q","U","Z","M"]
const KEYS_CODE := [KEY_F,KEY_Y,KEY_G,KEY_L,KEY_J,KEY_N,KEY_Q,KEY_U,KEY_Z,KEY_M]
var cache := {}


static func frame(c, r: Rect2, bg := IVORY, edge := DEEP, shadow := true) -> void:
	if shadow: c.plaque(Rect2(r.position+Vector2(1,4),r.size),DROP,12)
	c.plaque(r,edge,12)
	c.plaque(r.grow(-2),LIGHT,12)
	c.plaque(r.grow(-4),bg,11)


static func key(c, k: String, label: String, at: Vector2, primary := false, size_px := 19) -> void:
	var w := maxf(33, c.heavy.get_string_size(k,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x + 17)
	var words: float = c.heavy.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x
	var chip := Rect2(roundf(at.x-(w+10+words)*.5),at.y-15,w,30)
	c.plaque(Rect2(chip.position+Vector2(0,2),chip.size),RUST if primary else RIM,6)
	c.plaque(chip,ACCENT if primary else MINT,6)
	c.caption(k,chip.get_center(),16,LIGHT if primary else INK)
	c.caption(label,Vector2(chip.end.x+5+words*.5,at.y),size_px,INK)


static func title(c, label: String, at: Vector2, accent := false) -> void:
	c.caption(label,at,19,RUST if accent else INK)


static func bag(c, at: Vector2) -> void:
	var icon := [
		"....ooooo....","...oyyygyo...","...ogooogo...","..ooooooooo..",".oyyyyyyyygo.",
		"oywyyggggyggo","oyygggooggago","oygagoooggago","oygooyyyooggo","ogoyywwwyyogo",
		"ogoygggggyogo","ogoggyyyggogo","oaoaaaogaaogo",".ooooooooooo."
	]
	var colors := {"o":Color("58392f"),"y":Color("fea849"),"w":Color("fff1b8"),"g":Color("be6539"),"a":Color("843d2a")}
	for y in icon.size():
		for x in icon[y].length():
			if icon[y][x]!=".": c.draw_rect(Rect2(at+Vector2(x*2-13,y*2-14),Vector2(2,2)),colors[icon[y][x]])


static func icon(c, unit: Dictionary, at: Vector2, span: Vector2) -> void:
	var tex: Texture2D = preload("unit_portrait.gd").texture(unit)
	var size := tex.get_size()
	size *= minf(span.x/size.x,span.y/size.y)
	c.draw_texture_rect(tex,Rect2((at-size*.5).round(),size.round()),false)
	if unit.get("rare",false): preload("unit_portrait.gd").mark(c,at+span*Vector2(-0.32,-0.31))


func map_key(c) -> String:
	var j = c.journey
	var zone: String = j.zone
	if zone=="vault": zone += str(int(j.vault.elite))+str(int(j.vault.bell_a))+str(int(j.vault.bell_b))
	if zone=="forest": zone += str(j.trainer_won)
	if zone in j.BAY_ZONES: zone+=str(c.bay.level(j))
	if zone in ["mine","dock","cold"]:
		zone+=str(int(j.marks.has({"mine":"rt_mine_lift","dock":"rt_dock_winch","cold":"rt_cold_lens"}[zone])))
	return zone


func prepare(c) -> void:
	var id := map_key(c)
	if cache.has(id): return
	var tile := Image.create(96,64,false,Image.FORMAT_RGBA8)
	tile.fill(Color("185a6a"))
	var land = c.explorer.town
	for y in 64:
		for x in 96:
			var p := Vector2(x*16+8,y*16+8)
			if land.can_walk(p):
				var coast := y==0 or x==0 or tile.get_pixel(x,y-1).r<.5 or tile.get_pixel(x-1,y).r<.5
				tile.set_pixel(x,y,Color("ffecbb") if coast else SAND)
			elif c.journey.zone=="vault" and land.sealed_path(p):
				tile.set_pixel(x,y,Color("477982"))
			elif (x*17+y*31)%47==0: tile.set_pixel(x,y,Color("207282"))
	cache[id] = ImageTexture.create_from_image(tile)


func minimap(c) -> void:
	var focus := MINI.has_point(c.pointer)
	var at := Rect2(50,26,134,89)
	frame(c,MINI,GLASS if focus else IVORY,MINT if focus else DEEP)
	c.plaque(Rect2(25,23,184,90),Color("185a6a"),10)
	c.draw_rect(Rect2(25,50,184,63),Color("185a6a"))
	c.draw_texture_rect(cache[map_key(c)],at,false)
	for gate in c.gates:
		var g: Vector2 = at.position+gate.pos/Vector2(1536,1024)*at.size
		c.diamond(g,4,INK)
		c.diamond(g,2.5,MINT)
	var h=c.journey.hunt
	var goal:String=h.event.id if h.event.get("zone","")==c.journey.zone else h.target
	if goal!="" and c.journey.meadow and c.explorer.town.positions.has(goal):
		var target:Vector2=at.position+c.explorer.town.positions[goal]/Vector2(1536,1024)*at.size
		var tint:=Color("ffcf66") if h.is_event(c.journey.zone,goal) else Color("dd6250")
		c.draw_circle(target,7.0+sin(c.clock*4),INK)
		c.star(target,6,tint)
		if h.is_event(c.journey.zone,goal): c.draw_arc(target,11+sin(c.clock*5),0,TAU,28,tint,2)
	var feet: Vector2 = c.explorer.player.position
	var dot := (at.position+feet/Vector2(1536,1024)*at.size).round()
	var angle: float = [PI,-PI*.5,PI*.5,0.0][c.explorer._sprite.frame_coords.y]
	c.draw_circle(dot,10,Color("0c343f77"))
	c.draw_set_transform(dot,angle)
	for j in [11.0,8.0]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(0,-j),Vector2(j*.78,j*.84),Vector2(0,j*.51),Vector2(-j*.78,j*.84)]),LIGHT if j>9 else ACCENT)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	c.bell(Vector2(49,134),2)
	c.caption(c.area,Vector2(110,134),mini(21,floori(105.0/maxi(c.area.length(),1))),INK)
	c.plaque(Rect2(166,120,32,28),MINT,6)
	c.caption("M",Vector2(182,134),16,INK)


func top(c) -> void:
	minimap(c)
	for rect in [PARTY,BAG,MENU]:
		var over: bool = rect.has_point(c.pointer)
		frame(c,rect,GLASS if over else IVORY,RIM if over else DEEP)
	var party = c.journey.party
	if party.size()>1: icon(c,party[1],Vector2(826,47),Vector2(39,34))
	if party.size(): icon(c,party[0],Vector2(808 if party.size()>1 else 817,47),Vector2(40,36))
	key(c,"P","队伍",Vector2(888,47))
	bag(c,Vector2(980,47))
	key(c,"I","背包",Vector2(1042,47))
	for i in 3: c.plaque(Rect2(1122,36+i*9,24,5),INK,2)
	key(c,"Esc","菜单",Vector2(1200,47))


static func prompt(c, label: String) -> void:
	var over := CONTEXT.has_point(c.pointer)
	frame(c,CONTEXT,GLASS if over else IVORY,ACCENT if over else DEEP)
	var pt := Vector2(CONTEXT.get_center().x,CONTEXT.position.y-8+roundf(sin(c.clock*4)*2))
	for r in [10,7]:
		c.draw_colored_polygon(PackedVector2Array([pt+Vector2(-r,-r),pt+Vector2(r,-r),pt+Vector2(0,r*.5)]),INK if r==10 else MINT)
	key(c,"Enter",label,CONTEXT.get_center(),true,mini(21,floori(188.0/maxi(label.length(),1))))


static func notice(c, caption_text: String) -> void:
	var w := clampf(c.heavy.get_string_size(caption_text,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+72,282,855)
	frame(c,Rect2(640-w*.5,630,w,56),IVORY,RIM)
	c.caption(caption_text,Vector2(640,658),mini(19,floori(800.0/maxi(1,caption_text.length()))),INK)


static func hint_strip(c) -> void:
	frame(c,Rect2(302,631,676,56))
	key(c,"WASD","移动",Vector2(391,659))
	key(c,"Z","远近",Vector2(535,659))
	key(c,"G","回到海铃镇" if c.journey.meadow else "前往滨海草原",Vector2(707,659),true)
	key(c,"H","提示",Vector2(902,659))


static func info(c, r: Rect2, s: String, size_px := 17) -> void:
	frame(c,r,IVORY,RIM,false)
	c.caption(s,r.get_center(),size_px,INK)


static func more(c) -> void:
	var zone: String = c.journey.zone
	frame(c,Rect2(213,123,855,475))
	c.plaque(Rect2(225,135,335,448),GLASS,13)
	c.bell(Vector2(393,176),3)
	c.caption(c._zone_name(),Vector2(393,232),32,INK,c.title_face)
	c.caption(c.area if c.area!=c._zone_name() else "旅行菜单",Vector2(393,271),18,SUB)
	for i in 3:
		var rect: Rect2 = CHOICES[i]
		var active: bool = i==c.pause_choice
		frame(c,rect,MINT if active else IVORY,DEEP if active else RIM,false)
		c.caption(c.PAUSE_ITEMS[i],rect.get_center(),22,INK)
		if active:
			c.diamond(rect.get_center()-Vector2(95,0),6,ACCENT)
			c.diamond(rect.get_center()+Vector2(95,0),6,ACCENT)
	c.caption("M → T 世界地图    F2 测试",Vector2(393,556),17,SUB,c.regular)
	c.caption("旅行手册",Vector2(669,175),28,INK,c.title_face)
	c.caption("已收集　%d / %d 族"%[c.journey.collection().size(),c.Meadow.Species.WILD.size()],Vector2(927,176),18,SUB)
	var east := "方向指引"
	if zone=="town": east = "前往草原"
	if zone=="forest": east = "寻找花径" if c.journey.trainer_won else "寻找青岚"
	if zone=="vault": east = "离开遗窟"
	if zone=="meadow": east = "前往石滩"
	if zone=="shore": east = "前往森林"
	if zone in ["train","depot","magnet","rail","pump","grid","core"]: east="目标位置"
	var labels := ["精灵图鉴","跟随 · 开" if c.journey.following else "跟随 · 关",
		"回镇恢复" if c.journey.meadow else "前往草原",east if zone!="town" else "草原路线",
		"灯塔挑战","挑战手册","委托簿","装备管理",
		"切换近景" if c.wide_view else "切换远景","区域地图"]
	var keys:=KEYS.duplicate()
	if c.lab_mode:
		for i in 3:
			keys[5+i]=["B","V","K"][i]
			labels[5+i]=["练习对战","精灵展厅","动作验收"][i]
	for i in TOOLS.size():
		var r: Rect2 = TOOLS[i]
		var on: bool = c.pause_choice==3+i
		frame(c,r,MINT if on else GLASS,DEEP if on else RIM,false)
		key(c,keys[i],labels[i],r.get_center(),on)
	c.caption("首发伙伴",Vector2(646,556),16,SUB)
	if c.journey.party.size():
		var unit: Dictionary = c.journey.party[0]
		icon(c,unit,Vector2(723,552),Vector2(48,41))
		c.caption(unit.name,Vector2(805,555),18,INK)
	c.caption("Esc  返回",Vector2(973,555),17,RUST)

