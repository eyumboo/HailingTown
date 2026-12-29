extends RefCounted
## 展览馆的两条闭合路线。只读取原地图的尺寸和习性，不创建野区、队伍或个体。
const Companion := preload("res://world/companion.gd")
const Field := preload("res://world/wilderness.gd")
const Hidden := preload("res://world/hidden_life.gd")
const Habitats := preload("res://core/habitats.gd")
const Habits := preload("res://world/habits.gd")
const Explorer := preload("res://core/explorer.gd")
const Bay := preload("res://world/bay/ecology.gd")
const BayMap := preload("res://world/bay/layout.gd")
const Sand := preload("res://world/amber/layout.gd")
const SkyMap := preload("res://world/sky/layout.gd")
const SkyLife := preload("res://world/sky/ecology.gd")
const BAY_STROLL := {
	"bud03":Vector2(834,703),"bud05":Vector2(1306,479),"bud07":Vector2(1182,563),
	"bud08":Vector2(657,646),"bud09":Vector2(822,680),"bud11":Vector2(1050,386),
}

# 各处取景的主角绕行中心和野外观察点。暗道保留原有水域、蛛丝与泉边落脚点。
const LOCATIONS := {
	"风车高坡":[Vector2(1130,288),Vector2(1320,270)],
	"盐穗田":[Vector2(690,196),Vector2(881,170)],
	"暖石坡":[Vector2(277,351),Vector2(470,313)],
	"风蚀沙沟":[Vector2(756,741),Vector2(951,775)],
	"贝壳浅湾":[Vector2(310,468),Vector2(494,410)],
	"潮汐礁台":[Vector2(992,457),Vector2(1188,383)],
	"暖流洄湾":[Vector2(905,526),Vector2(1103,592)],
	"枫叶林":[Vector2(580,309),Vector2(774,252)],
	"竹篱溪岸":[Vector2(828,681),Vector2(1023,671)],
	"林下苔径":[Vector2(249,346),Vector2(441,306)],
	"黑铁砂沟":[Vector2(434,460),Vector2(231,408)],
	"晶礁浅滩":[Vector2(947,422),Vector2(1137,356)],
	"雾浪湾":[Vector2(776,573),Vector2(581,603)],
	"迎风桥栏":[Vector2(695,257),Vector2(505,222)],
	"枕木道床":[Vector2(506,333),Vector2(700,301)],
	"货运栈台":[Vector2(971,647),Vector2(1166,679)],
	"灰烬礁":[Vector2(682,490),Vector2(491,460)],
	"泥泉":[Vector2(436,456),Vector2(629,521)],
	"苗圃":[Vector2(389,530),Vector2(581,519)],
	"撞钟索":[Vector2(997,595),Vector2(1190,572)],
	"盐脊":[Vector2(526,425),Vector2(336,360)],
	"盐风坡":[Vector2(760,336),Vector2(950,373)],
	"冷泉":[Vector2(681,442),Vector2(876,356)],
	"月池":[Vector2(861,366),Vector2(1057,360)],
	"暗涌":[Vector2(425,527),Vector2(612,496)],
	"穹顶下":[Vector2(787,466),Vector2(980,391)],
}
const SIDE_PATHS := {
	"ex40":Vector2(563,513), "ex43":Vector2(496,489), "ex44":Vector2(1018,500), "ex45":Vector2(828,614),
	"ex23":Vector2(659,636), "ex24":Vector2(637,492), "ex27":Vector2(851,630), "ex36":Vector2(630,516),
}
const CYCLE := 6.4
const RADIUS := 34.0
const STRAIGHT := 80.0
const HALF := STRAIGHT+PI*RADIUS


static func _motion(id: String, step: int) -> String:
	if id in SkyLife.STROLL: return SkyLife.mode(id)
	match id:
		"sun03","sun09","sun12","sun16","sun17": return "fly"
		"sun02","sun11","sun18","sun20": return "crawl"
		"sun06","sun07","sun15": return "swim"
		"sun01","sun05","sun08": return "heavy"
		"sun10","sun14": return "hop"
		"bud03","bud07","bud08","bud09","bud11": return "swim"
		"bud05": return "crawl"
		"bay01": return "fly" if step>0 else "hop"
		"bay02","bay04","bay07","bay09": return "swim"
		"bay03": return "hop"
		"bay05","bay10": return "crawl"
		"bay08": return "bell"
		"ex24": return "web"
		"ex44": return "bell"
		"ex04","ex30","ex42": return "fly" if step>0 else "crawl"
		"ex11","ex36","ex46": return "fly" if step>0 else "hop"
		"ex18": return "hop" if step>0 else "swim"
		"ray","ex03","ex09","ex21","ex31","ex38","ex40","ex43","ex45","ex48": return "swim"
		"ex16","ex27","ex28","ex49": return "fly"
		"tide","spark","ex07","ex15","ex17","ex25","ex47","ex50": return "hop"
		"lamp","crag","ex06","ex08","ex10","ex13","ex19","ex32","ex35","ex39": return "crawl"
		"ember","oat","ex05","ex12","ex22","ex23","ex33": return "heavy"
	return "run"


static func _sizes(id: String, stage: int, raw: Vector2) -> Array:
	# Companion.footprint 的上下限保持不变，但按本阶段珍稀图的真实长宽比等比缩放。
	var h := minf(51,Companion.SIZES.get(id,29)+7*stage)
	var w := 43.0+9*stage
	var pet := (raw*minf(w/raw.x,h/raw.y)).round()
	if id in Bay.PLAN: return [pet,Bay.field_size(raw)]
	if id in SkyLife.STROLL or id.begins_with("sun"): return [pet,SkyLife.field_size(raw)]
	var wild_h := float(Hidden.SITES[id][1] if id in Hidden.SITES else Field.SIZES[id])
	return [pet,(raw*wild_h/raw.y).round()]


# 用走过的弧长重放脚印。两端各走半圆，折返时伙伴不会从人物脚下穿过去。
static func _track(distance: float) -> Vector2:
	var s := fposmod(distance,2*HALF)
	var sign_x := 1.0 if s<HALF else -1.0
	if sign_x<0: s -= HALF
	if s<PI*RADIUS:
		return Vector2(STRAIGHT/2+RADIUS*sin(s/RADIUS),RADIUS*cos(s/RADIUS))*sign_x
	return Vector2(STRAIGHT/2-(s-PI*RADIUS),-RADIUS)*sign_x


static func _pair(t: float, offset: Vector2, gap: float) -> Dictionary:
	var lane := fposmod(t,CYCLE/2)
	var progress := clampf((lane-.56)/1.75,0,1)
	var pace := sin(PI*progress)
	var travel := HALF*(.5-.5*cos(PI*progress))
	var s := travel+(HALF if t>=CYCLE/2 else 0.)
	var tangent := _track(s+.5)-_track(s-.5)
	var facing := 2 if tangent.x>=0 else 1
	if absf(tangent.y)>absf(tangent.x): facing = 0 if tangent.y>0 else 3
	var frame := (1+int(travel/Explorer.FRAME_DISTANCE))%4 if pace>.02 else 0
	var pet_s := s-gap
	var right := (_track(pet_s)-_track(pet_s-8)).x>0
	return {"leader":offset+_track(s),"pet":offset+_track(pet_s),"right":right,
		"facing":facing,"frame":frame,"pace":pace,"distance":s,"stride":s*.154}


static func _wild(id: String, mode: String, t: float, span: float) -> Dictionary:
	# 每半程都留一段静观时间，转向只发生在真正返程时。
	var shift := fposmod(t/CYCLE+.09+float(Habitats.IDS.find(id)%7)*.033,1.0)
	var half := fposmod(shift*2,1.0)
	var dir := 1.0 if shift>=.5 else -1.0
	var phase := TAU*shift
	var u := smoothstep(.04,.75,half)
	var pace := sin(PI*u)
	var rest := smoothstep(.70,.80,half)*(1-smoothstep(.94,1.,half))
	var x := minf(span,Habits.RHYTHM[id][0]*.57)*dir*(2*u-1)
	var at := Vector2(x,5*sin(2*phase))
	var tilt := dir*(.025*sin(4*phase)+pace*.048*sin(10*phase))
	var lift := 0.0
	match mode:
		"fly":
			lift = 9+3*sin(4*phase)+pace*(3+2*sin(11*phase))
			tilt = .10*sin(phase)+.035*cos(4*phase)
			at.y = 9*cos(phase)
		"swim":
			lift = 4+2.0*sin(3*phase)
			tilt = dir*.085*cos(2*phase)*pace
			if id=="ex43":
				at.x = minf(span,17)*dir*(2*smoothstep(.05,.48,half)-1)
		"hop":
			var hops := 4 if id in ["spark","ex17","ex47"] else 3
			lift = absf(sin(u*PI*hops))*(12 if id=="spark" else 7)
			at.x = x*.85
		"bell":
			var beat := fposmod(shift*2,1.)
			lift = 23*(smoothstep(0,.22,beat)-smoothstep(.22,1.,beat))
			at = Vector2(11*sin(phase),7)
			tilt = .065*cos(phase)
			dir = -1.
		"web":
			at = Vector2(11*sin(phase),11*cos(phase))
			tilt = .095*sin(phase)
			dir = 1.0 if cos(phase)>0 else -1.0
		"crawl":
			at.x *= .67
			tilt *= .48
		"heavy": lift = 1.4*pace*absf(sin(9*phase))
		_: lift = 2.5*pace*absf(sin(13*phase))
	var activity: String = Habits.RHYTHM[id][3]
	if activity in ["觅食","拱土","探砂","藏食","理羽","啄木"]:
		tilt += dir*rest*(.07+.1*absf(sin(12*phase)))
	return {"offset":at,"lift":lift,"tilt":tilt,"right":dir>0,"rest":rest,"pace":pace,"activity":activity}


# 预览动线与巢点分开，绕开廊柱、水岸和台阶。
const AMBER_STROLL := {
	"sun03":Vector2(820,384),"sun04":Vector2(565,784),"sun06":Vector2(566,261),
	"sun07":Vector2(1014,755),"sun08":Vector2(948,802),"sun09":Vector2(1309,706),
	"sun10":Vector2(200,698),"sun11":Vector2(331,261),"sun12":Vector2(1218,444),
	"sun13":Vector2(771,684),"sun16":Vector2(621,419),"sun18":Vector2(1198,563),
	"sun19":Vector2(1259,660)
}


static func sample(form: Dictionary, elapsed: float) -> Dictionary:
	var id: String = form.id
	var t := fposmod(elapsed,CYCLE)
	var phase := TAU*t/CYCLE
	var habitat := Habitats.spot(id)
	var base: Vector2
	var spot: Vector2
	if id in Habitats.TALES:
		spot = {"sun15":Vector2(592,478),"sun16":Vector2(831,483),"sun17":Vector2(681,619),"sun18":Vector2(988,563),"sun19":Sand.SITES.sunken.tale,"sun20":Sand.SITES.mirage.tale}[id]
		base=AMBER_STROLL.get(id,spot+Vector2(-210,0))
	elif id.begins_with("sun"):
		spot=Sand.NESTS[Habitats.zone(id)][id]
		base=AMBER_STROLL.get(id,spot+Vector2(-190 if spot.x>450 else 210,0))
	elif id in SkyLife.STROLL:
		spot = SkyMap.NESTS[Habitats.zone(id)][id]
		base = SkyLife.STROLL[id]
	elif id in BAY_STROLL:
		spot = BayMap.NESTS[Habitats.zone(id)][id]
		base = BAY_STROLL[id]
	else:
		base = SIDE_PATHS[id] if id in SIDE_PATHS else LOCATIONS[habitat][0]
		spot = Hidden.SITES[id][0] if id in Hidden.SITES else LOCATIONS[habitat][1]
	var sizes := _sizes(id,form.stage,form.rare.get_size())
	var pet: Vector2 = sizes[0]
	var wild: Vector2 = sizes[1]
	# 实际跟随保留足够间距的最后一个脚印，脚印间距至多一像素。
	var gap := ceilf(clampf(25+maxf(pet.x,pet.y)*.45,36,53))
	var pair := _pair(t,base,gap)
	var mode := _motion(id,form.stage)
	var span := clampf(absf(spot.x-base.x)-120-wild.x*.5,12,38)
	var field := _wild(id,mode,t,span)
	field.feet = spot + field.offset
	var bob := sin(phase*4)
	var step: float = absf(sin(pair.stride))*pair.pace
	pair.tilt = (1 if pair.right else -1)*(.018*bob+.055*pair.pace*sin(pair.stride))
	pair.lift = step*(7. if mode=="hop" else (1.2 if mode in ["heavy","crawl","web"] else 2.4))
	if mode in ["fly","swim","bell"]: pair.lift += 6+2.5*bob
	var hero := 1 if habitat in ["贝壳浅湾","潮汐礁台","盐穗田","风车高坡","竹篱溪岸","林下苔径","黑铁砂沟","雾浪湾","冷泉林冠","枕木道床"] else 0
	return {"zone":Habitats.zone(id),"spot":habitat,"mode":mode,"pair":pair,"wild":field,"phase":phase,
		"base":base,"origin":spot,"pet_size":pet,"wild_size":wild,"span":span,"gap":gap,"hero":hero}

