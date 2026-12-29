extends SceneTree
## 从正式图鉴、招式和区域定义读取十二族。默认核对本地 HTML 和对照稿，--data 在控制台打印数据。
## 图形模式传 --poster 渲染交付 PNG，不运行主场景，不读写玩家存档。
const Atlas:=preload("res://art/tidal/atlas.gd")
const Catalog:=preload("res://art/rare/catalog.gd")
const Forms:=preload("res://core/forms.gd")
const Habitats:=preload("res://core/habitats.gd")
const Species:=preload("res://battle/species.gd")
const Growth:=preload("res://battle/growth.gd")
const Ultimate:=preload("res://battle/ultimate.gd")
const Guide:=preload("res://ui/field_guide.gd")
const WIDTH:=3840
const HEIGHT:=2936
const HTML:="策划/腹地新族0217/预览.html"
const NOTES:="策划/腹地新族0217/英雄与家族.md"
const PNG:="build/Hailing-v0.2.17-families.png"
var errors:=0
var checks:=0


class Poster extends "res://ui/station_skin.gd":
	const PALE:=Color("faf6ea")
	const OCEAN:=Color("193d51")
	const LINE:=Color("2c5665")
	const DEEP:=Color("0a2536")
	const SOFT:=Color("c4e9e3")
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
		words("巨兽腹地",516,101,70,WHITE,title_face,330)
		words("新精灵图鉴",862,104,50,TEAL,heavy,305)
		draw_rect(Rect2(1222,101,1280,2),LINE)
		diamond(Vector2(1862,102),14,GOLD)
		diamond(Vector2(1862,102),8,DEEP)
		words("图鉴 089–100",2540,101,49,WHITE,heavy,390,1)
		words("十二族  /  七十二种形态",3000,101,45,SOFT,regular,760,1)
		for i in records.size():
			var p:=Vector2(72+1864*(i%2),198+442*(i/2))
			draw_set_transform(p)
			_family(records[i])
			draw_set_transform_matrix(Transform2D.IDENTITY)
		diamond(Vector2(90,2880),11,TEAL)
		words("每组三阶段从左至右排列",119,2880,34,SOFT,regular,570)
		words("普通",694,2880,34,WHITE,heavy,80)
		words("与",779,2880,34,SOFT,regular,50)
		words("珍稀",827,2880,34,GOLD,heavy,85)
		words("共享进化路线",924,2880,34,SOFT,regular,270)
		draw_rect(Rect2(1222,2879,2070,2),LINE)
		words("海铃镇    /    0.2.17",3300,2880,37,TEAL,heavy,460,1)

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
		words(entry.names[2],227,48,43,INK,heavy,285)
		words(entry.sites[0],503,49,31,SUB,regular,363,1)
		diamond(Vector2(946,48),17,tone)
		diamond(Vector2(946,48),8,OCEAN)
		words("珍稀",979,49,31,SOFT,regular,82)
		words(entry.rare,1065,48,42,GOLD,heavy,290)
		words("专属技  ·  "+entry.moves[8][1],1330,49,31,SOFT,regular,461,1)
		draw_rect(Rect2(28,93,837,2),Color("d6ddd1"))
		draw_rect(Rect2(938,93,853,2),LINE)
		for j in 6:
			var slot:=j%3
			var is_rare:=j>=3
			var center:=Vector2((1059 if is_rare else 155)+(301 if is_rare else 293)*slot,226)
			var tex:=Atlas.texture(entry.id,slot,is_rare)
			var dim:=tex.get_size()
			var scale_factor:=minf(278./dim.x,223./dim.y)
			dim=(dim*scale_factor*[.78,.91,1.][slot]).round()
			draw_texture_rect(tex,Rect2((center-dim*.5).round(),dim),false)
			var name_text:String=entry.names[slot]
			if heavy.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,34).x>270: issues+=1
			caption(name_text,Vector2(center.x,371),34,WHITE if is_rare else INK)
			if slot<2:
				var q:=center+Vector2(150 if is_rare else 146,145)
				var color:=Color("8bb5c0") if is_rare else Color("8cb1ad")
				draw_polyline(PackedVector2Array([q+Vector2(-6,-8),q+Vector2(3,0),q+Vector2(-6,8)]),color,3)
			count+=1


func _initialize() -> void:
	_run.call_deferred()


func _check(ok:bool,label:String) -> void:
	checks+=1
	if ok: return
	errors+=1
	push_error("P25_GALLERY "+label)


func _records() -> Array:
	var all:=[]
	var entries:={}
	for n in range(1,13):
		var family:="bud%02d"%n
		var number:=Habitats.IDS.find(family)+1
		var species:Array=Species.DATA[family]
		var names:=Forms.NAMES[family] as Array
		_check(number==88+n and names.size()==3 and names[0]==species[0],family+" number")
		var sites:=[]
		for zone in Habitats.zones(family):
			var spot:=Habitats.spot_in(family,zone)
			_check(spot!="" and Habitats.ZONES.has(zone),family+" habitat")
			sites.append(Habitats.ZONES[zone]+" · "+spot+(" · 静观" if Habitats.trace_in(family,zone) else ""))
		var cuts:=[]
		var size:=Vector2i.ZERO
		for j in 6:
			var stage:=j%3
			var rare:=j>=3
			var sprite:=Atlas.texture(family,stage,rare)
			var record:=Catalog.get_form(family,stage)
			_check(sprite!=null and sprite==record.get("rare" if rare else "normal") and not entries.has(sprite),family+" art")
			entries[sprite]=true
			size=Vector2i(sprite.atlas.get_size())
			_check(Rect2(Vector2.ZERO,size).encloses(sprite.region),family+" bounds")
			var r:=Rect2i(sprite.region)
			cuts.append([r.position.x,r.position.y,r.size.x,r.size.y])
		var unit:=Species.make(family)
		unit.level=Growth.ADVANCED_LEVEL
		unit.stage=2
		unit.iv=[0,0,0,0,0,0]
		unit["trait"]={"name":"沉稳"}
		var skills:=Growth.skills(unit)
		var moves:=[]
		for skill:Dictionary in skills:
			moves.append([skill.level,skill.name,skill.element,skill.description])
		var ult:=Ultimate.info(family)
		_check(skills.size()==10 and skills[8].signature and not ult.is_empty(),family+" moves")
		var card:=Catalog.get_form(family,2)
		all.append({"id":family,"no":number,"names":names,"element":species[1],"hue":Guide.COLORS[species[1]],
			"sites":sites,"bio":species[6],"role":Growth.role_name(unit),"moves":moves,
			"ultimate":[Ultimate.LEVEL,ult.name,ult.desc],"rare":card.title,"story":card.story,
			"tint":card.accent.to_html(false),"size":[size.x,size.y],"cuts":cuts})
	_check(all.size()==12 and entries.size()==72,"12 families, 72 frames")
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
		_check(notes.contains(entry.id+".png") and notes.contains(entry.rare) and notes.contains(entry.moves[8][1]) and notes.contains(entry.ultimate[1]),entry.id+" table")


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
			_check(gallery.count==72 and gallery.issues==0,"all sprites and text fit")
			_check(pixels.get_size()==frame.size and not pixels.is_invisible(),"poster")
			if errors==0: _check(pixels.save_png(_path(PNG))==OK,"write PNG")
			frame.free()
	print("P25_GALLERY checks=",checks," errors=",errors)
	quit(1 if errors else 0)
