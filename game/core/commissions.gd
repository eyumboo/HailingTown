extends RefCounted
## 委托只读取旅行档中可复查的条件。探索标记可以在接单前完成。
const Gear = preload("gear.gd")
const Species = preload("res://battle/species.gd")
const IDS := ["prints","watch","grow","dress","wave","light","buoys","mail","leaves","glow","wood","trio"]
const JOBS := {
	"prints":["第一枚脚印","在小本子上留一枚脚印吧。哪天它长大了，我们就拿出来比一比。","捕获任意一种野生精灵","滨海草原 · 轮到我方时按 C",1,55,"","station",8],
	"watch":["别惊动它们","我一举起画笔，它们就跑。替我看看，它们歇下来都在忙什么？","隔一段距离静观三种野生精灵","野外 · 距离约两到四个身位，停留 1 秒",3,75,"","station",4],
	"grow":["换下的绒毛","今天扫到一把绒毛，还以为谁忘了围巾。你家伙伴长大时也这样吗？","队伍或仓库拥有已进化的伙伴","培养到进化等级，或使用潮晶",1,100,"","station",8],
	"dress":["为伙伴量身","上次有只小家伙把我的护腕戴在了尾巴上。这次能替我试一试尺寸吗？","给任意一只伙伴穿戴装备","到装备工坊购买，按 U 管理装备",1,45,"","station",9],
	"wave":["逆浪而行","澄汐的小队最擅长借水势反攻。让木或雷属性伙伴实际出战，试着从她手里夺回主动。","木或雷属性伙伴上场并战胜澄汐","退潮石滩 · 已获胜可按 N 复战",1,100,"fin","station",7],
	"light":["灯火重燃","小孩们每晚都数灯塔的闪光。昨夜数到七，灯就再没亮过。","击败一次普通灯塔寄居蟹","探索时按 J 前往防波堤",1,120,"","station",7],
	"buoys":["三枚浮标","一阵大浪扯断了三根系绳。赶在渔船回来前，帮我把石滩上的浮标系好吧。","在石滩找齐三枚浮标","退潮石滩 · 靠近浮标按 Enter",3,80,"conch","sailor",0],
	"mail":["漂流回信","船长也把信塞进了第二只瓶子。他说，海浪认得海铃镇邮局。","找到玻璃瓶，回邮局交给职员","退潮石滩 · 找一封漂流信",2,85,"pearl","post",1],
	"leaves":["草香入杯","泡上一壶好茶，只差三枝草尖。带露水的那种，闻起来有一点甜。","收集三丛草原香草","滨海草原 · 靠近香草按 Enter",3,70,"bud","cafe",2],
	"glow":["移动的小灯","要是让会发光的小伙伴走在你身后，喷泉里会不会映出两个月亮？","带灯囊螺家族的伙伴领队见孩子","在队伍页选为首发，再与孩子交谈",1,110,"","child",3],
	"wood":["叶落之后","石碑上刻着一句话，先有叶，才有花；等花谢，果实就藏在林子里。","按叶、花、果点亮石碑并开启林中宝箱","海岸森林 · 在石碑旁按 Enter",4,125,"","rune",8],
	"trio":["留白的画框","画框里只能容下三位伙伴。听说只带三只伙伴，也能守住风浪最大的防波堤。","最多带三只精灵击败困难灯塔寄居蟹","普通首胜后按 N，选择第 4 项",1,200,"","artist",4],
}
const MILESTONES := {3:60,8:100,15:160,21:240,32:320,45:450,58:580,68:680,88:880,100:1000,120:1200}
const OWNERS := {"sailor":"木栈桥的老渔夫","post":"海边邮局职员","cafe":"露天咖啡师","child":"喷泉边的孩子","artist":"镇上的画师","rune":"海岸森林的石碑"}
const SPECIAL := {"sailor":"buoys","post":"mail","cafe":"leaves","child":"glow","artist":"trio","rune":"wood"}
const CLASSIC := ["prints","watch","grow","dress","wave","light"]
const AWARDS := {"tower":"plate","vault":"bell","crab":"ember","turtle":"spike"}
const TREASURE := {"field_box":[40,""],"wood_box":[65,""],"grotto_box":[85,"anchor"],"grove_box":[95,"thorn"]}
const ROOMS := {"arena":"海铃竞技场","station":"潮汐站","lab":"精灵研究所","smith":"装备工坊","grotto":"潮池洞穴","grove":"林中秘境"}
const RARE := {"grotto":"spark","grove":"lamp"}
const STAFF := {"station":7,"lab":8,"smith":9}
const ROLES := ["木栈桥 · 老渔夫","海边邮局 · 职员","露天咖啡师","喷泉边的孩子","旅行画师","外地游客","海边的奶奶","潮汐站 · 站长","精灵研究员","工坊 · 匠人"]


static func count(t, id: String) -> int:
	var m: Dictionary = t.marks
	match id:
		"prints": return int(t.marks.has("first_catch") or t.collection().keys().any(func(k): return k not in ["ember","tide"]) or (not t.marks.has("adopted") and not t.collection().is_empty()))
		"watch":
			var n := 0
			for family in Species.WILD:
				if m.has("watch_"+family): n+=1
			return mini(n,3)
		"grow","dress":
			for group in [t.party,t.storage]:
				for u in group:
					if (u.get("stage",0)>0 if id=="grow" else u.get("gear","")!=""): return 1
		"wave": return int(m.has("wave_won"))
		"light": return int(t.boss_won)
		"buoys","leaves","wood":
			var prefix: String = {"buoys":"buoy","leaves":"herb","wood":"rune"}[id]
			return int(m.has(prefix+"1"))+int(m.has(prefix+"2"))+int(m.has(prefix+"3"))+int(id=="wood" and m.has("grove_box"))
		"mail": return int(m.has("letter"))+int(m.has("delivered"))
		"glow": return int(m.has("child_lamp"))
		"trio": return int(m.has("trio_won"))
	return 0


static func status(t, id: String) -> String:
	if t.marks.has("paid_"+id): return "已完成"
	if not t.marks.has("job_"+id):
		var key: String = JOBS[id][7]
		if key=="station": return "可接取" if t.marks.has("board") else "去潮汐站"
		return "可接取" if t.marks.has("met_"+key) else "待发现"
	return "可领取" if count(t,id)>=JOBS[id][4] else "进行中"


static func reward(id: String) -> String:
	var row: Array = JOBS[id]
	return "%d 金币"%row[5]+("  ·  "+Gear.name_of(row[6]) if row[6]!="" else "")


static func act(t, id: String) -> String:
	if id not in JOBS: return ""
	match status(t,id):
		"可接取":
			t.marks["job_"+id]=true
			t.tracked=id
			return "已接取 · "+JOBS[id][0]
		"进行中":
			t.tracked="" if t.tracked==id else id
			return "已取消追踪" if t.tracked=="" else "正在追踪 · "+JOBS[id][0]
		"可领取":
			if not t.grant(JOBS[id][5],JOBS[id][6]): return "背包数量已达上限"
			t.marks["paid_"+id]=true
			if t.tracked==id: t.tracked=""
			return "委托完成   +"+reward(id)
	return ""


static func hint(t, id: String) -> String:
	var row: Array = JOBS[id]
	match status(t,id):
		"可领取": return "打开委托簿领取奖励"
		"待发现": return "线索 · "+OWNERS[row[7]]
		"去潮汐站": return "前往海铃镇的潮汐站，找站长登记"
		"已完成": return "已结清 · 谢谢你来帮忙"
	if id=="mail" and t.marks.has("letter"): return "海铃镇 · 把漂流信交给邮局职员"
	if id=="wood" and t.marks.has("rune3"): return "林中秘境 · 打开宝箱"
	return row[3]


static func meet(t, key: String) -> String:
	if key=="station": t.marks.board=true
	if key.begins_with("rune"): key="rune"
	t.marks["met_"+key]=true
	if key=="child" and t.party[0].id=="lamp": t.marks.child_lamp=true
	if key=="post" and t.marks.has("letter"): t.marks.delivered=true
	return SPECIAL.get(key,"")


static func inspect(t, id: String) -> String:
	if t.marks.has(id): return "这里已经调查过了"
	if id in TREASURE:
		var loot: Array = TREASURE[id]
		if not t.grant(loot[0],loot[1]): return "背包数量已达上限"
		t.marks[id]=true
		return "宝箱   +%d 金币"%loot[0]+("   ·   获得"+Gear.name_of(loot[1]) if loot[1]!="" else "")
	if id.begins_with("rune"):
		meet(t,"rune")
		if id!="rune"+str(1+count(t,"wood")):
			for key in ["rune1","rune2","rune3"]: t.marks.erase(key)
			return "石碑暗了下去。先有叶，才开花，最后结果。"
		t.marks[id]=true
		return ["叶脉亮起，花纹浮现","花瓣张开，果实浮现","三块石碑同时亮起，林中秘境已经开放"][count(t,"wood")-1]
	if id=="letter":
		t.marks.letter=true
		return "捡到一封漂流信 · 带回海铃镇的海边邮局"
	for key in ["buoys","leaves"]:
		if id.begins_with("buoy" if key=="buoys" else "herb"):
			t.marks[id]=true
			return ("系好浮标" if key=="buoys" else "采到香草")+"   %d / 3"%count(t,key)
	return ""


static func sync_rewards(t) -> String:
	# 根据历史首胜与收集数补发。键与旧版潮晶及宝箱标记独立。
	var bonus := 0
	var gifts := PackedStringArray()
	var have: int = t.collection().size()
	for limit in MILESTONES:
		var flag := "catalog_"+str(limit)
		if have>=limit and not t.marks.has(flag) and t.grant(MILESTONES[limit]):
			t.marks[flag]=true
			bonus+=MILESTONES[limit]
	var legacy := {"tower":t.boss_won,"vault":t.vault.boss,"crab":t.records.crab>0,"turtle":t.records.turtle>0}
	for key in AWARDS:
		if legacy[key] and not t.marks.has("gift_"+key) and t.grant(0,AWARDS[key]):
			t.marks["gift_"+key]=true
			gifts.append(Gear.name_of(AWARDS[key]))
	var msg := ""
	if bonus: msg="图鉴里程碑 +%d 金币"%bonus
	if not gifts.is_empty(): msg+=("   ·   " if msg else "")+"获得"+"、".join(gifts)
	return msg


static func settlement(t, state:Dictionary) -> String:
	if state.has("_life_paid"): return ""
	state["_life_paid"]=true
	if state.outcome=="caught": t.marks.first_catch=true
	var cash := 0
	if state.outcome=="won":
		var id: String = state.get("contest_id","")
		if id=="shore":
			for i in state.used:
				if state.teams[0][i].element in ["木","雷"]: t.marks.wave_won=true
		if id=="crab" and state.teams[0].size()<=3: t.marks.trio_won=true
		if state.wild: cash=8
		elif state.get("hard",false): cash=45
		elif state.boss or state.get("vault","")=="boss": cash=32
		else: cash=20
	if cash>0 and not t.grant(cash): cash=0
	var gifts := sync_rewards(t)
	return ("+%d 金币"%cash if cash else "")+("   ·   " if gifts and cash else "")+gifts
