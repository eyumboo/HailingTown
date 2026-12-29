extends RefCounted
## 各家族的活跃水位、性情、珍稀异象。涨潮不替换正在追踪的个体。
const PLAN := {
	"bay01":[0,"好奇","vent"], "bay02":[2,"好奇","reef"],
	"bay03":[1,"胆小","bloom"], "bay04":[2,"护巢","coil"],
	"bay05":[0,"护巢","seed"], "bay06":[1,"胆小","wind"],
	"bay07":[2,"好奇","frost"], "bay08":[1,"好奇","chime"],
	"bay09":[2,"胆小","tide"], "bay10":[0,"护巢","prism"],
	"bud03":[1,"好奇","chime"], "bud05":[0,"胆小","bloom"],
	"bud07":[2,"护巢","coil"], "bud08":[2,"好奇","prism"],
	"bud09":[1,"好奇","reef"], "bud11":[0,"护巢","frost"],
}


static func field_size(size: Vector2) -> Vector2:
	return (size*minf(40.0/size.y,53.0/size.x)).round()


static func behavior(id: String, level: int) -> String:
	return PLAN[id][1] if PLAN[id][0]==level else "悠闲"


static func route(id: String, time: float, active: bool) -> Vector2:
	var t := time*(1.03 if active else .73)
	var r := 1.19 if active else .82
	match id:
		"bud03": return r*Vector2(28*cos(t*.67),12*sin(t*1.34))
		"bud05": return r*Vector2(23*sin(t*.59),10*cos(t*1.18))
		"bud07": return r*Vector2(22*sin(2*t),23*cos(t))
		"bud08": return r*Vector2(16*cos(t*.9),11*sin(t*.9))
		"bud09": return r*Vector2(33*sin(t*.88),8*sin(t*2.64))
		"bud11": return r*Vector2(25*sin(t*.69),9*sin(t*1.38))
		"bay01": return r*Vector2(35*sin(t),17*cos(2*t))
		"bay02": return r*Vector2(42*sin(t),7*sin(3*t))
		"bay03":
			var step := floorf(t/.78)+smoothstep(.13,.55,fmod(t,.78))
			return r*Vector2(35*sin(step*PI/3),14*cos(step*PI/3))
		"bay04": return r*Vector2(33*sin(t*.7),20*sin(t*.7)+7*cos(t*1.4))
		"bay05": return r*Vector2(35*sin(.48*t),12*cos(.96*t))
		"bay06": return r*Vector2(28*sin(t*1.3),23*cos(t*1.3))
		"bay07": return r*Vector2(46*sin(t*.8),8*sin(t*1.6))
		"bay08": return r*Vector2(18*cos(.68*t),15*sin(.68*t))
		"bay09": return r*Vector2(39*sin(t*.72),-13*sin(t*.72)+6*sin(2.16*t))
		_: return r*Vector2(31*cos(.79*t),15*sin(1.58*t))


static func lift(id: String, t: float, resting: bool) -> float:
	if resting: return roundf(.8+.8*sin(2*t))
	match id:
		"bay01","bay03": return roundf(6.0*maxf(0,sin(7*t)))
		"bay02","bay04","bay07","bay09": return roundf(4.0+3*sin(3*t))
		"bay06": return roundf(4*absf(sin(5*t)))
		_: return 0


static func draw(c: Node2D, id: String, p: Vector2, t: float, active: bool, aware: bool) -> void:
	if active or aware:
		var tint := Color("fff096") if aware else Color("c0fffb")
		var pulse := fposmod(.87*t,1.0)
		c.draw_set_transform(p,0,Vector2(1,.32))
		c.draw_circle(Vector2.ZERO,17+14*pulse,Color(tint,.95-.86*pulse),false,2.4)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if active and id in ["bay02","bay07","bay09","bud08","bud09","bud11"]:
		for i in 3:
			var u := fposmod(t*.66+i*.37,1.0)
			var q := p+Vector2(-24+6*sin(t+i),-4-29*u)
			c.draw_circle(q,2+1.5*u,Color("bcfffc",.9-u*.85),false,1.4)
	elif active and id in ["bay01","bay04","bay08"]:
		var q := p+Vector2(14+7*cos(t*3),-22+11*sin(t*3))
		c._glint(q,2,Color("ffe584"))
