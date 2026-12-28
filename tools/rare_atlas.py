"""Read alpha and Godot metadata. PNGs travel verbatim, only the region data changes."""
from pathlib import Path
import re, json, shutil, argparse
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT/'game'
ART = GAME/'art'
BASE = ROOT/'策划'/'珍稀形态量产0211'
PLAN = json.loads((BASE/'清单.json').read_text('utf-8-sig'))
NAMES, LOCKS = PLAN['families'], PLAN['selected']
KEYS = list(LOCKS)+[i for i in NAMES if i not in LOCKS]
ELEMENTS = dict(re.findall(r'"(\w+)":\s*\["[^"]+","(.)",\d+', (GAME/'battle/species.gd').read_text('utf-8-sig')))
CARDS = {k:dict(code=k, labels=NAMES[k], type=ELEMENTS[k], art=[]) for k in KEYS}
def sheet_path(key):
    folder = '修订' if key in ('A03','A06') else '画稿'
    return BASE/folder/(key+'.png')

SHEETS = {key:(sheet_path(key),v['columns'],v['rows'],v['slots']) for key,v in sorted(PLAN['sheets'].items())}
for k,(pick,title) in LOCKS.items():
    SHEETS[pick] = (BASE/'定稿'/(pick+'.png'),1,1,[k+'_'+str(len(NAMES[k])-1)])
    CARDS[k]['lock'] = pick
    assert (BASE.parent/'珍稀形态0211'/(pick+'.png')).read_bytes() == SHEETS[pick][0].read_bytes()
def copy_original(src,dest):
    if not dest.exists() or dest.read_bytes()!=src.read_bytes():
        dest.parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(src,dest)
def normal():
    pieces={}
    for f in ['atlas','local']:
        for k,base,xywh in re.findall(r'"(\w+_\d)":\s*\["(\w+)", Rect2\(([^)]+)\)',(ART/'evolution'/(f+'.gd')).read_text('utf-8-sig')):
            pieces[k]=(ART/'evolution'/(base+'.png'), [int(a) for a in xywh.split(',')])
    for f in ['roster','cases']:
        for id,rect in re.findall(r'"(\w+)":\s*Rect2\(([\d, ]+)\)',(ART/'duel'/(f+'.gd')).read_text('utf-8-sig')):
            if id not in NAMES: continue
            k = id+'_0'
            if id.startswith('ex'):
                path = ART/'duel/wave1'/(id+'.png')
                k = id+'_'+str(len(NAMES[id])-1)
            elif id in ['tide','ember']: path = ART/'duel/practice.png'
            elif id in ['lamp','oat']: path = ART/'duel/coast.png'
            else: path = ART/'young'/(id+'.png')
            pieces[k]=(path, [int(a) for a in rect.split(',')])
    for id in NAMES:
        if not id.startswith('ex'): continue
        key = id+'_'+str(len(NAMES[id])-1)
        if key not in pieces:
            path=ART/'duel/wave2'/(id+'.png')
            with Image.open(path) as im: pieces[key]=(path,[0,0,*im.size])
    assert len(pieces)==164
    for key,(path,rect) in pieces.items():
        with Image.open(path) as im:
            copy_original(path,BASE/'普通版'/path.name)
            assert rect[0]+rect[2]<=im.width and rect[1]+rect[3]<=im.height
            yield key,['普通版/'+path.name,*rect,*im.size]

def splits(mask,n):
    # Search a clear gutter in the actual silhouette profile. Early forms often need less space.
    m=mask.astype(int)
    spans=np.flatnonzero(np.diff(np.r_[0,(m==0)*1,0])).reshape(-1,2)
    coords=[0]
    for i in range(1,n):
        mid=len(m)*i/n
        eligible=[(a,b) for a,b in spans if abs((a+b)/2-mid)<(len(m)/n)*.41]
        if eligible:
            a,b=max(eligible,key=lambda t:min(40,t[1]-t[0])-.16*abs(sum(t)*.5-mid))
            coords.append(int((a+b)*.5))
        else:
            low=int(mid-len(m)*.4/n)
            high=int(mid+len(m)*.4/n)
            coords.append(int(low+np.argmin(m[low:high]+abs(np.arange(low,high)-mid)*.035)))
    coords.append(len(m))
    return coords

def regions(code,src,cols,rows,slots,verbose):
    with Image.open(src) as im:
        assert im.mode=='RGBA', (src,im.mode)
        alpha=np.asarray(im)[:,:,3]
        w,h=im.size
        out=[]
        solid=alpha>=4
        ys=splits(solid.sum(axis=1),rows)
        if verbose: print(code,w,h,'rows',ys,end=' ')
        for row,(top,bot) in enumerate(zip(ys,ys[1:])):
            xs=splits(solid[top:bot,:].sum(axis=0),cols)
            if verbose: print(xs,end=' ')
            for col,(l,r) in enumerate(zip(xs,xs[1:])):
                key=slots[row*cols+col]
                if solid[top:bot,l:r].sum() < 4500: raise ValueError(key+' missing')
                iy,ix=np.nonzero(solid[top:bot,l:r])
                a,b,c,d=int(ix.min()+l),int(iy.min()+top),int(ix.max()+1+l),int(iy.max()+1+top)
                edge=min(a-l,b-top,r-c,bot-d)
                if edge<2: print('TIGHT',key,(a-l,b-top,r-c,bot-d),end=' ')
                x=max(l,a-3)
                y=max(top,b-3)
                right=min(r,c+3)
                bottom=min(bot,d+3)
                out.append((key,[src.relative_to(BASE).as_posix(),x,y,right-x,bottom-y,w,h]))
        if verbose: print()
        return out

def inspect(data):
    tmp=ROOT/'.tools/p18-atlas-00'
    tmp.mkdir(parents=True,exist_ok=True)
    html='<meta charset=utf-8><style>body{background:#182d40;color:white;margin:0;font:14px system-ui}section{display:grid;grid-template-columns:repeat(6,250px);grid-auto-rows:230px}figure{margin:2px;position:relative;display:grid;place-items:center;background:#395367}figure b{position:absolute;top:2px;left:4px}aside{position:relative;overflow:hidden;outline:1px dashed #6494a1;margin-top:16px}img{position:absolute}i{position:absolute;z-index:3;inset:0;background-size:25% 25%;background-image:linear-gradient(90deg,#ffd07355 1px,transparent 1px),linear-gradient(#ffd07355 1px,transparent 1px)}</style>'
    for k,items in list(data.items())+[('selected',sum([data[p] for p,_ in LOCKS.values()],[]))]:
        html+='<section id="'+k+'">'
        for i,(key,(ref,x,y,w,h,sw,sh)) in enumerate(items):
            scale=min(230/w,194/h)
            html+=f'<figure><b>{k} {key}</b><aside style="width:{w*scale}px;height:{h*scale}px"><img style="width:{sw*scale}px;height:{sh*scale}px;left:{-x*scale}px;top:{-y*scale}px" src="{(BASE/ref).as_uri()}"><i></i></aside></figure>'
        html+='</section>'
    (tmp/'review.html').write_text(html+'<script>for(const el of document.querySelectorAll("section")) if(!location.hash.slice(1).split(",").includes(el.id))el.remove()</script>','utf-8')

def emit(data):
    meta={}
    for group in "ABCD":
        item=BASE/'画稿'/(group+'.json')
        if item.exists():
            group_data=json.loads(item.read_text('utf-8-sig'))
            assert not set(meta)&set(group_data)
            assert set(group_data)=={slot.split('_')[0] for i,sheet in SHEETS.items() if i.startswith(group) for slot in sheet[-1]}
            meta.update(group_data)
    config = json.loads((BASE/'镜头.json').read_text('utf-8-sig'))
    cuts={}
    source=['extends RefCounted','## 本文件由 tools/rare_atlas.py 从透明原件与镜头校准表生成。','const STORY := {']
    for id in KEYS:
        title,story=meta[id]
        if id in LOCKS: assert title==LOCKS[id][1],(id,title)
        CARDS[id].update(title=title,story=story)
        source.append('\t"'+id+'": '+json.dumps([title,story],ensure_ascii=False)+',')
    source.extend(['}','const CUTS := {'])
    for name,records in data.items():
        src=SHEETS[name][0]
        copy_original(src,ART/'rare/sheets'/src.name)
        eyes=config[name].split()
        assert len(eyes)==len(records),(name,eyes)
        for (key,row),point in zip(records,eyes):
            id,stage=key.split('_')
            left='r' not in point
            point=point.rstrip('r')
            assert len(point)==4 and point.isdigit()
            x,y=int(point[:2])/100,int(point[-2:])/100
            color=config['accent'][id]
            with Image.open(src) as im:
                ix=round(row[1]+x*row[3])
                iy=round(row[2]+y*row[4])
                if im.getpixel((ix,iy))[-1]<55: print('CHECK FOCUS',key,ix,iy)
            cuts[key]=row
            source.append('\t"%s": ["%s", Rect2(%d,%d,%d,%d), %s, Vector2(%.2f,%.2f), Color("%s")],'%(key,name,*row[1:5],str(left).lower(),x,y,color))
    source.append('}')
    assert len(cuts)==164
    (ART/'rare/regions.gd').write_text('\n'.join(source)+'\n','utf-8')
    ordinary=dict(normal())
    for id,v in CARDS.items():
        for i in range(len(v['labels'])):
            key=id+'_'+str(i)
            v['art'].append([ordinary[key],cuts[key]])
    (BASE/'索引.js').write_text('const ALBUM = '+json.dumps(list(CARDS.values()),ensure_ascii=False,indent=None)+';\n','utf-8')
    (BASE/'切区.json').write_text(json.dumps(cuts,ensure_ascii=False,indent=1)+'\n','utf-8')
    print(len(CARDS),'families',len(cuts),'stages',len(data),'sheets')

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--emit',action='store_true')
    parser.add_argument('--verbose',action='store_true')
    opt=parser.parse_args()
    data={}
    for code,spec in SHEETS.items():
        if not spec[0].exists(): continue
        data[code]=regions(code,*spec,opt.verbose)
    if not opt.emit: inspect(data)
    print(len(data),'sheets,',sum(map(len,data.values())),'forms')
    if opt.emit: emit(data)
