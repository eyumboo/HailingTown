extends RefCounted
## 前四项保留旧背包顺序与快捷键。新道具首次获得时才进入库存。
const IDS := ["potion","revive","crystal","chest","tonic","group","cleanse","net","lure"]
const SHOP := ["potion","revive","tonic","group","cleanse","net","lure"]
const BATTLE := SHOP
const BATTLE_ONLY := ["cleanse","net","lure"]
const DATA := {
	"potion":{"name":"回血药","price":12,"desc":"为未倒下的伙伴恢复 50 点 HP。"},
	"revive":{"name":"复活药","price":30,"desc":"让倒下的伙伴恢复一半 HP。"},
	"crystal":{"name":"潮晶","price":0,"desc":"每块潮晶可让伙伴进化一段，最多提前 2 级。"},
	"chest":{"name":"宝箱","price":0,"desc":"普通宝箱只含回血药 ×2、复活药 ×1。"},
	"tonic":{"name":"高级回血药","price":30,"desc":"为未倒下的伙伴恢复 150 点 HP。"},
	"group":{"name":"群体回血药","price":48,"desc":"为队伍中所有未倒下的伙伴各恢复 40 点 HP。"},
	"cleanse":{"name":"净化药","price":18,"desc":"战斗中清除当前出战伙伴的负面状态。"},
	"net":{"name":"网铃","price":24,"desc":"野生精灵生命不超过一半时，捕获率加 20 个百分点。"},
	"lure":{"name":"诱铃","price":28,"desc":"首次行动时投掷，捕获率加 30 个百分点。"},
}


static func name_of(id: String) -> String:
	return DATA[id].name if id in DATA else ""


static func count(bag: Dictionary, id: String) -> int:
	var n: Variant = bag.get(id,0)
	return n if n is int and n > 0 else 0
