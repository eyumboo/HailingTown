extends RefCounted
## 列传只有固定的实地点。人物、队伍和结算沿用旅行档，不另存小游戏的临时盘面。
const Amber := preload("res://world/amber/layout.gd")
const Forms := preload("forms.gd")
const Habitats := preload("habitats.gd")
const Supplies := preload("supplies.gd")
const IDS := ["sun15","sun16","sun17","sun18","sun19","sun20","ember","tide","bud01","bud08"]
const EXCLUSIVE := ["sun15","sun16","sun17","sun18","sun19","sun20"]
const AWAKEN := ["sun15","sun19"]
const TALES := {
	"sun15":{"title":"归港的最后一锚","zone":"shore","at":Vector2(1295,584),"place":"东滩旧缆",
		"subject":"坠鳍仔","hint":"解开缠在小鲸颌孔里的缆绳","line":"船早就进了港。怎么还有一根缆绳在拼命往回拉？",
		"level":5,"rank":12,"allies":["crag","ray"],"skin":"珊瑚缆礁","rare_line":"珊瑚枝里又绷起一股劲。这一回，来和它拔河。"},
	"sun16":{"title":"守灯人的剪刀","zone":"town","at":Vector2(355,684),"place":"西岸灯架",
		"subject":"烛剪鹳","hint":"替守灯人剪掉灯芯上的焦花","line":"每晚点过一回灯，窗台上就多一把小小的黑剪刀。",
		"level":3,"rank":9,"allies":["lamp"],"skin":"青焰垂蜡","rare_line":"海雾把火苗压得只剩一线。青焰还在等人接班。"},
	"sun17":{"title":"谁把梦挂在树上","zone":"cloudfield","at":Vector2(395,464),"place":"风标西侧",
		"subject":"梦泡仔","hint":"把三颗梦泡还给打盹的小兽","line":"草尖还粘着一截鼾声。树上那颗星，正一起一伏。",
		"level":9,"rank":25,"allies":["sky02","sky05"],"skin":"樱云入梦","rare_line":"花瓣倒着飞进泡里。把伙伴们一个不落地带出梦来。"},
	"sun18":{"title":"第五颗熄灭的星","zone":"skycity","at":Vector2(1045,654),"place":"东城观星台",
		"subject":"五曜星螳","hint":"调准铜盘，让五束星光连成一圈","line":"铁匠说少了一片铜。小螳螂却把前肢轻轻按在我手上。",
		"level":30,"rank":34,"allies":["sky12","sky16","sky13"],"skin":"月桂五弦","rare_line":"第四弦颤动时先别急着出手。月桂刃会接住第五音。"},
	"sun19":{"title":"比昨天晚一步","zone":"sunken","at":Amber.SITES.sunken.tale,"place":"时砂足印",
		"subject":"漏沙耳","hint":"倒着走过玻璃耳朵留下的爪印","line":"它往前迈了一步，身后的脚印却还在等它。",
		"level":34,"rank":39,"allies":["sun13","sun03","sun09"],"skin":"绛砂双漏","rare_line":"两道绛砂从同一枚脚印升起。看清最后留下的那道影子。"},
	"sun20":{"title":"没有国王的王冠","zone":"mirage","at":Amber.SITES.mirage.tale,"place":"城南小拱门",
		"subject":"冠芯仔","hint":"给风沙里的小脚印留一道门","line":"王冠的缺口补了三回。每回天亮，缺口都朝着城外。",
		"level":9,"rank":38,"allies":["sun07","sun05","sun14"],"skin":"碧珀穹城","rare_line":"绿珀拱门一道接一道。跟守城的伙伴们切磋一场。"},
	"ember":{"title":"留一颗红炭","zone":"meadow","at":Vector2(1015,704),"place":"南坡小炉",
		"subject":"炭团獾","hint":"给湿透的柴堆留一颗睡得着的火种","line":"烤好的两块饼都没动。炭团獾还趴在已经黑了的灰上。","gift":{"group":2}},
	"tide":{"title":"一只空贝壳","zone":"shore","at":Vector2(615,554),"place":"中滩贝池",
		"subject":"浪花獭","hint":"让水越过低坎，送小寄居蟹回潮池","line":"浪花獭捡满一兜亮贝壳。最破的那枚，它始终攥在手里。","gift":{"lure":3}},
	"bud01":{"title":"迟到的合奏","zone":"skytemple","at":Vector2(1135,654),"place":"南廊日晷",
		"subject":"回晷琴鸟","hint":"追回漏掉的一拍，给雏鸟留个开头","line":"回晷琴鸟唱到第三声，影子就退回去一格。它在等谁跟上？","gift":{"crystal":2}},
	"bud08":{"title":"帆下多一口气","zone":"flats","at":Vector2(275,614),"place":"西岸浅洼",
		"subject":"留息帆螅","hint":"把两团气泡匀给同一张小帆","line":"白帆已经鼓满了。黑须还在礁缝外，一颗一颗地数泡泡。","gift":{"revive":3}},
}
const SECOND := {
	"sun15":{"zone":"town","at":Vector2(1085,744),"place":"东岸泊位","hint":"带坠鳍仔拖回失去浮力的旧渡船","line":"绳上最后一个结是个活扣。它随时能走，却偏要等我们来解。"},
	"sun19":{"zone":"sunken","at":Amber.SITES.sunken.tale,"place":"时砂足印","hint":"陪漏沙耳走完沙镜另一侧的路","line":"小狐狸回来了。它把空着的那只耳朵贴上沙面，等昨天的自己。"},
}
const FINAL := {"sun15":"归港砣鲸","sun19":"逆砂灵狐"}
const BOOKENDS := {"intro":"空下的一页","end":"每一行都有回音"}


static func done(t,id:String)->bool:
	return id in IDS and t.marks.has("tale_done_"+id)


static func joined(t,id:String)->bool:
	return id in EXCLUSIVE and t.marks.has("tale_join_"+id)


static func rare(t,id:String)->bool:
	return id in EXCLUSIVE and t.marks.has("tale_rare_"+id)


static func second(t,id:String)->bool:
	return id in AWAKEN and joined(t,id) and not done(t,id)


static func count(t)->int:
	var n:=0
	for id:String in IDS: n+=int(done(t,id))
	return n


static func available(t,z:String)->bool:
	if z=="town" or z==t.zone: return true
	if not t.marks.has("visit_"+z) and not t.positions.has(z): return false
	if z in Amber.NAMES: return t.marks.has("amber_portal") and (z!="sunken" or t.marks.has("amber_door"))
	if z in ["skytemple","cloudfield","skycity"]:
		return t.marks.has("bay_portal") and (z!="skytemple" or t.marks.has("sky_door"))
	return true


static func row(t,id:String)->Dictionary:
	if id not in IDS: return {}
	var info:Dictionary=TALES[id].duplicate()
	info.id=id
	info.done=done(t,id)
	info.joined=joined(t,id)
	info.rare=rare(t,id)
	info.limited=id in EXCLUSIVE
	info.awake=second(t,id)
	if info.awake: info.merge(SECOND[id],true)
	info.open=available(t,info.zone)
	info.region=Habitats.ZONES[info.zone]
	info.challenge=info.limited and info.done and not info.rare
	info.complete=info.done and not info.challenge
	if info.challenge:
		info.hint="挑战「%s」  ·  Lv.%d"%[info.skin,info.rank]
		info.line=info.rare_line
	elif info.complete:
		info.hint="同行与珍稀均已收录" if info.limited else "回礼已收下，随时可以重看"
	return info


static func reward(info:Dictionary)->String:
	if info.complete: return "本篇已圆满"
	if info.challenge: return "珍稀伙伴  ·  "+info.skin
	if info.awake: return "剧情觉醒  ·  "+FINAL[info.id]
	if info.limited: return "%s  Lv.%d  ·  加入同行"%[info.subject,info.level]
	var key:String=info.gift.keys()[0]
	return "回礼  ·  %s ×%d"%[Supplies.name_of(key),info.gift[key]]


static func pin(t)->String:
	for id:String in IDS:
		if t.marks.has("tale_pin_"+id) and not row(t,id).complete: return id
	return ""


static func track(t,id:String)->void:
	for other:String in IDS: t.marks.erase("tale_pin_"+other)
	if id in IDS and not row(t,id).complete: t.marks["tale_pin_"+id]=true


static func can_watch(t,clip:String)->bool:
	if clip=="intro": return true
	if clip=="end": return count(t)==IDS.size()
	if clip.ends_with("_rise"):
		var family:=clip.trim_suffix("_rise")
		return family in AWAKEN and done(t,family)
	return joined(t,clip) or done(t,clip)


static func unit(t,id:String,rank:int,shiny:bool,awakened:bool)->Dictionary:
	if id not in t.Species.DATA: return {}
	var u:Dictionary=t.Species.make(id)
	u.level=rank
	u.stage=0
	for step in Forms.sequence(id):
		var minimum:=Forms.threshold(id,step.from)
		if minimum>0 and rank>=minimum: u.stage=step.to
	if id in AWAKEN: u.stage=int(awakened)
	u.loan=false
	if shiny: u.rare=true
	t.Growth.ensure(u)
	t.Growth.auto_spend(u)
	if rank>=5: t.Growth.equip(u,3,t.Growth.SIGNATURE_INDEX)
	if rank>=25: t.Growth.equip(u,1,t.Growth.ADVANCED_INDEX)
	u.hp=u.max_hp
	return u


static func recruit(t,id:String,shiny:bool)->String:
	if id not in EXCLUSIVE: return ""
	var data:=row(t,id)
	if data.zone!=t.zone or not data.open: return ""
	if shiny and not data.challenge: return ""
	if not shiny and (data.joined or data.done): return ""
	var u:=unit(t,id,data.rank if shiny else data.level,shiny,shiny)
	if u.is_empty(): return ""
	u.locked=true
	u.favorite=shiny
	u.captured={"zone":t.zone,"level":u.level,"date":Time.get_date_string_from_system()}
	var on_team:bool=t.party.size()<t.LIMIT
	if on_team: t.party.append(u)
	else: t.storage.append(u)
	t.discover(id)
	if shiny:
		t.hunt.record(u)
		t._hunt_rewards()
		t.marks["tale_rare_"+id]=true
	else:
		t.marks["tale_join_"+id]=true
		if id not in AWAKEN: t.marks["tale_done_"+id]=true
	if row(t,id).complete and pin(t)=="": t.marks.erase("tale_pin_"+id)
	return ("珍稀 · " if shiny else "")+u.name+("加入队伍" if on_team else "已送入仓库")


static func resolve(t,id:String,chapter:String)->String:
	# 必须携带打开盘面时的章节名，重复回调不能越过加入阶段直接觉醒。
	if id not in IDS or done(t,id): return ""
	var info:=row(t,id)
	if not info.open or info.zone!=t.zone or chapter!=id+("_rise" if info.awake else ""): return ""
	if info.awake:
		var chosen:Dictionary={}
		for group in [t.party,t.storage]:
			for u in group:
				if u.id==id and not u.get("rare",false) and not u.get("loan",false):
					chosen=u
					break
			if not chosen.is_empty(): break
		if chosen.is_empty() or chosen.stage!=0: return ""
		chosen.stage=1
		t.Growth.ensure(chosen)
		chosen.hp=chosen.max_hp
		t.marks["tale_done_"+id]=true
		return "剧情觉醒  ·  "+chosen.name
	if info.limited: return recruit(t,id,false)
	if not t._receive(info.gift): return ""
	t.marks["tale_done_"+id]=true
	t.marks.erase("tale_pin_"+id)
	return reward(info)
