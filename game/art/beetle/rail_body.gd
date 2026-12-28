extends RefCounted
## 原画 C 的原生像素坐标。只移动关节与磁吸甲片，贴图仍取同一张未改动的原画。
const SIZE:=Vector2(1671,941)
const ORIGIN:=Vector2(804,472)
const EXTENT:=Vector2(1490,801)
const PHOTO:="res://art/beetle/arrival.png"
const CYAN:=Color("65fff9")
const AMBER:=Color("ffb541")
const FACE:=Rect2(464,401,318,318)
const ROOTS:=[Vector2(520,516),Vector2(602,509)]
const TIPS:=[Vector2(103,270),Vector2(939,128)]
const JOINTS:=[Vector2(1114,210),Vector2(1260,223),Vector2(1346,284),Vector2(1426,381)]
const PATHS:={
	"hull":[478,509,495,510,514,491,537,474,553,462,567,446,600,429,613,419,
		653,390,677,380,705,370,731,354,764,349,807,338,822,340,826,347,823,358,833,358,
		843,344,886,321,923,306,983,295,1034,289,1064,286,1106,288,1141,294,1173,308,
		1174,316,1222,326,1266,346,1309,373,1345,402,1354,418,1350,427,1328,429,
		1272,412,1231,405,1282,431,1330,465,1374,506,1404,549,1427,597,1438,637,1440,678,1433,687,
		1388,665,1346,646,1310,649,1281,678,1245,699,1198,708,1169,712,1122,694,
		1093,681,1074,697,1037,709,975,719,922,715,896,709,869,704,830,693,772,709,733,703,
		694,680,664,666,641,655,634,680,611,698,575,713,567,714,568,705,588,691,604,670,
		586,668,559,675,540,668,531,684,532,704,537,709,528,712,510,696,501,679,504,639,518,626,
		502,601,492,579,492,562,500,549,478,536,469,516],
	"fore":[509,627,470,598,448,586,435,585,431,580,419,580,405,589,390,605,365,624,
		322,667,302,699,302,714,311,716,294,741,278,745,266,755,242,749,228,753,216,764,
		206,779,205,794,211,796,224,782,246,778,252,789,270,793,289,789,310,793,326,786,
		330,774,324,752,337,724,350,724,353,705,384,661,397,638,408,637,425,631,440,638,469,660,505,678],
	"far":[617,715,633,691,668,666,701,677,686,706,651,728,640,748,634,765,636,779,621,782,612,776,
		594,782,586,779,576,783,578,770,588,758,604,752,621,724],
	"back":[893,695,941,689,935,715,931,739,937,754,936,765,925,771,913,766,898,771,889,766,891,751,902,744,897,728],
	"hind":[1179,653,1228,636,1286,618,1309,618,1319,626,1340,625,1371,647,1413,684,
		1429,716,1427,733,1416,727,1442,758,1458,762,1476,760,1501,765,1521,777,1533,798,
		1533,807,1524,807,1507,788,1497,782,1501,800,1495,809,1474,791,1458,799,
		1433,798,1419,785,1410,765,1414,750,1405,739,1384,743,1375,727,1355,686,
		1339,672,1335,681,1316,676,1297,668,1250,696,1197,713,1168,705],
	"middle":[892,636,931,594,967,561,987,550,1003,552,1034,590,1031,605,1054,627,1088,679,
		1098,708,1090,716,1106,742,1101,751,1118,765,1134,765,1146,771,1156,784,1172,806,
		1173,818,1166,818,1144,802,1125,798,1127,818,1117,818,1092,802,1070,800,
		1063,779,1069,760,1057,724,1045,732,1030,727,1023,704,1009,664,999,638,
		983,629,974,611,938,641,908,665,890,659],
	"near":[747,651,789,629,826,608,849,602,862,608,868,639,867,670,858,684,842,681,833,714,818,762,
		804,769,788,758,790,777,784,792,800,810,804,830,800,844,787,838,775,847,
		763,846,749,829,732,855,721,858,718,836,707,838,697,830,686,844,682,857,674,850,678,825,
		691,801,707,792,732,786,748,772,759,753,749,751,749,738,768,715,777,690,768,690,754,679],
	"left":[506,529,483,493,458,469,442,446,424,424,405,393,379,360,350,324,
		307,280,271,253,237,235,204,225,173,226,149,235,133,251,141,263,137,275,127,283,
		85,289,74,282,72,265,80,258,98,232,117,214,145,198,170,191,198,187,
		233,189,267,198,301,212,337,234,369,259,404,298,432,337,456,378,477,416,505,453,
		532,493,541,512,535,525,521,532],
	"right":[590,518,581,493,571,465,566,443,564,415,568,371,578,337,593,299,609,269,639,222,672,187,
		705,158,744,132,792,111,837,96,867,89,912,89,938,96,960,108,970,121,972,135,964,143,
		920,146,908,142,903,123,869,126,828,137,792,154,753,178,709,217,675,260,651,297,
		633,334,619,384,612,419,615,453,623,479,625,502,618,517,597,523],
	"plate0":[960,256,977,217,1009,181,1047,154,1089,133,1148,118,1210,114,1238,118,1246,124,
		1243,136,1221,135,1194,145,1181,161,1157,169,1141,195,1131,228,1114,232,1086,227,
		1051,235,1014,249,982,267,969,268],
	"plate1":[1175,226,1190,205,1221,179,1244,169,1276,166,1310,172,1345,182,1370,197,1367,208,
		1359,214,1339,208,1310,215,1291,231,1276,262,1269,269,1229,252,1181,244],
	"plate2":[1300,282,1326,259,1347,247,1374,247,1406,259,1426,282,1436,302,1432,312,1423,314,1415,306,
		1394,313,1379,339,1368,343,1341,319,1303,296],
	"plate3":[1388,368,1418,348,1430,346,1451,361,1466,388,1470,418,1463,427,1452,426,
		1446,411,1429,421,1422,422,1408,393,1390,382],
}
static var _meshes:={}
static var _image:Texture2D


static func texture() -> Texture2D:
	if _image==null and ResourceLoader.exists(PHOTO): _image=load(PHOTO)
	return _image


static func mesh(key:String) -> Array:
	if not _meshes.has(key):
		var data:Array=PATHS[key]
		var shape:=PackedVector2Array()
		var uv:=PackedVector2Array()
		for i in range(0,data.size(),2):
			var p:=Vector2(data[i],data[i+1])
			shape.append(p)
			uv.append(p/SIZE)
		_meshes[key]=[shape,uv]
	return _meshes[key]


static func _part(c:CanvasItem, key:String, pose:Transform2D, tint:Color) -> void:
	if tint.a<.01: return
	var shape:=mesh(key)
	c.draw_polygon(pose*shape[0],PackedColorArray([tint]),shape[1],_image)


static func _pivot(origin:Vector2,radians:float,offset:=Vector2.ZERO) -> Transform2D:
	return Transform2D(radians,origin+offset-origin.rotated(radians))


static func _base(box:Rect2) -> Transform2D:
	var factor:=minf(box.size.x/EXTENT.x,box.size.y/EXTENT.y)
	return Transform2D(0,Vector2.ONE*factor,0,box.get_center()-ORIGIN*factor)


static func point(box:Rect2,part:int) -> Vector2:
	return _base(box)*(Vector2(1088,481) if part==0 else TIPS[part-1])


static func arc(c:CanvasItem,a:Vector2,b:Vector2,clock:float,tint:Color,weight:=2.0) -> void:
	var count:=clampi(roundi(a.distance_to(b)/9.0),4,46)
	var side:=(b-a).orthogonal().normalized()
	var path:=PackedVector2Array([a.round()])
	for i in range(1,count):
		var phase:=float(i)/count
		var rough:=sin(floorf(clock*25)*3.1+i*27.3)+.52*sin(i*13.5-clock*33)
		path.append((a.lerp(b,phase)+side*rough*sin(PI*phase)*minf(14,a.distance_to(b)*.2)).round())
	path.append(b.round())
	c.draw_polyline(path,Color(tint,.25*tint.a),weight*5)
	c.draw_polyline(path,tint,weight*2.2)
	c.draw_polyline(path,Color(1,1,1,tint.a),weight)


# 天牛的足关节、磁甲、两根触角分别取原图多边形。身体起伏时足尖保持贴近地面。
static func paint(c:CanvasItem,box:Rect2,clock:float,horns:=3,plates:=1.0,rush:=0.0,
		hot:=false,charge:=false,tint:=Color.WHITE,split:=-1,fracture:=0.0) -> void:
	if not texture() or tint.a<.01: return
	var base:=_base(box)
	var k:=base.x.x
	var color:=Color("ff6d40") if hot else (AMBER if charge else CYAN)
	var stride:float=sin(clock*21)*rush
	var breath:=sin(clock*(5.3 if hot else 2.6))
	var sway:=Vector2(5*breath,8*breath+16*rush)
	var shell:=base*_pivot(Vector2(1060,707),-.004*breath+.023*rush,sway)
	for leg in ["far","back","fore"]:
		_part(c,leg,base*_pivot(Vector2(535,626),.017*stride,sway*.39),tint)
	_part(c,"hull",shell,tint)
	for i in 3:
		var joint:Vector2=[Vector2(1240,664),Vector2(931,627),Vector2(807,656)][i]
		var motion:float=stride*(1 if i%2 else -1)
		_part(c,["hind","middle","near"][i],base*_pivot(joint,motion*.16+.017*breath,sway*.63-Vector2(0,maxf(motion,0)*44)),tint)
	var brighten:=Color(color,tint.a)
	for i in 4:
		var coil:=shell*(Vector2(1117,472)+Vector2.from_angle(clock*3.1+i*TAU/4)*Vector2(101,38))
		c.draw_rect(Rect2(coil,Vector2.ONE*maxf(1.0,k*11)),Color(color,.85*tint.a))
		if plates<=0: continue
		var center:Vector2=JOINTS[i]
		var lift:=sin(clock*3.1+i*1.1)
		var drop:=Vector2(8*cos(clock*3+i),lift*17+61*rush)
		var hold:=shell*_pivot(center,.035*lift,drop)
		_part(c,"plate"+str(i),hold,Color(tint,tint.a*plates))
		var link:=hold*center
		var light:=link.lerp(shell*Vector2(1130,415),.35)
		c.draw_line(light,light+Vector2(19,4+i*4)*k*2,Color(color,.78*tint.a*plates),maxf(1,k*9))
	for i in 2:
		var pivot:Vector2=ROOTS[i]
		var key:="left" if i==0 else "right"
		var direction:float=1 if i==0 else -1
		var swing:=.034*sin(clock*3.0+i*1.4)+direction*(.21*rush-.041*int(charge))
		if (horns & (1<<i))==0:
			var at:=shell*pivot
			c.draw_circle(at,47*k,Color("180d2e",tint.a))
			c.draw_circle(at,33*k,Color("544165",tint.a))
			c.draw_circle(at,22*k,Color("251c40",tint.a))
			if split==i and fracture<1:
				var fall:=_pivot(pivot,-direction*fracture*2.9,Vector2(-direction*fracture*229,fracture*(fracture*1195-543)))
				_part(c,key,shell*fall,Color(tint,tint.a*(1-smoothstep(.32,1,fracture))))
			continue
		var feeler:=shell*_pivot(pivot,swing)
		_part(c,key,feeler,tint)
		var tip:=feeler*TIPS[i] as Vector2
		var light:=.72+.2*sin(clock*8+i)
		c.draw_circle(tip,(75 if charge else 43)*k,Color(AMBER,tint.a*.24*light))
		if k>.14:
			var discharge:=tip+Vector2(114*direction,82)*k
			arc(c,tip,discharge,clock+i,Color(AMBER,tint.a*light),maxf(1.0,k*3.2))
	if charge and horns==3:
		arc(c,shell*TIPS[0],shell*TIPS[1],clock,brighten,maxf(1,k*6.0))
