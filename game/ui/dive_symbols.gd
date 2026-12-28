extends RefCounted
## 航点和强化共用的像素符号。包边在首用时生成，航图和选项卡使用同一纹理。
const PALETTE := {
	"k":"0b203a","n":"1a3959","d":"395477","b":"657fa5","s":"a4c5dd","a":"caf3ff","w":"ffffff",
	"r":"dc4945","o":"fd8638","y":"ffca49","f":"fff1a0","u":"a04a31","h":"da7533",
	"c":"52eafa","l":"259cd0","e":"0267a9","g":"39e6b2","t":"0c9d95","p":"9b58d9","v":"df98fe",
	"m":"ff959e","i":"a32a4b","j":"197c57"
}
const ART := {
	"boat":[
		"....................yyyy",
		"...................fffyyu",
		"...................hhuuu",
		"...................yhu",
		"...................yhu",
		".........uyyyyyyyffffffffyuu",
		".........uyffyyyhhhhhhhuuuuu",
		".........uyhdhhyyyyyyyyhoouu",
		"........uoyyyyyyyyyyyyyyyhuuuu...hy",
		"......uyffyyyhyyyyyyyyyyyyyyyyu..yyy....u",
		".....ufyyyyyhhhhyyyyyyyyyyyyyhhuuuyu...hyu",
		"....ufyhhhoyyaaahoyyyaaaoyyyaaahuuyu...yfu",
		"...ufyyhhouaknnaauuaknnaauuaknnaauuu...hyu",
		"...uyhhyhugkwccskgukwccskgukwccskghhu...hu",
		".uyuyhhyhuykcllekbykcllekbykcllekbyyuhouuu",
		".whuyhhhhuukleenkoukleenkoukleenkouhhuuuyyu",
		".hhuhhhhuuwnknknwywnknknwywnknknwuhhuuuuuh",
		"...uhhhyhhhwaaasuhhwaaasuhhwaaasuhhuu...hyu",
		"...uhudhdhuouuuoohhouuuoohhhhuuuuhyu....yfu",
		"....uuhdduhuhuhouyyhhuuhuhuuuhuuuuuyyu..hyu",
		".....uuhduudduhyffyyyhuunnndddhuuuduhu..uu",
		"......unuduuduhhhyyyyyhudnndnuuduu..u",
		"........unndduuhhhhhhhhuunnnnnu",
		"..........unnnduuuuuuhhhu",
		".................uuuuuuuu"],
	"sonar":[
		".......fffyy",".....ffyyhhhyy","....fyunnnnnuhy","...fynnttggtnnuy",
		"..fynntccccccgnhy","..yuntcgttenccgunh",".ffntcgttgtwfcgtuy",
		".yyntgtggtwfccgtuh",".yuntootgwfcngttnh",".yunegttwftgttgenu",
		".hunteewotttgttnuh",".uyndnttttettcnnyu","..yundcttgttcgnuh",
		"..uhuntegecggnuy","...uhynnnennnuy","....uhyunnnuyh",".....uhyyyyhh",".......uuuu"],
	"coin":[
		".....ffffyy","...ffffyyyyyy","..fffyyhhhyfyu",".ffyyhooohohyyu",
		".fyyhohyhyhoyyu","fyyhoyfffyhohyou","fyohoyffyyhohyou","fyohhhyyyhhohyou",
		"yyohhoyyyohhhyou","yyohoyffyyhohyou",".yhhohyhyhhohhu",".yhhhooooohyyhu",
		"..oyyyhhhyyyhu","...uhyyyyyhhu",".....uhhhh"],
	"relic":[
		".......aa","......accc",".....acwccc","....acwwccec","...acwwaccelo",
		"..yacwcggcelyo",".yhacccgggelyho","fyuhctgttgeoyuyy","oyyhuoteeeohuyhu",
		".uhyoouoouoyhuu","..uuhyyuhyhhu","....yooyoyyu",".....huuuoh","......uhhu",".......uu"],
	"fight":[
		"..............wwa",".............wwas","............wwasb","...........wwasbd",
		"..........wwasbd",".........wwasbd","........wwasbd","...fy..wwasbd","...yfyywasbd",
		"....yoyasbd",".....yyooy","....nhoyofy","...nronnyoyo","..nron...oh","..yon",
		".ffyu",".ohu"],
	"ruins":[
		"........fyhhh","........yhhrr","........yo",".....wwnyyy","....waanyoou",
		"...waaasnooou","..waaassnyhhuu",".aasssbbnyhhhhhu","....bbbdn",
		"huhhhhhhnuyyyhhu","oyuffyyyyyyuuuo","uyyyouyuuyuyuyu","..uhyhhuyhouuuu",
		"...uhhhhhhhuu","..c.uuuuduu...cc","ccctttcccttccctee","..lgttttllletl"],
	"elite":[
		".yf............yf",".ffy...ffy....yfu",".yyo..yffhy..oyyh","..yhohyyooyohhyh",
		".uhoyoyhhhhooyohu",".hoyhhooyyohhoyoh","..oouyyoohoyyuoo","..uunnnnnnnnnuu",
		"..unnmnndddnmnuu","...nrmrnnnnrmrn","...nnnnuooonnnn","....hunnrrnnuu",
		".....hunnnnuh","......hohhou",".......uhuu"],
	"station":[
		"......aaw",".a...awccll", "..c.acccglee","...ccgeetee.", "....geee..aa",
		"......n..awwca","....sdddaccccl","....ddddccccgl","..bsssssybbele",
		".baaaaassdddddd",".bdkeekkdbsdsdn",".adkcggkdbsdsdn",".bdkgttkdbsdsdn",
		".dddddddddddddn","aadkkdnnyynnknna","sbbbbbboohdbbbbb"],
	"event":[
		".....fffffy","...ffyyyyyyy","..fyyyyyyyyyy","..fyyhuuuoyyyu",
		"..oyyu...ufyyu","...uu....oyyou","........oyyou",".......oyyou","......oyyou",
		".....oyyou",".....oyyu",".....uuu",".....fyyo",".....yyyo",".....oyou"],
	"rest":[
		".....aaaaw",".....scccs","......kck","...saaaawaas","..acgggttttgs",
		".acgggttttttgs",".aggggwwwtttgs",".aggggwwwtttgs",".agwwwwwwwwwgs",
		".agwwwwwwwwwgs",".agtttwwwtttgs",".agtgtwwwtttgs","..agggtttttcs",
		"...bsgggggcs","....bbssssb"],
	"whale":[
		"......g..cw............gg",".......g.g...........gccl",
		"....ggggwcgg........clle.","...gacccclttg......ctle",
		"..awcccccllltgg...gcclggg",".accclgggllecclggggggccce",
		"gcgllhhhugeellleetttelee.","clllhffyhgeeeellltgge",
		"rllehyhkhgeeeellege","eeeenhuhennnneggle","..wwwwssggggggcel",
		"..sssaasectgssbee","....ssbggceeesu",".........ceee",".........ce"],
	"anchor":[
		"......yffyh",".....uykkohy",".....uykkohy","......uyyhu","...fffssyyyyyyh",
		"...huubbbuuuhhu","......dssb","......dssb","......dssb","..a...dssb....a",
		".aaaw.dssb..waaw","..sb..dssb...sb","..dsbadssbabsbd","...dbbsssssbbd",
		".....dbasbbd",".......bbd"],
	"tide":[
		".......wwwwwa",".....wwaaaaccca","....waacccc..aa","...waaccggtl.g",
		"..waaccgl......","..accggtle...a",".aaccglee...wc",".accgttle..wccct",
		"wacgtttllwwccgtt","wcgtllleaccgttel","cggggggegggttle","eltggttgttgtele",
		"eellllctleleee","..eeellleee"],
	"cell":[
		".....syyyys","...wwaaassaaw","..abdnnnnnndba","..abnggggggndb",
		"..abnccggggndb","..abnnnnffnndb","..abntgyfygndb","..abngyfygnndb",
		"..abnyfffyyndb","..abnggyfyhndb","..abnnyfynnddb","..abngfygggndb",
		"..abngyggggndb","..bbnnnnnnnndb","..bbdaaaaaadbb","...bddbbbbbdb"],
	"breaker":[
		"........ahhyyd",".......aayffybd",".....dwabyoyoabd","..bwwaashyhuuaabd",
		"..bwwaaahsuhnuabn","..baaaahhhnduaan","...bsahhuyndnau","....hhhyfhu.nu",
		"....uhufhyyu",".....uuhhyyyu","..r....uhhyyyu","..y.o...uhhyyyu",".........uhhyyyu",
		"..fy......uhhhh","..oy.o.....uuh"],
	"nerve":[
		"....wwa........ca","....aaa........ac",".....accc....ccll",
		"......gggccccgll","..ww..agggcgglt","...ca..agtggtll","....ctgagggtll",
		"c...acgttttll","cca...attttll",".ccgggggggttl","..agggggttl",
		"....gttttll","...gttlllle","..ctleeee","..tl...e",".l"],
	"shell":[
		"....sawa.awas","..ssawwvnvwwass",".bavpvwvnvwvpvab","asvvvvvvnvvvvvvsa",
		"svvvvpvvnvvpvvvvs","bvvvpvvvnvvvpvvvb","bsvvvppssssppvvvsb",
		".bsvpawaawwavpsb",".bsppaawwawappsb","..bpvaaaaavvvpb","...bpvpvgvvpvb",
		"....bbpppppbb",".....bbsavbb","......bsasb"],
	"hunter":[
		".....o...fy","....fy...yfy","...oyy..yyyo","..oyyoyoyyyo.y",
		"..oyyooyyyyh.oy",".oyyrrurrryoyyo",".oyrmmriiirryyo",".yrymmrriimmryo",
		".oyrmrrrrrrmryo","..yirrrrrrrriyo","..oyirrrrrriyo","...oyirrrriyo",
		"....oyirriyo",".....ooiioo","......oooo"],
	"pulse":[
		"........w",".......wf",".......wf",".......wfc","......cwfc",
		"...c..gffc..c","...a..gfyc..c","..ac.gcfyg.acc","wwaccggfygaccgccc",
		"..cgggtyygtlgg","...cg.geyo..t","...tl.geyo..l",".......tyo",".......ty",
		"........o","........o"],
	"edge":[
		"..............va",".............vwap","............vvap","...........vwapn",
		"..........vvapn",".........vvapn","........vvapn","...hy..vwapn","....hyvwapn",
		"....yyvpan",".....oyvon","....i.oyfho","...pvn.ohyo","..pvn....oh",
		".pvn",".yyu","..u"],
	"sky":[
		".......www","......awwwa","...v..awfwa..c",".....awfyfwa",
		"..wwwwffyffwwww","...awffyyyffwa","....awfyoyfwa",".a...ayhohya...a",
		"..sc.fyo.oyf.cs","...gcah...hacg","....cecccccec","...yfheeeeehfy",
		"..uyhyyfffyyhyu",".bbdduuyyyuuddbb","ssbbbbbbdbbbbbbs","..ddppvvvvvppdd"],
	"sparkle":[
		".......w","...f..yfy....rf","......oy....rf","..rw..vy....om",
		".mwv..mr...omr..m","..pm..mr....rror","...rmory..pmro","....iirmy.omm",
		".iv...iirmmp..yf","..rmv..rmio..rof","...pmmmmipporoi","....irimpopro",
		"......impiro","..bdddrripnsbd","nsbgctnggtgabgsn","..nddtttjttddb"],
	"ram":[
		"...........wa","..........whys",".........whhyyb",".h......ahhuuyyn",
		".wf.....huuodhyyo","..ahy..oyoyuuhyo","...yyfffwyoyuuu","..uuyffyyoouu",
		"..ohhuufyoou","...uuoyhyy..d","..uyu.u.hhy..a","..uh.....ohy",
		".uyo......ohy","yyy........ohy","uy..........oh"],
	"surge":[
		"......yaaw",".....whhwyy","....wyaaaayh","...waacccggeh",
		"..wacggfffffeh","..faaggfyytggu","..wacgfyytgttu","..fycfyffftgtu",
		"..yygttyftgetu","..ygetyftgeetu","...htyftgeeeu","....huyeeeuu",
		"...ffyyuuhhyyu","....uhyyfyhhu","..a...uhhhu...a"],
	"shelter":[
		".......wyy",".....wbyfyybb","..wbbssyfyyysbbs","..byyhycgguhhyys",
		"..byungcwwgtguhs","..byngcgwwgctnys","..bygcwwwwwwgyys","..byncgawwacgnys",
		"...hygggwwggtyb","...bynctgggtnys","....hyngtgtgyb","....byunggnuys",
		".....byunnuyh","......byhhyh",".......uyhu"],
	"gust":[
		"........a",".......ayy","....gggyow","...tgttyawa","......yyaswa",
		"..aaaggysawa","...wgctysaswa","....gctysasswa","...gcttysasbbaa",
		"..gctttyssbbbd","..ttttsybbbdny",".......y..nyyyu","..yyyyyyyyyyyyh",
		"...uhhhhhhhhhu","....nuuouuuu","..ccgtgcccggtgcc"],
	"focus":[
		".......a","....yyyy.yyyy","..uyohhcchhhuy","..yhtccwwcllhyy",
		".yhccgawwageehy",".yccglawfweeely","..twaawffwaawt","...wwffyyffww",
		"..twaawffwaawt",".ylleeawfwallly",".uhlleawwagghhu","..yhlecwwcgghy",
		"..uyhheccghhyu","....hhhu.uhhu",".......a"],
	"medic":[
		".....mawwam","...mwmaawwmai","..mwmrmaaammri",".amrrmrwwmrmmri",
		".mirmmrwwmrmmri","miirwwwwwwwwrrii","mrrrrmawwamrrrmi","ivvvrrmwwmrrvvvi",
		".ipvvvpmmppvvpi","..v.ivp..pvi.v","..c..ag..ag..c","..gc.cc..cc.cg",
		"...c.gg..gg.c","..g..c....c..g",".c....g..g....c"],
	"salvage":[
		".wwwws....wwwws",".aabsd....aabsd",".bbbsn....bbbsn",".mmmmr....aaccl",
		".mrrri....cccle",".mrrri....cllle",".mrrri....cllle",".mrrrii..lcllle",
		".mrrryyffyyclle","..rryffwwyyyle","..yyffwhoyyyhu","...yyhhuuuohu",
		"....uyyhhhhu",".....uyyyhu",".......hu"],
	"treasure":[
		".yyffffffyyyy",".ffhuyyyyooohy","yhuhfffffffyhu","..hfyyofgffyyhu",
		"..yfyhhfgggfyhu","..fyiyffggofyhu","..yffihffgofyhu",".yfgyfihoffgyhu",
		".yggfffihfgyhu","yfgggfffrrfyhu","yffgffirfryhu","yffffffiihyhu",
		".hhyyfffyyhhu","..yyhhuuuhyyu","...uhhhhhhu"],
	"flask":[
		"..ffffffffffff","..hhhyhyyhohhh","..hoonnnnnnuoh","..hsofy..cywoh",
		"..hwwww..awwbh","..hwriw..wcgah","..horrh..hcgbh","..hyffyffyfyyh",
		"..houuuuuuuooh","..hoonnnonnnoh","..hybhoyyyhybh","..hybdhyryhybh",
		"..hhoohyyyhohh","..uyyyyyyyyyyu","..uu........uu"],
	"beacon":[
		".......f","......yfy",".....fyofy","....fyyyhfy","...ffyyffyfy",
		".....yuuyh",".ff.uywwfhu.ff","..yfuyfffhufy",".fffuyyyohufff",
		"....ffyyyyy",".....bayyb",".....bassi","....waaaan","....asrrrn",
		"...baaassa...ct","..ndssssbdn.cgt","ggggcccgggaagtee"],
	"bounty":[
		"....hyyyyyyo","...ywyyyyyyhh","..hfyuuuuouyyu","..ofyuuuyyuyyo",
		".ufyuuuuuuuuyyu",".yhoouuuouuuouh","yyffffyyyyyyyyhh","ohhyhhhhhhhhhhyh",
		"..knnkkknnnkkk","..krmaknnamrkk","...krrnyynrrk",
		"...kknnyynkkk","...nnyyyyyynn","...oknnkkknho","...uuhyhhhyu",
		"....uuyyyuu",".....uuuuu"],
	"camp":[
		"...w...w...w","..c...wc..w","..ac..ac..ac","...a...a...a",
		"..c...ac..ac","..c...c...c",".....aawwwa","..aaaggccccaaaa",
		"waacgcccgggcgccc","bbgggwwwwwwggbdd",".bggccgggggggbb",
		"..badbggggbbdb","..dbbssssabbbn","...dnnbbbddnn",
		".....nnnnnn"],
	"cart":[
		"....wwsssaas","..syyyyyyyhhyh",".syhhuuuuuhoohs","yfwwyyhyohuhyhhh",
		"wussbbbyyynnbyou","youhouuwhsuoyhhu","youhhuhuwhuoyhhu","yoohhyhhhhhohyhu",
		"youuowwyyyuuyhhu","yoohohwawuhohhhu","yohuuuyfyuuhhyhu",
		"youohhuuhhuhhyhu","oyhhhhyooyyhyyoh",".uhhhhhyuuuyhhhu","..uuuuuuuuuuuuu"],
	"lifeline":[
		".....waaaar","...waaarrrrri","..awaaairrrrri",".waaaabnkkriiii",
		".waabn....kiiri","arrrn......ksss","mrrri......saass","mrrri......aaass",
		"mrrri......aaass","irrrn......aass",".irriik...baaas",".iirrrrbbsaabs",
		"..iiirrrbaasd","...iirrrbssd",".....iiiid"],
	"tithe":[
		".......af","......yffy",".....hyffyh","....hyfyoyyh","...yffyuooyyy",
		"..yffywyyfwhhy",".yffywffyffwhhy","uyyhoowywyoohyyu",".uyhooywgyooyhu",
		"..uyyohcthohhu","...uyhooohhhu","....uyyhyyhu",".....uyyyhu",
		".....ohyyho","...ohhyyhhhu","..ohyyyyyyyhu"],
	"back":[
		"......ww",".....wws","....wwas","...wwaas","..wwaaasaaaaaa",
		".wwaaawsaaaaaasa","wwaaaaawwaaaaaass",".awaaawsbdbbsaaaas",
		"..awaaas.....dbaas","...awass......dbas","....awss.......bs",
		".....abs........s","......ab"],
}
const ALIASES := {
	"start":"boat","heal":"rest","supply":"flask","cancel":"back","quit":"anchor"
}
static var _icons: Dictionary = {}


static func get_icon(symbol: String) -> Texture2D:
	if symbol=="cache": return preload("supply_icons.gd").icon("chest")
	var key: String = ALIASES.get(symbol,symbol)
	if not ART.has(key): key="sonar"
	if _icons.has(key): return _icons[key]
	var rows: Array = ART[key]
	var w := 0
	for row in rows: w=maxi(w,row.length())
	var size_px := Vector2i(w+2,rows.size()+2)
	var image := Image.create(size_px.x,size_px.y,false,Image.FORMAT_RGBA8)
	for fill in [false,true]:
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				var dot := row[x]
				if dot==".": continue
				var point := Vector2i(x+1,y+1)
				if fill:
					image.set_pixelv(point,Color(PALETTE[dot]))
				else:
					for direction in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
						image.set_pixelv(point+direction,Color(PALETTE.k))
	var texture := ImageTexture.create_from_image(image)
	_icons[key]=texture
	return texture
