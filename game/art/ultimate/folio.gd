extends RefCounted
## 每个终形都有一条独立动作谱。编号 1–50 对应展厅，51–56 对应本地六族。
const Ultimate := preload("res://battle/ultimate.gd")
const Local := preload("res://art/evolution/local.gd")
const Showcase := preload("res://battle/showcase.gd")
const ORIGINAL := ["reed","crag","lamp","oat","ray","spark"]
enum Scene { 放射, 潮月, 琉璃, 极光, 林荫, 闪电, 墨岭, 机芯, 帷幕, 漩涡, 断层, 星云, 纹章 }
enum Type { 斜锋, 弧章, 对开, 双列, 横卷, 花窗, 方印, 破墨, 竖轴 }
enum Act { 冲撞, 游弋, 飞掠, 轮转, 点头, 俯冲, 横劈, 弹跳, 沉肩, 跃起 }
# 场景、题字、暗/中/亮/高光、目光中心、身法、位移、节拍、关节组。
# 单个关节 = 轴心 xy、远端 xy、摆幅（度）、受力半径。位置均为裁切后原图百分比。
const SCORE := {
	1:[Scene.帷幕,Type.弧章,Color("42122c"),Color("922739"),Color("f36823"),Color("ffe17f"),Vector2(37,28),Act.点头,Vector2(23,27),1.3,[[57,64,83,36,-23,29],[40,36,19,18,10,22],[59,41,50,53,18,16]]],
	2:[Scene.放射,Type.斜锋,Color("310d31"),Color("bc1c48"),Color("ff6437"),Color("fff17d"),Vector2(43,55),Act.跃起,Vector2(75,79),2.1,[[67,43,88,20,23,27],[41,61,24,90,-19,24],[79,49,91,62,19,19]]],
	3:[Scene.机芯,Type.花窗,Color("38212a"),Color("a7371d"),Color("f59729"),Color("fff1c4"),Vector2(44,51),Act.游弋,Vector2(41,63),1.6,[[80,49,94,40,-23,21],[54,34,31,16,-11,28],[52,61,65,82,8,24]]],
	4:[Scene.琉璃,Type.双列,Color("401839"),Color("b91b3c"),Color("f98621"),Color("fff296"),Vector2(39,18),Act.飞掠,Vector2(59,61),3.6,[[49,38,83,22,24,29],[32,37,12,19,-23,20],[63,62,86,87,21,23]]],
	5:[Scene.放射,Type.方印,Color("1f1424"),Color("891f26"),Color("ff6c18"),Color("ffdc62"),Vector2(36,46),Act.冲撞,Vector2(71,46),1.7,[[29,52,14,60,-21,21],[40,64,29,93,26,24],[51,37,70,14,21,31]]],
	6:[Scene.星云,Type.花窗,Color("142650"),Color("118794"),Color("66f9d8"),Color("fff0d2"),Vector2(40,60),Act.游弋,Vector2(68,42),1.9,[[48,43,74,16,12,28],[43,71,29,93,-28,23],[56,73,79,78,24,23]]],
	7:[Scene.潮月,Type.斜锋,Color("13294f"),Color("016d98"),Color("43d8ed"),Color("fce087"),Vector2(48,33),Act.跃起,Vector2(112,112),2.7,[[42,45,20,22,-19,21],[56,44,84,35,27,26],[46,71,64,90,23,23]]],
	8:[Scene.帷幕,Type.对开,Color("41173c"),Color("6a2e90"),Color("ff7451"),Color("fff7ac"),Vector2(42,61),Act.弹跳,Vector2(26,45),2.2,[[18,48,36,17,27,22],[80,47,66,19,-27,22],[49,64,50,85,19,21]]],
	9:[Scene.漩涡,Type.竖轴,Color("0c1136"),Color("123480"),Color("13d7e1"),Color("d8ffef"),Vector2(32,78),Act.俯冲,Vector2(53,59),1.7,[[68,18,88,39,-29,28],[54,58,32,34,-25,32],[49,71,23,86,17,23]]],
	10:[Scene.闪电,Type.横卷,Color("121845"),Color("14516c"),Color("ff5b26"),Color("ffd06c"),Vector2(31,27),Act.横劈,Vector2(86,28),3.0,[[36,57,17,76,-32,30],[39,41,23,52,27,18],[75,55,83,24,17,29]]],
	11:[Scene.墨岭,Type.破墨,Color("2b1228"),Color("b81e31"),Color("f44927"),Color("ffce6c"),Vector2(26,42),Act.俯冲,Vector2(75,81),2.8,[[55,48,82,26,22,26],[53,57,78,71,-17,29],[39,45,18,49,-15,20]]],
	12:[Scene.林荫,Type.花窗,Color("103f3c"),Color("258d69"),Color("9aef7a"),Color("fff4a2"),Vector2(38,46),Act.点头,Vector2(36,41),1.3,[[32,49,13,47,-18,20],[54,34,56,10,12,26],[51,68,41,92,15,18]]],
	13:[Scene.林荫,Type.方印,Color("1c2432"),Color("215c3e"),Color("92cb44"),Color("ffbf55"),Vector2(44,30),Act.沉肩,Vector2(37,46),1.8,[[53,45,20,24,15,27],[45,50,19,53,-19,23],[69,54,87,80,21,23]]],
	14:[Scene.纹章,Type.横卷,Color("24312b"),Color("647732"),Color("efab4a"),Color("fffcaf"),Vector2(44,22),Act.弹跳,Vector2(34,57),2.3,[[55,71,80,45,18,29],[41,24,25,8,-17,19],[43,24,69,15,23,20]]],
	15:[Scene.星云,Type.弧章,Color("331852"),Color("6a3e91"),Color("fea6bc"),Color("fff4c6"),Vector2(70,52),Act.游弋,Vector2(45,35),1.6,[[31,65,26,33,26,28],[39,44,57,14,-15,26],[71,71,88,55,-9,20]]],
	16:[Scene.闪电,Type.对开,Color("0b1f54"),Color("1c51b3"),Color("fbac27"),Color("fffabb"),Vector2(16,87),Act.飞掠,Vector2(68,61),2.9,[[57,41,74,22,26,29],[19,54,27,19,21,27],[38,75,72,59,-22,26]]],
	17:[Scene.放射,Type.横卷,Color("232041"),Color("164165"),Color("f7632d"),Color("ffea55"),Vector2(22,41),Act.弹跳,Vector2(81,103),3.9,[[51,57,78,82,27,27],[37,47,66,20,-19,22],[38,53,24,78,-22,22]]],
	19:[Scene.机芯,Type.对开,Color("0a244b"),Color("00638b"),Color("23dde6"),Color("ffda61"),Vector2(39,38),Act.沉肩,Vector2(53,38),2.1,[[55,23,75,16,16,25],[52,32,73,36,-16,22],[46,65,77,79,12,21]]],
	20:[Scene.机芯,Type.斜锋,Color("261737"),Color("862340"),Color("e82d4b"),Color("82f8ff"),Vector2(47,24),Act.横劈,Vector2(66,55),2.3,[[22,37,16,72,21,26],[66,49,88,32,-15,24],[57,47,46,57,22,19]]],
	21:[Scene.极光,Type.斜锋,Color("171548"),Color("363999"),Color("71e2ff"),Color("fff6bb"),Vector2(43,38),Act.俯冲,Vector2(71,50),1.7,[[44,44,20,31,13,20],[57,47,80,32,-22,26],[61,61,77,84,23,22]]],
	22:[Scene.琉璃,Type.弧章,Color("123865"),Color("215c9b"),Color("51edec"),Color("fff5ef"),Vector2(50,24),Act.弹跳,Vector2(23,62),1.9,[[28,48,13,31,-21,19],[69,48,84,25,20,22],[50,34,50,16,12,23]]],
	23:[Scene.极光,Type.对开,Color("111944"),Color("256aaf"),Color("90eeff"),Color("fff0b8"),Vector2(50,39),Act.沉肩,Vector2(22,39),1.0,[[31,37,25,65,-19,30],[69,37,75,65,19,30],[50,38,49,20,6,24]]],
	24:[Scene.琉璃,Type.竖轴,Color("221345"),Color("5739ae"),Color("9b85ff"),Color("bdfaff"),Vector2(50,34),Act.点头,Vector2(26,46),2.5,[[33,32,19,58,-27,19],[64,34,81,55,27,19],[52,44,49,86,-9,26]]],
	25:[Scene.极光,Type.破墨,Color("212355"),Color("3866b2"),Color("aadeff"),Color("e9f5ff"),Vector2(36,43),Act.轮转,Vector2(67,46),3.4,[[63,31,76,12,21,21],[67,56,79,61,21,21],[30,56,28,70,-13,20]]],
	26:[Scene.墨岭,Type.斜锋,Color("0a2735"),Color("12674d"),Color("72f691"),Color("fde694"),Vector2(38,34),Act.横劈,Vector2(78,42),2.6,[[65,43,83,23,22,27],[16,42,8,61,-29,21],[59,67,84,88,-12,23]]],
	27:[Scene.潮月,Type.花窗,Color("102d54"),Color("157f93"),Color("4becbc"),Color("ffe67d"),Vector2(44,41),Act.飞掠,Vector2(34,77),2.9,[[26,45,13,24,-25,24],[70,45,85,24,25,25],[55,67,67,87,-22,21]]],
	28:[Scene.琉璃,Type.方印,Color("0d3148"),Color("008073"),Color("6beec8"),Color("ffc656"),Vector2(54,45),Act.飞掠,Vector2(56,57),1.7,[[41,53,18,28,-24,27],[63,52,89,31,24,27],[59,43,77,17,-21,17]]],
	29:[Scene.漩涡,Type.双列,Color("121537"),Color("1b4c85"),Color("70cdff"),Color("ffda6c"),Vector2(73,44),Act.跃起,Vector2(71,92),2.2,[[31,58,41,26,-26,27],[58,34,73,29,22,21],[63,68,84,77,-19,23]]],
	30:[Scene.机芯,Type.横卷,Color("102438"),Color("22675b"),Color("a2f7cf"),Color("f9bf52"),Vector2(39,67),Act.俯冲,Vector2(97,71),3.4,[[41,62,26,34,27,28],[52,71,84,79,-19,24],[78,40,61,16,26,26]]],
	31:[Scene.断层,Type.破墨,Color("241333"),Color("8c3d33"),Color("ff9536"),Color("ffe6a3"),Vector2(42,30),Act.跃起,Vector2(83,95),2.0,[[70,64,89,30,21,29],[36,45,13,44,-12,20],[46,56,48,71,-22,15]]],
	32:[Scene.断层,Type.双列,Color("2f1d36"),Color("734464"),Color("ed9552"),Color("ffeaba"),Vector2(33,72),Act.沉肩,Vector2(62,67),1.2,[[49,62,27,29,17,29],[57,51,72,15,19,29],[41,74,19,59,-16,26]]],
	33:[Scene.漩涡,Type.方印,Color("441a24"),Color("a84829"),Color("f97c29"),Color("ffd85e"),Vector2(40,57),Act.轮转,Vector2(78,66),2.6,[[39,61,35,79,14,14],[68,58,82,33,-14,22],[39,62,55,76,-12,15]]],
	34:[Scene.断层,Type.横卷,Color("391c34"),Color("b2382e"),Color("f69933"),Color("ffe094"),Vector2(50,21),Act.跃起,Vector2(36,78),2.3,[[23,55,17,78,-26,27],[68,53,56,78,28,22],[47,38,31,22,12,25]]],
	35:[Scene.纹章,Type.双列,Color("32164c"),Color("723465"),Color("fb9930"),Color("ffef9c"),Vector2(25,25),Act.点头,Vector2(62,37),1.8,[[39,39,69,22,-26,26],[29,33,18,13,18,24],[66,57,87,38,13,25]]],
	36:[Scene.琉璃,Type.斜锋,Color("121c55"),Color("3c68b0"),Color("76f4ff"),Color("ffed87"),Vector2(31,62),Act.俯冲,Vector2(79,63),3.3,[[48,43,75,21,26,29],[34,42,28,14,21,25],[36,56,16,79,-15,22]]],
	37:[Scene.纹章,Type.花窗,Color("3f1d2a"),Color("aa3926"),Color("ffac1a"),Color("fff4ae"),Vector2(44,38),Act.沉肩,Vector2(23,44),1.1,[[36,49,15,39,-21,25],[58,44,71,30,21,24],[73,70,88,64,26,21]]],
	38:[Scene.星云,Type.竖轴,Color("132044"),Color("137a8f"),Color("7bffd9"),Color("ffe28a"),Vector2(33,27),Act.游弋,Vector2(59,47),1.2,[[39,31,10,49,-14,18],[59,68,28,91,22,31],[59,29,86,46,20,28]]],
	39:[Scene.机芯,Type.双列,Color("092b44"),Color("127567"),Color("a3efc3"),Color("ffdd74"),Vector2(45,55),Act.飞掠,Vector2(61,73),2.4,[[44,46,32,24,-20,19],[58,43,73,21,21,19],[64,51,84,65,24,24]]],
	40:[Scene.星云,Type.横卷,Color("151136"),Color("435098"),Color("cc9cfa"),Color("ffe799"),Vector2(33,27),Act.游弋,Vector2(39,81),1.4,[[60,71,83,78,22,28],[43,50,35,69,-22,22],[35,41,24,17,22,23]]],
	41:[Scene.墨岭,Type.竖轴,Color("20112f"),Color("8e1551"),Color("ee2b54"),Color("f6b9c8"),Vector2(30,77),Act.冲撞,Vector2(65,37),2.4,[[74,39,41,24,-22,34],[29,76,12,89,-21,15],[66,72,85,82,17,21]]],
	42:[Scene.帷幕,Type.双列,Color("110b2d"),Color("451575"),Color("ac42ca"),Color("ffcc62"),Vector2(50,32),Act.飞掠,Vector2(14,58),1.5,[[41,46,15,52,-23,28],[59,46,85,52,23,28],[52,29,69,10,22,18]]],
	43:[Scene.潮月,Type.竖轴,Color("060e21"),Color("15305a"),Color("2fe4a8"),Color("fff0ab"),Vector2(58,39),Act.横劈,Vector2(44,58),1.4,[[35,12,19,43,22,25],[49,56,28,73,-16,23],[76,35,91,21,17,20]]],
	46:[Scene.放射,Type.对开,Color("27152b"),Color("b31c2a"),Color("f87825"),Color("fff2c4"),Vector2(18,56),Act.俯冲,Vector2(89,82),3.9,[[30,53,18,76,-23,24],[36,43,60,14,29,28],[59,54,77,62,-22,24]]],
	47:[Scene.星云,Type.方印,Color("321e58"),Color("765499"),Color("fda481"),Color("fff8da"),Vector2(64,27),Act.轮转,Vector2(38,46),1.7,[[49,59,42,48,24,18],[52,59,63,48,-26,19],[47,78,15,70,23,28]]],
	48:[Scene.机芯,Type.竖轴,Color("171932"),Color("514680"),Color("6bd6ff"),Color("ffd072"),Vector2(42,22),Act.游弋,Vector2(22,53),1.2,[[54,38,88,23,-16,23],[49,64,33,85,19,24],[50,51,76,56,23,21]]],
	49:[Scene.墨岭,Type.横卷,Color("172438"),Color("224963"),Color("d72b42"),Color("f6f8df"),Vector2(41,42),Act.飞掠,Vector2(72,64),4.2,[[57,47,77,24,28,28],[58,55,78,73,-22,22],[46,44,16,41,-12,21]]],
	50:[Scene.纹章,Type.弧章,Color("552040"),Color("b24a2c"),Color("ffba36"),Color("fffbc2"),Vector2(46,27),Act.弹跳,Vector2(16,74),2.7,[[38,44,15,46,-17,27],[62,44,86,44,17,27],[55,71,70,90,-11,19]]],
	51:[Scene.墨岭,Type.双列,Color("132c47"),Color("287d81"),Color("5cdbbd"),Color("fff3c4"),Vector2(20,41),Act.飞掠,Vector2(63,88),2.1,[]],
	52:[Scene.断层,Type.对开,Color("241b38"),Color("9d3b2e"),Color("f59949"),Color("9ae8ff"),Vector2(48,49),Act.沉肩,Vector2(53,64),1.4,[]],
	53:[Scene.帷幕,Type.竖轴,Color("37142e"),Color("b54c32"),Color("ffa129"),Color("fff393"),Vector2(15,31),Act.游弋,Vector2(28,41),1.1,[[49,52,88,33,12,35],[25,47,14,30,18,24],[63,79,94,66,11,17]]],
	54:[Scene.林荫,Type.破墨,Color("243531"),Color("667736"),Color("cabe43"),Color("fff298"),Vector2(30,72),Act.点头,Vector2(28,38),1.2,[[36,47,42,16,-17,24],[34,48,16,28,17,21],[72,51,91,64,19,23]]],
	55:[Scene.潮月,Type.横卷,Color("101d50"),Color("1b82c2"),Color("77ffe6"),Color("fbbafd"),Vector2(28,83),Act.游弋,Vector2(47,56),1.6,[]],
	56:[Scene.闪电,Type.方印,Color("1d164b"),Color("6530ba"),Color("5afdf8"),Color("ffe368"),Vector2(11,63),Act.弹跳,Vector2(62,97),3.5,[[62,32,80,27,24,27],[65,68,88,64,-17,25],[38,42,56,15,-26,22]]],
	# 腹地 89–100 取图集眼点，各族的镜头、节奏和关节独立。
	89:[Scene.机芯,Type.弧章,Color("191f56"),Color("2c66af"),Color("43e7da"),Color("ffe083"),Vector2.ZERO,Act.飞掠,Vector2(74,48),3.0,[[62,54,79,10,-26,25],[42,65,18,82,24,18],[55,65,88,75,21,18]]],
	90:[Scene.林荫,Type.双列,Color("420e3c"),Color("aa2457"),Color("ff5179"),Color("ffe197"),Vector2.ZERO,Act.弹跳,Vector2(90,125),2.6,[[56,73,84,67,24,27],[34,32,45,9,-25,19],[37,63,19,77,15,16]]],
	91:[Scene.星云,Type.花窗,Color("181643"),Color("4a49ae"),Color("37ddd4"),Color("ffd976"),Vector2.ZERO,Act.游弋,Vector2(82,52),1.8,[[55,47,74,7,-25,20],[58,58,73,94,25,26],[74,49,95,47,19,26]]],
	92:[Scene.墨岭,Type.斜锋,Color("092e3e"),Color("087f85"),Color("b1e978"),Color("f6ffb7"),Vector2.ZERO,Act.跃起,Vector2(148,92),3.8,[[65,65,86,77,-28,26],[31,43,13,14,20,18],[55,73,25,86,13,19]]],
	93:[Scene.帷幕,Type.破墨,Color("202745"),Color("45633c"),Color("a8d859"),Color("f7ffde"),Vector2.ZERO,Act.沉肩,Vector2(45,45),2.1,[[40,49,18,66,-26,20],[51,57,65,86,23,20],[39,49,50,14,15,28]]],
	94:[Scene.放射,Type.方印,Color("421027"),Color("b43325"),Color("ff802e"),Color("fff1aa"),Vector2.ZERO,Act.冲撞,Vector2(82,33),3.8,[[34,68,19,82,23,21],[64,42,88,15,20,28],[59,71,79,88,-15,25]]],
	95:[Scene.闪电,Type.横卷,Color("0d1b44"),Color("1556bb"),Color("4acffa"),Color("fff7a1"),Vector2.ZERO,Act.俯冲,Vector2(126,77),2.6,[[60,48,90,23,29,24],[54,54,45,81,-20,23],[39,41,20,23,15,19]]],
	96:[Scene.潮月,Type.竖轴,Color("122e3c"),Color("367596"),Color("8aedd0"),Color("fffbdc"),Vector2.ZERO,Act.游弋,Vector2(45,67),1.6,[[52,42,71,9,-16,32],[44,49,21,88,18,27],[62,47,84,82,-22,23]]],
	97:[Scene.琉璃,Type.对开,Color("161950"),Color("3e68bc"),Color("73e6ed"),Color("ffe6ff"),Vector2.ZERO,Act.飞掠,Vector2(99,55),2.4,[[49,54,69,16,-30,31],[46,54,32,18,25,26],[51,62,78,83,23,23]]],
	98:[Scene.断层,Type.方印,Color("342318"),Color("9d5f38"),Color("fac75f"),Color("fff1cc"),Vector2.ZERO,Act.轮转,Vector2(61,32),3.3,[[53,59,76,24,-24,31],[55,49,22,37,23,24],[58,65,79,87,16,25]]],
	99:[Scene.极光,Type.花窗,Color("152555"),Color("3872b5"),Color("84edfa"),Color("f5ffff"),Vector2.ZERO,Act.点头,Vector2(35,44),1.7,[[52,55,69,13,18,29],[48,52,20,20,-22,30],[53,66,72,84,24,23]]],
	100:[Scene.漩涡,Type.破墨,Color("21123e"),Color("634098"),Color("c781ff"),Color("f8dbff"),Vector2.ZERO,Act.飞掠,Vector2(76,85),3.1,[[43,44,20,19,-18,29],[51,42,78,12,18,32],[54,53,75,82,28,31]]],
	101:[Scene.放射,Type.方印,Color("39151d"),Color("b74023"),Color("ff9c26"),Color("fffeaa"),Vector2.ZERO,Act.冲撞,Vector2(86,38),2.3,[[52,38,64,13,15,28],[35,66,18,81,-20,25],[69,66,89,80,21,25]]],
	102:[Scene.断层,Type.弧章,Color("291627"),Color("985936"),Color("f8b467"),Color("fff2ba"),Vector2.ZERO,Act.轮转,Vector2(68,56),2.0,[[52,38,64,13,15,28],[35,66,18,81,-20,25],[69,66,89,80,21,25]]],
	103:[Scene.帷幕,Type.横卷,Color("221334"),Color("624599"),Color("dd9df4"),Color("cdfaf8"),Vector2.ZERO,Act.飞掠,Vector2(49,75),2.9,[[36,47,17,14,26,27],[60,46,86,15,-23,26],[58,65,84,81,12,27]]],
	104:[Scene.琉璃,Type.斜锋,Color("173a50"),Color("388b9c"),Color("9dfaea"),Color("fff6cb"),Vector2.ZERO,Act.跃起,Vector2(102,82),1.8,[[52,38,64,13,15,28],[35,66,18,81,-20,25],[69,66,89,80,21,25]]],
	105:[Scene.断层,Type.方印,Color("291924"),Color("854627"),Color("e6983e"),Color("ffe3ae"),Vector2.ZERO,Act.沉肩,Vector2(95,35),2.1,[[52,38,64,13,15,28],[35,66,18,81,-20,25],[69,66,89,80,21,25]]],
	106:[Scene.漩涡,Type.双列,Color("0a2947"),Color("136098"),Color("3cdec3"),Color("c7ffda"),Vector2.ZERO,Act.游弋,Vector2(68,52),2.0,[[54,51,85,58,23,26],[34,55,26,80,-16,24],[49,44,56,19,-14,23]]],
	107:[Scene.林荫,Type.花窗,Color("102e33"),Color("27865b"),Color("c4ec73"),Color("ffebe3"),Vector2.ZERO,Act.点头,Vector2(30,34),2.4,[[52,38,64,13,15,28],[35,66,18,81,-20,25],[69,66,89,80,21,25]]],
	108:[Scene.极光,Type.破墨,Color("11294e"),Color("256baa"),Color("5dc2f0"),Color("edfffc"),Vector2.ZERO,Act.弹跳,Vector2(52,78),2.3,[[52,38,64,13,15,28],[35,66,18,81,-20,25],[69,66,89,80,21,25]]],
	109:[Scene.潮月,Type.斜锋,Color("152854"),Color("3173a6"),Color("88fbff"),Color("f7f4ba"),Vector2.ZERO,Act.俯冲,Vector2(83,91),3.0,[[28,43,11,21,20,22],[64,42,79,11,-24,27],[55,58,85,74,18,27]]],
	110:[Scene.闪电,Type.破墨,Color("33224e"),Color("6d5bd6"),Color("f3d539"),Color("fcffd3"),Vector2.ZERO,Act.跃起,Vector2(69,88),2.7,[[52,38,64,13,15,28],[35,66,18,81,-20,25],[69,66,89,80,21,25]]],
	111:[Scene.放射,Type.横卷,Color("2d1616"),Color("b34828"),Color("ff8c24"),Color("fff49d"),Vector2.ZERO,Act.弹跳,Vector2(58,63),3.1,[[52,38,64,13,15,28],[35,66,18,81,-20,25],[69,66,89,80,21,25]]],
	112:[Scene.纹章,Type.双列,Color("392d41"),Color("9c6830"),Color("ffc658"),Color("fffdec"),Vector2.ZERO,Act.飞掠,Vector2(104,70),3.4,[[36,47,17,14,26,27],[60,46,86,15,-23,26],[58,65,84,81,12,27]]],
	113:[Scene.墨岭,Type.竖轴,Color("141535"),Color("453577"),Color("d572bf"),Color("ffdc85"),Vector2.ZERO,Act.俯冲,Vector2(86,60),3.0,[[28,43,11,21,20,22],[64,42,79,11,-24,27],[55,58,85,74,18,27]]],
	114:[Scene.机芯,Type.花窗,Color("282144"),Color("af506c"),Color("64e6c1"),Color("fff2b5"),Vector2.ZERO,Act.横劈,Vector2(65,32),2.0,[[41,51,20,14,-38,26],[62,42,81,25,28,19],[58,61,81,85,19,22]]],
	115:[Scene.潮月,Type.弧章,Color("071e47"),Color("11578e"),Color("42d0e7"),Color("fcf2d2"),Vector2.ZERO,Act.游弋,Vector2(70,68),2.4,[[54,51,85,58,23,26],[34,55,26,80,-16,24],[49,44,56,19,-14,23]]],
	116:[Scene.放射,Type.斜锋,Color("451026"),Color("b3213b"),Color("ff8f37"),Color("fff5c1"),Vector2.ZERO,Act.俯冲,Vector2(88,83),2.6,[[28,43,11,21,20,22],[64,42,79,11,-24,27],[55,58,85,74,18,27]]],
	117:[Scene.星云,Type.花窗,Color("2d1d5c"),Color("684ba2"),Color("edaacf"),Color("c0fffc"),Vector2.ZERO,Act.游弋,Vector2(73,53),2.9,[[54,51,85,58,23,26],[34,55,26,80,-16,24],[49,44,56,19,-14,23]]],
	118:[Scene.机芯,Type.对开,Color("132544"),Color("3257aa"),Color("a08eef"),Color("fbf0ac"),Vector2.ZERO,Act.横劈,Vector2(87,47),3.5,[[41,51,20,14,-38,26],[62,42,81,25,28,19],[58,61,81,85,19,22]]],
	119:[Scene.漩涡,Type.对开,Color("25173b"),Color("75428e"),Color("f6ad43"),Color("f9edbc"),Vector2.ZERO,Act.弹跳,Vector2(87,73),2.2,[[52,38,64,13,15,28],[35,66,18,81,-20,25],[69,66,89,80,21,25]]],
	120:[Scene.纹章,Type.弧章,Color("361c2f"),Color("b8672e"),Color("ffcc48"),Color("fff7ce"),Vector2.ZERO,Act.轮转,Vector2(65,73),2.5,[[52,38,64,13,15,28],[35,66,18,81,-20,25],[69,66,89,80,21,25]]],
}

var n: int
var art: String
var title: String
var species: String
var support: bool
var scene: Scene
var layout: Type
var dark: Color
var mid: Color
var hot: Color
var light: Color
var eye: Vector2
var act: Act
var travel: Vector2
var beat: float
var joints: Array
static var _cache := {}


static func number(id: String) -> int:
	if id.length()==5 and id.begins_with("sun") and int(id.right(2)) in range(1,21):
		return 100+int(id.right(2))
	if id.length()==5 and id.begins_with("bud") and int(id.right(2)) in range(1,13):
		return 88+int(id.right(2))
	if id.begins_with("sky") and int(id.right(2)) in range(1,21):
		return [4,2,6,8,12,14,19,17,32,33,29,30,23,24,37,38,42,41,46,50][int(id.right(2))-1]
	if id.begins_with("bay") and int(id.right(2)) in range(1,11):
		# 沿用对应镜头，眼位和本体取自本族终形。
		return [4,6,12,17,21,27,32,40,42,47][int(id.right(2))-1]
	if id.begins_with("ex"): return id.substr(2,2).to_int()
	var local := ORIGINAL.find(id)
	return 51+local if local>=0 else 0


static func get_film(id: String) -> Variant:
	if _cache.has(id): return _cache[id]
	var key := number(id)
	if not SCORE.has(key): return null
	var spec := Ultimate.info(id)
	if spec.is_empty(): return null
	var f := new()
	f.n=key
	f.art=id+"_2" if key in range(51,57) else id
	f.title=spec.name
	f.support=spec.kind!="attack"
	f.species=preload("res://core/forms.gd").title(id,2)
	var row: Array = SCORE[key]
	f.scene=row[0]
	f.layout=row[1]
	f.dark=row[2]
	f.mid=row[3]
	f.hot=row[4]
	f.light=row[5]
	f.eye=row[6]*.01
	f.act=row[7]
	f.travel=row[8]
	f.beat=row[9]
	f.joints=row[10]
	if id.begins_with("bay") or id.begins_with("sky") or (id.length() >= 5 and (id.begins_with("bud") or id.begins_with("sun"))):
		f.art=id
		f.species=preload("res://core/forms.gd").title(id,2)
		f.eye=preload("res://art/tidal/atlas.gd").eye(id,2)
	_cache[id]=f
	return f
