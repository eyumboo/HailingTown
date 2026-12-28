extends RefCounted
## 每族沿自己的栖息路线活动。半径、在外活动秒数、停留秒数、停留动作。
const RHYTHM := {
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


static func breathe(c, at: Vector2, size: Vector2, activity: String, t: float, right: bool) -> void:
	var dir := 1 if right else -1
	var head := at+Vector2(dir*size.x*.32,-size.y*.74)
	match activity:
		"觅食":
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
		"戏水","滑翔","拍水","潜游":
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
		"探砂","拱土","啄木":
			var p := head if activity=="啄木" else at+Vector2(dir*size.x*.4,-2)
			for j in 4:
				var a := fposmod(t*1.7+j*.25,1.0)
				var q := p+Vector2(dir*(3+13*a),-sin(a*PI)*(7+j))
				c.draw_rect(Rect2(q.round(),Vector2(3,2)),Color("ffe5a1",1-a))
		"搬运","藏食":
			var p := head+Vector2(dir*5,6+4*sin(t*4))
			c.draw_circle(p,4,Color("6f472d"))
			c.draw_circle(p,3,Color("f2b958"))
			c.draw_line(p-Vector2(0,3),p+Vector2(dir*3,-6),Color("c5ea69"),2)
		"振翅","鸣唱":
			var axis := 0.0 if right else PI
			for j in 2:
				var a := fposmod(t*1.6+j*.5,1.0)
				c.draw_arc(head,8+12*a,axis-.55,axis+.55,9,Color("fff3cd",1-a),2)
		"辨向","探头":
			c._glint(head+Vector2(dir*(7+6*sin(t*4)),-6),2,Color("fffac2"))
		"结网":
			for j in 3:
				c.draw_arc(head,7+j*4,.2,PI-.2,8,Color("ebfcff",.6+.25*sin(t*3+j)),1)

