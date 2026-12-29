extends RefCounted
## 每族沿自己的栖息路线活动。半径、在外活动秒数、停留秒数、停留动作。
const RHYTHM := {
	"sun01":[50,5.6,2.1,"烘石"],
	"sun02":[48,6.3,2.4,"卷甲"],
	"sun03":[49,7.0,2.7,"结露"],
	"sun04":[61,7.7,2.2,"踏影"],
	"sun05":[48,6.1,2.5,"磨角"],
	"sun06":[51,6.8,2.8,"抽泉"],
	"sun07":[48,7.5,2.3,"合瓣"],
	"sun08":[55,5.9,2.6,"酿霜"],
	"sun09":[58,6.6,2.1,"收翎"],
	"sun10":[56,7.3,2.4,"蓄电"],
	"sun11":[49,5.7,2.7,"点果"],
	"sun12":[61,6.4,2.2,"交光"],
	"sun13":[59,7.1,2.5,"伏耳"],
	"sun14":[56,7.8,2.8,"亮扇"],
	"sun15":[53,6.2,2.3,"抛锚"],
	"sun16":[57,6.9,2.6,"剪芯"],
	"sun17":[55,7.6,2.1,"吐梦"],
	"sun18":[48,6.0,2.4,"移星"],
	"sun19":[60,6.7,2.7,"倒砂"],
	"sun20":[49,7.4,2.2,"筑城"],
	"bud01":[52,7.2,2.4,"倒拨金影"], "bud02":[46,5.9,2.7,"牵丝收莓"],
	"bud03":[47,7.8,2.6,"卷沙聚光"], "bud04":[42,6.2,2.0,"听脚步"],
	"bud05":[42,6.7,2.8,"吐雾"], "bud06":[48,6.3,2.6,"左右试火"],
	"bud07":[54,7.1,2.2,"探电"], "bud08":[40,6.0,2.9,"结泡"],
	"bud09":[48,7.6,2.5,"收珠"], "bud10":[43,6.8,3.1,"拾石果"],
	"bud11":[44,6.1,2.8,"凝霜"], "bud12":[50,7.9,2.6,"探风"],
	"sky01":[55,6.8,2.1,"暖爪"], "sky02":[58,7.2,2.5,"晒背"],
	"sky03":[59,7.4,2.2,"吐泡"], "sky04":[48,6.2,2.7,"戏水"],
	"sky05":[52,6.1,3.1,"觅食"], "sky06":[55,7.1,2.3,"藏食"],
	"sky07":[61,7.4,2.1,"蓄电"], "sky08":[53,6.3,3.0,"蓄电"],
	"sky09":[46,5.1,2.6,"拱土"], "sky10":[56,7.5,2.1,"搬运"],
	"sky11":[66,8.4,2.0,"辨向"], "sky12":[68,7.8,2.7,"觅食"],
	"sky13":[50,6.7,2.4,"小憩"], "sky14":[55,6.2,1.8,"守望"],
	"sky15":[61,6.4,2.8,"引光"], "sky16":[53,7.1,2.2,"引光"],
	"sky17":[56,5.8,2.5,"探头"], "sky18":[51,7.9,2.1,"辨向"],
	"sky19":[48,6.7,3.0,"鸣唱"], "sky20":[53,8.7,2.6,"小憩"],
	"bay01":[80,7.5,2.4,"啄果"],
	"bay02":[80,7.5,2.4,"喷泉"],
	"bay03":[80,7.5,2.4,"播种"],
	"bay04":[80,7.5,2.4,"蓄电"],
	"bay05":[80,7.5,2.4,"掘沙"],
	"bay06":[80,7.5,2.4,"滑翔"],
	"bay07":[80,7.5,2.4,"破冰"],
	"bay08":[80,7.5,2.4,"奏鸣"],
	"bay09":[80,7.5,2.4,"潜伏"],
	"bay10":[80,7.5,2.4,"转圈"],
	"reed":[91,8.2,1.9,"理羽"], "crag":[78,6.2,2.2,"守望"],
	"lamp":[59,6.5,3.0,"小憩"], "oat":[102,5.4,3.6,"觅食"],
	"ray":[103,9.8,2.4,"滑翔"], "spark":[70,5.8,1.8,"蓄电"],
	"ex01":[45,6.1,3.0,"觅食"], "ex14":[62,4.8,2.0,"守望"],
	"ex16":[73,9.4,2.1,"理羽"], "ex29":[67,7.1,2.5,"小憩"],
	"ex50":[52,5.9,2.0,"觅食"], "ex06":[50,7.4,2.9,"戏水"],
	"ex07":[54,6.2,2.2,"戏水"], "ex10":[70,6.6,1.7,"守望"],
	"ex25":[61,5.5,3.6,"小憩"], "ex31":[74,8.0,2.1,"戏水"],
	"ex11":[52,6.9,2.1,"理羽"], "ex18":[55,7.8,2.6,"蓄电"],
	"ex26":[71,7.2,2.4,"守望"], "ex38":[66,8.5,2.3,"滑翔"],
	"ex42":[67,5.7,2.9,"觅食"],
	"ember":[42,5.1,2.2,"暖爪"], "tide":[43,7.7,2.3,"拍水"],
	"ex02":[40,5.6,2.2,"晒背"], "ex03":[36,6.9,2.4,"吐泡"],
	"ex04":[42,8.4,1.8,"振翅"], "ex05":[43,4.9,2.6,"拱土"],
	"ex08":[44,6.0,2.0,"拍水"], "ex09":[34,7.3,2.3,"潜游"],
	"ex12":[38,5.0,2.7,"觅食"], "ex13":[44,6.9,2.9,"晒背"],
	"ex15":[35,4.5,3.5,"小憩"], "ex17":[46,5.5,2.0,"守望"],
	"ex19":[45,5.2,2.2,"吐泡"], "ex20":[42,6.5,1.8,"探砂"],
	"ex21":[36,8.1,1.7,"吐泡"], "ex22":[42,6.1,2.4,"守望"],
	"ex23":[57,6.8,3.0,"觅食"], "ex24":[34,7.4,2.6,"结网"],
	"ex27":[48,8.4,2.4,"振翅"], "ex28":[45,6.9,2.0,"鸣唱"],
	"ex30":[46,7.5,2.5,"潜游"], "ex32":[37,6.0,2.6,"探头"],
	"ex33":[42,5.7,2.2,"拱土"], "ex34":[40,4.3,2.9,"探砂"],
	"ex35":[34,8.0,2.2,"搬运"], "ex36":[51,7.1,2.0,"理羽"],
	"ex37":[41,4.4,3.4,"晒背"], "ex39":[36,7.0,2.4,"辨向"],
	"ex40":[65,9.3,2.7,"吐泡"], "ex41":[42,5.1,2.8,"小憩"],
	"ex43":[39,5.6,2.8,"引光"], "ex44":[44,8.5,2.7,"潜游"],
	"ex45":[61,9.8,2.3,"滑翔"], "ex46":[44,5.2,1.8,"啄木"],
	"ex47":[42,5.8,2.1,"藏食"], "ex48":[35,7.2,2.3,"吐泡"],
	"ex49":[41,6.3,1.7,"理羽"],
}


## 只描述步态。停走时间和半径仍取 RHYTHM，足底位移仍由各地图负责。
static func gait(id: String) -> String:
	match id:
		"sun03","sun09","sun12","sun16","sun17","bud01","bud12": return "翼"
		"sun06","sun07","sun15": return "游"
		"sun10","sun14": return "跃"
		"sun02","sun11","sun18","sun20": return "爬"
		"sun01","sun05","sun08": return "重"
		"bud02","bud04": return "跃"
		"bud03","bud07","bud08","bud09","bud11": return "游"
		"bud05","bud06","bud10": return "爬"
		"reed","ex04","ex11","ex16","ex27","ex28","ex36","ex38","ex46","ex49",\
		"bay06","sky01","sky08","sky11","sky12","sky15","sky20":
			return "翼"
		"tide","ray","ex03","ex06","ex08","ex09","ex18","ex21","ex25","ex30","ex31",\
		"ex40","ex43","ex44","ex45","ex48","bay02","bay04","bay07","bay09","sky03":
			return "游"
		"spark","ex07","ex15","ex17","ex47","bay01","bay03","sky02","sky04","sky06","sky14","sky19":
			return "跃"
		"lamp","crag","ex10","ex19","ex24","ex26","ex32","ex35","ex39","ex42","bay05","bay08",\
		"bay10","sky05","sky10","sky17":
			return "爬"
		"oat","ex05","ex12","ex13","ex22","ex23","ex33","sky07","sky09","sky13":
			return "重"
	return "行"


static func breathe(c, at: Vector2, size: Vector2, activity: String, t: float, right: bool) -> void:
	var dir := 1 if right else -1
	var head := at+Vector2(dir*size.x*.32,-size.y*.74)
	match activity:
		"觅食","播种":
			var bite := at+Vector2(dir*size.x*.44,-2)
			for j in 3:
				var leaf := Vector2(dir*(j*4+1),-7+2*sin(6*t+j))
				c.draw_line(bite,bite+leaf,Color("347359"),3)
				c.draw_line(bite+leaf,bite+leaf*.63,Color("d6f462"),2)
		"理羽":
			var q := head+Vector2(-dir*(size.x*.7+t*5),8+t*10)
			c.draw_line(q-Vector2(3,3),q+Vector2(4,3),Color("eefdeb"),3)
			c.draw_line(q,q+Vector2(5,0),Color("9adcce"),2)
		"小憩":
			for i in 2:
				var a := fposmod(t*.7+i*.5,1)
				var q := head+Vector2(dir*(8+9*a),-24*a)
				c.draw_polyline(PackedVector2Array([q,q+Vector2(5,0),q+Vector2(0,5),q+Vector2(5,5)]),Color("ffffff",1-a),1.7)
		"蓄电":
			if fposmod(t,.6)<.32:
				var q := head+Vector2(7*dir,-7)
				c.draw_polyline(PackedVector2Array([q,q+Vector2(-3,5),q+Vector2(2,4),q+Vector2(-2,10)]),Color("fff68a"),2)
		"守望":
			c._glint(head+Vector2(4*dir,-6),3,Color("fff5ac"))
		"戏水","滑翔","拍水","潜游","潜伏":
			for j in 2:
				var a := fposmod(t*.86+j*.5,1)
				c.draw_set_transform(at,0,Vector2(1,.28))
				c.draw_arc(Vector2.ZERO,10+17*a,0,PI,24,Color("ccffff",1-a),2.5)
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
		"吐泡":
			for j in 3:
				var a := fposmod(t*.65+j/3.0,1.0)
				var p := head+Vector2(dir*(6+4*sin(a*PI)),-23*a)
				c.draw_arc(p,2+a*2,0,TAU,12,Color("aefff8",1-a),1.5)
				c.draw_rect(Rect2(p-Vector2.ONE*2,Vector2.ONE*2),Color("ffffff",1-a))
		"暖爪","晒背","引光":
			for j in 3:
				var a := fposmod(t*.7+j/3.0,1.0)
				var p := at+Vector2((j-1)*size.x*.5,-18*a-3)
				if activity!="暖爪": p.y -= size.y*.7
				c._glint(p,1+roundi(sin(a*PI)),Color("fff6a1",sin(a*PI)))
		"探砂","拱土","啄木","掘沙":
			var p := head if activity=="啄木" else at+Vector2(dir*size.x*.4,-2)
			for j in 4:
				var a := fposmod(t*1.7+j*.25,1.0)
				var q := p+Vector2(dir*(3+13*a),-sin(a*PI)*(7+j))
				c.draw_rect(Rect2(q.round(),Vector2(3,2)),Color("ffe5a1",1-a))
		"搬运","藏食","啄果":
			var p := head+Vector2(dir*5,6+4*sin(t*4))
			c.draw_circle(p,4,Color("6f472d"))
			c.draw_circle(p,3,Color("f2b958"))
			c.draw_line(p-Vector2(0,3),p+Vector2(dir*3,-6),Color("c5ea69"),2)
		"振翅","鸣唱","奏鸣":
			var axis := 0.0 if right else PI
			for j in 2:
				var a := fposmod(t*1.6+j*.5,1.0)
				c.draw_arc(head,8+12*a,axis-.55,axis+.55,9,Color("fff3cd",1-a),2)
		"辨向","探头":
			c._glint(head+Vector2(dir*(7+6*sin(t*4)),-6),2,Color("fffac2"))
		"结网":
			for j in 3:
				c.draw_arc(head,7+j*4,.2,PI-.2,8,Color("ebfcff",.6+.25*sin(t*3+j)),1)
		"喷泉","破冰":
			for j in 6:
				var a := fposmod(t*1.45+j*.17,1.0)
				var jet := head+Vector2((j-2.5)*a*7,-28*sin(a*PI)+a*10)
				c.draw_rect(Rect2(jet.round(),Vector2(3,5)),Color("dcffff",sin(a*PI)))
		"转圈":
			for j in 3:
				var angle := t*5+j*TAU/3
				var q := at+Vector2(22*cos(angle),7*sin(angle)-6)
				c.draw_line(q.round(),(q+Vector2(7*sin(angle),-3*cos(angle))).round(),Color("d8fff2"),2)

