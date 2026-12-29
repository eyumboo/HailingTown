extends RefCounted
## 仅接管沙海精灵的局部步态，碰撞、警戒、静观和稀有判定继续由 Wilderness 负责。
const THEMES := {
	"sun01":"vent","sun02":"seed","sun03":"tide","sun04":"prism","sun05":"seed",
	"sun06":"reef","sun07":"bloom","sun08":"frost","sun09":"wind","sun10":"coil",
	"sun11":"vent","sun12":"chime","sun13":"tide","sun14":"prism",
}


static func route(id: String, clock: float) -> Vector2:
	var index := int(id.right(2))
	var t := clock*(.78+.047*(index%5))+2.09*index
	match id:
		"sun01": return Vector2(36*cos(t),12*sin(2*t))
		"sun02","sun05": return Vector2(31*cos(.72*t),9*sin(t*1.44))
		"sun03","sun09","sun12": return Vector2(48*sin(t),19*cos(t)+5*sin(t*2.))
		"sun04","sun10":
			var beat := floorf(t)+smoothstep(.06,.71,fposmod(t,1.))
			return Vector2(39*cos(beat*1.3),18*sin(beat*1.7))
		"sun06","sun07": return Vector2(34*sin(t*.77),13*cos(1.54*t))
		"sun08": return Vector2(30*sin(t),16*sin(1.5*t))
		"sun11": return Vector2(19*sin(1.1*t),12*cos(t))
		"sun13": return Vector2(37*cos(.89*t),21*sin(.63*t))
		_: return Vector2(40*sin(t),16*cos(2*t))


static func rise(id: String, clock: float) -> float:
	match id:
		"sun03","sun09","sun12": return roundf(9+4*sin(3*clock))
		"sun04","sun10":
			var n := int(id.right(2))
			var f := fposmod(clock*(.78+.047*(n%5))+2.09*n,1.)
			return roundf(10*sin(PI*smoothstep(.06,.71,f)))
		"sun06","sun07": return roundf(2+sin(clock*3))
		"sun02","sun05": return 0.
		_: return roundf(absf(1.5*sin(5*clock)))
