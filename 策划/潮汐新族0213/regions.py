"""Read-only PNG audit. Regenerate Godot metadata with --write. No artwork is edited."""
from pathlib import Path
from hashlib import sha256
import sys
from PIL import Image
import numpy as np

BASE = Path(__file__).resolve().parent
ART = BASE.parents[1] / 'game/art/tidal'
# Near-eye centres in the original 1536x1024 source sheets, before atlas packing.
EYES = {
    "bay01": [[207,265],[654,181],[1128,137],[208,779],[651,693],[1124,652]],
    "bay02": [[194,262],[605,214],[1089,175],[192,782],[590,733],[1086,690]],
    "bay03": [[164,304],[564,256],[1021,207],[151,813],[548,758],[1013,713]],
    "bay04": [[201,346],[617,330],[1185,309],[198,852],[614,831],[1150,806]],
    "bay05": [[171,326],[560,294],[1098,302],[166,826],[520,797],[1079,799]],
    "bay06": [[154,308],[543,282],[1038,224],[153,818],[534,804],[1038,652]],
    "bay07": [[188,291],[599,270],[1187,312],[171,816],[575,783],[1082,672]],
    "bay08": [[216,334],[660,321],[1191,338],[215,847],[659,826],[1184,831]],
    "bay09": [[175,286],[540,270],[1024,199],[170,802],[524,780],[1001,773]],
    "bay10": [[178,321],[586,323],[1066,307],[178,834],[583,836],[1067,837]],
}
# Horizontal gutter between normal and rare, then two x gutters per row.
GUTTERS = [
    (504, 430, 890, 430, 881), (483, 409, 907, 399, 892),
    (466, 426, 922, 420, 918), (512, 418, 933, 414, 909),
    (471, 416, 905, 396, 866), (478, 402, 906, 398, 922),
    (477, 436, 916, 395, 883), (493, 466, 963, 460, 956),
    (496, 397, 876, 398, 871), (463, 415, 894, 400, 889)
]
rows = ['extends RefCounted', '## 由策划/潮汐新族0213/regions.py 读取透明通道和眼位生成。', 'const CUTS := {']
for (family, eyes), (h, a, b, c, d) in zip(EYES.items(), GUTTERS, strict=True):
    file = ART / (family + '.png')
    orig = BASE / '原图' / file.name
    data = np.asarray(Image.open(file))
    assert data.shape == (1024, 1536, 4)
    alpha = data[:, :, 3]
    if family == 'bay07':
        other = np.asarray(Image.open(orig))
        assert np.array_equal(data[576:966,414:894], other[576:966,438:918])
        visible = alpha >= 16
        assert np.array_equal(data[visible], other[other[:,:,3] >= 16])
    else:
        assert file.read_bytes() == orig.read_bytes()
    rows.append(f'\t"{family}": [')
    count = 0
    for j, (px, py) in enumerate(eyes):
        if family == 'bay07' and j == 4:
            px -= 24
        x0, x1 = ([0,a,b,1536] if j < 3 else [0,c,d,1536])[j%3:j%3+2]
        y0, y1 = (0, h) if j < 3 else (h, 1024)
        yy, xx = np.where(alpha[y0:y1,x0:x1] >= 16)
        x, y = int(xx.min())+x0-3, int(yy.min())+y0-3
        w, ht = int(xx.max())+x0+4-x, int(yy.max())+y0+4-y
        assert x >= x0 and y >= y0 and x+w <= x1 and y+ht <= y1, (family,j,x,y,w,ht)
        assert x < px < x+w and y < py < y+ht and alpha[py,px] >= 128, (family,j,px,py)
        assert len(xx) > 10000
        count += len(xx)
        rows.append(f'\t\t[Rect2({x}, {y}, {w}, {ht}), true, Vector2({(px-x)/w:.5f}, {(py-y)/ht:.5f})],')
    assert count == (alpha >= 16).sum()
    rows.append('\t],')
    print(f'{family} 6/6 {count} {sha256(orig.read_bytes()).hexdigest()[:12]}')
rows.append('}')
body = '\n'.join(rows)+'\n'
target = ART/'regions.gd'
if '--write' in sys.argv:
    target.write_text(body, encoding='utf-8', newline='\n')
else:
    assert body == target.read_text('utf-8')
print('PASS: 10 families, 60 complete sprites, source pixels and eyes verified.')
