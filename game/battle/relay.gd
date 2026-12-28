extends RefCounted
## 冒险家族的独立接力槽。首项为默认，不需要给旧个体补写字段。
const COST := 2
const DATA := {
	"gust": ["乘风交棒","接手者以70%行动条入场。"],
	"flow": ["潮能传递","接手者回复2 EP。"],
	"shield": ["贝壳屏障","接手者获得18点护盾。"],
	"mend": ["春芽接力","接手者回复35点生命。"],
	"cover": ["掩护入场","接手者进入防御，下次受击减半。"],
	"charge": ["蓄能交棒","接手者回复1 EP，下次耗能至少3 EP的攻击增伤18%。"],
	"focus": ["聚光引路","接手者以60%行动条入场，下次特攻增伤15%。"],
	"strike": ["破阵先声","接手者下次攻击增伤20%。"],
	"armor": ["岩甲接力","接手者后两次受击减伤15%。"],
	"watch": ["警戒换防","接手者回复15点生命，受伤后下一击增伤20%。"],
	"embers": ["余焰留场","灼伤对手，其后两次攻击伤害降低15%。"],
	"expose": ["引出破绽","使对手露出破绽，其后两次受击伤害提高15%。"],
	"undertow": ["逆浪牵引","接手者以58%行动条入场，敌方行动条最多退18%。"],
	"roots": ["连枝共生","退场者与接手者各回复20点生命。"],
	"pass": ["同心接棒","传递防御和正面战术状态，接手者护盾至少6点。"],
}

# 按家族选取，不按形态或所在队列重新分配。攻防、续航、抢速各有取舍。
const POOLS := {
	"reed":["gust","focus","undertow"], "crag":["armor","cover","watch"],
	"lamp":["charge","embers","shield"], "oat":["shield","roots","pass"],
	"ray":["undertow","gust","flow"], "spark":["gust","charge","expose"],
	"ember":["embers","strike","watch"], "tide":["flow","mend","undertow","pass"],
	"ex01":["shield","embers","roots"], "ex02":["embers","focus","strike"],
	"ex03":["charge","embers","undertow"], "ex04":["pass","cover","embers"],
	"ex05":["strike","armor","embers"], "ex06":["mend","flow","shield"],
	"ex07":["gust","undertow","expose"], "ex08":["flow","focus","charge"],
	"ex09":["expose","strike","undertow"], "ex10":["strike","cover","flow"],
	"ex11":["expose","gust","strike"], "ex12":["roots","mend","pass"],
	"ex13":["armor","expose","watch"], "ex14":["watch","expose","gust"],
	"ex15":["mend","shield","roots"], "ex16":["gust","charge","focus"],
	"ex17":["gust","strike","expose"], "ex18":["charge","focus","watch"],
	"ex19":["pass","cover","strike"], "ex20":["undertow","expose","charge"],
	"ex21":["focus","expose","cover"], "ex22":["mend","cover","roots"],
	"ex23":["cover","shield","armor","pass"], "ex24":["shield","expose","focus"],
	"ex25":["undertow","strike","watch"], "ex26":["cover","gust","strike"],
	"ex27":["roots","gust","cover"], "ex28":["pass","focus","strike"],
	"ex29":["pass","mend","gust"], "ex30":["gust","undertow","watch"],
	"ex31":["armor","shield","flow"], "ex32":["armor","cover","shield"],
	"ex33":["watch","strike","armor"], "ex34":["expose","watch","strike"],
	"ex35":["pass","armor","charge"], "ex36":["focus","gust","expose"],
	"ex37":["watch","focus","shield"], "ex38":["roots","mend","flow","pass"],
	"ex39":["flow","gust","focus"], "ex40":["charge","flow","mend"],
	"ex41":["expose","gust","strike"], "ex42":["expose","focus","pass"],
	"ex43":["flow","shield","undertow"], "ex44":["undertow","armor","expose"],
	"ex45":["strike","mend","expose"], "ex46":["strike","charge","watch"],
	"ex47":["cover","watch","mend"], "ex48":["mend","undertow","flow"],
	"ex49":["expose","gust","strike"], "ex50":["charge","roots","watch"],
}


static func pool(id: String) -> Array:
	return POOLS.get(id, []).duplicate()


static func selected(unit: Dictionary) -> String:
	var allowed: Array = POOLS.get(unit.get("id",""), [])
	if allowed.is_empty(): return ""
	var key: Variant = unit.get("relay","")
	return key if key is String and key in allowed else allowed[0]


static func info(key: String) -> Dictionary:
	if not DATA.has(key): return {"name":"","desc":"","cost":0}
	return {"name":DATA[key][0],"desc":DATA[key][1],"cost":COST}
