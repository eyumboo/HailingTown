extends RefCounted
## 统一按装备编号取图。旧装备沿用原图，新装备逐格绘制，首次使用时缓存。
const Gear := preload("../core/gear.gd")
const Sprites := preload("../art/life/sprites.gd")
const Supplies := preload("supply_icons.gd")
const SIZE := 25
const INK := Color("162c45")
const COLORS := {
	"k":"182940", "d":"354469", "b":"5676a5", "s":"91b9d8", "a":"d1efff", "w":"fffdf6",
	"o":"92432c", "h":"db7a32", "y":"ffbd41", "f":"fff098", "r":"ef4a49", "p":"a1244c",
	"t":"ff9785", "c":"58f0f5", "g":"129fc9", "e":"14638e", "v":"8b57de", "l":"e9a2ff",
	"m":"60e5ad", "u":"23a487", "j":"117067", "i":"51368c", "n":"ff6fae", "x":"af68a5"
}
const PIXELS := {
	"watch":[
		".........fyyh", "........yh..ho", "........fo..yo...fyo",
		"........hyffho..yo.yh", "........dyyyyddhh..ho", ".....ffyyfyyhhhoo.yh",
		"....fyyhoodddohhyyo", "...fyodeeaaeeedohyo", "..fyoeggcwwccgeedho",
		".fyoegccckgcccgeedho", ".fyegccwckgcccwwedho", ".yogcccccsgccwccgedo",
		".yegcccccskgwcccggeo", ".fyawwccckrykcccwago", ".hygccccwkfygggggeho",
		".oyegccwggkcggggedyo", "..hyecegggkggeeedyo", "..ohyeegggaeeecdhyo",
		"...ohyoeegwaeedhyo", "....ohhyooddohhyo", ".....oohhhhyyyoo",
		".......ooooooo"],
	"prism":[
		"..............w", ".............wlc", "............wllvs",
		"...........wlllvvs", "..........walllvvvi", ".........awalllvvvvi",
		"........amwallvvvvvvi", ".......ammwallvvvvilvi", "......ammuwallvvilllvi",
		".....ammuuwaaviiillvi", "....wmuuugwggiilllvi", "...wccuuggaagiillvi",
		"..wacccgggaaagvivi", ".waacccggggsssgii", "waaaacccgggssssg",
		"abssaaccgggsssbeg", ".ebbbsacgggssbbbe", "..eebbsaggssbbbe",
		"....eebbsbsbbbe", "......eeebbbbe", ".........eeee"],
	"ballast":[
		".....sssd....waassb", "....awbbbd..askkdsbd", "....sd..bd..bd..kdsd",
		"....bs..dd..dd..sad", ".....ayyyhddkbaasbd", ".....byyhoddbbsbdd",
		"..wwaayfyhsssssdd", ".asbbbfffybbbbbdd", ".bdddbfyyhdddddd",
		".....bssbd...wssd", "....wabbsd..asbbbd", "....ssddbd..bd..dd",
		".w..asbbbd..db.dbds..w", ".wa.asbbbd...bbdds..aa", "awssasbbsd....dd..asss",
		"asbbasbbbsd.....assbbd", "bdbbbasssbd...assbbbdd", "d..bdbssssssassbbbd..d",
		"....dbbssyyssbbbdd", ".....ddbbhhbbbddd", ".......ddbbbddd",
		".........ddkd"],
	"echo":[
		".........wwaa", "......wwattttwwa", "....waaatrrrtttaaw",
		"..wttaaaappppaaaaatw", ".wtrttpptwwwwtpptrrtw", "wtrpxtttwwaattttxptrtw",
		"atrxtwaaarrrrttaatxxra", "wrxtwwtrpppppprtaaatxt", "atptwtrxaawaatxxrttaat",
		".tptatrwccwwawtxprtaat", ".xrttxwcgggcgcatprtxr", "..xpttcegwwggcatrrtx",
		"...xprtecaagccwtrpx", "....xprttcggcattrpx", ".....xpratwwattppx",
		".....axtwwttttxxx", "....afywwaattxxyh", "....oyfyhhhhhyfyo",
		"......ohhyyyhho", "........oofyo"],
	"fury":[
		"..........yy........f", "...bs....fyh...sb..fy", "..awd...fyyh...asb.yh",
		"..asad.fyyyh..asdb.y", "...dwwabfyhddssbd", "....sbbfyhodbbbd",
		"..adbdvfyhvvvvdbda", ".wsdvlfyhllllvvvdsa", "asdvltfyfffffylvidbs",
		"bsdvlfwwwwfffylvvids", ".bdvtttwwfyhllvviidb", "..divrrwfyhllllviid",
		"..divrpfyyhltvvviid", ".asdvptffyyyyyvvvdbs", "wsbdivtttffyhovvdbssb",
		"abdbdivvfyhhivvddbdbd", ".d..dbbfyyhiiibbdd.d", "....asfyhooodssbd",
		"...asfyh....dbssb", "...bffh.......dbbd", "..yfh..........dd",
		".yy", ".h"],
	"dynamo":[
		".....sa........as", ".....wb........sb", ".....sb..yyyo..sb",
		"....fyyaahyyhaayyh", "...ahyyoobbbdooyyhbd", "..wssbbaaaaaaaaabbsd",
		"..abbdgbbbbbbbbgedbd", ".wssbgccccccccccgsbbd", ".bbsgcwggggggggwcgbdd",
		".bdsgcwggeeeeeewcgbdd", ".yhsbawssdddddssasbyh", ".ffdbaafyyyhhhyfabdyh",
		".yhdcsfyggccgghyscdho", ".yhdssfggawwacghssdho", ".yhdssygcwwwwwghssdho",
		".yhdssygcawwwcghssdho", ".yhdsshyggccggyysshho", ".bobbesohhyyyhoebbdoo",
		"..awsaageeeeeegaasbd", "..bdssacccccccgasbbd", "...dbbbsssssssbbddd",
		"....ddbdddddddbdd", ".....db.......db"],
	"drill":[
		"................swww", "...............waassd", ".............wwsffyyho",
		"............aasfyhhfyho", "...........dbsfyoodyyho", ".........yyodbhyoddhho",
		"........fyyyhdbdhooo", ".......fyddyyhdbd", ".....sssfyddyyhoo",
		"....waaaasydoyyhho", "....dbbbbssyoohyho", "...awssddbsbytoo",
		"...abbbssdbbdyo", "..wssddbsbbdd", "..bdbaasbdbd", ".wasddbsbdd",
		".bbsasdbdd", ".wbdbsdd", "asbsdd", "sbbd", "bd"],
	"flask":[
		"........ffyyyo", "........yhhyho", ".......wyhhhhoo",
		"......wwaaaaassb", "......absbbssbbd", ".......wassaass",
		".......aafyyhsb", "......afyhhhyho..fy", ".....wssaasassbdyyho",
		"....wasawwcwaaasdho", "...wsaaccwwwccaasd", "..wsammccccaacmmabd",
		".wsammmmuummmmmumbbd", ".aawmuuummuuuummugbd", ".awmmumumwummmumugbd",
		".aamuugmwwwmumuugeed", ".sammuuwfffwmuuggeed", "..sammumfffmuuggeed",
		"..bsaammuumuuggeesd", "...bsaaccccgggessd", "....dbsssaaassbbd",
		"......ddbbbbbdd"],
	"quill":[
		"...................aw", "...............waaaac", "............waaffyccg",
		"...........wacffycggg", ".........waccffycggee", "........wcccffycggge",
		".......wcccffycggee", "......amccffyggee", ".....wmmcfyygee.cgg",
		"....wmumfyygeccggge", "....mmufyygccgggee", "....mmfyhgggeee",
		"...m.fyheee.eg", "...mfyyggggge", "...fyhheeee", "..wffffyb",
		"..ohyyyh", "..fyho", ".wfyo", ".yho", "fy", "o"],
	"sigil":[
		"..........f", ".........ffh", ".........fyo", "....ff..fyfyo..ff",
		"....fyh.fwfyh.fyo", ".....fyhywfyhhyo", "...vvfyfywfyhyhvv",
		"..vvllyywawffyllvv", "..vflffwwcwwfyyylv", ".fffwwwacggcawwffyyh",
		"fywfffwcgaagcwwfyyhho", ".hyyyfwcgwagcwwfyhho", "..ivvyfwccgcwfyhvi",
		"..ivilfywwwfyhhvvi", "...iilfywwffyhhvi", "....iyfyfwyyhyhi",
		"....fyo.fwyho.yho", "....yo..hfyo...yo", ".........yho", ".........yho",
		"..........o"],
	"pact":[
		".......ffyo...fyyo", "......fy..ho.yo..ho", "......yh..ho.fo..ho",
		".......yyyhhyhhhyh", ".........hyyhhho", ".......ffyoooyyho",
		".....ffyyyhoyyyyyho", "...ffyhhooyyyhoohhyho", "..fyhotttrryrrtttohyho",
		".fyoatwwttrrrttwwtroho", ".fyowtttnwrrrwttrrroho", ".yhottttnrrrrrrrrproho",
		".yhorrtrrrrrrrrprppoho", ".ohyorrrrrrrrpppppyho", "..ohhoprrrrrppppyhoo",
		"....ohhorrppppyyho", "......hhyoppyhho", "........ohyyho", "..........yo",
		".........wccg", ".........acgg", "..........ee"],
	"kite":[
		"....................w", "..................waw", "...............waaaww",
		"...........waaawwwwas", ".........waawwwwasss", ".......waawwasasbbb",
		".....waawwassbd..asww", "....wawwassbbbaaswas", "...wawaasabssaawass",
		"..wwaasbaaaawassbb", ".waaabaaawassbbb", ".aasbawasbb..aaws",
		".assbssbbassaaas", ".sbsbaaawasssbb", "wffyysssssbb", "fyccyhddb.ssaas",
		"yycgyh..baaaas", "ohyyo....bbbb", ".yh........bs",
		".yho", "..ho"],
}
static var _cache := {}


static func icon(id: String) -> Texture2D:
	if _cache.has(id): return _cache[id]
	if PIXELS.has(id):
		_cache[id] = ImageTexture.create_from_image(_paint(PIXELS[id]))
	elif id in Supplies.PIXELS and Gear.DATA.has(id):
		_cache[id] = Supplies.icon(id)
	else:
		return Sprites.item(Gear.index(id))
	return _cache[id]


static func _paint(rows: Array) -> Image:
	var img := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	var width := 0
	for row in rows: width = maxi(width,row.length())
	var origin := Vector2i(floori((SIZE-width)*0.5),floori((SIZE-rows.size())*0.5))
	for layer in 2:
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				if row[x]==".": continue
				var pt := origin+Vector2i(x,y)
				if layer==0:
					for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
						img.set_pixelv(pt+offset,INK)
				else:
					img.set_pixelv(pt,Color(COLORS[row[x]]))
	img.resize(100,100,Image.INTERPOLATE_NEAREST)
	return img
