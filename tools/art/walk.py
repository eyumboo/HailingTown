"""海铃镇 · 地图角色原生点阵。用 Python 3 和 Pillow 在任意目录运行本文件即可重新出图。"""
from pathlib import Path

from PIL import Image


DEST = Path(__file__).resolve().parents[2] / "game" / "art"
CELL = 48
FACING = ("south", "west", "east", "north")
GAIT = (0, 1, 0, -1)  # 收步、左脚在前、收步、右脚在前。左右均以人物自身为准。

# 同一材质由暗到亮。边缘用暖紫黑，内部的接缝各用自己的深色。
SWATCH = {
    "#": "21152c", ":": "452438", "!": "fffdf1",
    "a": "5e3041", "A": "864142", "h": "af5b48", "H": "da8053", "j": "f9b773",
    "s": "bb5852", "S": "ef9066", "k": "ffc489", "K": "ffe0ae", "f": "ff9979",
    "z": "29213e", "n": "39335d", "b": "494987", "B": "6566aa", "V": "9395cf",
    "p": "393048", "P": "554667", "J": "7d729a",
    "r": "902439", "R": "d9343b", "T": "ff5a44", "i": "ff9770",
    "g": "b35928", "G": "ffad30", "Y": "ffe770",
    "m": "733735", "M": "a6502c", "e": "d67632", "E": "ffa747",
    "o": "b64726", "O": "f57820", "U": "ffbe48",
    "d": "a3675c", "D": "db9f70", "w": "ffdda4", "W": "fff4d5",
    "c": "41608a", "C": "60a9d9", "L": "a6edff",
    "q": "605887", "Q": "90a7db", "u": "d2eeff",
}
COLORS = {k: (*bytes.fromhex(v), 255) for k, v in SWATCH.items()}


class Figure:
    """各层共用 48×48 坐标。点号保留下层，负形由各帧的轮廓自行留空。"""

    def __init__(self):
        self.image = Image.new("RGBA", (CELL, CELL))
        self.pixels = self.image.load()

    def put(self, x, y, *rows, swap="", flip=False):
        assert len(swap) % 2 == 0
        table = dict(zip(swap[::2], swap[1::2]))
        width = max(map(len, rows))
        for dy, row in enumerate(rows):
            for dx, key in enumerate(row):
                if key != ".":
                    px = x + (width - dx - 1 if flip else dx)
                    assert 0 <= px < CELL and 0 <= y + dy < CELL
                    self.pixels[px, y + dy] = COLORS[table.get(key, key)]


def face(s, y):
    """脸与镜架分开画，留出眼睛的高光、腮红和笑口。"""
    s.put(12, 12+y,
          ".....##############",
          "...#:ssssssssssssss:#",
          "..#sSSSSSSSSSSSSSSSSs#",
          "..#SKKKkkkkkkkkkkKKKS#",
          "..#kKKKKKKKKKKKKKKKKk#",
          ".#kKKKKKKKKKKKKKKKKKKk#",
          "#ksKKKKKKKKKKKKKKKKKKsk#",
          "#SskKKKKKKKKKKKKKKKKksS#",
          "#kskKKKKKKKKKKKKKKKKksk#",
          ".#skfKKKKKKKKKKKKKKfks#",
          "..##ffKKKKKKKKKKKKff##",
          "....:kKffKKKKKKffKk:",
          ".....:kkKKKKKKKKkk:",
          "......::SkkKKkkS::",
          "........########")


def lenses(s, y, girl):
    # 近处镜框压住刘海，避免瞳孔、头发和框线连成一块。
    if girl:
        s.put(14, 16+y,
              "...:aa:......:aa:",
              "..aKKKK:....:KKKK:",
              ".:KKKKKK:..:KKKKKK:",
              "::......::::......::",
              ".:KKKKKK:..:KKKKKK:",
              "..a....a....a....a",
              "...aaaa......aaaa")
        for x in (18, 27):
            s.put(x, 18+y, "###", "#!#", "#:#", "ah:")
        s.put(22, 23+y, ".rr.", ".Ts.")
    else:
        s.put(14, 16+y,
              ".#pp#####..#####pp#",
              ".#KKKKKK#..#KKKKKK#",
              "##!KKKKK####KKKKK!##",
              ".#KKKKKK#..#KKKKKK#",
              ".#KKKKKK#..#KKKKKK#",
              ".#kKKKKk#..#kKKKKk#",
              "..######....######")
        for x in (18, 28):
            s.put(x, 18+y, "##", "!#", "##", ":a")
        s.put(23, 23+y, "mm")


def mail_cap(s, y, back=False):
    s.put(12, 2+y,
          ".......##########",
          ".....##BBBbbbbbbb##",
          "...##BBbbbbbbbbbbbn##",
          "..#BVBBBBbbbbbbbbbbnn#",
          ".#BBbbbbbbbbbbbbbbbnnn#",
          "#BBbbbbbbbbbbbbbbbnnnnn#",
          "#Bbbbbbbbbbbbbbbnnnnnnz#",
          "#bbbbnnnnnnnnnnnnnnnzzz#",
          ".#nnnzzzzzzzzzzzzzzzz##",
          "..####################")
    if back:
        s.put(13, 9+y,
              "#nnnnnnnnnnnnnnnnnnnz#",
              ".#nzzzzzzzzzzzzzzzzz#",
              "..#GGgzzzzzzzzzzgGG#",
              "...#mgGYYYYYYYGGgm#",
              "....##zzzzzzzzzz##",
              "......##########")
    else:
        s.put(13, 9+y,
              "#zngGYYYYYYYYYYYYGgnz#",
              ".#YGgzzzzzzzzzzzzgGY#",
              ".#g##nbBBBBbbbbbn##g#",
              "..#.#znnnbbbbnnnz#.#",
              ".....############")
        s.put(18, 4+y,
              ".....##",
              "YYYYgYYgYYYY",
              ".gGGYGGYGGg",
              "..ggGYYGgg",
              "....mggm")


def mail_head(s, y, back=False):
    if back:
        s.put(10, 10+y,
              ".....##################",
              "....#aaaaaAAAAAaaaaaaaA#",
              "...#ahhhAAaaAAAaaaAaaAah#",
              ".##hHHhhAAaaaAAaaAaaAhhhA##",
              "#ahhAAaaaAaaaAAAAaaAAaaAAha#",
              ".##aAAhhAAaaaAaAhAAaaaAAa##",
              "..#AAhhaaaAaaaAhhhAaaaAaA#",
              ".#aaAAaaaAaAaaAAAAAaaAaaaa#",
              "#aa::aaa:ahhAaAaaaAaaa:aaaa#",
              ".##:aaAAAaaAAaaAAaaaAaa::##",
              "..#aa:AAaaAaaaaaaa:Aa:a::#",
              "...##aa:aaAaa:aaaaa:aaa##",
              "....#a::aaaa::aaa:aa::a#",
              ".....##::aa::::a:::a:##",
              ".......##::##:::#::##",
              ".........##..###.##")
    else:
        face(s, y)
        s.put(10, 10+y,
              ".....##################",
              "....#aAAaaaAAAAAAaaaAAa#",
              "...#AHhhhhAAhHHhhAAhhAhA#",
              ".##hhAAhhAAahhhAAahhhAAhh##",
              "#aAAaaahAAaaaaAAaAhAAaAAaha#",
              ".##aAAa:a:s:s:aaaaA:sa:aA##",
              "..#ahh:#......:aA:#..#:ah#",
              ".#aAAa#.......::#....#aAAA#",
              "#aaa:a#..............#a:aaa#",
              ".##:a#................#a:##",
              "..#a:#................#:a#",
              "...##..................##")
        lenses(s, y, False)
    mail_cap(s, y, back)


def bow(s, x, y):
    s.put(x, y,
          "..####..........####",
          ".#iTTT##......##TTTT#",
          ".#TTTRRR#....#RTTTRR#",
          "#TTRRRrrr####rRRRRRr#",
          "#TRRrrr:#TTTR#:rrrRr#",
          "#RRrrRRr#TRRr#RRRrrr#",
          ".#rRRRr##rRRr##rRRr#",
          ".#rrr##..####..##rr#",
              "..###............##")


def mechanic_head(s, y, back=False):
    if back:
        s.put(11, 6+y,
              ".......############",
              ".....##hhhhhAAAAAAa##",
              "....#hhhAAAAAaaAAAAaA#",
              "...#hhAAahhhAAAAaAAaaA#",
              "..#hAAahhhAAAAAAAaAaaaA#",
              ".#hHAhHhAhhhAAaAAaAaaAaA#",
              ".#jHhHhAAhAAAaAAaAAaAAaa#",
              "#hHhHHhAhAAaaAAaAAaAAaaaa#",
              "#hhAhhhAAaahAAAaAAaaAaaaa#",
              "#hAAhAAaahhAAaAaaaAAaaaaa#",
              "#AAhAAAahAaaAAaaaaaAaaaaa#",
              "#AhAAAaaAaaaAaaaAaaa:aaa:#",
              "#aAAaaaA:aaaAaa:aa:aa:aa:#",
              ".#a:aaa:aaa:aa:aa:aaa:a:#",
              ".#aaa::aaa::aa:aa:aa::a:#",
              "..#aa:a:a::aa::a:a::aa:#",
              "...#a::aa::a:::a::::::#",
              "....##::aa::::::::::##",
              "......###::::::::###",
              ".........########")
    else:
        face(s, y)
        s.put(11, 6+y,
              ".......############",
              ".....##hhhhhhAHhAAA##",
              "....#hHHhhhhAahhhAhhA#",
              "...#hHHhAhhAahhAhhhAhA#",
              "..#hHhhAhhAAAhhhAHHhhAA#",
              ".#hhHhAhHHAAhhHhAHHHhAAA#",
              ".#hHhhHjhhAAhHhhAAhhAhhA#",
              "#hhAhhhAAhAahhAahAAhAAhAA#",
              "#hAahAAaAhAaaA:ahAAAaaAAa#",
              "#AAaAAa:AAAaa:S:aAAAaAaaa#",
              "#AaAAa:.:aAa:s..s:aaaAaa:#",
              "#aaAa#...:a:......:::#aaA#",
              "#aAaa#....:..........#aaa#",
              ".#aaa#...............#aa#",
              ".#:a:#...............#:a#",
              ".#:aa#...............#aa#",
              "..#a:#..............#:a#",
              "..#a:#..............#:a#",
              "...#a:#............#:a#",
              "....##:............:##")
        s.put(33, 25+y, "##")
        lenses(s, y, True)
    bow(s, 13, 2+y)


def tail(s, x, y, flip=False):
    """棕马尾只在末梢挑染，卷起的末端与肩膀之间留一口负形。"""
    s.put(x, y,
          "#######",
          "Ahhhhhh##",
          "hhhhHHhAA#",
          "AHHhAhhAhA#",
          "hHhAAhAAAhA#",
          "hAhAhhAAaAh#",
          "AhAhhAAAaaAA#",
          "AAAahAAhAaaA#",
          "aaAhAAhAAaaA#",
          "aAAaahaAa:a#",
          "aaAAhaAAa:a#",
          "#aaAhhaAa:#",
          ".#aaAhhAA:#",
          "..#aAahhA:#..#",
          "...#aQQhAaa##Q#",
          "....#qQQuAAaQq#",
          ".....#qQuuuQQq#",
          ".....#qQQQQQq#",
          "......#qqQQq#",
          "....##QQqq##",
          "...#qq####",
          "....##", flip=flip)


def back_tail(s, step):
    s.put(20+step, 8+abs(step),
          "...#######",
          ".##AhHHhhh##",
          "#ahHHhhhhhhA#",
          "#hHhAahHHhhAA#",
          "#hHhAAhhAhhhA#",
          "#hhAAhhAAahhAA#",
          "#hAAhhhhhAAhha#",
          "#AAhHhAhhAaaAa#",
          "#aAhhAhhAAaaa:#",
          "#ahhAAhAAAaa:#",
          "#ahAAhhAAAaa:#",
          "#aAAhhAhAAaa:#",
          ".#ahhAAhAaa:#",
          ".#aAhAhhAaA:#",
          "..#aAAhhAaAa#",
          "...#aqQQhAaa:#..#",
          "...#aqQQuuAaa###Q#",
          "....#qqQQuuQQQQQq#",
          ".....#qqQQQuuuQq#",
          "......#qqQQQQQq#",
          ".......##qqQQq#",
          "......#QqQQq##",
          ".....#qqq###",
          "......###")
    bow(s, 13, 2+abs(step))


def profile(s, y, girl):
    # 朝东的头部，眼睛略向行进方向看。西向只翻转本层，手脚与配件另行分层。
    s.put(19, 12+y,
          "..############",
          ".#ssssssssssss#",
          "#sSSSSSSSSSSSSS#",
          "#SKKKkkkkkkkkkS#",
          "#kKKKKKKKKKKKKk#",
          "#kKKKKKKKKKKKKk#",
          "#kKKKKKKKKKKKKK#",
          "#KKKKKKKKKKKKKK#",
          "#KKKKKKKKKKKKKKk#",
          "#kKKKKKKKKKKKKKk#",
          "#SkKKKKKffKKKKK#",
          ".#SkKKKffKKKKKs#",
          "..#:SkKKKKKKKk#",
          "....#:SkkkkkS#",
          "......#######")
    if girl:
        s.put(12, 5+y,
              "........########",
              ".....###hhhhhAAA##",
              "....#hhHHHhhhhhAhA##",
              "...#hHhhhhhAAhAHhhhA#",
              "..#hHHhhAAahhhahAHhAA#",
              ".#hHHhhAhhhHHhhhAhhhAA#",
              ".#hHhhAhHhjHhAahHHHhhA#",
              "#hhhAAhhHhhhAAAhhhHhhAA#",
              "#AhhAahhhAAAhhAAhAhAAah#",
              "#hhAAhhAAAhhhAhhahhAAaa#",
              "#hAAAhAAAhhAAahA:ahAa:a#",
              "#AAaahhhAAAhAaAa:s:a:s#",
              "#AahhhAaaAAhAaa:s..:..#",
              ".#aAAaaAaaAAaa:#",
              ".#aAaaa:aaaAaA:#",
              ".#aaaaa::aaaAa:#",
              "..#a:aaa::aaAa:#",
              "..#aa:aa:.:aAa:#",
              "...##:aa:.:aaA:#",
              ".....##::..#aa:#",
              ".......##...#:#")
        s.put(9, 2+y,
              "...###",
              "..#iTT##",
              "..#TTRRR#",
              "..#RrRrr#",
              ".##rr####",
              "#TTR#TTR#",
              "#TRR#RRr#",
              "#Rrrr###",
              ".#rrr#",
              "..###")
    else:
        s.put(10, 10+y,
              ".....##################",
              "...##aAhhAAAAaAaaaAaAAA#",
              "..#AhhhhAhhhAAAaaaAAhAah#",
              ".#hHhhAAahhAahhAAAahhhAaA#",
              "#hahAaaahAAahhHhAaaAhaaAa#",
              ".##AAhAAhhAhhAAAaaAaa:aa#",
              "..#ahHhhAAAaAaaaahAa:s:#",
              ".#ahhhAAahAAaaaaaaa:s..#",
              ".#aAAaaaAhAAAAaaaA:#",
              "#a:aAhaAaaaaAaaAa:#",
              ".##aAaaa:::::aaa:#",
              "..#aaa::aaa#:aA:#",
              "...#aa:aaa:#.:a#",
              "....##a:::a#..#",
              ".....#:####",
              "......#")
        s.put(10, 2+y,
              "........###########",
              ".....###BBBBbbbbbbb##",
              "...##BBBbbbbbnnnnbbbn#",
              "..#bBBbbbbbbbbbbbbbbnn#",
              ".#bBbbbbbbbbbbbbbYGnnnn#",
              "#bBbbbbbbbbbbbbbbGYYGGG#",
              "#bbbbbbbbbbbbbbbbbgGYGg#",
              "#bbbnnnnnnnnnnzzzzzggnz#",
              "#bnnnnnzzzzzzzngGYYYYYG##",
              ".#nnnzzzzzgGYYYGgzzzzznbb##",
              "..#nzzzgGYGgzzzznbBBBBbbbbb#",
              "...#zGGgz#######zzznbbbnnnn#",
              "....#####.......###########")
    s.put(19, 18+y,
          ".###",
          "#kKk#",
          "#Ssk#",
          "#kkk#",
          ".#S#",
          "..#")
    if girl:
        s.put(23, 16+y,
              ".......:aa:",
              "......aKKKK:",
              ".....:KKKKKK:",
              "::::::KKKKKK:",
              ".....:KKKKKK:",
              "......aKKKKa",
              ".......aaaa")
        s.put(31, 18+y, "###", "#!#", "#:#", "ah:")
        s.put(32, 23+y, "rT")
    else:
        s.put(23, 16+y,
              ".....#pp####",
              ".....#KKKKK#",
              "######!KKKK#",
              ".....#KKKKK#",
              ".....#KKKKK#",
              ".....#KKKKK#",
              "......#####")
        s.put(31, 18+y, "##", "!#", "##", ":a")
        s.put(32, 23+y, "m:")


# 共用步态，女主换成偏蓝的工装裤和橙色皮靴。深浅区分近腿和远腿。
WORKWEAR = "pnPbJBmoMOeUEY"
SHADE = "PpJPMmeMEekSSsRrTRBbbnnzWwwDDd"


def standing_legs(s, step, back, girl):
    tint = WORKWEAR if girl else ""
    s.put(16, 34,
          "..############",
          ".#PPPPpppppppp#",
          ".#JPPPpppppPPp#",
          ".#PPPppzzpppPp#",
          "..#ppp####ppp#", swap=tint)
    for right in (False, True):
        # 正面及背面观看时，朝屏幕下方的一只脚始终是近脚。
        depth = step if right else -step
        if depth == 0:
            s.put(25 if right else 16, 37,
                  ".#PPppp#",
                  ".#JPPPp#",
                  "..#JJPp#",
                  "..#pppz#",
                  "..#Mmm:#" if back else "..#mGem#",
                  ".#eMMmm#" if back else ".#EeMMm#",
                  "#eMMmmm#" if back else "#EEeMMm#",
                  "#mmm:::#" if back else "#Mmm:::#",
                  "########", swap=tint, flip=right)
        elif depth > 0:
            s.put(24 if right else 16, 37,
                  ".#JPPPp#",
                  ".#PPPpp#",
                  ".#JJPPp#",
                  ".#ppppz#",
                  ".#emmm:#" if back else ".#mGem:#",
                  "#eMMMMm#" if back else "#EEeeMm#",
                  "#m:::::#" if back else "#eeeMMm#",
                  "#:ppzp:#" if back else "#m:::::#",
                  ".######.", swap=tint, flip=right)
        else:
            s.put(24 if right else 17, 37,
                  "#ppppp#",
                  "#PPppp#",
                  "#pPPpz#",
                  ".#emm:#" if back else ".#mGMm#",
                  ".#Mmm:#" if back else "#eMMmm#",
                  ".#m:::#",
                  ".######", swap=tint, flip=right)


def torso(s, y, back, girl):
    if girl:
        if back:
            s.put(16, 24+y,
                  "..############",
                  ".#DwwwWWWWwwdD#",
                  ".#wWWWWWWWWwwD#",
                  ".#WWWWWwwwwWwD#",
                  ".#wDDDDddddddD#",
                  ".#wWWWWwDWWwwD#",
                  ".#wWWWwwDWWwwD#",
                  ".#wWWwwwDwwwwD#",
                  ".#DDwwwwwwwwDD#",
                  ".#mmmmmmgmmmm:#",
                  ".#WWwwwwwwwwdD#",
                  ".#wwDDDDDDDDdd#",
                  "..############")
        else:
            s.put(16, 24+y,
                  "..############",
                  ".#DwwSkSSkkwwD#",
                  ".#WWWwkSSkwWWD#",
                  ".#WwWWdccdWWwD#",
                  ".#WDWwcLLcwWDD#",
                  ".#WWDdCLLCdDww#",
                  ".#WdWcLLLCcwDd#",
                  ".#wwwcCLLCcwDD#",
                  ".#wWwcCCCCcwwD#",
                  ".#wWd:cccc:dDD#",
                  ".#wwdmmGGmmdwD#",
                  ".#DDdm:Gm:mdDd#",
                  "..############")
    elif back:
        s.put(16, 24+y,
              "..############",
              ".#RRRnnnnnnRRr#",
              ".#WwwwwwwwwwwD#",
              ".#DWWWWWWWWWwD#",
              ".#eDwwWWWWwwD:#",
              ".#nmeDwwwwDd:n#",
              ".#bnmeMDDd::bn#",
              ".#bbnmeM#:nbbn#",
              ".#nbbnmeMnbbnn#",
              ".#nnnnnmeMnnzn#",
              ".#bnbbbnmeMnbn#",
              ".#nnnnnnnmeMnn#",
              "..############")
    else:
        s.put(16, 24+y,
              "..############",
              ".#wwWWWWWWWWww#",
              ".#WWWWWwwWWWWD#",
              ".#bDwwwWWwwDMm#",
              ".#bbdDWwwDMeMn#",
              ".#bBn:WWwMeMnb#",
              ".#bnG:WwMeM:bn#",
              ".#bbn:wMeMw:nn#",
              ".#nbn:MeMww:bn#",
              ".#nnmEeMwww:nn#",
              ".#bmGGMwwww:Gn#",
              ".#mEeMDwwDD:nn#",
              "..############")


def satchel(s, x, y, side=False):
    if side:
        s.put(x, y,
              ".#######",
              "#eEEEeeM#",
              "#eeeeeMM#",
              "#MMmmmmM#",
              "#mMGGeMm#",
              "#emMMmMm#",
              "#MeeeeMm#",
              "#mMMmmm:#",
              ".#######")
    else:
        s.put(x, y,
              ".########",
              "#EEeeeeeM#",
              "#eWWWWeeM#",
              "#eDwwDeeM#",
              "#mmddmmmm#",
              "#eMmmMeMM#",
              "#MeMMeeMm#",
              ".#mmmmmm#",
              "..######")


def goggles(s, x, y):
    s.put(x, y,
          ".###",
          "#UUO#",
          "#UQO#",
          "#OOo#",
          ".mmo#",
          "#UOO#",
          "#Oqo#",
          "#Ooo#",
          ".###")


def forearm(s, right, swing, y, girl, back):
    # 面向屏幕时，靠近镜头的手略微向前抬起，背面则露出手肘与深色袖口。
    x = 29 if right else 12
    if swing > 0:
        if girl:
            rows = (".####", "#WWWw#", "#WWwwD#", "#WwwDD#", ".#Dpzp#", "..#SkK#", "..#Kkk#", "...###")
        else:
            rows = (".####", "#TTRR#", "#TRRRr#", "#bbnnn#", ".#RRRr#", "..#SkK#", "..#Kkk#", "...###")
        x += -1 if right else 1
    elif swing < 0:
        if girl:
            rows = ("..###", ".#wWW#", "#wWWw#", "#wwwD#", "#wDDd#", "#zzz#", "#SkK#", ".###")
        else:
            rows = ("..###", ".#RRR#", "#TRRr#", "#bnnb#", "#nnnz#", "#Rrr#", "#SkK#", ".###")
        x += 1 if right else 0
    else:
        if girl:
            rows = ("..###", ".#WWW#", ".#WWWw#", "#WwwwD#", "#wwDDd#", "#wDDD#", ".#ppz#", ".#Kkk#", ".#kSS#", "..###")
        else:
            rows = ("..###", ".#TTR#", ".#TRRr#", "#RRRrb#", "#bbnnb#", "#Bbnzn#", ".#Rrr#", ".#Kkk#", ".#kSS#", "..###")
    s.put(x, 26+y, *rows, flip=right, swap="Kkks" if back else "")


def vertical_pose(step, back, girl):
    s = Figure()
    y = abs(step)
    if girl and not back:
        tail(s, 28-step, 7+y)
    standing_legs(s, step, back, girl)
    if step:
        forearm(s, step > 0, -1, y, girl, back)
    torso(s, y, back, girl)
    if not girl:
        satchel(s, 26 if back else 12, 31+y)
    for right in (False, True):
        swing = -step if right else step
        if swing >= 0:
            forearm(s, right, swing, y, girl, back)
    if girl:
        goggles(s, 26 if back else 17, 32+y)
        mechanic_head(s, y, back)
        if back:
            back_tail(s, step)
    else:
        mail_head(s, y, back)
    return s.image


def profile_legs(s, near, girl):
    """落地脚用鞋跟承重，蹬离地面的脚踝上提。近腿轮流盖住远腿。"""
    near_ink = WORKWEAR if girl else ""
    far_ink = "PpJPMmeMEMGg" if not girl else "PnpzJbmmMoeOEOGo"
    if near == 0:
        for x, y, shade in ((17, 36, far_ink), (21, 37, near_ink)):
            s.put(x, y,
                  "#JPPPp#",
                  "#PPPpp#",
                  "#JJPPp#",
                  ".#pppz#",
                  ".#mMmm#",
                  ".#MeeGM#",
                  ".#MeMeee#",
                  ".#mMMMmm#",
                  ".########", swap=shade)
        return

    def advance(ink, y):
        s.put(22, y,
              "#PPPPpp#",
              ".#JPPPpp#",
              "..#JJPPpp#",
              "...#PJJPP#",
              "....#pPPp####",
              ".....#m#mGeEE#",
              "......#MeEEeM#",
              "......#eeemM#",
              ".......#mm##",
              ".......###", swap=ink)

    def push(ink, y):
        s.put(12, y,
              ".......#PPPPpp#",
              "......#PJPPpp#",
              "..####PJPPpp#",
              ".#eM#PJPPpp#",
              "#Meem#pPpp#",
              "#meeGm#pp#",
              ".#mMem###",
              "..#mMm#",
              "...###", swap=ink)

    if near > 0:
        push(far_ink, 35)
        advance(near_ink, 36)
    else:
        advance(far_ink, 35)
        push(near_ink, 37)


def jacket(s, y, girl, east):
    if girl:
        s.put(17, 24+y,
              "...##########",
              "..#WWWWWWwwwD#",
              ".#WWwwwwWWwwd#",
              ".#wDDDDDdDDdC#",
              "..#WWWWWWwwwc#",
              "..#WWWwWwwWwD#",
              "..#WWwwWwwWwD#",
              "..#wwDDwwDWwD#",
              "..#wwwwwwWwwD#",
              "..#DdddmmmmmG#",
              "..#mmeemmmmmM#",
              ".#wWWwwwwwwwd#",
              ".#DwwwwwwDDdd#",
              "..###########")
    else:
        s.put(16, 23+y,
              "..############",
              ".#WWWwwwwwwwww#",
              "#WWWWWWWWwWWWw#",
              "#wWWWWwwwwwwDD#",
              "#DwwwDddddddn:#",
              ".#Dd:bnbbbnbnw#",
              "..#:nbbbbnnbnw#",
              "..#bbbnnnnnbnw#",
              "..#bnnnnbbnbnw#",
              "..#nbbbbbnnbnw#",
              "..#nnnnnnnnbnw#",
              "..#bnnnnnnbbnw#",
              ".#nnbbbbbbbnnd#",
              ".#nnnnnnnnnnzz#",
              "..############")
        if east:
            s.put(14, 26+y,
                  "..........:MM:",
                  ".........:Me:",
                  "........:Me:",
                  ".......:Me:",
                  "......:Me:",
                  ".....:Me:",
                  "...########")
        else:
            s.put(24, 26+y,
                  ".:Me:",
                  "..:Me:",
                  "...:Me:",
                  "....:Me",
                  ".....:m")


def profile_arm(s, y, swing, girl, far=False):
    if swing > 0:
        if girl:
            rows = ("..#####", ".#WWWWW#", "#WWwwww#..###", "#Wwwwww###kkK#", "#wwwwwDdz#Kkk#",
                    ".#DDDddpp#ksS#", "..#dddzpp####", "...######")
        else:
            rows = ("..#####", ".#TTTTR#", "#TRRRRr#..###", "#RRrbbb###kkK#", "#bnnBBbnR#Kkk#",
                    ".#bbnnnRR#ksS#", "..#nnnnrr####", "...######")
        s.put(23 if far else 21, y+26, *rows, swap=SHADE if far else "")
    elif swing < 0:
        if girl:
            rows = ("......####", ".....#WWWW#", "....#WwwwD#", "...#WwwwDd#", ".##wWWwDdd#",
                    "#kpzDwwd##", "#kkpzdd#", "#Skp###", ".###")
        else:
            rows = ("......####", ".....#TTTR#", "....#TTRRr#", "...#bRRRrb#", ".##BBbbnnn#",
                    "#krRbbbn##", "#kkRrnn#", "#Skr###", ".###")
        s.put(13 if far else 15, y+26, *rows, swap=SHADE if far else "")
    else:
        if girl:
            rows = ("..####", ".#WWWW#", "#WWWWww#", "#WWwwwD#", "#WwwwwD#",
                    ".#wwwDd#", ".#DDdd#", ".#zpzp#", "..#Kkk#", "..#kkS#", "...###")
        else:
            rows = ("..####", ".#TTTR#", "#TTRRRr#", "#RRRrrb#", "#BBbbnn#",
                    ".#bbbnn#", ".#bnnn#", ".#RRRr#", "..#Kkk#", "..#kkS#", "...###")
        s.put(23 if far else 20, y+26, *rows, swap=SHADE if far else "")


def horizontal_pose(step, east, girl):
    s = Figure()
    y = abs(step)
    near = -step if east else step
    if girl:
        tail(s, 2-y, 7, True)
    profile_legs(s, near, girl)
    profile_arm(s, y, near, girl, True)
    if not east and not girl:
        satchel(s, 14-y, 30+y, True)
    jacket(s, y, girl, east)
    if east:
        if girl:
            goggles(s, 19, 32+y)
        else:
            satchel(s, 13-y, 30+y, True)
    profile_arm(s, y, -near, girl)
    profile(s, y, girl)
    return s.image if east else s.image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def sheet(girl):
    result = Image.new("RGBA", (4*CELL, 4*CELL))
    for row, direction in enumerate(FACING):
        for col, step in enumerate(GAIT):
            if direction in ("south", "north"):
                frame = vertical_pose(step, direction == "north", girl)
            else:
                frame = horizontal_pose(step, direction == "east", girl)
            result.paste(frame, (col*CELL, row*CELL))
    return result


def check(atlas):
    """验证切格、脚底边界和触地靴的位置，防止改图时误画出两次同一只脚。"""
    assert atlas.mode == "RGBA" and atlas.size == (192, 192)
    alpha = atlas.getchannel("A")
    assert set(alpha.tobytes()) == {0, 255}
    for row, facing in enumerate(FACING):
        frames = []
        for col, step in enumerate(GAIT):
            x, y = col*CELL, row*CELL
            tile = atlas.crop((x, y, x+CELL, y+CELL))
            frames.append(tile.tobytes())
            left, top, right, bottom = tile.getbbox()
            assert 0 < left < right < CELL and top == 2+abs(step) and bottom == 46
            sole = tile.getchannel("A").crop((0, 45, 48, 46)).getbbox()
            if not step:
                assert sole[0] < 24 < sole[2]
            elif (facing in ("south", "north")) == (step > 0):
                assert sole[0] >= 24
            else:
                assert sole[2] <= 24
        assert frames[0] == frames[2] and len(set(frames)) == 3


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for name in ("a1", "c2"):
        art = sheet(name == "c2")
        check(art)
        target = DEST / f"{name}.png"
        art.save(target, optimize=True)
        with Image.open(target) as saved:
            assert saved.tobytes() == art.tobytes()
        print(f"{target.name}  192x192 RGBA  16 frames OK")
