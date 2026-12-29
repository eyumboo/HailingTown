"""Inspect source alpha and export Godot cut metadata only."""
from pathlib import Path
import sys
import json
from hashlib import sha256
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ART = HERE.parents[2] / 'game/art/stratus'
names = json.loads((HERE/'名单.json').read_text('utf-8-sig'))
eyes = json.loads((HERE/'眼位.json').read_text('utf-8-sig'))
assert list(names) == ['sky%02d'%i for i in range(1,11)]
assert set(names) == set(eyes)
rows = ['extends RefCounted','## 浮空群岛 01–10。每族前三格普通、后三格珍稀。坐标由各图透明边缘和近眼位置标定。','const CUTS := {']
def intervals(mask):
    occupied = np.flatnonzero(mask)
    return [part for part in np.split(occupied,np.flatnonzero(np.diff(occupied)>1)+1) if len(part)>0]

for family in names:
    src = HERE / '原图' / (family+'.png')
    dst = ART / (family+'.png')
    assert src.read_bytes()==dst.read_bytes(), family
    pixels = np.asarray(Image.open(dst))
    assert pixels.ndim==3 and pixels.shape[2]==4, family
    alpha = pixels[:,:,3]
    hh,ww = alpha.shape
    body = alpha>=16
    yspans = intervals(body.any(1))
    assert len(yspans)==2, (family,[(s[0],s[-1]) for s in yspans])
    rows.append(f'\t"{family}": [')
    assert len(eyes[family]) == 6
    amount=0
    for r,yrange in enumerate(yspans):
        upper=int(yrange[0])
        lower=int(yrange[-1])+1
        xspans = intervals(body[upper:lower].any(0))
        assert len(xspans)==3, (family,r,[(s[0],s[-1]) for s in xspans])
        for col,xrange in enumerate(xspans):
            slot=r*3+col
            px,py = eyes[family][slot]
            left,right = int(xrange[0]),int(xrange[-1])+1
            ys,xs=np.where(body[upper:lower,left:right])
            assert len(ys)>10000
            top,bottom=upper+int(ys.min()),upper+int(ys.max())+1
            assert min(left,top,ww-right,hh-bottom)>=2,(family,slot,'edge')
            pad=2
            x,y=left-pad,top-pad
            w,h=right-left+2*pad,bottom-top+2*pad
            assert x<px<x+w and y<py<y+h and alpha[py,px]>=160,(family,slot,'eye',px,py)
            assert body[y:y+h,x:x+w].sum()==len(ys),(family,slot,'overlap')
            amount+=len(ys)
            rows.append(f'\t\t[Rect2({x}, {y}, {w}, {h}), true, Vector2({(px-x)/w:.5f}, {(py-y)/h:.5f})],')
    rows.append('\t],')
    assert amount==int(body.sum()),(family,'missing')
    print(f'{family} 6/6 {ww}x{hh} pixels={amount} sha256={sha256(src.read_bytes()).hexdigest()}')
rows.append('}')
body='\n'.join(rows)+'\n'
target=ART/'regions_a.gd'
if '--write' in sys.argv:
    target.write_text(body,encoding='utf-8',newline='\n')
else:
    assert target.read_text('utf-8')==body
print("PASS: 10 families, 60 unique regions, all eyes and visible pixels verified.")
