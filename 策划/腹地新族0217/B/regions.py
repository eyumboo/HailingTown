"""从只读的原图和目视近眼像素生成 CUTS。--write 只更新乙组的取图表。"""
import json
import re
import sys
from pathlib import Path
from hashlib import sha256

import numpy as np
from PIL import Image

here = Path(__file__).resolve().parent
art = here.parents[2] / "game/art/bloom"
rare = json.loads((here / "珍稀.json").read_text(encoding="utf-8"))
eyes = json.loads((here / "眼位.json").read_text(encoding="utf-8"))
assert list(rare) == list(eyes) == [f"bud{i:02}" for i in range(7, 13)]
out = ['extends RefCounted', '## 巨兽腹地 07–12。普通三阶、珍稀三阶，使用策划/腹地新族0217/B/regions.py 核对。', 'const CUTS := {']


def spans(mask, expected):
    edges = np.flatnonzero(np.diff(np.r_[False, mask, False]))
    assert len(edges) == 2 * expected, edges
    return edges.reshape(-1, 2).tolist()


for family, anchors in eyes.items():
    assert len(anchors) == 6 and len(rare[family]) == 3 and re.fullmatch(r"[0-9a-fA-F]{6}", rare[family][2])
    path = art / (family + ".png")
    data = path.read_bytes()
    assert (here / "原图" / path.name).read_bytes() == data
    with Image.open(path) as atlas:
        assert atlas.mode == "RGBA" and atlas.size == (1536, 1024)
        alpha = np.asarray(atlas)[:, :, 3]
    mask = alpha >= 16
    if family == "bud07":
        # 右端 17 px 宽的浅色斑与上排尾鳍之间有完全独立的竖缝。只排除空隙外的斑点。
        assert not mask[:500, 1516:1519].any()
        assert mask[:500, 1519:].sum() == 623
        mask[:500, 1519:] = False
    covered = np.zeros_like(mask)
    out.append(f'\t"{family}": [')
    for row, (a, b) in enumerate(spans(mask.any(1), 2)):
        for col, (l, r) in enumerate(spans(mask[a:b].any(0), 3)):
            ys = np.where(mask[a:b, l:r])[0]
            assert ys.size > 10000
            x = l - 3
            y = a + int(ys.min()) - 3
            if y < 0:
                # 上沿六像素是极淡的透明晕边。第一行也保留在矩形内。
                assert family == "bud11" and row == 0 and col == 2 and alpha[0].max() < 32
                y = 0
            w, h = r + 3 - x, a + int(ys.max()) + 4 - y
            assert x >= 0 and y >= 0 and x + w <= 1536 and y + h <= 1024
            rect = np.s_[y:y+h, x:x+w]
            assert not covered[rect].any() and mask[rect].sum() == ys.size
            covered[rect] = True
            px, py = anchors[row*3 + col]
            assert x < px < x+w and y < py < y+h and alpha[py, px] >= 200
            out.append(f'\t\t[Rect2({x}, {y}, {w}, {h}), true, Vector2({(px-x)/w:.5f}, {(py-y)/h:.5f})],')
    assert not (mask & ~covered).any()
    out.append('\t],')
    print(f"{family}: 6/6 forms. Alpha>=16: {mask.sum()} target px. Source sha256={sha256(data).hexdigest()}")

text = "\n".join(out + ["}", ""])
target = art / "regions_b.gd"
if "--write" in sys.argv:
    target.write_text(text, encoding="utf-8", newline="\n")
else:
    assert target.read_text(encoding="utf-8") == text
print("BLOOM_B PASS 6 RGBA sheets, 36 separate cuts, 36 opaque near-eye coordinates.")
