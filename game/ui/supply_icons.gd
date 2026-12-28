extends RefCounted
## 背包和药店共用原有图集，岛上用品和装备按像素着色，只在第一次显示时生成。
const SHEET := preload("inventory.png")
const ORIGINAL := ["potion","revive","crystal","chest"]
const INK := Color("19374f")
const COLORS := {
	"k":"19374f", "d":"375476", "b":"5586ba", "s":"a4cbd7", "a":"d6f4f9", "w":"ffffff",
	"o":"a55634", "h":"e28a43", "y":"ffce61", "f":"fff1a6", "r":"e64949", "p":"922e4b",
	"t":"ff9283", "c":"43e6ec", "g":"139fa5", "e":"117272", "v":"8655cc", "l":"e3a2ff"
}
const PIXELS := {
	"tonic":[
		"......fyhyo",".....wffyyho",".....hhhhhoo","....saawaaasd",
		"......asasd","......asasd","....aawaaaass","...awsasstttssd",
		"..asssttrrrrpps","..awttrrwwrrrpd","..awwrrrwwrrrpd","..attrwwwwwwrpd",
		"..strrwwwwwwrps","..srrprrwwrrpps","..bsrprrwwrppsd","...bspprrrppsd",
		"....baassssbd",".....ddbbddd"],
	"group":[
		"...yyho....yyho","..waaasd..waaasd","...wssd....wssd","...wasd....wasd",
		"...wasd....wasd","..waassd..waassd",".swwaassdswwaassd",".awccccsdawcgggsd",
		".awcgggcdbcggggsd",".awggggggwwggggsd",".scggggggwwgggged",".scggggwwwwwwgged",
		".scggggggwwgggeed",".sgeeeeggwwggeeed",".bsggggedbsgeeegd","..baaasd..baaasd",
		"...ddbd....ddbd"],
	"cleanse":[
		"........yw",".......yffo","......fyhhoo","......shhhhd...f",
		".......awsd...fwf",".......awsd....f",".....waassssd","....awlaassssd",
		"...awlllvvvllsd","..awllvvvwvvvlsd","..awlvvvwwwvvvsd","..asvvvwwwwwvvsd",
		"..swvvwwwwwwwvbd","...slvvvwwwvvbd","....slvvvwvvbd",".....bslvvlsd",
		"......dbssbd","........dd"],
	"net":[
		"......fyyh",".....fy..ho",".....fh..ho","......yyho",
		".....waacgb","....wcccaagb","...wacggaeegb","...acgbbabged",
		"..scgbabgbagbd","..acbaagggaagd",".acbagbagbagbgd",".sgaggbabgbbgad",
		"afyyyyyyyyyyyhho","fyhhhooooohhhhoo","...dddkhhkdddd","......oyyo",
		".......ho"],
	"lure":[
		"......fyyh..ttrr",".....fy..horrtp",".....fh..horpp","......yyhorrttrp",
		".....wttrrppprp","....wtttrrrp","...wwtrryrrpp","...wtrryfyrrp",
		"..attrrywyrrpp","..strryfwwyrrp",".sttrryyfyyrrpp",".strrrryyyrrrpp",
		"affyyyyyyyyyyhho","fyhhhooooohhhhoo","...dddkhhkdddd","......oyyo",
		".......ho"],
	"coil":[
		".sdb..........sdb","..bsb........bsb","...dsb......dsd","....dhfyyyyhhd",
		"...ffyhhoohhyyo","..fyhoddccddohyo",".fyoddbcccgbddhyo",".yhdbbcccggcbbdho",
		".yodbgccwfffggdoo",".fyodbggffycbdoho","..hyoocffycbohyo","...yyhffyooohyoo",
		"....oofyyhhhhoo","......yfydho",".....ffyd",".....fy","....f"],
	"boots":[
		".......ssttpp","....aasssrrppd","....wsbbddpdkd","....bdkkdddkbd",
		"..asttpp..dbbd","..wsrrppp.ddbd","..bbdddpd.sssd","..dbbbsgd.bbrtpp",
		"..dsssggdbbsrrrpp","..dbbbggdpppppppp","..dddddbsddkkkddd","..bbssdttts",
		"..bsdddrtttps","..dddkkdrrrrpp","..rrrrrrrrrppp","..pppppppppppd",
		"..ddd..dddddd"],
	"shade":[
		"......yyyo",".....fh..ho",".....yh..ho",".....dyhhod",
		"....accgeeed","...sccggggged","..sfyyyyyyhhoo",".yggeeeeeeeeggho",
		"..obfyyyyyyfbo","..obhffwwffhbo","..obyywwwwyybo","..obfywwwwyfbo",
		"..obyyfwwfyybo","..obbhyffyhbbo","..oyhhyyyyhhoo","..scggggggggeb",
		"...eebbbbbbed",".....oooooo"],
	"valve":[
		"......trrrrp","....ttrrppprpp","...wrp..tr..rpp","..wrp...rr...rp",
		"..tr....rr....rp","..tr...saas...rp","..trrrrswwbrrrpp","..rppppsbbdppprp",
		"...rp...dd...pp","....rrp.dd.rrp","....prrrpprrp","..ss..ppddpp..ss",
		".awsyyyyyyyyyywsb",".awsyhhhfyyhhowbb",".absddhhyyhhodbbd",".bsd...oooo...bsd",
		"..dd..........dd"],
	"axle":[
		".....aasssss","...awsbbddbbsd","..wwbbyyyyyhbsd",".asbyyffyhhhybbd",
		".sbyfooooooohybd","asbyooswwsbdoyhbd","wsffosbkkkdboyhsd","asfyowd...kbhyysd",
		"asfyowd...kbhyysd","bsfyosd...kbhyysd","bbyhobskkkdboyhbd",".bsyoobsbbdoyybd",
		".dbsyoohhooyybbd","..dbshyyyyyybbd","...dbbbssbsbbd",".....ddbbbdd"],
	"surge":[
		"....sa......sa","....wd......wd","....wd......wd","...shho....shho",
		"..saasssssssaasd","..waacccccccccsd","..bbgggggbgggbbd","..bggeeeffyeedbd",
		"..scgeeffyeeeebd","..scgeffyeeeeebd","..scgffyyyyyeebd","..scgggggyyeeebd",
		"..scgeegyygeeebd","..scgeefygeeeebd","..bgggfyggggggbd","..sayyyyyyyyyhsd",
		"..bssbbbbbbbbbsd","...dddddddddddd"],
}
static var cache := {}


static func icon(id: String) -> Texture2D:
	if cache.has(id): return cache[id]
	var index := ORIGINAL.find(id)
	if index >= 0:
		var tile := AtlasTexture.new()
		tile.atlas = SHEET
		var half := SHEET.get_size()/2
		tile.region = Rect2(Vector2(index%2,floori(index/2.0))*half,half)
		cache[id] = tile
	elif PIXELS.has(id):
		var lines: Array = PIXELS[id]
		var img := Image.create(20,20,false,Image.FORMAT_RGBA8)
		var y0 := floori((20-lines.size())/2.0)
		for layer in 2:
			for y in lines.size():
				var row: String = lines[y]
				for x in row.length():
					if row[x] == ".": continue
					var point := Vector2i(x+1,y+y0)
					if layer == 0:
						for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
							img.set_pixelv(point+offset,INK)
					else: img.set_pixelv(point,Color(COLORS[row[x]]))
		img.resize(100,100,Image.INTERPOLATE_NEAREST)
		cache[id] = ImageTexture.create_from_image(img)
	return cache.get(id)
