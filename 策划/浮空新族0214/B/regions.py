"""Read the atlas and near-eye coordinates. Only --write regenerates Godot metadata."""
from hashlib import sha256
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image


HERE = Path(__file__).resolve().parent
ART = HERE.parents[2] / 'game/art/stratus'
names = json.loads((HERE / '名单.json').read_text(encoding='utf-8'))
eyes = json.loads((HERE / '眼位.json').read_text(encoding='utf-8'))
assert list(names) == [f'sky{i:02}' for i in range(11, 21)] == list(eyes)
lines = ['extends RefCounted', '## 浮空群岛 11–20。前三格普通、后三格珍稀。由策划/浮空新族0214/B/regions.py 生成。', 'const CUTS := {']


def spans(occupied, expected):
    # Half-open runs in the alpha projection, with no assumption of equal cell widths.
    edges = np.flatnonzero(np.diff(np.r_[False, occupied, False]))
    assert len(edges) == 2 * expected, edges
    return edges.reshape(-1, 2).tolist()


for family in names:
    assert len(names[family]) == 7 and len(eyes[family]) == 6
    path = ART / f'{family}.png'
    raw = (HERE / '原图' / path.name).read_bytes()
    assert raw == path.read_bytes(), family
    with Image.open(path) as image:
        assert image.mode == 'RGBA' and image.size == (1536, 1024)
        alpha = np.asarray(image)[:, :, 3]
    visible = alpha >= 16
    covered = np.zeros_like(visible)
    lines.append(f'\t"{family}": [')
    for r, (top, bottom) in enumerate(spans(visible.any(1), 2)):
        for col, (left, right) in enumerate(spans(visible[top:bottom].any(0), 3)):
            slot = 3*r + col
            px, py = eyes[family][slot]
            ys = np.nonzero(visible[top:bottom, left:right])[0]
            assert len(ys) > 10000
            x = left - 3
            y = top + int(ys.min()) - 3
            if y < 0:
                # sky16 has a faint fringe at row zero. Keep the fringe and the source intact.
                assert family == 'sky16' and slot == 2 and alpha[0].max() < 32
                y = 0
            w = right + 3 - x
            h = top + int(ys.max()) + 4 - y
            assert 0 <= x and 0 <= y and x+w <= 1536 and y+h <= 1024
            area = np.s_[y:y+h, x:x+w]
            assert not covered[area].any() and visible[area].sum() == len(ys)
            covered[area] = True
            assert x < px < x+w and y < py < y+h and alpha[py, px] >= 200, (family, slot, px, py)
            lines.append(f'\t\t[Rect2({x}, {y}, {w}, {h}), true, Vector2({(px-x)/w:.5f}, {(py-y)/h:.5f})],')
    assert not (visible & ~covered).any(), family
    lines.append('\t],')
    print(f'{family} 6/6 {visible.sum()} px sha256={sha256(raw).hexdigest()}')

content = '\n'.join(lines + ['}', ''])
target = ART / 'regions_b.gd'
if '--write' in sys.argv:
    target.write_text(content, encoding='utf-8', newline='\n')
else:
    assert target.read_text(encoding='utf-8') == content
print('STRATUS_B PASS 10 source sheets, 60 nonoverlapping cuts, 60 eye anchors and all alpha >= 16 pixels verified.')
