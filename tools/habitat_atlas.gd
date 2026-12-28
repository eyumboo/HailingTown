extends SceneTree
## 离线查图页。直接从当前地图、战斗、图鉴和形态表读取，避免另抄坐标或能力。
const Places = preload("res://core/habitats.gd")
const Growth = preload("res://battle/growth.gd")
const Roster = preload("res://art/duel/roster.gd")
const Ecology = preload("res://ui/ecology.gd")
const Hidden = preload("res://world/hidden_life.gd")
const Locals = preload("res://world/alcove.gd")
const Jobs = preload("res://core/commissions.gd")
const MAPS := {"meadow":preload("res://world/meadow.gd").NESTS,"shore":preload("res://world/shore.gd").NESTS,"forest":preload("res://world/forest.gd").NESTS}
const DEST := "res://../build/Hailing-v0.2.5-Atlas.html"


func _image(tex:Texture2D, side:int) -> String:
	var img:=tex.get_image()
	if img.is_compressed(): img.decompress()
	var size:=img.get_size()
	if maxi(size.x,size.y)>side:
		var k:=float(side)/maxi(size.x,size.y)
		img.resize(roundi(size.x*k),roundi(size.y*k),Image.INTERPOLATE_LANCZOS)
	return "data:image/webp;base64,"+Marshalls.raw_to_base64(img.save_webp_to_buffer(true,.91))


func _initialize() -> void:
	var creatures:={}
	var regions:=[]
	var total:=0
	var sites:=0
	for id:String in Places.IDS:
		var forms:=[]
		for i in Growth.Forms.count_for(id):
			var key:=Growth.Forms.art(id,i)
			var bio:Array=Ecology.RECORDS[id][i]
			forms.append([Growth.Forms.title(id,i),_image(Roster.texture(key),304),bio[2],Growth.Forms.threshold(id,i)])
			total+=1
		var u:=Jobs.Species.make(id)
		Growth.ensure(u)
		var special:Dictionary=Growth.skills(u)[Growth.SIGNATURE_INDEX]
		creatures[id]={"no":Places.IDS.find(id)+1,"el":u.element,"forms":forms,"area":Places.spot(id),"main":Places.zone(id),
			"trace":Places.trace(id),"move":special.name,"note":special.info,"role":Growth.role_name(u)}
	for zone:String in Places.ZONES:
		var nests:={}
		if zone in MAPS: nests=MAPS[zone]
		else:
			for id in Places.members(zone): nests[id]=Hidden.SITES[id][0]
			nests[Jobs.RARE[zone]]=Locals.POINTS[zone].secret
		var dots:=[]
		for id in nests:
			var pos:Vector2=nests[id]
			dots.append([id,pos.x,pos.y])
			sites+=1
		var path:="res://world/" if zone in MAPS else "res://art/alcove/"
		regions.append({"zone":zone,"name":Places.ZONES[zone],"pic":_image(load(path+zone+".png"),1536),"dots":dots})
	if creatures.size()!=58 or total!=164 or sites!=66:
		push_error("资料不完整")
		quit(1)
		return
	var page:=FileAccess.get_file_as_string("res://../tools/habitat_atlas.html")
	var data:=JSON.stringify([regions,creatures],"",false)
	var out:=FileAccess.open(DEST,FileAccess.WRITE)
	if not out or not page.contains("__HABITATS__"):
		quit(1)
		return
	out.store_string(page.replace("__HABITATS__",data))
	out.close()
	print("ATLAS families=",creatures.size()," forms=",total," sites=",sites," zones=",regions.size())
	quit()
