"""从只读 RGBA 图集和目视近眼像素复核裁框。--write 仅更新乙组 CUTS。"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

here = Path(__file__).resolve().parent
art = here.parents[2] / "game/art/amberkin"
eyes = json.loads((here / "眼位.json").read_text(encoding="utf-8"))
stages = {f"sun{i}": n for i, n in enumerate([3, 3, 3, 3, 2, 1, 3, 1, 2, 3], start=11)}
assert list(eyes) == list(stages)
out = ['extends RefCounted', '## 琥珀沙海 11–20。先普通后珍稀，各排按实际阶段取图。', 'const CUTS := {']


def spans(mask, count):
    edges = np.flatnonzero(np.diff(np.r_[False, mask, False]))
    assert len(edges) == 2 * count, edges
    return edges.reshape(-1, 2).tolist()


for family, anchors in eyes.items():
    cols = stages[family]
    assert len(anchors) == cols * 2
    path = art / (family + ".png")
    assert (here / "原图" / path.name).read_bytes() == path.read_bytes()
    with Image.open(path) as atlas:
        assert atlas.mode == "RGBA"
        width, height = atlas.size
        alpha = np.asarray(atlas)[:, :, 3]
    mask = alpha >= 16
    covered = np.zeros_like(mask)
    out.append(f'\t"{family}": [')
    for row, (a, b) in enumerate(spans(mask.any(1), 2)):
        edges = spans(mask[a:b].any(0), cols)
        for col, (l, r) in enumerate(edges):
            ys = np.where(mask[a:b, l:r])[0]
            assert ys.size > 10000
            # 每侧尽量加 3 px。相邻两格间距不足 6 px 时共用缝隙中线。
            prev = (edges[col-1][1] + l) // 2 if col else 0
            end = (r + edges[col+1][0]) // 2 if col+1 < cols else width
            x, y = max(l - 3, prev), a + int(ys.min()) - 3
            w, h = min(r + 3, end) - x, a + int(ys.max()) + 4 - y
            assert x >= 0 and y >= 0 and x + w <= width and y + h <= height
            rect = np.s_[y:y+h, x:x+w]
            assert not covered[rect].any() and mask[rect].sum() == ys.size
            assert not mask[rect][[0, -1], :].any() and not mask[rect][:, [0, -1]].any()
            covered[rect] = True
            px, py = anchors[row*cols + col]
            assert x < px < x+w and y < py < y+h and alpha[py, px] >= 230
            out.append(f'\t\t[Rect2({x}, {y}, {w}, {h}), true, Vector2({(px-x)/w:.5f}, {(py-y)/h:.5f})],')
    assert not (mask & ~covered).any()
    out.append('\t],')
    print(f"{family} {width}x{height} {cols}x2. Alpha>=16: {mask.sum()} px.")

text = "\n".join(out + ["}", ""])
target = art / "regions_b.gd"
if "--write" in sys.argv:
    target.write_text(text, encoding="utf-8", newline="\n")
else:
    assert target.read_text(encoding="utf-8") == text
print("AMBERKIN_B PASS 10 RGBA sheets, 48 separate cuts, 48 opaque near-eye coordinates.")
