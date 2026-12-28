extends SceneTree
## Godot --headless --path game --script ../tests/wave2_01.gd
## 追加 -- --preview 可在 .tools/runtime-01/ 输出调试用深底对照，按图板顺序每页 15 只。

const Roster := preload("res://art/duel/roster.gd")
const FIRST := [10, 11, 18, 44, 45]
const CELL := 360
const DEBUG_DIR := "res://../.tools/runtime-01/"
# 归一化取样坐标与预期透明度。覆盖浅色毛发、悬浮配件、角色内部的留白和朝向。
const ALPHA_SAMPLES := {
	"ex03": [[0.3121, 0.6711, 1], [0.5248, 0.2471, 0]], # 汽鸣鲀
	"ex06": [[0.4162, 0.3343, 0], [0.332, 0.071, 1]], # 汐弦鹦螺
	"ex12": [[0.65, 0.6409, 1], [0.7214, 0.2142, 0], [0.065, 0.85, 1]], # 苗圃貘
	"ex13": [[0.2818, 0.7423, 0]], # 根笼鳄
	"ex15": [[0.6831, 0.5472, 1], [0.5355, 0.6869, 1], [0.8726, 0.5416, 1]], # 绵梦睡鼠
	"ex17": [[0.2388, 0.458, 1], [0.8403, 0.673, 0]], # 疾电跳鼠
	"ex19": [[0.7439, 0.23, 0], [0.4785, 0.1957, 1]], # 雷闩招潮蟹
	"ex20": [[0.8113, 0.1989, 1], [0.11, 0.909, 1]], # 磁吻食蚁兽
	"ex21": [[0.7374, 0.2859, 0], [0.108, 0.28, 1]], # 霜矢射水鱼
	"ex22": [[0.3234, 0.2883, 1], [0.3859, 0.4206, 1]], # 冰心雏企鹅
	"ex24": [[0.3119, 0.5458, 0]], # 寒梭蛛
	"ex27": [[0.7832, 0.0936, 1], [0.3175, 0.295, 1], [0.4336, 0.4582, 1], [0.6993, 0.8, 1]], # 托风伞蝠
	"ex28": [[0.5015, 0.6888, 1], [0.7137, 0.5149, 0]], # 拼羽琴鸟
	"ex29": [[0.8303, 0.4971, 1], [0.81, 0.191, 1]], # 回岚貂
	"ex35": [[0.4534, 0.9269, 1], [0.6438, 0.9269, 1]], # 阵塔蚁后
	"ex36": [[0.249, 0.8757, 1]], # 分虹翠鸟
	"ex41": [[0.5277, 0.1478, 0], [0.4344, 0.208, 1]], # 剪影狸
	"ex43": [[0.7663, 0.1529, 0], [0.1335, 0.4706, 1]], # 引灯笼鱼
	"ex47": [[0.172, 0.232, 1], [0.2336, 0.3429, 0]], # 环轨龙猫
	"ex49": [[0.3537, 0.3258, 0], [0.5, 0.247, 1]], # 穿隙蜂鸟
}

var errors := 0


func _check(ok: bool, msg: String) -> void:
	if not ok:
		push_error(msg)
		errors += 1


func _initialize() -> void:
	var ids: Array[String] = []
	for i in range(1, 51):
		ids.append("ex%02d" % i)
	var start := Time.get_ticks_usec()
	var textures: Array[AtlasTexture] = []
	for id in ids:
		textures.append(Roster.texture(id) as AtlasTexture)
	var first := Time.get_ticks_usec() - start
	start = Time.get_ticks_usec()
	for idx in ids.size():
		_check(textures[idx] == Roster.texture(ids[idx]), ids[idx] + " 重复取图")
	print("50 textures: first %.2f ms, cached %.2f ms" % [first / 1000.0, (Time.get_ticks_usec() - start) / 1000.0])
	var cases := load("res://art/duel/cases.gd")
	for bad in ["", "ex", "ex00", "ex51", "ex1", "ex001", "EX01", "ex-1", "ex1a", "reef"]:
		_check(cases.get_art(bad) == null, "不应接受 " + bad)
	var entries: Array = load("res://battle/showcase.gd").entries()
	_check(entries.size() == ids.size(), "验收厅条目数量")
	for idx in entries.size():
		var row: Dictionary = entries[idx]
		_check(row.id == ids[idx] and row.texture == textures[idx], ids[idx] + " 展厅编号或贴图不符")
		_check(row.featured == (idx + 1 not in FIRST), ids[idx] + " 批次不符")
	var preview := "--preview" in OS.get_cmdline_user_args()
	var page: Image
	var count := 0
	var samples := 0
	for idx in ids.size():
		var id := ids[idx]
		var t := textures[idx]
		_check(t != null and t.atlas != null, id + " 图集不可用")
		if not t or not t.atlas:
			continue
		var old := idx + 1 in FIRST
		var batch := "wave1" if old else "wave2"
		_check(t.atlas.resource_path == "res://art/duel/%s/%s.png" % [batch, id], id + " 贴图路径")
		_check(t.filter_clip and Rect2(Vector2.ZERO, t.atlas.get_size()).encloses(t.region), id + " 取区越界")
		_check(t.get_width() >= 260 and t.get_height() >= 260, id + " 尺寸")
		var image := t.atlas.get_image()
		_check(image != null and image.has_mipmaps(), id + " 缺少 mipmaps")
		if not image:
			continue
		image.clear_mipmaps()
		_check(image.detect_alpha() != Image.ALPHA_NONE, id + " 缺少透明通道")
		if old:
			continue
		var box := image.get_used_rect()
		_check(Rect2i(Vector2i.ZERO, image.get_size()).encloses(box.grow(1)), id + " 四边留空")
		_check(box.size.x > image.get_width() * 0.92 and box.size.y > image.get_height() * 0.92, id + " 有效轮廓")
		for item in ALPHA_SAMPLES.get(id, []):
			var point := Vector2i(Vector2(item[0], item[1]) * Vector2(image.get_size()))
			var alpha := image.get_pixelv(point).a
			_check(absf(alpha - item[2]) <= 0.1, "%s 取样 %s 透明度 %.2f" % [id, str(point), alpha])
			samples += 1
		if preview:
			var pos := count % 15
			if pos == 0:
				page = Image.create_empty(3 * CELL, 5 * CELL, false, Image.FORMAT_RGBA8)
				page.fill(Color("244553"))
			var size := Vector2i(t.get_size() * (CELL - 10) / maxf(t.get_width(), t.get_height()))
			image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
			var origin := Vector2i(pos % 3, floori(pos / 3.0)) * CELL
			page.blend_rect(image, Rect2i(Vector2i.ZERO, size), origin + (Vector2i.ONE * CELL - size) / 2)
			if pos == 14:
				var path := ProjectSettings.globalize_path(DEBUG_DIR + "proof_%d.png" % ceili((count + 1) / 15.0)).simplify_path()
				_check(page.save_png(path) == OK, "无法保存调试预览")
		count += 1
	_check(count == 45, "续稿数量")
	print("Wave2 art: %d new, 5 existing, %d alpha samples, %d errors" % [count, samples, errors])
	quit(1 if errors else 0)
