extends SceneTree
## 从正式图鉴、招式和区域定义读取二十族。默认核对本地 HTML 和对照稿，--data 在控制台打印数据。
## 图形模式传 --poster 渲染交付 PNG，不运行主场景，不读写玩家存档。
const Atlas:=preload("res://art/tidal/atlas.gd")
const Catalog:=preload("res://art/rare/catalog.gd")
const Forms:=preload("res://core/forms.gd")
const Habitats:=preload("res://core/habitats.gd")
const Species:=preload("res://battle/species.gd")
const Growth:=preload("res://battle/growth.gd")
const Ultimate:=preload("res://battle/ultimate.gd")
const Guide:=preload("res://ui/field_guide.gd")
const Tales:=preload("res://core/legends.gd")
const WIDTH:=3840
const HEIGHT:=4880
const HTML:="策划/沙海新族0218/预览.html"
const NOTES:="策划/沙海新族0218/英雄与家族.md"
const PNG:="build/Hailing-v0.2.18-families.png"
var errors:=0
var checks:=0


class Poster extends "res://ui/station_skin.gd":
	const PALE:=Color("fff6de")
	const OCEAN:=Color("17395a")
	const LINE:=Color("355778")
	const DEEP:=Color("0b223d")
	const SOFT:=Color("c1e8f1")
	const SUB:=Color("366570")
	var records:Array=[]
	var count:=0
	var issues:=0

	func words(value:String, x:int, y:int, px:int, col:Color, face:Font, width:int, align:=0) -> void:
		var w:=face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if w>width:
			issues+=1
			push_error("Text overflow %s (%s > %s)"%[value,w,width])
		var x0:=x if align==0 else int(x+width-w)
		var base:=roundi(y+(face.get_ascent(px)-face.get_descent(px))/2.)
		draw_string(face,Vector2(x0,base),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

	func _draw() -> void:
		count=0
		draw_rect(Rect2(0,0,WIDTH,HEIGHT),DEEP)
		draw_rect(Rect2(0,0,WIDTH,9),GOLD)
		bell(Vector2(131,102),8)
		words("海铃镇",221,101,67,GOLD,title_face,240)
		draw_rect(Rect2(467,71,3,62),LINE)
		words("琥珀沙海",516,101,70,WHITE,title_face,330)
		words("新精灵图鉴",862,104,50,TEAL,heavy,305)
		draw_rect(Rect2(1222,101,1280,2),LINE)
		diamond(Vector2(1862,102),14,GOLD)
		diamond(Vector2(1862,102),8,DEEP)
		words("图鉴 101–120",2540,101,49,WHITE,heavy,390,1)
		words("20 族   /   54 阶段   /   108 个外观",3000,101,45,SOFT,regular,760,1)
		_heading(206,"沙海野生种","101–114","每族三阶段，通常在 10 级和 20 级进化。左侧普通，右侧珍稀。")
		_heading(3386,"列传限定","115–120","按 F6 追踪列传。正篇完成后，回到起点赢得珍稀挑战。")
		for i in records.size():
			var p:=Vector2(72+1864*(i%2),257+442*(i/2)+(100 if i>=14 else 0))
			draw_set_transform(p)
			_family(records[i])
			draw_set_transform_matrix(Transform2D.IDENTITY)
		diamond(Vector2(90,4815),11,TEAL)
		words("列传珍稀按挑战等级与剧情进度加入。图中同时收录各阶段外观。",119,4815,35,SOFT,regular,1310)
		draw_rect(Rect2(1460,4814,1810,2),LINE)
		words("海铃镇    /    0.2.18",3300,4815,37,TEAL,heavy,460,1)

	func _heading(y:int, title:String, numbers:String, detail:String) -> void:
		diamond(Vector2(91,y),13,GOLD)
		diamond(Vector2(91,y),6,DEEP)
		words(title,125,y,44,GOLD,heavy,245)
		words(numbers,386,y+1,37,WHITE,heavy,213)
		draw_rect(Rect2(625,y-1,1690,2),LINE)
		words(detail,2348,y,37,SOFT,regular,1416,1)

	func _family(entry:Dictionary) -> void:
		var outer:=Rect2(0,0,1832,414)
		var tone:=Color(entry.tint)
		var element:=Color(entry.hue)
		plaque(outer,Color("5a858a"),18)
		plaque(outer.grow(-3),OCEAN,16)
		plaque(Rect2(3,3,928,408),PALE,16)
		draw_rect(Rect2(897,3,34,408),OCEAN)
		draw_rect(Rect2(897,4,4,406),tone)
		plaque(Rect2(25,21,108,55),INK,8)
		caption("%03d"%entry.no,Vector2(79,48),35,WHITE)
		plaque(Rect2(147,21,57,55),element,8)
		caption(entry.element,Vector2(176,48),33,INK)
		words(entry.names.back(),227,48,43,INK,heavy,260)
		words(entry.sites[0],486,49,30,SUB,regular,380,1)
		diamond(Vector2(946,48),17,tone)
		diamond(Vector2(946,48),8,OCEAN)
		words("珍稀",979,49,31,SOFT,regular,82)
		words(entry.rare,1065,48,42,GOLD,heavy,290)
		var cols:int=entry.names.size()
		var info:String="专属技  ·  "+entry.moves[8][1]
		if entry.quest.has("title"):
			var route:=["","单形态","剧情觉醒","10 / 20 级"][cols] as String
			info="%s  ·  %s  ·  挑战 Lv.%d"%[entry.quest.title,route,entry.quest.rank]
		words(info,1262,49,26 if entry.quest.has("title") else 31,SOFT,regular,529,1)
		draw_rect(Rect2(28,93,837,2),Color("d6ddd1"))
		draw_rect(Rect2(938,93,853,2),LINE)
		for j in (cols*2):
			var slot:=j%cols
			var is_rare:=j>=cols
			var step:=(902. if is_rare else 878.)/cols
			var center:=Vector2((910. if is_rare else 9.)+step*(slot+.5),226)
			var tex:=Atlas.texture(entry.id,slot,is_rare)
			var dim:=tex.get_size()
			var scale_factor:=minf((step-18.)/dim.x,223./dim.y)
			dim=(dim*scale_factor*[.78,.91,1.][3-cols+slot]).round()
			draw_texture_rect(tex,Rect2((center-dim*.5).round(),dim),false)
			var name_text:String=entry.names[slot]
			if heavy.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,34).x>270: issues+=1
			caption(name_text,Vector2(center.x,371),34,WHITE if is_rare else INK)
			if slot+1<cols:
				var q:=center+Vector2(step*.5,145)
				var color:=Color("8bb5c0") if is_rare else Color("8cb1ad")
				draw_polyline(PackedVector2Array([q+Vector2(-6,-8),q+Vector2(3,0),q+Vector2(-6,8)]),color,3)
			count+=1


func _initialize() -> void:
	_run.call_deferred()


func _check(ok:bool,label:String) -> void:
	checks+=1
	if ok: return
	errors+=1
	push_error("P26_GALLERY "+label)


func _records() -> Array:
	var all:=[]
	var entries:={}
	for n in range(1,21):
		var family:="sun%02d"%n
		var number:=Habitats.IDS.find(family)+1
		var species:Array=Species.DATA[family]
		var names:=Forms.NAMES[family] as Array
		var count:=names.size()
		var limited:=family in Tales.EXCLUSIVE
		var awaken:=family in Tales.AWAKEN
		var normal_count:=2 if awaken else (1 if n in [16,18] else 3)
		_check(number==100+n and Catalog.ORDER[number-1]==family and names[0]==species[0],family+" number")
		_check(count==normal_count and count==Forms.count_for(family),family+" stage count")
		_check(limited==(n>14) and limited==(family in Habitats.TALES) and awaken==(family in Forms.AWAKEN),family+" route")
		var sites:=[]
		var quest:={}
		var levels:=[]
		for step in Forms.sequence(family):
			levels.append([Forms.threshold(family,step.from),Forms.crystal_level(family,step.from)])
		if count==3: _check(levels==[[10,8],[20,18]],family+" growth")
		if awaken: _check(levels==[[0,0]],family+" story only")
		if limited:
			var chapter:Dictionary=Tales.TALES[family]
			_check(chapter.zone==Habitats.zone(family) and chapter.title==Habitats.TALE_TITLES[family],family+" legend")
			_check(chapter.subject==names[0] and family not in Habitats.members(chapter.zone),family+" exclusive")
			sites.append(Habitats.ZONES[chapter.zone]+" · "+chapter.place)
			quest={"title":chapter.title,"hint":chapter.hint,"level":chapter.level,"rank":chapter.rank}
			if awaken:
				var second:Dictionary=Tales.SECOND[family]
				quest.second=Habitats.ZONES[second.zone]+" · "+second.place
				quest.task=second.hint
				_check(Tales.FINAL[family]==names.back(),family+" awakening")
		else:
			for zone in Habitats.zones(family):
				var spot:=Habitats.spot_in(family,zone)
				_check(spot!="" and Habitats.ZONES.has(zone) and family in Habitats.members(zone),family+" habitat")
				sites.append(Habitats.ZONES[zone]+" · "+spot+(" · 静观" if Habitats.trace_in(family,zone) else ""))
		_check(not sites.is_empty(),family+" sites")
		var cuts:=[]
		var size:=Vector2i.ZERO
		var prior:Array[Rect2]=[]
		for j in (count*2):
			var stage:=j%count
			var rare:=j>=count
			var sprite:=Atlas.texture(family,stage,rare)
			var record:=Catalog.get_form(family,stage)
			if not sprite or record.is_empty():
				_check(false,family+" missing sprite")
				continue
			_check(sprite==record.get("rare" if rare else "normal") and not entries.has(sprite),family+" unique art")
			_check(record.stage==stage and record.count==count and record.name==names[stage] and record.element==species[1],family+" record")
			entries[sprite]=true
			size=Vector2i(sprite.atlas.get_size())
			_check(Rect2(Vector2.ZERO,size).encloses(sprite.region),family+" bounds")
			for last in prior: _check(not last.intersects(sprite.region),family+" clear")
			prior.append(sprite.region)
			var r:=Rect2i(sprite.region)
			cuts.append([r.position.x,r.position.y,r.size.x,r.size.y])
		var unit:=Species.make(family)
		unit.level=Growth.ADVANCED_LEVEL
		unit.stage=count-1
		unit.iv=[0,0,0,0,0,0]
		unit["trait"]={"name":"沉稳"}
		var skills:=Growth.skills(unit)
		var moves:=[]
		for skill:Dictionary in skills:
			moves.append([skill.level,skill.name,skill.element,skill.description])
		var ult:=Ultimate.info(family)
		_check(skills.size()==10 and skills[8].signature and not ult.is_empty(),family+" moves")
		var card:=Catalog.get_form(family,count-1)
		if card.is_empty(): continue
		if limited: _check(Tales.TALES[family].skin==card.title,family+" rare challenge")
		all.append({"id":family,"no":number,"names":names,"element":species[1],"hue":Guide.COLORS[species[1]],
			"sites":sites,"bio":species[6],"role":Growth.role_name(unit),"moves":moves,"quest":quest,"levels":levels,
			"ultimate":[Ultimate.LEVEL,ult.name,ult.desc,Ultimate.MAX_CHARGE],"rare":card.title,"story":card.story,
			"tint":card.accent.to_html(false),"size":[size.x,size.y],"cuts":cuts})
	_check(all.size()==20 and entries.size()==108,"20 families, 108 frames")
	return all


func _path(relative:String) -> String:
	return ProjectSettings.globalize_path("res://../"+relative).simplify_path()


func _validate(records:Array) -> void:
	var page:=FileAccess.get_file_as_string(_path(HTML))
	var notes:=FileAccess.get_file_as_string(_path(NOTES))
	var anchor:='<script id="species" type="application/json">'
	_check(page.count(anchor)==1 and not notes.is_empty(),"local files")
	var source:=page.get_slice(anchor,1).get_slice("</script>",0)
	var parsed:Variant=JSON.parse_string(source)
	_check(JSON.stringify(parsed)==JSON.stringify(JSON.parse_string(JSON.stringify(records))),"web data drift")
	for entry in records:
		var key:String="| %d | "%entry.no
		_check(notes.count(key)==2,entry.id+" two tables")
		var design:=notes.get_slice(key,1).get_slice("\n",0)
		var lookup:=notes.get_slice(key,2).get_slice("\n",0)
		_check(design.contains(entry.id+".png") and design.contains(" → ".join(entry.names)) and design.contains(entry.element),entry.id+" design")
		_check(lookup.contains(entry.sites[0]) and lookup.contains(entry.rare) and lookup.contains(entry.moves[8][1]) and lookup.contains(entry.ultimate[1]),entry.id+" lookup")
		if entry.quest.has("title"):
			_check(lookup.contains(entry.quest.title) and lookup.contains("Lv.%d"%entry.quest.rank),entry.id+" challenge")
			if entry.quest.has("second"): _check(lookup.contains(entry.quest.second),entry.id+" second site")


func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	var records:=_records()
	if "--data" in args:
		print("GALLERY_DATA "+JSON.stringify(records))
	else:
		_validate(records)
	if "--poster" in args:
		if DisplayServer.get_name()=="headless":
			_check(false,"--poster requires renderer")
		else:
			var frame:=SubViewport.new()
			frame.size=Vector2i(WIDTH,HEIGHT)
			frame.render_target_update_mode=SubViewport.UPDATE_ALWAYS
			root.add_child(frame)
			var gallery:=Poster.new()
			gallery.records=records
			gallery.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
			frame.add_child(gallery)
			await process_frame
			await RenderingServer.frame_post_draw
			var pixels:=frame.get_texture().get_image()
			_check(gallery.count==108 and gallery.issues==0,"all sprites and text fit")
			_check(pixels.get_size()==frame.size and not pixels.is_invisible(),"poster")
			if errors==0: _check(pixels.save_png(_path(PNG))==OK,"write PNG")
			frame.free()
	print("P26_GALLERY checks=",checks," errors=",errors)
	quit(1 if errors else 0)
