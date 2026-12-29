extends RefCounted
## 野外与展馆按同一尺度取景。路线只由活动时钟驱动，不占用遭遇的随机数。
const THEMES := ["vent","reef","bloom","coil","seed","wind","frost","chime","tide","prism"]
const BUD_ELEMENTS := {"bud01":7,"bud02":2,"bud04":5,"bud06":0,"bud10":4,"bud12":8}

# 展馆取景的绕行中心。野生个体的镜头始终对准 Layout.NESTS 中的真实巢位。
const STROLL := {
	"sky01":Vector2(456,416),"sky02":Vector2(562,407),"sky03":Vector2(1321,310),
	"sky04":Vector2(502,548),"sky05":Vector2(1402,544),"sky06":Vector2(179,445),
	"sky07":Vector2(978,404),"sky08":Vector2(1088,407),"sky09":Vector2(154,548),
	"sky10":Vector2(1018,552),"sky11":Vector2(442,423),"sky12":Vector2(1192,398),
	"sky13":Vector2(476,578),"sky14":Vector2(1072,562),"sky15":Vector2(462,413),
	"sky16":Vector2(306,462),"sky17":Vector2(224,545),"sky18":Vector2(1022,558),
	"sky19":Vector2(808,427),"sky20":Vector2(920,560),
	"bud01":Vector2(1126,243),"bud02":Vector2(394,298),"bud04":Vector2(546,668),
	"bud06":Vector2(1272,256),"bud10":Vector2(1098,649),"bud12":Vector2(1162,370),
}


static func field_size(size: Vector2) -> Vector2:
	return (size*minf(40.0/size.y,53.0/size.x)).round()


static func element(id: String) -> int:
	if id in BUD_ELEMENTS: return BUD_ELEMENTS[id]
	return (int(id.right(2))-1)>>1


static func mode(id: String) -> String:
	match id:
		"sky02","sky04","sky06","sky14","sky19","bud02","bud04": return "hop"
		"sky03": return "swim"
		"sky01","sky08","sky11","sky12","sky15","sky20","bud01","bud12": return "fly"
		"sky07","sky09","sky13": return "heavy"
		"sky05","sky10","sky17","bud06","bud10": return "crawl"
	return "run"


static func route(id: String, clock: float) -> Vector2:
	var index := int(id.right(2))
	var t := clock*(.68+index%5*.076)+float(index)*2.4
	match mode(id):
		"hop":
			var beat := floorf(t)+smoothstep(.08,.65,fposmod(t,1.))
			return Vector2(32*sin(beat*.94),16*cos(beat*1.6))
		"swim": return Vector2(41*sin(t),13*sin(2*t))
		"fly": return Vector2(44*sin(t),18*cos(t)+6*sin(2*t))
		"heavy": return Vector2(27*cos(t*.82),13*sin(t*1.64))
		"crawl": return Vector2(23*sin(t*.83),9*cos(t*1.4))
		_: return Vector2(34*cos(t),18*sin(t*1.5))


static func lift(id: String,t: float,rest: bool) -> float:
	if rest: return roundf(1+sin(t*2))
	match mode(id):
		"fly": return roundf(7+4*sin(t*3.5))
		"hop":
			var index := int(id.right(2))
			var phase := fposmod(t*(.68+index%5*.076)+float(index)*2.4,1.)
			return roundf(8*sin(PI*smoothstep(.08,.65,phase)))
		"swim": return roundf(3+2*cos(4*t))
		"heavy","crawl": return 0
		_: return roundf(2*absf(sin(t*6)))
