extends RefCounted
## 保持系统光标和尖端热区，窗口失去焦点时由操作系统接管。
const PALETTE := {
	"#":"082637", "W":"ffffed", "C":"bcfff2", "G":"56ebcf", "M":"11b2ab", "T":"057087",
	"Y":"ffbd41", "O":"ffea83", "B":"e28a41", "R":"de582e"
}
const SHAPE := [
	"#",
	"##",
	"#W#",
	"#WW##",
	"#WCC##",
	"#WCCCC##",
	"#WCGGGCC##",
	"#WCGGGGCCC##",
	"#WCGGMGGGCCC##",
	"#WCGGMMMGGCCCC##",
	"#WCGGMMMMMGGGCCC##",
	"#WCGGMMMMMMMGMMTT#",
	"#WCGGMTT##########",
	"#WCGMT#B##",
	"#WCMT#..#B#..###",
	"#WMT#....#B##YRY#",
	"#WT#......##YOWOG#",
	"#T#......#YWWOOOY#",
	"##.......#WOYOYYYG#",
	"#........#WOYYYYYG#",
	"........#OYYYYYYYG#",
	".......#OWWWOOOOOOG#",
	".......#GGGGGGGGGGR#",
	"........####ORY####",
	"............###",
]
var texture: ImageTexture
var pixel := 0


static func pixels(scale_px := 2) -> Image:
	var image := Image.create(23,28,false, Image.FORMAT_RGBA8)
	for y in SHAPE.size():
		var row:String=SHAPE[y]
		for x in row.length():
			if row[x]==".": continue
			image.set_pixel(x+2,y+2,Color("051e3c70"))
			image.set_pixel(x+1,y+1,Color(PALETTE[row[x]]))
	image.resize(23*scale_px,28*scale_px, Image.INTERPOLATE_NEAREST)
	return image


func fit_window(window:Window) -> void:
	if DisplayServer.get_name()=="headless": return
	var scale_px:=clampi(roundi(minf(window.size.x/640.0,window.size.y/360.0)),2,4)
	if pixel==scale_px: return
	pixel=scale_px
	texture=ImageTexture.create_from_image(pixels(pixel))
	for kind in [Input.CURSOR_ARROW,Input.CURSOR_POINTING_HAND]:
		Input.set_custom_mouse_cursor(texture,kind,Vector2(pixel,pixel))


func release() -> void:
	if not texture: return
	for kind in [Input.CURSOR_ARROW,Input.CURSOR_POINTING_HAND]:
		Input.set_custom_mouse_cursor(null,kind)
	texture=null
	pixel=0
