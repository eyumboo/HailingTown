"""在项目根目录执行 python 策划/浮空新族0214/刷新图册.py，选用 --strict 确认 120 格齐全。"""
import argparse
import json
from pathlib import Path
import re
import struct


HERE = Path(__file__).resolve().parent
GAME = HERE.parents[1] / "game"
ART = GAME / "art/stratus"
OUT = HERE / "预览.html"
ZONES = {"cloudfield": "云牧草原", "invertwood": "倒悬森林", "windgorge": "逐风峡谷",
         "boltisle": "雷暴浮岛", "skytemple": "苍穹神殿"}


def read(path):
    return path.read_text(encoding="utf-8-sig")


def regions(path):
    """直接读取游戏使用的六个矩形，不执行脚本，也不改原图。"""
    data = {}
    if path.exists():
        chunks = re.split(r"""["'](sky\d{2})["']\s*:\s*\[""", read(path))
        for key, block in zip(chunks[1::2], chunks[2::2]):
            rects = re.findall(r"Rect2i?\s*\(([^)]+)\)", block)
            if len(rects) != 6:
                raise ValueError(f"{path.name} 中 {key} 需要 6 个矩形，读到 {len(rects)} 个")
            data[key] = [[int(float(n)) for n in r.split(",")] for r in rects]
    return data


def sheet(key, cuts):
    path = ART / (key + ".png")
    if not path.exists():
        return None
    with path.open("rb") as f:
        header = f.read(24)
    if header[:8] != b"\x89PNG\r\n\x1a\n" or len(header) != 24:
        raise ValueError(f"{path.name} 不是完整 PNG")
    width, height = struct.unpack(">II", header[16:])
    for i, (x, y, w, h) in enumerate(cuts):
        if min(x, y) < 0 or min(w, h) < 1 or x+w > width or y+h > height:
            raise ValueError(f"{key} 第 {i+1} 格越界")
        if i % 3 and x <= cuts[i-1][0] or i >= 3 and y <= cuts[i-3][1]:
            raise ValueError(f"{key} 普通/珍稀三阶段顺序异常")
    return [width, height]


def collect():
    notes, slots, concepts = {}, {}, {}
    for group in ("A", "B"):
        notes.update(json.loads(read(HERE / group / "名单.json")))
        slots.update(regions(ART / ("regions_" + group.lower() + ".gd")))
        for row in read(HERE / group / "提示词与说明.md").splitlines():
            found = re.match(r"^\|\s*\[(sky\d\d)\]", row)
            if not found:
                continue
            cells = [v.strip() for v in row.strip("|").split("|")]
            hero, concept = cells[4:6] if group == "A" else cells[3].split(" · ", 1)
            concepts[found[1]] = (hero, concept)
    habitat = read(GAME / "core/habitats.gd").split("const SECONDARY")[0]
    locations = {key: [ZONES[zone], place] for key, zone, place in
                 re.findall(r'"(sky\d\d)"\s*:\s*\[\s*"(\w+)"\s*,\s*"([^"]+)"', habitat)}
    entries = []
    for line in read(HERE / "英雄与家族.md").splitlines():
        if not re.match(r"^\|\s*\d+\s*\|", line):
            continue
        number, hero, element, family, rare, move, ultimate = map(str.strip, line.strip("|").split("|"))
        number = int(number)
        key = f"sky{number-68:02d}"
        stages, key_link = re.fullmatch(r"\[(.+)\]\(.*?/(sky\d+)\.png\)", family).groups()
        info = notes[key]
        if key != key_link or [s.strip() for s in stages.split("→")] != info[:3] or rare != info[3]:
            raise ValueError(f"{key} 与名单里的族名或珍稀名不一致")
        cuts = slots.get(key, [])
        size = sheet(key, cuts)
        if concepts[key][0] != hero:
            raise ValueError(f"{key} 的英雄灵感与美术说明不符")
        entries.append(dict(no=number, key=key, hero=hero, concept=concepts[key][1], element=element, names=info[:3],
                            rare=rare, bio=info[4], story=info[5], color="#" + info[6],
                            site=locations[key], move=move.split(" · ", 1), ult=ultimate.split(" · ", 1),
                            size=size, cuts=cuts if size else []))
    entries.sort(key=lambda e: e["no"])
    if [e["no"] for e in entries] != list(range(69, 89)) or len({e["hero"] for e in entries}) != 20:
        raise ValueError("需要 69–88 连续二十族，每族对应一位不同英雄")
    if any(len(e[k]) != 2 for e in entries for k in ("move", "ult")):
        raise ValueError("专属技和终极技均需包含名称及说明")
    return entries


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="只读检查图册是否最新")
    parser.add_argument("--strict", action="store_true", help="若有缺图或缺取区则退出，保留现有图册")
    options = parser.parse_args()
    entries = collect()
    pending = [e["key"] for e in entries if not e["cuts"]]
    print(f"families={len(entries)} art={sum(bool(e['size']) for e in entries)} "
          f"cuts={sum(len(e['cuts']) for e in entries)}/120 pending={','.join(pending) or '-'}")
    if pending and options.strict:
        raise SystemExit("仍有画稿或取区待补齐")
    original = read(OUT)
    start = '<script id="families" type="application/json">'
    left, old = original.split(start)
    _, right = old.split("</script>", 1)
    data = json.dumps(entries, ensure_ascii=False, separators=(",", ":")).replace("<", r"\u003c")
    result = left + start + data + "</script>" + right
    if result != original:
        if options.check:
            raise SystemExit("图册数据待刷新")
        OUT.write_text(result, encoding="utf-8", newline="\n")
    print("OK", OUT.name)


if __name__ == "__main__":
    main()
