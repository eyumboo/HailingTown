extends RefCounted
## 六张透明原图。按不透明轮廓定位，左右 3 px、上下 4 px 余量。

const FOILS := [
	preload("res://art/duel/folio1.png"),
	preload("res://art/duel/folio2.png"),
	preload("res://art/duel/folio3.png"),
	preload("res://art/duel/folio4.png"),
	preload("res://art/duel/folio5.png"),
	preload("res://art/duel/folio6.png"),
]
const CUTS := [
	[0,Rect2(22, 49, 374, 320)],
	[0,Rect2(420, 49, 413, 311)],
	[0,Rect2(855, 13, 391, 375)],
	[0,Rect2(6, 427, 406, 361)],
	[0,Rect2(405, 424, 420, 367)],
	[0,Rect2(845, 442, 405, 346)],
	[0,Rect2(5, 866, 407, 297)],
	[0,Rect2(414, 847, 411, 373)],
	[0,Rect2(841, 864, 408, 355)],
	[1,Rect2(17, 58, 381, 313)],
	[1,Rect2(448, 50, 347, 332)],
	[1,Rect2(841, 23, 392, 358)],
	[1,Rect2(30, 432, 374, 361)],
	[1,Rect2(418, 440, 407, 330)],
	[1,Rect2(840, 465, 402, 310)],
	[1,Rect2(13, 842, 386, 352)],
	[1,Rect2(448, 824, 334, 391)],
	[1,Rect2(804, 832, 439, 369)],
	[2,Rect2(2, 22, 411, 375)],
	[2,Rect2(421, 96, 405, 288)],
	[2,Rect2(869, 15, 365, 387)],
	[2,Rect2(26, 446, 353, 361)],
	[2,Rect2(422, 432, 411, 374)],
	[2,Rect2(861, 425, 383, 386)],
	[2,Rect2(7, 846, 381, 376)],
	[2,Rect2(426, 838, 383, 394)],
	[2,Rect2(840, 848, 411, 376)],
	[3,Rect2(43, 19, 349, 371)],
	[3,Rect2(417, 68, 407, 302)],
	[3,Rect2(849, 63, 396, 301)],
	[3,Rect2(11, 459, 395, 325)],
	[3,Rect2(425, 436, 408, 344)],
	[3,Rect2(849, 486, 398, 304)],
	[3,Rect2(7, 893, 398, 303)],
	[3,Rect2(424, 872, 400, 328)],
	[3,Rect2(869, 847, 377, 361)],
	[4,Rect2(15, 41, 414, 380)],
	[4,Rect2(504, 6, 354, 417)],
	[4,Rect2(902, 124, 410, 293)],
	[4,Rect2(1333, 22, 438, 385)],
	[4,Rect2(12, 514, 422, 330)],
	[4,Rect2(448, 463, 425, 404)],
	[4,Rect2(886, 499, 447, 341)],
	[4,Rect2(1351, 466, 417, 399)],
	[5,Rect2(45, 52, 419, 425)],
	[5,Rect2(528, 29, 461, 466)],
	[5,Rect2(1074, 26, 432, 458)],
	[5,Rect2(14, 538, 457, 443)],
	[5,Rect2(492, 551, 518, 420)],
	[5,Rect2(1050, 528, 476, 449)],
]


static func get_art(id: String) -> AtlasTexture:
	var i := int(id.substr(2))-1
	if i < 0 or i >= CUTS.size() or id != "ex%02d" % (i+1): return null
	var cut := AtlasTexture.new()
	cut.atlas = FOILS[CUTS[i][0]]
	cut.region = CUTS[i][1]
	cut.filter_clip = true
	return cut
