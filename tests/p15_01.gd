extends SceneTree
## 深海远征素材验收。读取实际导入的纹理，不实例化主场景或接触旅程存档。
const PATH := "res://art/abyss/"
const SCREEN := Vector2i(1280,720)
var checks := 0
var errors := 0


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	push_error("P15_01 "+label)


func _read(key: String) -> Image:
	var path := PATH+key+".png"
	var texture := load(path) as Texture2D if ResourceLoader.exists(path) else null
	_check(texture != null, key+" 纹理可加载")
	if not texture: return null
	var image := texture.get_image()
	_check(image != null and not image.is_empty(), key+" 图像可读")
	if not image or image.is_empty(): return null
	if image.is_compressed() and image.decompress() != OK:
		_check(false, key+" 解压")
		return null
	_check(image.get_size() == Vector2i(texture.get_size()), key+" 纹理原尺寸")
	return image


func _mean(image: Image, area: Rect2i) -> Color:
	var total := Color(0,0,0,0)
	var count := 0
	for y in range(area.position.y,area.end.y,4):
		for x in range(area.position.x,area.end.x,4):
			total += image.get_pixel(x,y)
			count += 1
	return total/float(count)


func _background(key: String) -> void:
	var art := _read(key)
	if not art: return
	_check(art.get_size() == SCREEN, key+" 全屏 1280 × 720")
	if art.get_size() != SCREEN: return
	_check(art.detect_alpha() == Image.ALPHA_NONE, key+" 全幅不透明")
	if key == "route":
		var light := _mean(art,Rect2i(48,35,330,116))
		var deep := _mean(art,Rect2i(945,507,322,194))
		_check(light.get_luminance() > deep.get_luminance()+0.14, "左上透光、右下暗渊")
		_check(light.b > light.r and deep.b > deep.r, "深浅海水色")
	else:
		# 脚底 (298,464) 对应暖色钢板，水纹中心 (1035,433) 对应海水。
		# 首版码头偏低，旧导入缓存会使脚下取到蓝色背墙。
		var water := _mean(art,Rect2i(924,416,210,37))
		var dock := _mean(art,Rect2i(212,438,168,35))
		_check(water.b > water.r and water.g > water.r, "鲸身下方为海水")
		_check(dock.r > dock.b and dock.r > water.r+.25, "我方在钢板上方，请确认 hall.png 已重新导入")


func _silhouette(image: Image) -> void:
	# 在原分辨率检查四边和主体占幅，忽略透明通道内极浅的量化误差。
	var dim := image.get_size()
	var lo := dim
	var hi := -Vector2i.ONE
	var solid := 0
	for y in dim.y:
		for x in dim.x:
			var alpha := image.get_pixel(x,y).a8
			if alpha < 16: continue
			lo.x = mini(lo.x,x)
			lo.y = mini(lo.y,y)
			hi.x = maxi(hi.x,x)
			hi.y = maxi(hi.y,y)
			if alpha >= 200: solid += 1
	var gap := dim-hi-Vector2i.ONE
	_check(mini(lo.x,gap.x) >= 2, "吻部和尾鳍留边")
	_check(mini(lo.y,gap.y) >= 2, "背部和胸鳍留边")
	var extent := Vector2(hi-lo+Vector2i.ONE)/Vector2(dim)
	_check(extent.x > .82 and extent.y > .68, "立绘占幅")
	var coverage := float(solid)/dim.x/dim.y
	_check(coverage > .21 and coverage < .68, "主体和透明区面积")
	print("whale ",dim," region=", Rect2i(lo,hi-lo+Vector2i.ONE)," coverage=",snappedf(coverage,.001))


func _amber(image: Image, area: Rect2i) -> int:
	var count := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var pixel := image.get_pixel(x,y)
			if pixel.a8 > 190 and pixel.r8 > 212 and pixel.g8 > 91 and pixel.b8 < 113:
				count += 1
	return count


func _whale() -> void:
	var image := _read("whale")
	if not image: return
	var dim := image.get_size()
	_check(dim.x >= 1024 and dim.y >= 512, "战斗立绘分辨率")
	_check(image.detect_alpha()!=Image.ALPHA_NONE,"战斗立绘透明")
	_silhouette(image)
	# 眼、喉褶与轴心的位置同时核对朝向和战斗部位定位。
	_check(dim == Vector2i(1774,887), "战斗头像和部位共用坐标系")
	if dim != Vector2i(1774,887): return
	var face := image.get_region(Rect2i(52,0,530,530))
	_check(_amber(face,Rect2i(330,206,47,48))>90,"左侧头像取到金色鲸眼")
	_check(_amber(image,Rect2i(753,325,50,50))>420,"W 涡轮轴心为金色")
	var body := _mean(image,Rect2i(1134,452,38,37))
	var throat := _mean(image,Rect2i(301,333,42,42))
	_check(body.a > .9 and body.b > body.r, "Q 蓝色本体")
	_check(throat.a > .9 and throat.get_luminance() > .6, "E 浅色鸣囊")
	_check(_mean(image,Rect2i(114,673,32,32)).a>.88,"远侧胸鳍")
	_check(_mean(image,Rect2i(858,773,32,32)).a>.88,"近侧胸鳍")
	_check(_mean(image,Rect2i(1640,147,32,32)).a>.88,"右侧尾鳍")
	_check(_mean(image,Rect2i(1060,668,570,180)).a<.01,"喷流水柱留给动画")


func _arrival() -> void:
	var intro := _read("arrival")
	if not intro: return
	_check(intro.get_size()==Vector2i(1672,941),"出场原画构图")
	if intro.get_size()!=Vector2i(1672,941): return
	_check(_amber(intro,Rect2i(424,247,40,44))>50,"原画上的鲸眼")
	_check(_amber(intro,Rect2i(722,349,49,49))>230,"原画上的轮心")


func _initialize() -> void:
	_arrival()
	_whale()
	_background("hall")
	_background("route")
	print("P15_01 checks=%d errors=%d"%[checks,errors])
	quit(1 if errors else 0)
