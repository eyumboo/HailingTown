extends RefCounted
## 复用既有首胜和到访标志。回访可以再听当地对白，不写任务状态。
const ScriptBook = preload("res://core/chapters.gd")
const ARRIVAL := {"meadow":"meadow","forest":"forest","depot":"isle","yard":"ridge","port":"bay","skydock":"skydock"}
const CHAPTERS := {
	"prologue":"序章    两位领路的伙伴", "meadow":"第一章    给风回个信","crab":"第一章    灯塔的回音",
	"forest":"第二章    末班车的铃声","turtle":"第二章    海峡那头的汽笛",
	"isle":"第三章    一张叶子票","deer":"第三章    亮起的站台",
	"ridge":"第四章    最后一位乘客","beetle":"第四章    两片叶子",
	"bay":"第五章    沉在海里的风","mother":"第五章    门后的倒影",
	"skydock":"第六章    风羽镇的回信","epilogue":"尾声    风车面包"}
const BOX:=Rect2(215,600,850,106)
var pending:=""
var line:=0
var clock:=0.
var current:=""
var before:={}
var last:=""
var place:=""


func reset()->void:
	pending=""
	current=""
	last=""
	before.clear()
	place=""


func take_film()->String:
	var id:=pending
	pending=""
	if id=="" or current!=id: return ""
	current=""
	return id


func _start(id:String,automatic:=true)->void:
	if id not in ScriptBook.SCENES: return
	pending=id if automatic and id not in ["meadow","forest","ridge","bay"] else ""
	current=id
	last=id
	line=0
	clock=0.


func travel(t,first:bool)->void:
	if place!=t.zone:
		pending=""
		current=""
		last=""
		place=t.zone
	if first and ARRIVAL.has(t.zone): _start(ARRIVAL[t.zone])
	if t.zone=="plumetown" and t.marks.has("sky_altar") and not t.marks.has("story_bread"):
		t.marks.story_bread=true
		_start("epilogue")


func victories(t)->Dictionary:
	return {"crab":t.boss_won,"turtle":t.vault.boss,"deer":t.marks.has("isle_boss"),"beetle":t.marks.has("rt_hangar_boss"),"mother":t.marks.has("bay_boss")}


func battle_end(t)->void:
	var won:=victories(t)
	for key in before:
		if not before[key] and won[key]: _start(key)
	before.clear()


func local(t)->String:
	if t.zone==place and last!="": return last
	if t.zone=="meadow" and t.boss_won: return "crab"
	match t.zone:
		"town": return "prologue"
		"vault": return "turtle" if t.vault.boss else "forest"
		"depot":
			if t.marks.has("rt_hangar_boss"): return "beetle"
			return "deer" if t.marks.has("isle_boss") else "isle"
		"core": return "deer" if t.marks.has("isle_boss") else "isle"
		"hangar": return "beetle" if t.marks.has("rt_hangar_boss") else "ridge"
		"sanctum": return "mother" if t.marks.has("bay_boss") else "bay"
		"plumetown": return "epilogue" if t.marks.has("sky_altar") else "skydock"
	if t.zone in t.ISLAND_ZONES: return "isle"
	if t.zone in t.RIDGE_ZONES: return "ridge"
	if t.zone in t.BAY_ZONES: return "bay"
	if t.zone in t.SKY_ZONES: return "skydock"
	return ARRIVAL.get(t.zone,"meadow")


func step(t)->void:
	if current=="":
		_start(local(t),false)
		return
	pending=""
	line+=1
	clock=0.
	if line>=ScriptBook.SCENES[current].size(): current=""


func tick(t,dt:float)->void:
	if current=="": return
	clock+=dt
	var words:String=ScriptBook.SCENES[current][line][1]
	if clock>=maxf(4.2,words.length()*.22): step(t)


func draw(c)->void:
	if current=="": return
	var rows:Array=ScriptBook.SCENES[current]
	var speaker:String=rows[line][0]
	var text:String=rows[line][1]
	c.plaque(BOX,Color("081b2cf7"),12)
	c.plaque(BOX.grow(-2),Color("327270"),11)
	c.plaque(BOX.grow(-4),Color("0c3149"),9)
	c.diamond(Vector2(244,629),7,c.GOLD)
	c.caption(CHAPTERS[current],Vector2(377,629),17,Color("ffdb88"))
	c.caption("%d / %d     ·     V  继续"%[line+1,rows.size()],Vector2(964,629),16,c.TEAL)
	c.draw_line(Vector2(533,629),Vector2(868,629),Color("336979"),1.)
	c.caption(speaker,Vector2(307,669),20,c.TEAL)
	c.draw_rect(Rect2(382,656,2,25),Color("577c8c"))
	var font_size:=mini(22,floori(635./maxi(1,text.length())))
	var w:float=c.heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	c.caption(text,Vector2(405+w/2,669),font_size,c.WHITE)
