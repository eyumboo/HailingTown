extends SceneTree
## 独立运行，不打开旅程或玩家档。-- --shots 时用真正的 Explorer 摄像机额外检查画面。
const Explorer := preload("res://core/explorer.gd")
const Layout := preload("res://world/amber/layout.gd")
const Land := preload("res://world/amber/land.gd")
const Outlines := preload("res://world/amber/outlines.gd")
const Terrain := preload("res://world/amber/terrain.gd")
const Scenery := preload("res://world/amber/scenery.gd")
const SIZE := Vector2i(1536,1024)
const STEP := 16
var checks := 0
var errors := 0
var paths := 0
var captures := 0
var explorer: Explorer
var viewport: SubViewport
var shots := false


# 只给测试场景模拟一次珍稀现身，正式概率、存档和旅程保持原样。
class RareVisit:
	var seen: Dictionary={}

	func is_rare(_zone: String, _id: String) -> bool: return true
	func is_event(_zone: String, _id: String) -> bool: return true
	func observe(_zone: String, id: String) -> void: seen[id]=true


func _init() -> void:
	_run.call_deferred()


func _verify(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		printerr("P26_01 FAIL ",label)


func _grid(land: Land) -> AStarGrid2D:
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(Vector2i.ZERO,SIZE/STEP)
	grid.cell_size=Vector2.ONE*STEP
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			if not land._can_stand(Vector2(x,y)*STEP):
				grid.set_point_solid(Vector2i(x,y))
	return grid


func _path(grid: AStarGrid2D, start: Vector2, dest: Vector2) -> bool:
	var from:=Vector2i((start/STEP).round())
	var to:=Vector2i((dest/STEP).round())
	if grid.is_point_solid(to) or grid.is_point_solid(from): return false
	# 用寻路找一条可行路线，再用九点脚底逐像素重走，遇到网格漏掉的障碍先绕行。
	for attempt in 10:
		var route:=grid.get_point_path(from,to)
		if route.is_empty(): return false
		route.append(dest)
		var here:=start
		var valid:=true
		for next in route:
			var n:=maxi(1,ceili(next.distance_to(here)))
			for j in n:
				if not explorer._can_stand(here.lerp(next,(j+1.)/n)):
					valid=false
					break
			if not valid:
				grid.set_point_solid(Vector2i((next/STEP).round()))
				break
			here=next
		if valid:
			paths+=1
			return true
	return false


func _walk(land: Land, mode: String) -> void:
	var z:=land.zone
	var tag:=z+" "+mode+" "
	var spawn:=land.spawn_position()
	_verify(explorer.player.position==spawn and explorer._can_stand(spawn),tag+"出生")
	var strip:=true
	for i in range(88,1449):
		if not explorer._can_stand(Vector2(i,512)):
			strip=false
			break
	_verify(strip,tag+"东西主路")
	var grid:=_grid(land)
	var goals: Dictionary=land.sites.duplicate()
	goals.merge(Layout.NESTS[z])
	for gate: Dictionary in Layout.gates(z):
		goals[gate.to]=gate.pos
		var dst:=Terrain.new(gate.to)
		var valid: bool=Layout.GATES[gate.to].has(z)
		for off: Vector2 in Explorer.FOOTPRINT:
			valid=valid and dst.walkable(gate.arrival+off,false)
		_verify(valid,tag+"出口往返 "+gate.to)
	if land.past() or (z=="sunken" and land.flags.has("amber_bridge")):
		for row: Array in Outlines.MAPS[z].past:
			var p:=Vector2(row[0],row[1])
			var q:=Vector2(row[4],row[5])
			var middle:=(p+q)*.5
			goals["桥"+str(p)]=middle
			var changed:=false
			for x in range(int(p.x+7),int(q.x-6),4):
				for y in range(int(p.y+4),int(q.y-3),4):
					if not land.terrain.walkable(Vector2(x,y),false) and land._can_stand(Vector2(x,y)):
						changed=true
						break
				if changed: break
			_verify(changed,tag+"侧路新增落脚点 "+str(middle))
			var axis:=Vector2.RIGHT if q.x-p.x>q.y-p.y else Vector2.DOWN
			var radius:=int((q-p).dot(axis)*.5)-7
			var crossing:=true
			for j in range(-radius,radius+1):
				if not land._can_stand(middle+axis*j): crossing=false
			_verify(crossing,tag+"桥面 "+str(middle))
	for id: String in goals:
		var point: Vector2=goals[id]
		_verify(land._can_stand(point) and _path(grid,spawn,point),tag+"到达 "+id+" "+str(point))
		if not land.sites.has(id): continue
		_verify(not explorer._can_stand(Terrain.fixture(id,point)),tag+"地标实体 "+id)
		_verify(land.area_at(point)==Scenery.title(z,id),tag+"地名 "+id)
		for other: String in goals:
			if id==other: continue
			_verify(point.distance_to(goals[other])>158.,tag+"距离 "+id+" "+other)


func _wild(land: Land, found: Array) -> void:
	var z:=land.zone
	_verify(land.landmarks().size()==land.sites.size()+Layout.NESTS[z].size(),z+"航图")
	for id: String in Layout.NESTS[z]:
		found.append(id)
		var p: Vector2=Layout.NESTS[z][id]
		_verify(land.area_at(p)==Land.Habitats.spot_in(id,z) and not land.area_at(p).is_empty(),id+"图鉴")
		var tex:=Land.Atlas.texture(id,0)
		_verify(tex!=null and tex.get_width()>0 and tex.get_height()>0,id+"野外精灵")
		var fits:=true
		for j in 180:
			if not land._can_stand(p+Land.Ecology.route(id,j*.1)): fits=false
		_verify(fits,id+"巡游")
		var here:=p+Vector2(0,53)
		for j in 14: land.advance(.1,here,false)
		_verify(land.is_present(id),id+"静观")
		var origin: Vector2=land.positions[id]
		var drift:=0.
		for j in 28:
			land.advance(.1,here,false)
			drift=maxf(drift,origin.distance_to(land.positions[id]))
			if not land._can_stand(land.positions[id]): fits=false
		_verify(fits and drift>.5,id+"步态")
		_verify(land.advance(.015,land.positions[id],true)==id,id+"遭遇")


func _rare_visit(land: Land) -> void:
	var visitor:=RareVisit.new()
	if land.positions.is_empty(): return
	for id: String in land.positions:
		var p: Vector2=Layout.NESTS[land.zone][id]
		land.set_hunt(visitor,p)
		for j in 14: land.advance(.1,p,false)
		var art: Dictionary=land._rare.visible.get(id,{})
		_verify(visitor.seen.has(id) and art.get("tex")!=null and art.get("event",false),id+"珍稀现身")
	if shots: await _capture(land,"rare")
	land.set_hunt(null,land.spawn_position())
	_verify(land._rare.visible.is_empty(),land.zone+"珍稀刷新")


func _capture(land: Land, mode: String) -> Image:
	land.advance(.05,explorer.player.position,false)
	land.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=viewport.get_texture().get_image()
	var name:="amber_"+land.zone+"_"+mode
	_verify(img!=null and img.get_size()==viewport.size and img.save_png("user://"+name+".png")==OK,name)
	captures+=1
	return img


func _run() -> void:
	shots=OS.get_cmdline_user_args().has("--shots") and DisplayServer.get_name()!="headless"
	viewport=SubViewport.new()
	viewport.size=SIZE
	viewport.disable_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	explorer=Explorer.new()
	viewport.add_child(explorer)
	explorer.start("a1")
	explorer.set_active(false)
	explorer.camera.zoom=Vector2.ONE
	var found: Array=[]
	var dials:=0
	for z: String in Layout.NAMES:
		var flags:={}
		explorer.visit_zone(z,Layout.SPAWN[z],{},true,{},flags)
		var land: Land=explorer.town
		_verify(land.ground_texture!=null and land.ground_texture.get_size()==Vector2(SIZE),z+"底图")
		_verify(not land.past() and land.sites.has("box"),z+"现世")
		_walk(land,"现世")
		_wild(land,found)
		var first: Image
		if shots: first=await _capture(land,"now")
		if land.sites.has("dial"):
			dials+=1
			flags["amber_past_"+z]=true
			_verify(land.past(),z+"回溯响应")
			_walk(land,"过去")
			if shots:
				var old:=await _capture(land,"past")
				_verify(old.get_pixel(716,546)!=first.get_pixel(716,546),z+"回溯可见")
			flags["amber_dial_"+z]=true
			flags.erase("amber_past_"+z)
			_verify(not land.past() and Layout.done(z,"dial",flags),z+"回归")
		flags["amber_box_"+z]=true
		for id: String in ["bridge","door","boss","altar","well"]:
			if id in land.sites: flags["amber_"+id]=true
		if z=="sunken": _walk(land,"修桥后")
		if shots and z in ["sunken","mirage","hourtemple"]: await _capture(land,"cleared")
		await _rare_visit(land)
		_verify(Layout.done(z,"box",flags),z+"宝箱")
	found.sort()
	var expected: Array=[]
	for i in range(1,15): expected.append("sun%02d"%i)
	_verify(found==expected and dials==5 and Layout.NAMES.size()==8,"8 区 5 晷 14 族")
	_verify(Layout.NESTS.moonwell.is_empty() and Layout.NESTS.mirage.is_empty(),"双城无野生")
	for key: String in Scenery.CUTS:
		_verify(Rect2(Vector2.ZERO,Scenery._props.get_size()).encloses(Scenery.CUTS[key]),"图集 "+key)
	if shots:
		viewport.size=Vector2i(1280,720)
		explorer.camera.zoom=Vector2(2,2)
		for z: String in ["sands","bonefield","sandrift","mirage","sunken","hourtemple"]:
			var focus:={"sands":Vector2(628,371),"bonefield":Vector2(812,591),"sandrift":Vector2(724,260),
				"mirage":Vector2(768,349),"sunken":Vector2(766,286),"hourtemple":Vector2(769,389)}
			var progress:={"amber_past_"+z:true,"amber_door":true}
			explorer.visit_zone(z,focus[z],{},true,{},progress)
			_verify(explorer.player.position==focus[z],z+"相机实地落脚")
			await _capture(explorer.town,"camera")
	viewport.queue_free()
	await process_frame
	print("P26_01 checks=%d errors=%d paths=%d shots=%d"%[checks,errors,paths,captures])
	quit(1 if errors else 0)
