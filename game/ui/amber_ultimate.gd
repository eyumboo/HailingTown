extends RefCounted
## 琥珀沙海。弹道只读本次战报，快进、回放、镜像和简化模式都使用同一进度。
const Ink := preload("../art/ultimate/ink.gd")
const Atlas := preload("../art/tidal/atlas.gd")
const Forms := preload("../core/forms.gd")
const Ultimate := preload("../battle/ultimate.gd")
const Tactics := preload("../battle/tactics.gd")
const Fx := preload("../battle/fx.gd")
const PALETTE := {
	"sun01":[Color("561837"), Color("e45226"), Color("ffa826"), Color("fff3a0")],
	"sun02":[Color("213354"), Color("ad6534"), Color("ffbc57"), Color("ffefd3")],
	"sun03":[Color("231544"), Color("6144a3"), Color("8edeef"), Color("efe1ff")],
	"sun04":[Color("252246"), Color("9a5c47"), Color("ffc673"), Color("dcfcff")],
	"sun05":[Color("302344"), Color("b34e31"), Color("f99b40"), Color("ffedbf")],
	"sun06":[Color("0f3157"), Color("117aad"), Color("36e6d0"), Color("ecffbb")],
	"sun07":[Color("15374a"), Color("148a71"), Color("8eea85"), Color("ffefc9")],
	"sun08":[Color("182650"), Color("406aae"), Color("9adfff"), Color("fff8dd")],
	"sun09":[Color("112847"), Color("3877a7"), Color("5ce5d5"), Color("fff3ac")],
	"sun10":[Color("341948"), Color("8745b5"), Color("ffd446"), Color("fffae1")],
	"sun11":[Color("571933"), Color("b32a38"), Color("ff7b24"), Color("fff88d")],
	"sun12":[Color("142857"), Color("4177c3"), Color("ffd35c"), Color("fffce2")],
	"sun13":[Color("160e30"), Color("66359c"), Color("da84ff"), Color("ffd38c")],
	"sun14":[Color("192140"), Color("9b486a"), Color("ffd260"), Color("ffffdc")],
	"sun15":[Color("092750"), Color("1e6095"), Color("48d5ee"), Color("fff4bc")],
	"sun16":[Color("47213c"), Color("cb443a"), Color("ff9a36"), Color("fffdb4")],
	"sun17":[Color("312964"), Color("9070de"), Color("86ffeb"), Color("fff4bc")],
	"sun18":[Color("171a47"), Color("6a46ca"), Color("f6c147"), Color("d7ffff")],
	"sun19":[Color("251643"), Color("ad478d"), Color("ffb561"), Color("fff4db")],
	"sun20":[Color("192a5c"), Color("b06223"), Color("ffbf32"), Color("fff3af")],
}


static func _family(id: String) -> String:
	if id.length()==7 and id.right(2) in ["_0","_1","_2"]: return id.left(5)
	return id


static func available(id: String) -> bool:
	return PALETTE.has(_family(id))


static func _event(c: Control, key: String) -> Dictionary:
	var runner: Variant = c.get("runner")
	if runner != null and runner.event.get("family","")==key and runner.event.get("ultimate",false):
		return runner.event
	return Ultimate.DATA[key]


static func signature(c: Control, id: String, e: Dictionary, t: float, src: Vector2, dst: Vector2) -> void:
	var end := .70 if e.get("ko",false) else .79
	if not available(id) or t<=0. or t>=end or (t>=Fx.HIT and e.damage==0): return
	var age := Ink.phase(Fx.HIT,end,t)
	var fade := smoothstep(0.,.11,t)*(1.-smoothstep(.15,1.,age))
	Cast.new(c,_family(id),src,dst,1.,fade,e.get("side",0)).draw(smoothstep(.06,Fx.HIT,t),age,t,e)


static func paint(c: Control, id: String, p: float, side: int, source: Vector2, target: Vector2, small:=false) -> void:
	var key := _family(id)
	if p<=0. or p>=.98 or not PALETTE.has(key): return
	var tones: Array = PALETTE[key]
	var sign_x := 1. if side==0 else -1.
	var ward := key=="sun07"
	var dst := source if ward else target
	if not small:
		var shade := Ink.pulse(0.,.08,.18,p)+Ink.pulse(.49,.61,.76,p)
		if shade>.005: c.draw_rect(Ink.SKY,Color(tones[0],shade*.48))
	var charge := smoothstep(0.,.07,p)*(1.-smoothstep(.49,.62,p))
	if charge>.01:
		for j in (7 if small else 16):
			var r := fposmod(p*3.6+j*.311,1.)
			var delta := Vector2.from_angle(sign_x*(j*2.4+r*.95))
			var at := source+delta*lerpf(190.,28.,r)
			Ink.spike(c,at,at+delta*(16.+26.*r),8.,Color(tones[2],charge*sin(PI*r)))
			Ink.gleam(c,at,9.,Color(tones[3],charge*sin(PI*r)),delta.angle())
		Ink.orbit(c,source,Vector2(124,35),Color(tones[2],charge*.9),5.,p*8.,4.6,-.26*sign_x)
	if p<.50: return
	var age := Ink.phase(.64,.98,p)
	var fade := smoothstep(.50,.55,p)*(1.-smoothstep(.34,1.,age))
	if fade<.005: return
	var cast := Cast.new(c,key,source,dst,1.2 if small else 1.72,fade,side)
	cast.draw(smoothstep(.512,.64,p),age,p,_event(c,key))
	var flash := Ink.pulse(.59,.64,.85,p)
	Ink.glow(c,dst,134. if small else 192.,Color(tones[2],flash*.62))
	if p<.64: return
	if not ward:
		Ink.rays(c,dst,9 if small else 17,18.+age*92.,98.+age*127.,8.,Color(tones[3],flash*.85),sign_x*age,.80)
	for j in (1 if small else 3):
		Ink.orbit(c,dst+Vector2.DOWN*60.,Vector2(90,26)*(1.+age*1.46+j*.22),Color(tones[2+j%2],fade*.8),4.-j,age*6.+j,5.9)


## 青金石天幕、日晷与鎏金题签。只有此段切换全屏变换，结束始终复原。
static func cutin(c: Control, id: String, p: float, side: int) -> void:
	var key := _family(id)
	if p<=.08 or p>=.58 or not PALETTE.has(key): return
	var t := Ink.phase(.08,.58,p)
	var base := Transform2D.IDENTITY if side==0 else Transform2D(Vector2.LEFT,Vector2.DOWN,Vector2(1280,0))
	var tones: Array = PALETTE[key]
	var ink: Color = tones[0]
	var mid: Color = tones[1]
	var hot: Color = tones[2]
	var lit: Color = tones[3]
	var enter := smoothstep(0.,.10,t)
	var leave := smoothstep(.88,1.,t)
	var a := enter*(1.-leave)
	var center := Vector2(354.-146.*(1.-enter)+92.*leave,354.+13.*cos(TAU*t))
	var stamp := Vector2(954.+147.*(1.-enter),345.)
	c.draw_set_transform_matrix(base)
	Ink.grad(c,Color(ink,a),Color(mid,a))
	Ink.rays(c,center,32,207.,1000.,57.,Color(hot,.19*a),t*.35,.89)
	Ink.orbit(c,center,Vector2.ONE*269.,Color(lit,.8*a),4.)
	Ink.orbit(c,center,Vector2.ONE*311.,Color(hot,.8*a),8.,t*2.,5.5)
	for j in 48:
		var v := Vector2.from_angle(TAU*j/48.-t*.49)
		Ink.spike(c,center+v*310.,center+v*(260. if j%4==0 else 285.),15. if j%4==0 else 5.,Color(lit,.88*a))
	Ink.glitter(c,center,Vector2(410,330),t,Color(lit,a),24)
	var back := Cast.new(c,key,center-Vector2(202,0),center,3.6+sin(t*PI),a*.91,0)
	var event := _event(c,key)
	back.draw(1.,t*.61,t,event)
	var stage := Forms.count_for(key)-1
	if key in Forms.AWAKEN: stage = clampi(event.get("form_stage",stage),0,stage)
	var rare: bool = event.get("rare",false)
	var tex := Atlas.texture(key,stage,rare)
	if tex and tex.region.has_area():
		var eye := Atlas.eye(key,stage,rare)
		var mirror := Atlas.left(key,stage,rare)
		if mirror: eye.x = 1.-eye.x
		var pull := 1.-smoothstep(.025,.235,t)
		var size := tex.region.size
		size *= (522.+32.*sin(PI*t)+412.*pull)/maxf(size.x,size.y)
		var at := center-(eye-Vector2(.5,.5))*size*pull
		var tilt := -.057*sin(t*TAU)
		Ink.echo(c,tex,at+Vector2(-16,18),size.x*1.03,tilt,mirror,Color(ink,.84*a))
		Ink.echo(c,tex,at+Vector2(-4,5),size.x*1.015,tilt,mirror,Color(lit,a))
		Ink.echo(c,tex,at,size.x,tilt,mirror,Color(Color.WHITE,a))
	Ink.orbit(c,center+Vector2(0,228),Vector2(329,62),Color(hot,a),6.,.05,2.95,-.092)
	if t>=.065 and t<.945:
		var x := Vector2(320,-24)
		var y := Vector2(0,108)
		Ink.quad(c,stamp-x-y,stamp+x-y,stamp+x+y,stamp-x+y,ink)
		for s: int in [-1,1]:
			c.draw_line(stamp-x+y*s,stamp+x+y*s,hot,7.)
			c.draw_line(stamp-x+y*s*.94,stamp+x+y*s*.94,lit,2.)
			Ink.gleam(c,stamp+x*(s*.94),15.,lit,-.076)
		Ink.title(c,base,Ultimate.DATA[key].name,stamp,110,t-.065,Ink.PAPER,mid,ink,0,-.076,.12)
		Ink.credit(c,base,Forms.title(key,stage),stamp+Vector2(9,157),lit,-.076)
	if t>.85:
		for s: int in [-1,1]:
			var y := 360.+s*(463.-457.*Ink.pulse(.85,.946,1.,t))
			var left := Vector2(-20,y+57.)
			var right := Vector2(1300,y-57.)
			Ink.quad(c,left,right,right+Vector2(0,s*540),left+Vector2(0,s*540),ink)
			c.draw_line(left,right,lit,6.)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


class Cast:
	var c: Control
	var key: String
	var src: Vector2
	var dst: Vector2
	var f: Vector2
	var up: Vector2
	var at: Vector2
	var k: float
	var dark: Color
	var mid: Color
	var hot: Color
	var lit: Color
	var q: float
	var age: float
	var t: float

	func _init(canvas: Control, id: String, source: Vector2, target: Vector2, scale: float, alpha: float, side: int) -> void:
		c = canvas
		key = id
		k = scale
		var line := target-source
		f = line.normalized() if line.length_squared()>1. else (Vector2.RIGHT if side==0 else Vector2.LEFT)
		up = f.orthogonal()*(-1. if f.x<0. else 1.)
		src = source+f*minf(92.,line.length()*.18)
		dst = target
		var tones: Array = PALETTE[id]
		dark = Color(tones[0],alpha)
		mid = Color(tones[1],alpha)
		hot = Color(tones[2],alpha)
		lit = Color(tones[3],alpha)


	func _lens(p: Vector2, tip: Vector2, w: float, color: Color) -> void:
		var n := (tip-p).normalized().orthogonal()*w*k
		var center := p.lerp(tip,.43)
		Ink.quad(c,p,center+n,tip,center-n,color)
		Ink.tri(c,p,center+n*.54,tip,lit)


	func _orb(p: Vector2, r: float) -> void:
		c.draw_circle(p,(r+2.)*k,dark)
		c.draw_circle(p,r*k,mid)
		Ink.orbit(c,p,Vector2.ONE*r*k,hot,2.3*k)
		Ink.orbit(c,p,Vector2.ONE*r*.75*k,lit,2.*k,3.64,1.27)
		Ink.gleam(c,p+Vector2(.45,-.61)*k*r,r*.47*k,lit)


	func _stream(a: Vector2, b: Vector2, height: float, w: float) -> void:
		var bend := up*height*k
		var path := Ink.bezier(a,a.lerp(b,.32)+bend,a.lerp(b,.7)+bend,b,0.,1.,18)
		Ink.stroke(c,path,w*k,mid)
		Ink.stroke(c,path,w*k*.55,hot)
		Ink.stroke(c,path,w*k*.18,lit)


	func _dir(angle: float) -> Vector2:
		return f*cos(angle)+up*sin(angle)


	func draw(flight: float, after: float, time: float, event: Dictionary) -> void:
		q = flight
		age = after
		t = time
		at = src.lerp(dst,q)
		var hits: int = event.get("hits",1)
		match key:
			"sun01": _frill()
			"sun02": _carapace()
			"sun03": _silk()
			"sun04": _hooves(hits)
			"sun05": _horn()
			"sun06": _pitcher()
			"sun07": _lotus()
			"sun08": _brew()
			"sun09": _feathers(hits)
			"sun10": _discharge()
			"sun11": _fuse(hits)
			"sun12": _mirrors(hits)
			"sun13": _pounce()
			"sun14": _fan(event.get("cue",""))
			"sun15": _anchor()
			"sun16": _scissors()
			"sun17": _dream()
			"sun18": _planets(event.get("cue",""))
			"sun19": _hourglass()
			"sun20": _citadel()


	# 日冕鳞褶由背后逐层张开，弧甲在碰撞后沿下弧弹回。
	func _frill() -> void:
		var r := (23.+18.*q+29.*age)*k
		for i in 14:
			var v := _dir(i*TAU/14.+t*2.2)
			var tip := at+v*r*(1.86 if i%2==0 else 1.38)
			_lens(at+v*r*.31,tip,10.+4.*q,mid if i%2 else hot)
		c.draw_circle(at,r,mid)
		Ink.orbit(c,at,Vector2.ONE*r,lit,3.*k)
		Ink.rays(c,at,7,r*.25,r*.79,5.*k,hot,-t*4.)
		Ink.gleam(c,at,r*.59,lit,t)


	func _carapace() -> void:
		var p := at.lerp(src,smoothstep(0.,.78,age))+up*(sin(PI*q)-sin(PI*age))*41.*k
		for j in 5:
			var a := t*10.+j*TAU/5.
			Ink.orbit(c,p,Vector2(40,40)*k,mid,16.*k,a,1.06)
			Ink.orbit(c,p,Vector2(46,46)*k,hot,4.*k,a,1.06)
			_lens(p+_dir(a)*13.*k,p+_dir(a)*32.*k,6.,lit)
		Ink.orbit(c,p,Vector2.ONE*56.*k,lit,4.*k,t*15.,3.1)
		Ink.gleam(c,p,18.*k,hot,t)


	func _silk() -> void:
		for j in 5:
			var delta := up*(j-2)*22.*k
			var end := at+delta*(1.-age*.64)
			var path := Ink.bezier(src-delta*.4,src.lerp(at,.4)+delta*2.,at-delta-f*65.*k,end)
			c.draw_polyline(path,hot,2.*k)
			var p := path[int((.5+.5*q)*(path.size()-1))]
			Ink.spike(c,p,p+up*21.*k,12.*k,mid)
			_orb(p,6.)
		for j in 3:
			Ink.orbit(c,at,Vector2(58.-26.*age,18.)*k,lit,2.4*k,t*3.+j,5.5,j*PI/3.)


	func _hooves(hits: int) -> void:
		for j in hits:
			var p := src.lerp(dst,clampf(q*hits-j,0.,1.)*(j+1.)/hits)
			var s := 1 if j%2==0 else -1
			p += up*s*(22.+11.*sin(t*17.+j))*k
			if j>q*hits: continue
			Ink.spike(c,p,p-f*k*91.,8.*k,hot)
			for h: int in [-1,1]:
				var toe := p+up*h*7.*k
				_lens(toe-f*k*17.,toe+(f*22.+up*h*4.)*k,6.,mid)
			Ink.gleam(c,p,18.*k,lit,t*5.)


	func _horn() -> void:
		var apex := at+(up*(.27+age)+f)*k*62.
		_lens(at-f*42.*k,apex,26.,mid)
		for j in 5:
			var p := at-f*(13.*j+8.)*k-up*(24.+5.*j)*k
			_lens(p,p+up*(51.+23.*sin(j+t*9.))*k,10.,hot if j%2 else mid)
		for j in 8:
			var v := _dir(.14+2.85*j/7.)
			_lens(at+v*(29.+56.*age)*k,at+v*(44.+78.*age)*k,5.,hot)


	func _pitcher() -> void:
		_stream(src,at,35.,15.)
		var p := at.lerp(src,smoothstep(0.,.94,age))-up*(sin(PI*age)*46.*k)
		_stream(at,p,-18.,9.)
		_orb(p,27.)
		Ink.orbit(c,p+up*25.*k,Vector2(23,6)*k,lit,3.*k)
		for j in 7:
			var v := _dir(j*TAU/7.+t*6.)
			_orb(p+v*44.*k,3.+j%3)


	func _lotus() -> void:
		var p := at-up*16.*k
		for j in 2:
			var sign_j := 1. if j==0 else -1.
			for i in 8:
				var v := _dir(TAU*i/8.+sign_j*t*2.)
				var tip := p+(v*(72.-j*21.)+up*(j*12.+age*23.))*k
				_lens(p,tip,15.-j*5.,mid if j==0 else hot)
		Ink.orbit(c,p-up*21.*k,Vector2(84,19)*k,hot,3.*k)
		Ink.gleam(c,p,29.*k,lit,t)


	func _brew() -> void:
		var r := (28.+8.*q)*(1.-smoothstep(0.,.45,age))
		if r>.5: _orb(at,r)
		for j in 12:
			var v := _dir(j*TAU/12.+t*.81)
			var p := at+v*(17.+j%3*9.+age*78.)*k+up*k*age*21.
			_orb(p,4.+4.*(j%3))
			if j%2==0: Ink.rays(c,p,6,0.,(6.+14.*age)*k,3.4*k,lit,t*4.)


	func _feathers(hits: int) -> void:
		for j in hits:
			var spread := j-(hits-1.)*.5
			var p := at.lerp(src,smoothstep(.08,.88,age))
			p += up*spread*(16.+46.*sin(PI*(q+age)*.94))*k
			var v := (f*(1.-2.*smoothstep(0.,.18,age))+up*(.17+.4*spread)).normalized()
			var end := p+v*41.*k
			_lens(p-v*45.*k,end,11.,mid)
			Ink.spike(c,end,end-v.orthogonal()*19.*k-v*8.*k,9.*k,hot)
			for i in 3:
				var a := p-v*11.*i*k
				Ink.spike(c,a,a-(v*15.+v.orthogonal()*12.)*k,6.*k,hot)


	func _discharge() -> void:
		var p := at+up*62.*k*sin(PI*q)
		for s: int in [-1,1]:
			var node := p+up*s*(33.+47.*age)*k
			_orb(node,13.)
			var path := PackedVector2Array([src])
			for j in range(1,9):
				path.append(src.lerp(node,j/9.)+up*sin(j*2.46+t*38.)*19.*k)
			path.append(node)
			c.draw_polyline(path,mid,9.*k)
			c.draw_polyline(path,lit,3.*k)
		_orb(p,23.)
		Ink.rays(c,p,9,11.*k,(29.+76.*age)*k,6.*k,hot,t*3.)


	func _fuse(hits: int) -> void:
		c.draw_line(src-up*25.*k,at-up*25.*k,hot,4.*k)
		for j in hits:
			var p := src.lerp(dst,(j+1.)/hits)
			var fire := clampf(q*hits-j-.62+age*1.8,0.,1.)
			if fire<=0.: continue
			_orb(p,19.)
			_orb(p+up*20.*k,11.)
			Ink.rays(c,p,7,4.*k,(18.+57.*fire)*k,13.*k,hot,t+j)
			Ink.spike(c,p,p+up*(42.+58.*fire)*k,24.*k,lit)


	func _mirrors(hits: int) -> void:
		for j in hits:
			var s := 1 if j==0 else -1
			var p := src+up*s*(37.+19.*sin(t*9.))*k
			for i in 4:
				_lens(p+f*i*9.*k,p+(up*s*(55.-7.*i)+f*(20.*i-32.))*k,8.,hot)
			_stream(p,at,-25.*s,16.)
			Ink.gleam(c,at+up*s*age*36.*k,32.*k,lit,t*s)


	func _pounce() -> void:
		var p := at+up*57.*k*sin(q*PI)
		for s: int in [-1,1]:
			Ink.spike(c,p+f*s*21.*k,p+(f*s*41.+up*59.)*k,32.*k,mid)
		_lens(p-f*41.*k,p+f*41.*k,15.,hot)
		Ink.spike(c,p+up*10.*k,p-up*12.*k,7.*k,dark)
		for j in 3:
			var tip := at+f*(j*17.+5.)*k-up*(16.+55.*age)*k
			Ink.spike(c,tip,tip+(-f*53.+up*87.)*k,11.*k,lit if j==1 else hot)


	func _fan(cue: String) -> void:
		var colors := [Color("ffcf4b",hot.a), Color("5ddaff",hot.a), Color("ff664b",hot.a)]
		var chosen := 2 if cue.begins_with("红") else (1 if cue.begins_with("蓝") else 0)
		for j in 3:
			var v := _dir((j-1)*(.37+.5*sin(q*PI)))
			var base := at-f*39.*k
			var end := base+v*(111. if j==chosen else 83.)*k
			_lens(base,end,17.,colors[j])
			Ink.gleam(c,end,17.*k if j==chosen else 8.*k,lit,t*5.)
		_orb(at-f*39.*k,10.)


	func _anchor() -> void:
		var p := at+up*65.*k*sin(q*PI)
		for j in 14:
			var r := j/14.
			var link := src.lerp(p,r)-up*(sin(r*PI)*28.*k*(1.-age))
			Ink.orbit(c,link,Vector2(13,7)*k,lit if j%2 else hot,3.*k,0.,TAU,f.angle()+j%2*.6)
		Ink.orbit(c,p+up*36.*k,Vector2.ONE*14.*k,hot,6.*k)
		c.draw_line(p+up*25.*k,p-up*35.*k,lit,10.*k)
		for s: int in [-1,1]:
			var tip := p+f*s*49.*k
			_stream(p-up*35.*k,tip,-16.,19.)
			_lens(tip-up*21.*k,tip+up*19.*k,12.,hot)


	func _scissors() -> void:
		var hinge := at-f*k*45.
		for s: int in [-1,1]:
			var v := _dir(s*(.73-.94*q+.36*age))
			Ink.orbit(c,hinge-v*24.*k,Vector2.ONE*14.*k,hot,5.*k)
			_lens(hinge,hinge+v*102.*k,9.,mid)
		_orb(hinge,6.)
		var wick := at+up*(12.+69.*age)*k
		_lens(wick,wick+up*(28.+7.*sin(t*21.))*k,9.,hot)
		Ink.gleam(c,at,21.*k,lit,t*4.)


	func _dream() -> void:
		for s: int in [-1,1]:
			var p := at+up*s*(18.+32.*sin(q*PI))*k+f*s*24.*k
			_orb(p,29.+s*4.)
			Ink.orbit(c,p,Vector2(45,11)*k,hot,2.*k,t*4.,4.8,s*.5)
			for j in 7:
				Ink.gleam(c,p+_dir(t*3.+j*2.4)*(6.+j*2.+58.*age)*k,(5.+j%3)*k,lit,t)


	func _planets(cue: String) -> void:
		var radius := (45.+age*38.)*k
		Ink.orbit(c,at,Vector2.ONE*radius,hot,2.1*k)
		for j in 5:
			var p := at+_dir(TAU*j/5.+t*5.)*radius
			var next := at+_dir(TAU*(j+2)/5.+t*5.)*radius
			var active := cue.begins_with("星曜·"+Tactics.ORBITS[j])
			c.draw_line(p,next,lit,1.8*k)
			_lens(p,p+_dir(TAU*j/5.+t*5.+1.)*k*(49. if active else 33.),8.,hot)
			_orb(p,15. if active else 8.)
		Ink.gleam(c,at,24.*k,lit,-t*5.)


	func _hourglass() -> void:
		for s: int in [-1,1]:
			var r := q if s>0 else clampf(q*1.16-.16,0.,1.)
			var p := src.lerp(dst,r).lerp(src,smoothstep(.04,.94,age))
			p += up*s*(13.+39.*sin((q+age)*PI))*k
			_stream(src,p,s*39.,10.)
			for i in 9:
				var v := _dir(i*2.4-s*t*6.)
				Ink.gleam(c,p+v*k*(8.+i*3.),6.*k,lit)
			for j: int in [-1,1]:
				_lens(p,p+(f*34.+up*j*31.)*k,10.,hot if s>0 else mid)
			Ink.gleam(c,p,21.*k,lit,t)


	func _citadel() -> void:
		var radius := (28.+38.*q-21.*age)*k
		var center := at-up*23.*k
		for j in 12:
			var v := _dir(TAU*j/12.+t*1.25)
			var p := center+(f*v.dot(f)+up*v.dot(up)*.42)*radius
			var tip := p+up*(26.+(31. if j%3==0 else 0.)+18.*age)*k
			c.draw_line(p,tip,mid,15.*k)
			c.draw_line(p,tip,hot,8.*k)
			_lens(tip-up*10.*k,tip+up*17.*k,10.,lit if j%3==0 else hot)
		Ink.orbit(c,center,Vector2(radius,radius*.42),lit,3.*k,0.,TAU,f.angle())
		Ink.gleam(c,at,33.*k,lit,t)
