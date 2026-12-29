extends Node2D
## 星潮旅装随 48 像素角色帧切换。饰物挂在肩线下，不盖脸和手，行走时两侧下摆交替抬起。
const PIGMENTS := {
	"n":Color("121937"), "d":Color("1b3868"), "b":Color("226e90"),
	"m":Color("39baba"), "a":Color("9cffee"), "g":Color("ed9e3e"),
	"y":Color("ffd973"), "w":Color("fffbd5"),
}
const FRONT := [
	"...nnnnn........nnnnn...",
	"..nyyaaannnnnnnnaaayyn..",
	".nygmmbaaygbbgyaabmmgyn.",
	"ngmbbbbdngywwygndbbbbmgn",
	"nygdddn..nywwyn..ndddgyn",
	".nyggn....nyyn....nggyn.",
	"..nnn......nn......nnn..",
]
const BACK := [
	"...nnnnnnnnnnnnnnnnnn...",
	"..nyyyaaaaaaaaaaaayyyn..",
	".ngmmmmbbbbbbbbbbbbbmgn.",
	"nybbbdddddgyygdddddbbbyn",
	"ngbdddddggyaayggdddddbgn",
	"nygnnddddynwwnyddddnngyn",
	".nn.ngbdddgaagdddbgn.nn.",
	"....ngmbdddyydddbmgn....",
	"....nydbbdayyadbbdyn....",
	"....ngbddddyyddddbgn....",
	"...ngmddaaayyaaaddmgn...",
	"...nyayyyggnnggyyyayn...",
	"...nggnnnnn..nnnnnggn...",
	"...nnn............nnn...",
]
const SIDE := [
	".nnnnnnnn.......",
	"nyaaayyggnn.....",
	"ngmbywwybaann...",
	".nybgyygbmmgn...",
	"..nngbbdddbmgn..",
	"....nnnndddbyn..",
	".......ndddagn..",
	"........ndbmygn.",
	"........ngbdbygn",
	"........nyammbgn",
	"........ngyyyayn",
	".........nnnnnnn",
]


func _draw() -> void:
	var frame: Vector2i = get_parent().frame_coords
	var pattern := FRONT if frame.y==0 else BACK if frame.y==3 else SIDE
	var moving := frame.x%2==1
	var top := 25 if moving else 26
	for y in pattern.size():
		var row: String = pattern[y]
		for x in row.length():
			var ch := row[x]
			if ch==".": continue
			var shift := int(y>=8 and moving and (frame.x==1)==(x<12))
			var px := x+12 if frame.y in [0,3] else x+20 if frame.y==1 else 27-x
			draw_rect(Rect2(px,top+y-shift,1,1),PIGMENTS[ch])
