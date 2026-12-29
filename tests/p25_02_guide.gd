extends SceneTree
## 对 00 公共图鉴接口的独立检查。未见列表与全见列表使用相同编号和区域。
const Forms:=preload("res://core/forms.gd")
const Guide:=preload("res://ui/field_guide.gd")
const Habitats:=preload("res://core/habitats.gd")
const Journey:=preload("res://core/journey.gd")
var errors:=0
var checks:=0


func _initialize()->void:
	call_deferred("_test")


func _check(ok:bool, detail:String)->void:
	checks+=1
	if ok:return
	errors+=1
	if errors<15:push_error("P25_02_GUIDE "+detail)


func _list(g, total:int, tag:String)->void:
	var rows:=[]
	for page in g._pages:
		_check(page.size()>0 and page.size()<=6,tag+" 行数 "+str(page))
		for index in page:
			_check(index not in rows and index>=0 and index<120,tag+" 唯一编号")
			rows.append(index)
	_check(rows.size()==total,tag+" 总条数 "+str(rows.size()))
	if total==120:
		rows.sort()
		_check(rows==range(120),tag+" 120 族齐全")


func _test()->void:
	var g:=Guide.new()
	root.add_child(g)
	g.hide()
	var t:=Journey.new()
	for known in [false,true]:
		if known:
			for id:String in Habitats.IDS:t.discover(id)
		g.browse(t)
		print("Guide rows known=",known," ",g._pages.map(func(p):return p.size()))
		_list(g,120,"编号")
		_check(g._pages.size()==23 and g._pages[18]==range(94,100) and g._pages[17]==range(88,94),"腹地两页原位")
		_check(g._pages[-1]==range(114,120) and g._pages[-2]==range(110,114),"沙海及列传末两页")
		for i in range(88,120):
			g._select(i)
			_check(g.unit.id==Habitats.IDS[i] and g.index==i and g._page_size()<=6 and g.skills.is_empty()!=known,"选中 "+str(i+1))
			if known:
				for stage in Forms.count_for(g.unit.id):
					g._show_form(stage)
					_check(g.stage==stage and g.unit.stage==stage,"按真实段数切换")
		g._order(true)
		_list(g,120,"地区")
		var totals:={"world_sky":28,"world_coast":76,"world_amber":16,"tales":6}
		for zone:String in totals.keys()+Habitats.ZONES.keys():
			g.region_filter=zone
			g._order(false)
			var stories:=Habitats.TALES.filter(func(id):return Habitats.zone(id)==zone)
			_list(g,totals.get(zone,Habitats.members(zone).size()+stories.size()),zone)
	g.free()
	print("P25_02_GUIDE checks=",checks," errors=",errors)
	quit(0 if not errors else 1)
