extends "paper.gd"
## 保留战斗的首次命中点和终极技分镜。体型决定步法，技能决定发射与落点。
const Book := preload("res://art/ultimate/folio.gd")
const Ultimate := preload("res://battle/ultimate.gd")
enum Gait { RUN, HEAVY, HOP, FLY, FLOAT, SWIM, CRAWL, SPIN }
enum Path { FANG, ORB, SCYTHE, DIVE, JET, SEED, POUND, WIRE, RAY, RUSH, WHEEL, DROP }
# 步法、专属运镜、终极运镜。支援类另由技能表决定场地焦点。
const CARDS := {
	"sun01":[Gait.HEAVY,Path.FANG,Path.RAY],
	"sun02":[Gait.SPIN,Path.WHEEL,Path.RUSH],
	"sun03":[Gait.FLY,Path.WIRE,Path.DROP],
	"sun04":[Gait.RUN,Path.RUSH,Path.SCYTHE],
	"sun05":[Gait.HEAVY,Path.POUND,Path.RUSH],
	"sun06":[Gait.FLOAT,Path.JET,Path.ORB],
	"sun07":[Gait.FLOAT,Path.SEED,Path.WHEEL],
	"sun08":[Gait.HEAVY,Path.ORB,Path.DROP],
	"sun09":[Gait.FLY,Path.SCYTHE,Path.WIRE],
	"sun10":[Gait.HOP,Path.DIVE,Path.RAY],
	"sun11":[Gait.CRAWL,Path.SEED,Path.POUND],
	"sun12":[Gait.FLY,Path.RAY,Path.DIVE],
	"sun13":[Gait.RUN,Path.DIVE,Path.FANG],
	"sun14":[Gait.HOP,Path.SCYTHE,Path.ORB],
	"sun15":[Gait.SWIM,Path.WIRE,Path.JET],
	"sun16":[Gait.FLY,Path.SCYTHE,Path.RAY],
	"sun17":[Gait.FLOAT,Path.ORB,Path.SEED],
	"sun18":[Gait.CRAWL,Path.SCYTHE,Path.WHEEL],
	"sun19":[Gait.RUN,Path.RUSH,Path.WIRE],
	"sun20":[Gait.SPIN,Path.POUND,Path.WHEEL],
	"bud01":[Gait.FLY,Path.RAY,Path.WHEEL],
	"bud02":[Gait.HOP,Path.SEED,Path.POUND],
	"bud03":[Gait.SWIM,Path.ORB,Path.DROP],
	"bud04":[Gait.HOP,Path.DIVE,Path.RUSH],
	"bud05":[Gait.RUN,Path.SEED,Path.JET],
	"bud06":[Gait.CRAWL,Path.ORB,Path.DROP],
	"bud07":[Gait.SWIM,Path.RUSH,Path.RAY],
	"bud08":[Gait.FLOAT,Path.WIRE,Path.ORB],
	"bud09":[Gait.FLY,Path.ORB,Path.WHEEL],
	"bud10":[Gait.SPIN,Path.WHEEL,Path.POUND],
	"bud11":[Gait.FLOAT,Path.RAY,Path.WIRE],
	"bud12":[Gait.FLY,Path.SEED,Path.DIVE],
	"sky01":[Gait.FLY,Path.ORB,Path.DROP],
	"sky02":[Gait.HOP,Path.DROP,Path.ORB],
	"sky03":[Gait.SWIM,Path.WIRE,Path.JET],
	"sky04":[Gait.FLY,Path.RAY,Path.JET],
	"sky05":[Gait.CRAWL,Path.SEED,Path.DROP],
	"sky06":[Gait.RUN,Path.FANG,Path.DIVE],
	"sky07":[Gait.HEAVY,Path.RUSH,Path.POUND],
	"sky08":[Gait.FLY,Path.RAY,Path.WIRE],
	"sky09":[Gait.HEAVY,Path.POUND,Path.RUSH],
	"sky10":[Gait.CRAWL,Path.WIRE,Path.POUND],
	"sky11":[Gait.SPIN,Path.WHEEL,Path.RUSH],
	"sky12":[Gait.HOP,Path.WIRE,Path.DIVE],
	"sky13":[Gait.HEAVY,Path.FANG,Path.POUND],
	"sky14":[Gait.HOP,Path.JET,Path.ORB],
	"sky15":[Gait.FLY,Path.SCYTHE,Path.RAY],
	"sky16":[Gait.HEAVY,Path.ORB,Path.WIRE],
	"sky17":[Gait.FLOAT,Path.WIRE,Path.DROP],
	"sky18":[Gait.RUN,Path.SCYTHE,Path.DIVE],
	"sky19":[Gait.FLY,Path.RUSH,Path.POUND],
	"sky20":[Gait.HOP,Path.SEED,Path.ORB],
	"bay01":[Gait.FLY,Path.ORB,Path.DROP], "bay02":[Gait.HOP,Path.JET,Path.ORB],
	"bay03":[Gait.CRAWL,Path.SEED,Path.SEED], "bay04":[Gait.FLOAT,Path.RAY,Path.RAY],
	"bay05":[Gait.HEAVY,Path.POUND,Path.RUSH], "bay06":[Gait.FLY,Path.DIVE,Path.JET],
	"bay07":[Gait.SWIM,Path.DIVE,Path.RUSH], "bay08":[Gait.FLOAT,Path.WIRE,Path.ORB],
	"bay09":[Gait.SWIM,Path.SCYTHE,Path.DIVE], "bay10":[Gait.SPIN,Path.WHEEL,Path.WHEEL],
	"ember":[Gait.HEAVY,Path.RUSH,Path.POUND],
	"tide":[Gait.RUN,Path.JET,Path.ORB],
	"reed":[Gait.FLY,Path.RAY,Path.JET],
	"crag":[Gait.CRAWL,Path.POUND,Path.DROP],
	"lamp":[Gait.CRAWL,Path.ORB,Path.RAY],
	"oat":[Gait.RUN,Path.SEED,Path.SEED],
	"ray":[Gait.SWIM,Path.DIVE,Path.SCYTHE],
	"spark":[Gait.HOP,Path.RUSH,Path.DIVE],
	"ex01":[Gait.RUN,Path.SEED,Path.ORB],
	"ex02":[Gait.RUN,Path.SEED,Path.DROP],
	"ex03":[Gait.FLOAT,Path.JET,Path.DROP],
	"ex04":[Gait.FLY,Path.DIVE,Path.JET],
	"ex05":[Gait.HEAVY,Path.FANG,Path.POUND],
	"ex06":[Gait.FLOAT,Path.ORB,Path.WIRE],
	"ex07":[Gait.SWIM,Path.DIVE,Path.RUSH],
	"ex08":[Gait.CRAWL,Path.POUND,Path.RAY],
	"ex09":[Gait.SWIM,Path.WIRE,Path.SCYTHE],
	"ex10":[Gait.CRAWL,Path.FANG,Path.RUSH],
	"ex11":[Gait.FLY,Path.SCYTHE,Path.DROP],
	"ex12":[Gait.HEAVY,Path.SEED,Path.SEED],
	"ex13":[Gait.CRAWL,Path.FANG,Path.WIRE],
	"ex14":[Gait.HOP,Path.SEED,Path.DROP],
	"ex15":[Gait.HOP,Path.ORB,Path.SEED],
	"ex16":[Gait.FLY,Path.RAY,Path.DIVE],
	"ex17":[Gait.HOP,Path.RUSH,Path.FANG],
	"ex18":[Gait.HOP,Path.POUND,Path.DROP],
	"ex19":[Gait.CRAWL,Path.FANG,Path.WIRE],
	"ex20":[Gait.RUN,Path.WIRE,Path.ORB],
	"ex21":[Gait.SWIM,Path.RAY,Path.RAY],
	"ex22":[Gait.HOP,Path.POUND,Path.ORB],
	"ex23":[Gait.HEAVY,Path.FANG,Path.DROP],
	"ex24":[Gait.CRAWL,Path.WIRE,Path.WHEEL],
	"ex25":[Gait.SPIN,Path.WHEEL,Path.RUSH],
	"ex26":[Gait.CRAWL,Path.SCYTHE,Path.DIVE],
	"ex27":[Gait.FLY,Path.DIVE,Path.JET],
	"ex28":[Gait.FLY,Path.SCYTHE,Path.WIRE],
	"ex29":[Gait.RUN,Path.RUSH,Path.SCYTHE],
	"ex30":[Gait.FLY,Path.DIVE,Path.RAY],
	"ex31":[Gait.SWIM,Path.JET,Path.POUND],
	"ex32":[Gait.CRAWL,Path.POUND,Path.DROP],
	"ex33":[Gait.SPIN,Path.WHEEL,Path.WHEEL],
	"ex34":[Gait.RUN,Path.POUND,Path.RUSH],
	"ex35":[Gait.CRAWL,Path.SEED,Path.JET],
	"ex36":[Gait.FLY,Path.RAY,Path.RAY],
	"ex37":[Gait.CRAWL,Path.ORB,Path.RAY],
	"ex38":[Gait.SWIM,Path.DROP,Path.SEED],
	"ex39":[Gait.FLY,Path.WHEEL,Path.RUSH],
	"ex40":[Gait.SWIM,Path.ORB,Path.JET],
	"ex41":[Gait.RUN,Path.DIVE,Path.FANG],
	"ex42":[Gait.FLY,Path.ORB,Path.WIRE],
	"ex43":[Gait.SWIM,Path.WIRE,Path.FANG],
	"ex44":[Gait.FLOAT,Path.WIRE,Path.ORB],
	"ex45":[Gait.SWIM,Path.SCYTHE,Path.DIVE],
	"ex46":[Gait.FLY,Path.FANG,Path.POUND],
	"ex47":[Gait.HOP,Path.WHEEL,Path.WHEEL],
	"ex48":[Gait.FLOAT,Path.ORB,Path.WHEEL],
	"ex49":[Gait.FLY,Path.DIVE,Path.RUSH],
	"ex50":[Gait.HOP,Path.POUND,Path.SEED],
}
const TONES := {
	"火":[Color("491d38"),Color("ff7438"),Color("ffca5c")],
	"水":[Color("042e55"),Color("24bfff"),Color("70ffe4")],
	"风":[Color("0e414c"),Color("56f4c0"),Color("bef252")],
	"木":[Color("153e37"),Color("9cdc48"),Color("ffd660")],
	"冰":[Color("193868"),Color("64e9ff"),Color("c4abff")],
	"雷":[Color("232353"),Color("ffd14c"),Color("6bd9ff")],
	"土":[Color("422639"),Color("ff9a43"),Color("ffce79")],
	"光":[Color("253269"),Color("ffd56a"),Color("7effe4")],
	"暗":[Color("221633"),Color("c079ff"),Color("ff689a")],
	"无":[Color("313053"),Color("ffc881"),Color("ffa253")],
}
var id: String
var grade: String
var element: String
var stage: int
var growth: float
var gait: int
var path: int
var code: int
var beats: int
var act: String
var p: float
var tick: float
var hit: float
var hits: int
var skill: bool
var ult: bool
var support: bool
var sky: bool
var charge: float
var release: float
var cut: float
var energy: float
var shock: float
var dark: Color
var hot: Color
var second: Color
var bright: Color
var face_pos: Vector2
var foot: Vector2
var source: Vector2
var target: Vector2
var point: Vector2
var body_size: Vector2
var body: Vector2
var tilt: float
var step: float
var takeoff: float


func setup(form: Dictionary,action: String,progress: float) -> void:
	id = form.id
	act = action
	p = clampf(progress,0,1)
	stage = form.stage
	growth = 1.0 if form.count==1 else stage/float(form.count-1)
	grade = form.grade
	element = form.element
	gait = CARDS[id][0]
	# 形态发育前后改变接地方式。蝌蚪甩尾，幼虫爬行，展翼才翔。
	if stage==0:
		match id:
			"ex18","ex25": gait=Gait.SWIM
			"ex04","ex42","ex39": gait=Gait.CRAWL
			"reed","ex11","ex28","ex46","ex33","ember","tide": gait=Gait.HOP
			"spark": gait=Gait.FLOAT
	else:
		match id:
			"ex29": gait=Gait.FLY
			"ex33": gait=Gait.SPIN if growth>=1. else Gait.RUN
			"ex22": gait=Gait.FLOAT if growth>=1. else Gait.HOP
			"ex01": gait=Gait.HEAVY
	sky = gait in [Gait.SWIM,Gait.FLY,Gait.FLOAT]
	ult = act=="ultimate"
	skill = ult or act=="signature"
	var data: Dictionary = Ultimate.DATA[id]
	support = ult and data.kind=="support"
	path = CARDS[id][2 if ult else 1] if skill else Path.FANG
	code = Book.number(id)
	var score: Array = Book.SCORE.get(code,[])
	beats = clampi(roundi(score[9]),1,4) if score.size()>9 else (3 if sky else 2)
	if id=="ember": code=57
	if id=="tide": code=58
	var tone: Array = TONES[element]
	var tint: Color = form.accent
	tint = Color(tint,1.0)
	dark = INK.lerp(tone[0],.78)
	hot = tone[1].lerp(tint,.32)
	second = tone[2].lerp(tint,.15)
	if grade=="EX":
		match id:
			"ember": hot=Color("ff582c"); second=Color("ffbe36")
			"tide": hot=Color("41f7da"); second=Color("ff8586")
			"ex26": hot=Color("ff9dc4"); second=Color("85eca2")
			"ex44": hot=Color("e3a151"); second=Color("56eacb")
			"ex50": hot=Color("ffbf48"); second=Color("f37535")
			"ex18": hot=Color("fddd47"); second=Color("57bfff")
			"ex38": hot=Color("80f4ef"); second=Color("ffdc94")
			"ex42": hot=Color("cc81ff"); second=Color("fff3b9")
	bright = hot.lerp(PEARL,.78)
	hit = .64 if ult else .42
	hits = data.get("hits",1) if ult else (3 if skill and id in ["reed","ex16","ex36"] else 1)
	if act in ["idle","move"]: hit = 2.
	tick = TAU*p
	charge = pulse(.015,hit-.145,hit-.01,p)
	release = pulse(hit-.175,hit,hit+.16,p)
	cut = smoothstep(.116,.222,p)*(1.-smoothstep(.447,.577,p)) if ult else 0.
	energy = pulse(.025,hit-.03,.94,p) if skill else 0.
	shock = 0.
	for i in hits: shock = maxf(shock,pulse(beat(i)-.014,beat(i),beat(i)+.095,p))


func beat(i: int) -> float:
	return hit+i*minf(.063,.17/maxi(hits-1,1))


func contact() -> bool:
	return path in [Path.FANG,Path.POUND,Path.DIVE,Path.RUSH,Path.SCYTHE,Path.WHEEL]


func position_actor(dim: Vector2,eye: Vector2) -> void:
	var cruising := act=="move"
	var idle := act=="idle"
	var hurt := act=="hurt"
	var solo := idle or cruising or support or hurt
	var bank := sin(tick)
	step = tick*((3 if gait in [Gait.HEAVY,Gait.CRAWL] else 5) if cruising else beats)
	var lift := .5-.5*cos(step)
	var swing := sin(step)
	var force := 1.-growth*.28
	var span := minf(488./dim.x,352./dim.y)*(.78+.22*growth)
	if not solo: span *= .79
	var foot_y := 439.
	var dx := 0.
	var dy := 0.
	tilt = .012*swing
	takeoff = 0.
	if sky:
		dy = -43.+(13. if gait==Gait.FLOAT else 19.)*swing
		tilt += .034*sin(step-.39)
	elif gait==Gait.HOP:
		dy = -8.*lift
	else:
		dy = -3.*lift
	if cruising:
		dx = -65.*cos(tick)
		match gait:
			Gait.HEAVY,Gait.RUN,Gait.CRAWL:
				dy -= (15. if gait==Gait.RUN else 6.)*absf(swing)
				tilt += .04*sin(step*2.)
			Gait.HOP:
				dy -= 65.*lift
				tilt += -.117*swing
			Gait.SPIN:
				dy -= 32.*lift
				tilt += tick*2.
			_:
				dx -= 28.*cos(step)
				dy -= 22.*lift
				tilt += .08*swing
	var home := 480. if solo else 256.
	if hurt:
		var kick := pulse(hit-.04,hit+.055,.88,p)
		dx += 29.*charge - 97.*kick + shock*9.*sin(p*116.)
		dy -= 48.*pulse(hit,hit+.11,hit+.32,p)
		tilt += .045*charge-.20*kick
	elif not idle and not cruising:
		var at_hand := contact() and not support
		var draw_back := pulse(hit-.34,hit-.126,hit,p)
		var lunge := pulse(hit-.153,hit+.008,hit+.32,p)
		takeoff = pulse(hit-.165,hit-.044,hit+.126,p)
		dx += -44.*draw_back+lunge*(337. if at_hand else (0. if support else 59.))
		dy += draw_back*11. - takeoff*(91. if path in [Path.POUND,Path.DIVE] else 34.)*force
		if support: dy -= 37.*release
		tilt += -.113*draw_back + (.192 if at_hand else .083)*lunge
		if path==Path.WHEEL: tilt += TAU*smoothstep(hit-.155,hit+.105,p)
		if ult:
			home = lerpf(home,462.-33.*cos(PI*p*3),cut)
			dx *= 1.-cut
			span *= 1.+cut*(.1 if solo else .36)
	if (cruising and gait==Gait.SPIN) or path==Path.WHEEL:
		span = minf(span,(490.-58.*cut)/dim.length())
	body_size = dim*span
	foot = Vector2(home+dx,foot_y)
	body = foot+Vector2(0,dy-body_size.y*.5)
	body.y = lerpf(body.y,270.+10.*sin(p*13.),cut)
	# 旋转包围盒为翼、尾、耳预留边缘空间。
	var pad := (body_size*absf(cos(tilt))+Vector2(body_size.y,body_size.x)*absf(sin(tilt)))*.53+Vector2.ONE*6.
	pad.y = minf(269.,pad.y+cut*34.)
	body = body.clamp(pad,SIZE-pad)
	face_pos = body+((eye-Vector2(.5,.5))*body_size).rotated(tilt)
	source = body+Vector2(body_size.x*.32,-body_size.y*.13)
	target = Vector2(772.,298.)+Vector2(22.*shock,9.*bank-8.*shock)
	point = body if support else (body+Vector2(body_size.x*.33,-body_size.y*.06) if hurt else target)
