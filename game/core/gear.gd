extends RefCounted
## 图标与目录共用顺序。实际效果由战斗层按 id 计算，仓库仅保存 id 和数量。
const IDS := ["fang","lens","feather","vest","veil","stone","pin","scale","ring","glove","plate","conch","ember","bell","thorn","anchor","spike","bud","fin","pearl",
	"coil","boots","shade","valve","axle","surge",
	"watch","prism","ballast","echo","fury","dynamo","drill","flask","quill","sigil","pact","kite"]
const DATA := {
	"fang": {"name":"赤焰獠牙","desc":"物理伤害提高 10%","price":100,"source":"装备工坊"},
	"lens": {"name":"海玻璃棱镜","desc":"特殊伤害提高 10%","price":100,"source":"装备工坊"},
	"feather": {"name":"疾风羽毛","desc":"速度提高 8%","price":150,"source":"装备工坊"},
	"vest": {"name":"贝甲背心","desc":"受到的物理伤害降低 10%","price":90,"source":"装备工坊"},
	"veil": {"name":"水雾披肩","desc":"受到的特殊伤害降低 10%","price":90,"source":"装备工坊"},
	"stone": {"name":"磨刃石","desc":"无属性招式伤害提高 15%","price":80,"source":"装备工坊"},
	"pin": {"name":"潮纹别针","desc":"使用与自身属性相同的招式，伤害提高 8%","price":120,"source":"装备工坊"},
	"scale": {"name":"蓝钢鳞片","desc":"受到的伤害降低 6%","price":140,"source":"装备工坊"},
	"ring": {"name":"晨曦指环","desc":"攻击伤害提高 6%","price":140,"source":"装备工坊"},
	"glove": {"name":"破风手套","desc":"0 EP 攻击伤害提高 20%","price":80,"source":"装备工坊"},
	"plate": {"name":"岩礁甲片","desc":"每场首次受击减伤 35%","price":0,"source":"普通灯塔寄居蟹首胜"},
	"conch": {"name":"潮汐贝壳","desc":"每场首次主动换入时回复 1 EP","price":0,"source":"委托 · 三枚浮标"},
	"ember": {"name":"余烬核心","desc":"生命低于 30% 时，攻击伤害提高 20%","price":0,"source":"困难灯塔寄居蟹首胜"},
	"bell": {"name":"回响铃铛","desc":"每使用 3 次攻击招式回复 1 EP","price":0,"source":"普通潮钟巨龟首胜"},
	"thorn": {"name":"荆棘护腕","desc":"反弹物理受击伤害的 10%，对手至少保留 1 HP","price":0,"source":"海岸森林 · 林中秘境"},
	"anchor": {"name":"深海锚","desc":"免疫震退效果","price":0,"source":"退潮石滩 · 潮池洞穴"},
	"spike": {"name":"破浪尖锥","desc":"对有护盾或正在防御的目标伤害提高 25%","price":0,"source":"困难潮钟巨龟首胜"},
	"bud": {"name":"春芽种子","desc":"每场首次受伤降至半血且存活，回复最大生命的 15%","price":0,"source":"委托 · 草香入杯"},
	"fin": {"name":"飞鱼尾鳍","desc":"每场首次攻击后，行动条前进 15%","price":0,"source":"委托 · 逆浪而行"},
	"pearl": {"name":"月白珍珠","desc":"每场首次受到灼伤或破绽时，立即解除该效果","price":0,"source":"委托 · 漂流回信"},
	"coil": {"name":"线圈护符","desc":"每场首次发起接力时，接手者额外回复 1 EP","price":180,"source":"装备工坊"},
	"boots": {"name":"磁砂靴","desc":"每场首次主动换入时，行动条额外前进 15%","price":180,"source":"装备工坊"},
	"shade": {"name":"雾灯灯罩","desc":"每场首次受到克制攻击时减伤 30%","price":0,"source":"磁晶暗洞"},
	"valve": {"name":"调压阀","desc":"每场首次用招恰好消耗 3 EP 时，回复 1 EP","price":0,"source":"发电所 · 隐藏宝箱"},
	"axle": {"name":"轮机轴承","desc":"对速度高于自己的对手造成的伤害提高 12%","price":0,"source":"深海机组 · 普通首胜"},
	"surge": {"name":"浪涌电容","desc":"每场首次击倒对手时回复最大生命的 20%","price":0,"source":"深海机组 · 困难首胜"},
	"watch": {"name":"逆潮怀表","desc":"生命至少一半时，受到致命直接攻击可保留 1 HP，每场一次","price":220,"source":"装备工坊"},
	"prism": {"name":"双生棱镜","desc":"连续使用同一攻击招式，伤害提高 18%，不叠加","price":180,"source":"装备工坊"},
	"ballast": {"name":"沉重锚链","desc":"速度降低 12%，受到的伤害降低 15%","price":160,"source":"装备工坊"},
	"echo": {"name":"回声贝壳","desc":"发起接力时，自己回复最大生命的 15%","price":180,"source":"装备工坊"},
	"fury": {"name":"狂雷核心","desc":"出招伤害提高 18%，命中后消耗 5% 最大生命，至少留 1 HP","price":200,"source":"装备工坊"},
	"dynamo": {"name":"深海蓄能器","desc":"自己行动时，全队额外获得 8 点终极能量","price":220,"source":"装备工坊"},
	"drill": {"name":"穿岩锥","desc":"对首领部位造成的伤害提高 25%","price":180,"source":"装备工坊"},
	"flask": {"name":"露珠瓶","desc":"每场首次防御时，自己回复最大生命的 15%","price":160,"source":"装备工坊"},
	"quill": {"name":"追风笔","desc":"对生命不足一半的目标，出招伤害提高 16%","price":160,"source":"装备工坊"},
	"sigil": {"name":"星辉印记","desc":"专属招式伤害提高 15%","price":180,"source":"装备工坊"},
	"pact": {"name":"同心扣","desc":"每场首次上场时额外获得 1 EP，首发也生效","price":200,"source":"装备工坊"},
	"kite": {"name":"浮空翼","desc":"满血时，受到的伤害降低 25%","price":180,"source":"装备工坊"},
}


static func name_of(id: String) -> String:
	return DATA[id].name if DATA.has(id) else "未装备"


static func index(id: String) -> int:
	return IDS.find(id)
