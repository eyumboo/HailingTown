extends RefCounted
## 锈潮群山的路线、委托标记和一次性奇遇。常规栖息地与初形分布保留。
const IDS:=["yard","rust","loft","mine","dock","cold","works","hangar"]
const NAMES:=["废弃货运站","锈轨峡谷","风鸣栈桥","赤铜矿场","沉船坞","霜晶洞窟","地下维修区","海底轨道机库"]
const HINTS:=["雾礁岛站旁 · 旧货运专线","经货运站的东口前往","在峡谷寻访高处支路","沿峡谷轨道前行","从赤铜矿场顺井下行","在船坞偏离主线","经船坞进入地下","从维修区进入机库"]
const PREV:={"yard":"depot","rust":"yard","loft":"rust","mine":"rust","dock":"mine","cold":"dock","works":"dock","hangar":"works"}
const NEXT:={"yard":"rust","rust":"mine","mine":"dock","dock":"works","works":"hangar"}
const BRANCH:={"rust":"loft","dock":"cold"}
const PICKS:={"yard":"ex47","rust":"ex33","loft":"ex28","mine":"ex34","dock":"ex48","cold":"ex24","works":"ex05","hangar":"ex09"}
const LEVEL:={"yard":10,"rust":11,"loft":12,"mine":12,"dock":13,"cold":14,"works":14,"hangar":15}
const TIPS:={"yard":"空货箱里传来敲珠声","rust":"崖边有一串翻滚的印迹","loft":"有鸟儿在学汽笛","mine":"岩壁后有什么在挖掘","dock":"绳索上挂着细沙泡沫","cold":"冰丝上结满了霜","works":"冒出了几颗发热的炭粒","hangar":"钢梁间有一条青叶般的长影"}
const LABELS:={"chief":"询问站长","cargo":"核对货单","nurse":"恢复队伍","lever":"扳动道岔","cart":"驾驶矿车","scout":"巡路员","bell":"敲响风铃","nest":"检查巢穴","lift":"操作升降台","foreman":"询问矿工","ore":"调查矿样","winch":"操作绞盘","guard":"挑战守卫","lens":"转动折射镜","core":"查看冰晶","fuse":"检查保险丝","relay":"操作配电盘","power":"切断供电","elite":"挑战精英","boss":"迎战磁轨天牛","hard":"过载挑战","log":"查阅档案","box":"开启宝箱","wild":"循迹相遇"}
const FOES:={"scout":"峡谷巡路员","guard":"船坞守卫","elite":"检修队精英","boss":"磁轨天牛","hard":"磁轨天牛 · 过载"}
const Power=preload("res://core/field_power.gd")
const Story=preload("res://core/ridge_story.gd")


static func flag(z:String,id:String)->String:
	return "rt_"+z+"_"+id


static func named(z:String)->String:
	return NAMES[IDS.find(z)] if z in IDS else "雾礁岛车站"


static func visited(t,z:String)->bool:
	return t.zone==z or t.marks.has("rt_visit_"+z)


static func allowed(t,z:String)->bool:
	return z in IDS and (visited(t,z) or z=="yard" and t.marks.has("isle_boss"))


static func doorway(z:String,to:String)->String:
	if PREV.get(z)==to: return "back"
	if NEXT.get(z)==to: return "next"
	if BRANCH.get(z)==to: return "extra"
	return ""


static func title(z:String,id:String)->String:
	match id:
		"next": return "往"+named(NEXT[z])
		"back": return "回"+named(PREV[z])
		"extra": return "往"+named(BRANCH[z])
		"skill","skill2": return Power.element(z,id)+"系互动"
	return LABELS.get(id,id)


static func elements(z:String)->Array:
	return ["skill","skill2"] if z in ["loft","cold"] else ["skill"]


static func stats(t,z:String)->Dictionary:
	var total:=3
	var done:=int(visited(t,z))+int(t.marks.has(flag(z,"box")))+int(t.marks.has(flag(z,"wild")))
	var unique:=[]
	for id in elements(z):
		total+=1
		var ok:bool=t.marks.has(flag(z,id))
		done+=int(ok)
		unique.append(Power.element(z,id)+(" ✓" if ok else ""))
	for id in ["scout","guard","elite","boss","hard","power"]:
		if not id in {"rust":["scout"],"dock":["guard"],"works":["elite","power"],"hangar":["boss","hard"]}.get(z,[]): continue
		total+=1
		done+=int(t.marks.has(flag(z,id)))
	return {"total":total,"done":done,"skills":"  /  ".join(unique)}
