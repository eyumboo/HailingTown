// 海铃镇 0.2.3 · 三套战斗界面静态设计，共用原图和同一战斗快照。
// Node.js + @napi-rs/canvas。只读取项目贴图，输出目录固定为本文件所在位置。
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {createCanvas, loadImage, Path2D, GlobalFonts} = require('@napi-rs/canvas');
const scale = 1.5;
const file = name => path.resolve(__dirname,name);
const arts = {
  cave: '../../game/ui/vault_duel.png',
  otter: '../../game/art/evolution/local01.png',
  turtle: '../../game/art/evolution/warden.png'
};
const actors = [
  {name:'回澜巨獭', lv:10, type:'水', hp:116, max:187, ep:4, act:100, speed:20,
   image:'otter', crop:[594,640,647,545], face:[983,773,216,216]},
  {name:'潮钟巨龟', lv:8, type:'土', hp:332, max:520, ep:3, act:70, speed:10,
   image:'turtle', crop:[1,9,1239,1223], face:[-5,365,475,475]}
];
const status = '灼伤';
const effects = ['护盾 6',status+' 2 次'];
const danger = '首领蓄力';
const caution = '当心重击';
const moves = [
  {name:'撞击', type:'无', kind:'物理', icon:'hit', cost:0, power:15, factor:1},
  {name:'水流击', type:'水', kind:'特殊', icon:'wave', cost:2, power:24, factor:1.5},
  {name:'防御', type:'无', kind:'减伤 50%', icon:'guard', cost:0, power:0},
  {name:'贝心回潮', type:'水', kind:'特殊', icon:'shell', cost:3, power:29, factor:1.5},
  {name:'换人', kind:'消耗本次行动', icon:'swap', bar:50}
];
const selected = 3, move = moves[selected];
moves.filter(m=>m.power).forEach(m=>{
  const ratio = m.kind==='物理' ? (20+48)/(20+40) : (20+67)/(20+36);
  m.damage = Math.min(actors[1].hp,Math.round(m.power * m.factor * ratio));
});
const dmg = move.damage, heal = Math.min(actors[0].max-actors[0].hp,Math.round(dmg/2));
const adv = '水克土 ×'+move.factor, switchCost = moves[4].kind, switchBar = '上场行动条 '+moves[4].bar+'%';
// 对齐 Battle.forecast()。扣除当前行动后再看四次出手，不读取敌方选招。
function turnOrder() {
  const bars = actors.map(a=>a.act), order=[];
  assert(actors.every(a=>a.speed>0));
  if(bars[0]>=100)bars[0]-=100;
  while (order.length<4) {
    const i=bars.findIndex(n=>n>=100);
    if(i<0){actors.forEach((a,k)=>bars[k]+=a.speed); continue;}
    bars[i]-=100;
    order.push(i);
  }
  return order;
}
const order=turnOrder();
const art = {}, icons = {};
let c, mode, labels, spriteRects;
const WHITE='#fffefa', SEA='#034853', DARK='#082036', GOLD='#ffce51', TEAL='#1cdbc2';
const ui='"Microsoft YaHei", "Noto Sans SC"', num='"Segoe UI", "Microsoft YaHei"';
const heavy='"Impact", "Microsoft YaHei"';
function saved(fn){ c.save(); fn(); c.restore(); }
function at(x,y,fn,angle=0){saved(()=>{c.translate(x,y);c.rotate(angle*Math.PI/180);fn();});}
function alpha(value,fn){saved(()=>{c.globalAlpha*=value;fn();});}
function shadow(color,y,blur,fn,x=0){
  saved(()=>{c.shadowColor=color;c.shadowOffsetX=x*scale;c.shadowOffsetY=y*scale;c.shadowBlur=blur*scale;fn();});
}
function gradient(x1,y1,x2,y2,...colors) {
  const g=c.createLinearGradient(x1,y1,x2,y2);
  colors.forEach((k,i)=>g.addColorStop(i/(colors.length-1),k)); return g;
}
function down(y,h,...cols){return gradient(0,y,0,y+h,...cols);}
function across(x,w,...cols){return gradient(x,0,x+w,0,...cols);}
function glow(x,y,r,color){
  const g=c.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,color);g.addColorStop(1,'#00000000');
  rect(x-r,y-r,r*2,r*2,g);
}
function paint(color,stroke,w=1){
  if(color){c.fillStyle=color;c.fill();}
  if(stroke){c.strokeStyle=stroke;c.lineWidth=w;c.stroke();}
}
function rect(x,y,w,h,color){c.fillStyle=color;c.fillRect(x,y,w,h);}
function rounded(x,y,w,h,r,fill,edge,weight){c.beginPath();c.roundRect(x,y,w,h,r);paint(fill,edge,weight);}
function oval(x,y,rx,ry,fill,edge,w){c.beginPath();c.ellipse(x,y,rx,ry,0,0,Math.PI*2);paint(fill,edge,w);}
function dot(x,y,r,fill,edge,w){oval(x,y,r,r,fill,edge,w);}
function poly(list,fill,edge,w){
  c.beginPath();c.moveTo(list[0],list[1]);
  for(let j=2;j<list.length;j+=2)c.lineTo(list[j],list[j+1]);
  c.closePath();paint(fill,edge,w);
}
function line(x1,y1,x2,y2,color,w=1){
  c.beginPath();c.moveTo(x1,y1);c.lineTo(x2,y2);paint(null,color,w);
}
function pathD(d,fill,edge,w=1){
  const p=new Path2D(d);
  if(fill){c.fillStyle=fill;c.fill(p);}
  if(edge){c.strokeStyle=edge;c.lineWidth=w;c.stroke(p);}
}
function bevel(x,y,w,h,r,f,s,t){
  const v=Math.max(1,Math.round(r*.26)), m=Math.round(r*.54);
  poly([x+r,y,x+w-r,y,x+w-r,y+v,x+w-m,y+v,x+w-m,y+m,x+w-v,y+m,x+w-v,y+r,x+w,y+r,
   x+w,y+h-r,x+w-v,y+h-r,x+w-v,y+h-m,x+w-m,y+h-m,x+w-m,y+h-v,x+w-r,y+h-v,x+w-r,y+h,
   x+r,y+h,x+r,y+h-v,x+m,y+h-v,x+m,y+h-m,x+v,y+h-m,x+v,y+h-r,x,y+h-r,
   x,y+r,x+v,y+r,x+v,y+m,x+m,y+m,x+m,y+v,x+r,y+v],f,s,t);
}
function cut(x,y,w,h,r,f,s,t){
  poly([x+r,y,x+w-r,y,x+w,y+r,x+w,y+h-r,x+w-r,y+h,x+r,y+h,x,y+h-r,x,y+r],f,s,t);
}
function rhomb(x,y,r,f,s,w){poly([x,y-r,x+r,y,x,y+r,x-r,y],f,s,w);}
function spark(x,y,r,color){
  poly([x,y-r,x+r*.2,y-r*.22,x+r,y,x+r*.2,y+r*.22,x,y+r,x-r*.2,y+r*.22,x-r,y,x-r*.2,y-r*.22],color);
}
function text(value,x,y,size,col,align='left',weight=700,face=ui,outline=null,sw=0,max=Infinity){
  const s=String(value);
  c.font=Math.round(weight/100)*100+' '+size+'px '+face;
  c.textAlign=align;c.textBaseline='alphabetic';
  const mt=c.measureText(s);
  const offset=(mt.actualBoundingBoxAscent-mt.actualBoundingBoxDescent)/2;
  if(mt.width>max+.1)throw Error(mode+' 文字超宽 '+s+' '+mt.width.toFixed(1)+' > '+max);
  if(outline){c.strokeStyle=outline;c.lineWidth=sw;c.strokeText(s,x,y+offset);}
  c.fillStyle=col;c.fillText(s,x,y+offset);
  if(labels){
    // 把当前变换后的文字框还原到 1280×720，供自检。
    const mx=c.getTransform(), left=x-(align==='center'?mt.width/2:align==='right'?mt.width:0);
    const h=mt.actualBoundingBoxAscent+mt.actualBoundingBoxDescent;
    const pt=[[left,y-h/2],[left+mt.width,y-h/2],[left,y+h/2],[left+mt.width,y+h/2]];
    const X=pt.map(([a,b])=>(mx.a*a+mx.c*b+mx.e)/scale),Y=pt.map(([a,b])=>(mx.b*a+mx.d*b+mx.f)/scale);
    labels.push({s,w:mt.width,x:Math.min(...X),y:Math.min(...Y),r:Math.max(...X),b:Math.max(...Y)});
  }
}
function mid(s,x,y,px,col,wt=700,face=ui,edge=null,sw=0,max=Infinity){text(s,x,y,px,col,'center',wt,face,edge,sw,max);}
function end(s,x,y,px,col,wt=700,face=ui,edge=null,sw=0,max=Infinity){text(s,x,y,px,col,'right',wt,face,edge,sw,max);}
function comic(s,x,y,px,ink,align='left',stroke=null,sw=0,font=ui){
  at(x,y,()=>{c.transform(1,0,-.13,1,0,0);text(s,0,0,px,ink,align,font===ui?700:900,font,stroke,sw);});
}
function slashLine(x,y,w,h,k,f,s,t){poly([x+k,y,x+w,y,x+w-k,y+h,x,y+h],f,s,t);}
function portrait(i,x,y,r,ring,weight=2,back=null){
  const u=actors[i];
  dot(x,y,r+weight,ring);
  dot(x,y,r,back||(i?'#f9c477':'#99eedf'));
  saved(()=>{c.clip();c.drawImage(art[u.image],...u.face,x-r,y-r,r*2,r*2);});
  dot(x,y,r-.5,null,WHITE,.9);
}
function fighter(i,x,foot,width,accent=false){
  const a=actors[i],h=width*a.crop[3]/a.crop[2];
  const r=[x-width/2,foot-h,width,h];spriteRects.push(r);
  oval(x,foot-6,width*.44,16,'#08213748');oval(x,foot-7,width*.34,11,'#08192e4c');
  if(!i||accent){
    const glowColor=i?'#ffa335':'#54ffec';
    oval(x,foot-5,width*.526,22,null,glowColor+'8c',2);
    oval(x,foot-5,width*.496,19,null,'#fdffef88',1);
    for(const k of [-1,1])spark(x+k*width*.49,foot-11,6,WHITE);
  }
  shadow('#06183490',4,4,()=>c.drawImage(art[a.image],...a.crop,...r));
}
function scene(style){
  c.drawImage(art.cave,0,-16,1280,720);
  rect(0,0,1280,520,down(0,505,'#00112e7a','#05295200','#0128400d','#04163227'));
  rect(0,0,1280,540,across(0,1280,'#0914365f','#012d4700','#102b4e00','#08213b00','#0915315f'));
  if(style==='B')rect(0,0,1280,520,down(0,500,'#06152e49','#03163129','#03284921','#04142c94'));
  glow(630,210,150,'#ffca474d');
  for(let i=1;i<46;i++){
    const x=(i*229)%1268,y=173+i*181%255;
    alpha(.28+(i%5)/10,()=>spark(x,y,(i%3)+1.8,i%3?'#b8fff7':'#ffea9c'));
  }
}
function icon(key,x,y,size){
  assert(icons[key],key);
  saved(()=>{c.imageSmoothingEnabled=false;c.drawImage(icons[key],x-size/2,y-size/2,size,size);});
}
function buildIcon(key,fn){
  const orig=c,b=createCanvas(64,64);
  c=b.getContext('2d');c.scale(2,2);c.lineJoin='round';c.lineCap='round';fn();icons[key]=b;c=orig;
}
function illustrations(){
  const out='#12304b',ice='#bcffff';
  buildIcon('wave',()=>{
    pathD('M2 26 Q6 25 10 13 C14 2 28 2 30 13 L29 17 L26 14 L24 17 L21 13 Q16 15 18 19 Q19 23 29 22 Q24 32 5 29 Z',
      down(6,22,'#afffff','#0cbbd6','#2851cc'),out,2.3);
    pathD('M3 26 Q9 24 13 13 Q8 29 24 26 Q18 29 6 28 Z','#5af9ff');
    pathD('M9 16 Q12 4 22 5 Q31 5 30 14 L27 12 L25 15 L23 12 L18 13 L19 10 L15 12 L15 10Z','#f0ffff');
    pathD('M16 21 Q13 13 22 14 C17 16 18 22 24 21 L28 20 L27 23 L21 24 Z','#9dfdfa');
    dot(7,10,2,ice,out,1);dot(5,17,1.2,WHITE);spark(23,5,3,WHITE);
  });
  buildIcon('hit',()=>{
    poly([2,19,8,16,5,6,14,12,20,2,21,11,30,6,25,15,31,20,22,22,21,30,14,24,5,29,9,21],
      '#ff7041','#431f37',2.1);
    poly([7,17,13,16,10,11,16,15,20,8,19,15,26,12,22,17,26,19,20,20,20,24,16,22,11,25,13,20],
      '#ffe13c');
    pathD('M2 25 L14 14 Q20 11 19 18 L10 26 L5 28 Z','#ffb036','#913529',1.6);
    pathD('M3 25 L14 16 L15 18 L6 26 Z','#fff7bb');
    spark(18,15,5,WHITE);rect(3,9,2,2,'#ffe878');rect(26,24,3,3,'#fd9443');
  });
  buildIcon('guard',()=>{
    const d='M16 2 L29 7 L27 18 Q26 25 16 30 Q6 25 5 18 L3 7 Z';
    pathD(d,down(3,27,'#fff9bd','#d9942b','#ffed83'),out,2.1);
    pathD('M16 6 L25 10 L24 18 Q23 22 16 26 Q9 22 8 18 L7 10 Z',
      across(7,18,'#2bced1','#218cbd','#213e84'),out,1.45);
    pathD('M16 7 L8 10 L9 18 L16 24 Z','#59e1d9');pathD('M16 9 L18 14 L22 16 L18 17 L16 22 L14 17 L10 16 L14 14 Z','#fff59a',out,1.2);
    pathD('M6 7 L16 3 L23 6',null,WHITE,1.3);spark(25,8,3,WHITE);
  });
  buildIcon('shell',()=>{
    pathD('M6 24 Q-1 19 6 11 L10 9 L8 16 Q6 20 14 23 L24 20 L30 18 L29 24 L26 27 L14 29 Z',
      '#11cbbe',out,2);
    pathD('M14 24 Q1 17 3 11 Q4 7 8 8 Q10 3 13 5 Q16 0 20 5 Q25 4 25 9 Q32 8 28 16 L21 24 Z',
      down(4,21,'#fff6ad','#ffb2b7','#bb4184'),'#572b62',2);
    for(const [x,y] of [[8,9],[13,6],[19,5],[24,9],[28,13]])line(16,23,x,y,'#a94271',1.25);
    pathD('M11 26 L6 22 L11 19 L23 19 L27 23 L20 27 Z','#ffa26b','#532754',1.6);
    dot(17,19,5.4,down(14,11,'#ffffff','#fffbb9','#5ee9dc'),'#834378',1.3);
    dot(15.5,17.5,1.75,WHITE);pathD('M4 22 L8 24 Q22 31 29 17 L30 22 L27 27 L19 29 L9 28 Z','#5bfafa',out,1.2);
    spark(25,6,4,WHITE);spark(5,19,2.4,ice);
  });
  buildIcon('swap',()=>{
    pathD('M3 16 L3 10 Q3 7 8 7 L18 7 L18 2 L30 10 L18 18 L18 13 L9 13 L6 16 Z',
      down(4,13,'#dafffc','#31c9c4'),out,2.2);
    pathD('M29 16 L29 23 Q29 26 24 26 L14 26 L14 31 L2 23 L14 15 L14 20 L24 20 L26 16 Z',
      down(17,12,'#fff399','#fb943a'),out,2.2);
    line(7,9,19,9,WHITE,1.3);line(14,22,23,22,'#fffbdb',1.3);
  });
  buildIcon('water',()=>{
    pathD('M16 2 Q21 11 25 15 C34 32 3 36 5 19 Q6 15 16 2 Z',down(2,27,'#77f9fa','#1c88d2'),'#10486d',2.4);
    pathD('M10 14 Q4 23 14 26 L13 23 Q9 21 12 14 Z',WHITE);
    dot(19,12,1.4,WHITE);
  });
  buildIcon('earth',()=>{
    pathD('M2 26 L11 9 L14 14 L20 5 L31 26 Z','#b36b35','#513341',2);
    pathD('M14 25 L20 9 L28 25 Z','#ffcd71');pathD('M4 25 L11 12 L14 18 L10 25 Z','#ffe09b');
    poly([15,16,20,7,26,16,21,14,19,17],WHITE);
  });
  buildIcon('fire',()=>{
    pathD('M16 30 C4 29 1 18 8 10 L10 16 Q18 9 12 1 Q26 6 22 16 L27 10 C31 21 26 29 16 30Z',
      down(0,30,'#ffdc52','#ff9331','#fc3c38'),'#782730',2);
    pathD('M16 28 Q8 25 15 17 L16 21 L20 13 Q25 25 16 28Z','#fff388');
  });
  buildIcon('bell',()=>{
    dot(16,6,3.8,'#ffef86',out,2);
    dot(16,25,4,'#ffb431',out,2);
    pathD('M3 25 L3 22 Q7 20 7 14 C7 3 25 3 25 14 Q25 20 29 22 L29 25 Z',down(7,17,'#fff78a','#ff9c23'),out,2);
    line(5,21,27,21,'#fff2a7',2);line(11,13,10,17,WHITE,2);
  });
}
function chevron(x,y,col,w=6){
  poly([x-w,y-w,x,y-w,x+w,y,x,y+w,x-w,y+w,x,y],col);
}
function ticks(x,y,w,h,rate,base,col,cutout=0,over=0){
  const f=w*rate;
  rounded(x,y,w,h,Math.min(h/2,4),base);
  rounded(x,y,f,h,Math.min(h/2,4),col);
  if(h>=9)rect(x+2,y+2,f-4,2,'#ffffff80');
  if(over){
    const x0=over>0?x+f:x+f+w*over;
    const span=Math.abs(over)*w;
    rect(x0,y,span,h,over>0?'#9ce8ca':'#ffad76');
    saved(()=>{c.beginPath();c.rect(x0,y,span,h);c.clip();
      for(let k=0;k<span+h;k+=7)line(x0+k,y,x0+k-h,y+h,'#ffffff96',3);
    });
  }
  if(cutout)for(let j=1;j<cutout;j++)rect(x+w*j/cutout,y,1.5,h,'#0b2f4742');
}
function keycap(key,x,y,w,fill,ink,rim,size=15,h=27){
  bevel(x-w/2,y-h/2+2,w,h,5,rim);
  bevel(x-w/2,y-h/2,w,h,5,fill,rim,1.2);
  line(x-w/2+5,y-h/2+2,x+w/2-5,y-h/2+2,'#ffffff90');
  mid(key,x,y+.2,size,ink,850,num);
}
function validate(){
  let clashes=[];
  for (let [i,a] of labels.entries()){
    assert(a.x>=0 && a.y>=0 && a.r<=1280 && a.b<=720,'越界 '+JSON.stringify(a));
    for (let b of labels.slice(0,i)){
      if(Math.min(a.r,b.r)>Math.max(a.x,b.x)+1.5 && Math.min(a.b,b.b)>Math.max(a.y,b.y)+1.5)clashes.push([a.s,b.s]);
    }
  }
  assert.deepEqual(clashes,[],mode+' 文本相交 '+JSON.stringify(clashes));
  assert.equal(spriteRects.length,2);
  for (const [x,y,w,h] of spriteRects)assert(x>0&&x+w<1280&&y>148&&y+h<483);
  const all=labels.map(a=>a.s).join(' ').replaceAll(' ','');
  const mustShow = [...actors.flatMap(a=>[a.name,'Lv.'+a.lv,a.hp+'/'+a.max,a.act+'%']),
    ...moves.map(m=>m.name),...effects,danger,caution,adv,'预计伤害',String(dmg),'回复'+heal+'HP',
    '后续行动','我方行动',switchCost,switchBar,'专属','减伤50%','HP','X','倍速1×','Esc','暂停'];
  for (const required of mustShow.map(s=>s.replaceAll(' ',''))) {
    assert(all.includes(required),mode+' 缺少 '+required);
  }
  assert.equal(labels.filter(a=>a.s==='EP').length,2);
  assert.deepEqual(labels.filter(a=>/^\d EP$/.test(a.s)).map(a=>a.s).sort(),moves.slice(0,4).map(m=>m.cost+' EP').sort());
  for (const forbidden of ['岩甲踏','鸣钟蓄潮','回潮连撞','沉钟地裂'])assert(!all.includes(forbidden));
  console.log(mode+' · 文字 '+labels.length+' · 交叠 '+clashes.length+' · 必备信息 '+mustShow.length+' 项通过');
}
function write(canvas,name){
  const bytes=canvas.toBuffer('image/png');
  fs.writeFileSync(file(name+'.png'),bytes);
  console.log(name+'.png '+canvas.width+' × '+canvas.height+' '+bytes.length);
}
async function launch(){
  for(const name of ['Microsoft YaHei','Segoe UI','Noto Sans SC','Impact'])assert(GlobalFonts.has(name),'缺少 '+name);
  for(const [name,src] of Object.entries(arts))art[name]=await loadImage(file(src));
  for(const a of actors)assert.equal(art[a.image].width,1254);
  illustrations();
  console.log('依次行动',order,'伤害',dmg,'回复',heal);
  const which=(process.argv[2]||'ABC').toUpperCase(), screens=[];
  for (const key of 'ABC'){
    if(!which.includes(key))continue;
    mode=key;labels=[];spriteRects=[];
    const sheet=createCanvas(1280*scale,720*scale);
    c=sheet.getContext('2d');c.scale(scale,scale);c.lineJoin='round';c.imageSmoothingQuality='high';
    if(key==='A')porcelain();else if(key==='B')marine();else graphic();
    validate();write(sheet,key);screens.push(sheet);
  }
  if(screens.length===3)compare(screens);
}
// A · 瓷白。用珍珠白的釉面、像素倒角和海绿嵌线，突出横向指令区。
const porcelainInk='#083f48', ceramic='#fffdf2';
function china(x,y,w,h,r=14,focus=false){
  const edge=focus?'#9e3b27':'#074f59', rim=focus?'#ff7952':'#7ccdb9';
  shadow('#08283652',4,5,()=>bevel(x,y+3,w,h,r,focus?'#cc6241':'#53a697',edge,2));
  bevel(x,y,w,h,r,down(y,h,'#fffffb',focus?'#fff5db':'#fffcf1',focus?'#ffdfac':'#d7f5eb'),edge,2);
  bevel(x+4,y+4,w-8,h-8,r-3,null,rim,focus?3:1.5);
  line(x+r,y+2,x+w-r,y+2,WHITE,2.2);
}
function aPill(x,y,w,h,ink,fill,txt,sz=16){
  bevel(x,y,w,h,6,fill);
  mid(txt,x+w/2,y+h/2,sz,ink);
}
function pearlGauge(i,x){
  const a=actors[i], tag=i?'#bd5527':'#006d73', tint=i?'#fff0ce':'#c6f2ea';
  china(x,17,440,119);
  const sx=x+18;
  bevel(sx,31,60,28,7,tint,i?'#d9ae61':'#61b6b3',1);
  icon(i?'earth':'water',sx+16,45,24);
  mid(a.type,sx+42,45,17,tag);
  text(a.name,x+88,44,24,porcelainInk);
  text('Lv.'+a.lv,x+193,46,16,'#49676a','left',800,num);
  text('行动',x+278,42,15,SEA);
  end(a.act+'%',x+421,42,18,tag,800,num);
  ticks(x+278,55,143,6,a.act/100,'#b7d5cf',i?'#ed8745':'#05b49b',10);
  text('HP',sx,79,19,SEA,'left',900,num);
  rounded(x+57,71,250,17,6,'#6d9b94');
  ticks(x+59,73,246,13,a.hp/a.max,'#bdd8d1',down(73,13,'#67e39e','#00ad79'),5,(i?-dmg:heal)/a.max);
  end(a.hp+' / '+a.max,x+422,79,19,SEA,850,num);
  text('EP',sx,110,21,'#87410e','left',900,num);
  for(let j=0;j<5;j++){
    const px=x+58+j*31, full=j<a.ep;
    bevel(px,102,27,16,5,full?down(102,16,'#ffed87','#ffac24','#ee781e'):'#dae4dc',full?'#b66d22':'#a1b9b1',1.2);
    rect(px+5,104,16,3,full?'#fff6ca':'#ecf5e9');
  }
  text(a.ep+' / 5',x+222,110,21,'#8f440f','left',900,num);
  const fx=x+303;
  bevel(fx,96,121,29,7,i?'#ffdec0':'#bde8ee',i?'#ee9e72':'#66b1bb',1);
  icon(i?'fire':'guard',fx+19,110,24);mid(effects[i],fx+72,110,16,i?'#9b3c25':SEA);
}
function porcelainOrder(){
  china(492,17,296,90,16);
  line(512,39,570,39,'#7fbaab',1.4);line(710,39,768,39,'#7fbaab',1.4);
  for(const X of [572,708])rhomb(X,39,4,'#169789');
  mid('后续行动预测',640,38,17,SEA);
  order.forEach((i,k)=>{
    const x=541+k*67;
    if(k>0)chevron(x-33,74,'#40988d',5.4);
    if(k===0){dot(x,74,25,'#ffc199');dot(x,74,25,null,'#de5a39',1.2);}
    portrait(i,x,74,k?18.4:21,k?(i?'#ae6e39':'#147d85'):'#ed603b',2.2);
  });
}
function aCard(n){
  const m=moves[n], sel=n===selected, sw=n===4, x=19+253*n,y=sel?570:580,w=230+(sw?0:9),h=sel?130:120;
  const ink=sel?'#8d361f':porcelainInk, area=sel?'#fff8d8':sw?'#d9f1eb':'#e1f8f6';
  if(sel)shadow('#fba23777',0,14,()=>bevel(x-2,y-2,w+4,h+4,14,'#ffc970'));
  china(x,y,w,h,15,sel);
  const cx=x+54,cy=y+67;
  dot(cx,cy,37,area,sel?'#eb9362':sw?'#79b9ab':'#92d1c5',1.4);
  dot(cx,cy,33,down(cy-32,60,WHITE,sel?'#ffcc94':sw?'#c0eadc':'#a6e4e1'));
  icon(m.icon,cx,cy,sel?66:59);
  keycap(n+1,x+24,y+21,26,sel?'#ff7955':'#167572',WHITE,sel?'#ae462d':'#064853',16,23);
  if(sel){
    spark(x+79,y+38,6,WHITE);spark(x+23,y+81,5,'#ffb02d');
    poly([x+107,y-3,x+133,y-3,x+120,y+10],'#fe7644','#963724',1.6);
    line(x+109,y-2,x+131,y-2,'#ffd598',1.5);
  }
  const tx=x+(sw?149:159);
  mid(m.name,tx,y+34,sw?24:23,ink,850);
  if(sw){
    mid(switchCost,tx,y+67,16,'#366660');
    mid(switchBar,tx,y+94,15,'#04665c',750);
  }else{
    aPill(tx-43,y+52,86,28,'#834313',sel?'#ffc675':'#ffe5a8',m.cost+' EP',18);
    const desc=n===2?'减伤 50%':m.type+' · '+m.kind+(sel?' · 专属':'');
    mid(desc,tx,y+99,15,sel?'#873f29':'#346566');
  }
}
function porcelain(){
  scene('A');
  fighter(0,305,475,362);fighter(1,979,457,301);
  pearlGauge(0,20);pearlGauge(1,820);porcelainOrder();
  // 在战场中央预警，不挡首领的表情。
  shadow('#021b2d70',3,4,()=>bevel(504,384,272,44,11,'#7d3a22','#ffcd70',2));
  bevel(508,388,264,36,8,down(388,34,'#fff3cb','#ffd999'));
  icon('bell',531,406,29);mid(danger+'  ·  '+caution,655,406,19,'#753310');
  rect(0,492,1280,228,down(492,215,'#062e4800','#062e4877'));
  // 宽幅海玻璃底座下的连续鳞纹。
  bevel(-14,509,1308,229,18,'#1b817d','#0b3c4a',2);
  rect(0,512,1280,208,down(512,208,'#e6fff6','#8bd7c8','#58baaa'));
  line(0,513,1280,513,WHITE,3);
  for(let j=0;j<4;j++)for(let k=0;k<30;k++){
    const x=(k-.5*(j%2))*48,y=725-j*12;
    for(let r of [14,19,24]){c.beginPath();c.arc(x,y,r,Math.PI,Math.PI*2);paint(null,'#ebfff84a',1.35);}
  }
  rect(0,517,1280,45,down(517,45,'#fffef4','#eefff8'));
  line(0,562,1280,562,'#439589',1.25);
  aPill(22,523,130,33,WHITE,'#08736f','我方行动',18);
  text('预计伤害',180,539,18,SEA);text(dmg,267,538,30,'#a93d18','left',900,num);
  line(333,528,333,551,'#aecbc3',1.6);
  icon('water',365,539,24);text(adv,383,539,20,'#046d92');
  line(509,528,509,551,'#aecbc3',1.6);
  text('回复 '+heal+' HP',537,539,20,'#00785f');
  keycap('X',1057,539,28,ceramic,SEA,'#7aa79b',16,23);text('倍速 1×',1079,539,16,SEA);
  keycap('Esc',1175,539,42,ceramic,SEA,'#7aa79b',15,23);text('暂停',1206,539,16,SEA);
  moves.forEach((m,k)=>aCard(k));
}

// B · 深海蓝。以潮汐表表现行动进度，出手顺序改在左侧，选招和测算分区。
const cyan='#63ffeb', foam='#bfe6f7', steel='#568e9f', brass='#eec779', paleGold='#ffe5a4';
function dial(x,y,r,rate,i){
  const hue=i?'#ffbc63':cyan;
  glow(x,y,r*1.5,i?'#ffaf5e3b':'#1dffd845');
  dot(x,y,r,'#061831',i?'#bd8850':'#378d9f',1);
  for(let j=0;j<40;j++)at(x,y,()=>{
    const len=j%5?3:6;
    line(0,-r,0,-r+len,j%5?'#396882':brass,j%5?1:1.8);
  },j*9);
  dot(x,y,r-10,'#0d3049','#24485e',5.6);
  saved(()=>{
    c.beginPath();c.arc(x,y,r-10,-Math.PI*.5,Math.PI*(rate*2-.5),false);c.lineCap='round';paint(null,hue,5.6);
  });
  if(rate<1){
    const a=Math.PI*(rate*2-.5);
    dot(x+Math.cos(a)*(r-10),y+Math.sin(a)*(r-10),3.5,WHITE,hue,1.1);
  }
  dot(x,y,r-16,down(y-38,67,'#113f59','#081e35'),'#46748a',1);
  mid('行动',x,y-13,15,foam);
  mid(Math.round(rate*100)+'%',x,y+11,22,hue,900,num);
  rhomb(x,y-r,4,brass,'#fff2be',1);
}
function brassPanel(x,y,w,h,r=12,highlight=false,active=false){
  const skin=active?down(y,h,'#0c666cfa','#083749fa'):
    down(y,h,'#123e57f7','#07223afc','#071c32fa');
  const edge=active?cyan:highlight?brass:'#4d91a4';
  shadow('#030e24ac',4,7,()=>cut(x,y,w,h,r,skin,edge,active?2.4:1.4));
  cut(x+4,y+4,w-8,h-8,r-2,null,active?'#70fad396':'#b1fcff21',1);
  line(x+r+1,y+2,x+w-r-1,y+2,active?'#d5fff3ac':'#b6fff623',1.4);
}
function bStats(i,x){
  const a=actors[i],hue=i?brass:cyan;
  brassPanel(x,17,464,130,15,true);
  // 把刻度盘放在靠近中央的一侧。
  const sx=x+(i?133:19),g=x+(i?66:398);
  line(g+(i?61:-61),30,g+(i?61:-61),134,'#b0eadd30',1);
  dial(g,82,53,a.act/100,i);
  const y=44;
  rhomb(sx+14,y,19,i?'#694434':'#174b6c',hue,1.3);
  icon(i?'earth':'water',sx+14,y-1,26);
  text(a.name,sx+41,y,23,WHITE);
  text('Lv.'+a.lv,sx+142,y+2,16,paleGold,'left',800,num);
  cut(sx+205,30,109,29,6,i?'#522d38':'#103e55',i?'#bb674d':'#317e91',1);
  icon(i?'fire':'guard',sx+220,y,22);mid(effects[i],sx+271,y,15,i?'#ffbc87':'#bdfbef');
  text('HP',sx,82,18,foam,'left',900,num);
  ticks(sx+37,76,177,13,a.hp/a.max,'#284760',down(76,13,'#a5f1a2','#32cba8'),4,(i?-dmg:heal)/a.max);
  end(a.hp+' / '+a.max,sx+314,82,17,WHITE,800,num);
  text('EP',sx,117,21,paleGold,'left',900,num);
  for(let j=0;j<5;j++){
    const xx=sx+36+j*37;
    slashLine(xx,109,36,16,6,j<a.ep?down(109,16,'#fff8cc','#ffcf58','#ff9e27'):'#214055',
      j<a.ep?'#ffc766':'#436273',1);
    if(j<a.ep)line(xx+7,111,xx+34,111,'#fffae3',2);
  }
  end(a.ep+' / 5',sx+314,117,25,paleGold,900,num);
  const v=i?x+315:x+24;
  for(let j=0;j<3;j++)slashLine(v+j*12,14,10,5,4,hue);
}
function rail(){
  const x=61;
  brassPanel(21,169,80,311,12);
  mid('后续',x,191,16,foam);
  mid('行动',x,212,16,foam);
  line(x,239,x,456,'#337188',2);
  order.forEach((i,k)=>{
    const y=253+k*64,r=k?20:23;
    if(k>0)at(x,y-32,()=>chevron(0,0,cyan,4.7),90);
    if(!k){dot(x,y,r+5,'#0b2334',brass,1.5);glow(x,y,45,'#ffe18642');}
    portrait(i,x,y,r,k?(i?'#eeb571':'#30988f'):cyan,2.2);
    if(!k)poly([93,y-7,102,y,93,y+7],cyan);
  });
}
function bDeck(x,y){
  // 水纹罗盘仅装饰详情区，不涉及战场目标。
  brassPanel(x,y,381,192,14,true);
  const dx=x+324, dy=y+104;
  saved(()=>{
    cut(x+4,y+4,373,184,12,null);c.clip();
    alpha(.11,()=>{
      for(let k of [39,65,71,93,122])dot(dx,dy,k,null,cyan,k===65?2:1);
      for(let j=0;j<48;j++)at(dx,dy,()=>line(0,-95,0,-(j%6?87:80),cyan,1.5),j*7.5);
      for(let j=0;j<8;j++)at(dx,dy,()=>poly([-7,0,0,-(j%2?43:65),7,0],cyan),j*45);
    });
  });
  icon(move.icon,x+43,y+40,53);
  text(move.name,x+84,y+38,26,WHITE);
  cut(x+257,y+23,99,30,6,'#28404c',brass,1);
  mid('专属技能',x+307,y+38,16,paleGold);
  line(x+20,y+74,x+359,y+74,'#477481',1.2);
  rhomb(x+22,y+74,3.8,brass);rhomb(x+357,y+74,3.8,brass);
  text('预计伤害',x+23,y+103,18,foam);
  text(dmg,x+23,y+147,53,paleGold,'left',900,num);
  line(x+149,y+96,x+149,y+169,'#497586',1.1);
  icon('water',x+186,y+112,29);text(adv,x+211,y+114,21,cyan);
  poly([x+182,y+144,x+190,y+144,x+190,y+150,x+196,y+150,x+196,y+158,x+190,y+158,
    x+190,y+164,x+182,y+164,x+182,y+158,x+176,y+158,x+176,y+150,x+182,y+150],'#81f5b6');
  text('回复 '+heal+' HP',x+211,y+154,20,'#a1efcd');
}
function bSkill(n){
  const m=moves[n], sel=n===selected,x=417+(n%2)*314,y=508+102*Math.floor(n/2),w=300;
  if(sel)shadow('#55ffdd85',0,8,()=>cut(x-1,y-1,w+2,92,13,'#30c6a6'));
  brassPanel(x,y,w,90,11,false,sel);
  if(sel){
    line(x+16,y+5,x+w-16,y+5,'#4fffc342',2);
    poly([x,y+32,x+9,y+45,x,y+58],cyan);
    spark(x+w-16,y+74,6,cyan);
  }
  const cx=x+54,cy=y+45;
  rhomb(cx,cy,38,sel?'#134352':'#10364c',sel?'#c8fff0':'#436978',1.1);
  dot(cx,cy,27,sel?'#177377':'#133a51');
  icon(m.icon,cx,cy,52);
  keycap(n+1,x+17,y+17,23,sel?cyan:'#215070',sel?DARK:WHITE,sel?'#0b625b':'#508295',14,20);
  text(m.name,x+101,y+30,22,WHITE);
  text(n===2?'减伤 50%':m.type+' · '+m.kind,x+101,y+62,16,sel?'#bdffef':foam);
  cut(x+212,y+27,71,36,7,sel?'#093642':'#0a2236',sel?'#a1ebd4':'#5a6962',1);
  mid(m.cost+' EP',x+248,y+45,19,paleGold,900,num);
}
function bSwap(x,y){
  brassPanel(x,y,215,192,13);
  keycap(5,x+25,y+25,26,'#1a4860',WHITE,'#598a9a',16,23);
  icon('swap',x+105,y+39,49);mid('换人',x+106,y+84,23,WHITE);
  mid(switchCost,x+107,y+116,16,foam);
  ticks(x+34,y+137,146,6,.5,'#315064','#4fcabc',10);
  mid(switchBar,x+107,y+164,17,cyan);
}
function marine(){
  scene('B');
  fighter(0,333,471,359);fighter(1,980,460,303);
  bStats(0,20);bStats(1,796);rail();
  brassPanel(513,17,254,48,10);
  keycap('X',536,40,24,'#164357',foam,'#498594',15,23);
  text('倍速 1×',556,40,16,WHITE);
  line(642,30,642,52,steel,1);
  keycap('Esc',676,40,42,'#164357',foam,'#498594',14,23);text('暂停',708,40,16,WHITE);
  cut(520,283,240,72,12,'#172135ec',brass,1.5);
  cut(524,287,232,64,9,null,'#ffc76845',1);
  for(const X of [520,760])rhomb(X,319,5.5,brass,'#69492f',1);
  icon('bell',560,319,39);line(592,298,592,340,'#ecbf7082',1);
  mid(danger,667,308,19,GOLD);mid(caution,667,335,17,WHITE);
  rect(0,442,1280,278,down(442,278,'#02122600','#062138dd','#081a31','#021220'));
  for(let j=0;j<3;j++)slashLine(413+j*9,488,6,10,4,TEAL);
  line(445,493,560,493,'#83e4d68a',1.2);line(708,493,1031,493,'#83e4d68a',1.2);
  mid('我 方 行 动',634,491,16,cyan);
  rhomb(562,493,3.5,cyan);rhomb(707,493,3.5,cyan);
  bDeck(20,508);for(let n=0;n<4;n++)bSkill(n);bSwap(1045,508);
}

// C · 撞色漫画分镜。用固定随机数种子控制网点、速度线和墨边，反复导出一致。
const paper='#fffdf0',cyanC='#36f4f8',redC='#ff455f',yellowC='#ffdf27',inkC='#10101e';
function dots(x,y,w,h,step,r,col,fade='none'){
  for(let j=0;j<h/step;j++)for(let k=0;k<w/step;k++){
    let f=fade==='up'?j*step/h:fade==='down'?1-j*step/h:
      fade==='left'?k*step/w:fade==='right'?1-k*step/w:1;
    if(f>.02)dot(x+(k+j%2*.5)*step,y+j*step,r*f,col);
  }
}
function jag(x,y,w,h,k,fill,stroke,count=13){
  const p=[];
  for(let j=0;j<count*2;j++){
    const a=(j*Math.PI/count)+.02,r=j%2?.74+(j*5%7)/110:1.04-(j*3%11)/69;
    p.push(x+w*r*Math.cos(a)+k*Math.sin(a)*r,y+h*r*Math.sin(a));
  }
  poly(p,fill,stroke,4.4);
}
function inkStage(){
  scene('C');
  // 斜切两侧使用同一张遗窟场景，以冷暖网点压暗边缘。
  const split=[713,-7,655,191,690,176,551,538];
  for(const side of [0,1])saved(()=>{
    const x=side?1280:0;
    poly([x,-7,...split,x,538],null);c.clip();
    rect(0,0,1280,542,side?across(640,640,'#e42f4012','#f64c2e64'):across(0,640,'#06a8dd9a','#0389951a'));
    dots(side?981:0,99,307,417,8,3,side?'#4b0c2b8b':'#07274491',side?'left':'right');
    for(let n=0;n<56;n++){
      const y=80+(n*79%475), t=.055+((n*87+13)%200)/480, spread=n%6?1+(n%4):9;
      poly([x,y-spread,x+(640-x)*t,y+(311-y)*t,x,y+spread],n%4?'#fffee79a':'#0c1427cc');
    }
    for(let n=0;n<26;n++){
      const a=side?743+(n*101)%568:((n*101)%506);
      const top=(n*29)%3===1, y=top?119:534, t=.05+n*47%53/92;
      poly([a-3,y,a+(642-a)*t,y+(313-y)*t,a+4,y],n%2?'#0508248c':'#ffffff85');
    }
  });
  poly([704,-7,633,212,668,194,522,561,559,565,712,154,673,172,736,-9],inkC);
  poly([716,-6,648,198,682,181,538,552,547,549,699,166,661,182,727,-9],paper);
  for(const k of [-1,1]){
    const x=640+610*k;
    poly([x+30*k,182,x-60*k,204,x+30*k,195],inkC);
    poly([x+30*k,373,x-46*k,364,x+30*k,392],inkC);
  }
}
function cHUD(i,x){
  const a=actors[i],tone=i?redC:cyanC, dim=i?'#96284d':'#185d72';
  slashLine(x-5,11,494,143,31,inkC,inkC,5);
  slashLine(x,15,485,132,29,paper,inkC,3);
  saved(()=>{
    slashLine(x,15,485,132,29,null);c.clip();
    dots(x,15,253,132,6,1.9,'#17192a42','right');
    slashLine(x-6,13,355,47,13,tone,inkC,3.5);
    slashLine(x+326,4,176,158,33,inkC);
    dots(x+351,11,152,149,7,2.1,dim,'left');
    for(let j=0;j<4;j++)slashLine(x+300-j*9,10,17,49,14,inkC);
  });
  icon(i?'earth':'water',x+53,38,32);
  comic(a.name,x+80,37,27,i?paper:inkC,'left',i?inkC:null,3.1);
  comic('Lv.'+a.lv,x+207,40,18,inkC,'left',null,0,num);
  comic('HP',x+29,82,19,inkC,'left',null,0,num);
  slashLine(x+68,72,152,18,5,inkC,inkC,1.7);
  slashLine(x+70,74,148,14,4,'#555973');
  slashLine(x+70,74,148*a.hp/a.max,14,4,'#19d68d');
  const stripeX=x+70+148*(a.hp-(i?dmg:0))/a.max, stripeW=148*(i?dmg:heal)/a.max;
  saved(()=>{
    slashLine(stripeX,74,stripeW,14,4,i?'#ff7c34':'#8eeed9');c.clip();
    for(let v=0;v<stripeW+14;v+=6)line(stripeX+v,74,stripeX+v-7,88,'#ffffffb9',2.3);
  });
  comic(a.hp+' / '+a.max,x+230,81,18,inkC,'left',null,0,num);
  const actionX=x+19;
  slashLine(actionX,101,296,38,8,'#1b1a30');
  comic('行动 '+a.act+'%',x+31,120,16,WHITE);
  slashLine(x+128,115,63,11,4,'#595d73');slashLine(x+128,115,63*a.act/100,11,4,tone);
  line(x+199,106,x+192,133,'#9092a3',1);
  icon(i?'fire':'guard',x+215,120,22);
  comic(effects[i],x+271,120,15,i?'#ffb38f':'#8ff9fd','center');
  comic('EP',x+367,43,21,tone,'left',null,0,num);
  comic(a.ep,x+385,84,52,yellowC,'center',inkC,2.4,heavy);
  comic('/5',x+409,94,25,WHITE,'left',null,0,heavy);
  for(let v=0;v<5;v++)slashLine(x+341+v*20,119,20,14,5,v<a.ep?yellowC:'#53556e');
}
function cWarning(){
  at(640,64,()=>{
    slashLine(-110,-43,225,88,20,inkC,inkC,3);
    slashLine(-108,-46,221,84,19,redC,inkC,4);
    saved(()=>{
      slashLine(-108,-46,221,84,19,null);c.clip();dots(-108,-46,177,93,6,2.35,'#821039','right');
    });
    poly([-99,19,-71,-32,-45,19],yellowC,inkC,3);
    comic('!',-71,4,21,inkC,'center',null,0,heavy);
    comic(danger,-38,-20,25,WHITE,'left',inkC,4);
    comic(caution,-41,15,22,yellowC,'left',inkC,3.8);
  },-3);
}
function cSplash(){
  at(641,308,()=>{
    jag(4,4,152,129,-22,inkC,inkC,15);
    jag(0,0,150,127,-22,yellowC,inkC,15);
    saved(()=>{
      jag(0,0,147,124,-22,null,null,15);c.clip();
      dots(-148,51,300,86,6,2.5,'#e96a13a8','up');
      dots(-147,-131,291,90,6,2.6,'#e13d178a','down');
    });
    slashLine(-72,-90,152,37,10,inkC);
    comic('预计伤害',3,-72,21,WHITE,'center');
    shadow(redC,4,0,()=>comic(dmg,0,-16,73,inkC,'center',paper,3.5,num),4.5);
    slashLine(-88,27,172,35,11,inkC);comic(adv,-1,44,21,cyanC,'center');
    slashLine(-80,61,151,32,9,paper,inkC,3);
    comic('回复 '+heal+' HP',-5,77,18,inkC,'center');
    spark(-78,-20,13,paper);spark(75,1,10,WHITE);
  },-5);
}
function cRibbon(){
  poly([0,472,497,472,457,535,0,541],inkC);
  slashLine(8,481,147,43,14,yellowC);
  comic('后续行动',82,502,22,inkC,'center');
  order.forEach((i,k)=>{
    const x=190+k*74,y=502;
    if(k)chevron(x-36,y,paper,6);
    if(!k)jag(x,y,33,31,-4,yellowC,yellowC,9);
    portrait(i,x,y,k?20:22,k?(i?redC:cyanC):inkC,2.3);
  });
  for(let j=0;j<3;j++)slashLine(451+j*13,480,28,41,21,paper);
  slashLine(968,477,334,61,28,inkC);
  slashLine(1005,488,43,29,8,paper);
  comic('X',1026,502,17,inkC,'center',null,0,num);
  comic('倍速 1×',1052,502,17,WHITE);
  slashLine(1144,488,56,29,8,paper);comic('Esc',1171,502,16,inkC,'center',null,0,num);
  comic('暂停',1206,502,17,WHITE);
  slashLine(540,480,199,48,20,cyanC,inkC,4);
  comic('我 方 行 动',639,503,21,inkC,'center');
}
function cCommand(n){
  const m=moves[n], sel=n===selected,sw=n===4,x=9+248*n, top=sel?525:548;
  const tone=[redC,'#28bee6','#4bedd8',yellowC,'#afadf2'][n], tilt=42, h=706-top;
  const board=[x+tilt,top,x+270,top,x+226,706,x-1,706];
  const field=sel?yellowC:sw?'#d6d5f8':paper;
  poly(board,field,inkC,4.5);
  saved(()=>{
    poly(board,null);c.clip();
    dots(x,top,273,h+4,7,2,sel?'#ef880c89':'#383b702b','left');
    poly([x,top,x+113,top,x+65,708,x-3,708],tone,inkC,4);
    dots(x,top,100,h+4,6,2.2,'#090e358a','right');
    for(let j=0;j<5;j++){
      const xx=x+32+j*9;
      poly([xx,top+2,xx+2,top+2,x+51,top+75],paper);
    }
    if(sel){
      for(let j=0;j<15;j++)at(x+62,top+93,()=>poly([0,-18,6,-94,-3,-77],'#ff8d25'),j*24);
    }
  });
  const cx=x+64,cy=top+(sel?94:84);
  jag(cx,cy,55,54,-7,inkC,inkC,10);jag(cx,cy,51,51,-7,paper,paper,10);
  icon(m.icon,cx,cy,66);
  slashLine(x+37,top-1,54,32,10,inkC);comic(n+1,x+63,top+14,22,yellowC,'center',null,0,heavy);
  const mx=x+179;
  if(sel){
    slashLine(x+126,top-5,133,33,11,redC,inkC,3.2);
    comic('专属技能',x+192,top+11,17,WHITE,'center',inkC,2);
  }
  const ty=sel?top+58:top+37;
  comic(m.name,mx+6,ty,sel?27:26,inkC,'center');
  if(!sw){
    slashLine(mx-56,ty+24,107,37,13,inkC);
    comic(m.cost+' EP',mx-1,ty+42,21,sel?yellowC:WHITE,'center',null,0,num);
    comic(n===2?'减伤 50%':m.type+' · '+m.kind,mx-8,ty+88,18,inkC,'center');
  }else{
    comic(switchCost,mx+1,ty+40,17,inkC,'center');
    slashLine(mx-67,ty+66,126,34,11,inkC);
    comic(switchBar,mx-5,ty+83,14,WHITE,'center');
  }
}
function graphic(){
  inkStage();fighter(0,289,462,347,true);fighter(1,979,462,302,true);
  cHUD(0,10);cHUD(1,787);cWarning();cSplash();
  rect(0,532,1280,188,inkC);
  cRibbon();
  for(let n of [0,1,2,4,3])cCommand(n);
}

// 三稿对照页。所有缩略图等尺寸、不裁切，排序仅按方案代号。
function compare(screens){
  labels=null;mode='对比';
  const W=1540,H=2056, sheet=createCanvas(W,H);
  c=sheet.getContext('2d');c.imageSmoothingQuality='high';c.lineJoin='round';
  rect(0,0,W,H,'#f0f5f4');
  rect(0,0,W,136,'#0b2637');
  icon('shell',84,68,72);
  text('海铃镇',143,67,42,WHITE);
  line(302,47,302,89,'#478293',2);
  text('战斗界面选稿',338,67,41,'#cdfff4');
  rounded(619,45,121,46,23,'#1e495b');
  mid('0.2.3',679,68,25,'#b5e8e3',800,num);
  end('潮钟遗窟   /   贝心回潮   /   静态概念稿',1487,68,25,'#deedea');
  const details=[
    {name:'瓷白与海玻璃', lead:'横排选招', rows:['顶部从左往右看行动顺序。','四招与换人排成一行。','伤害、克制和回复列在上方。'],accent:'#117b74', back:'#a2e6d7'},
    {name:'深海蓝与海玻璃',lead:'双表盘与竖向顺序',rows:['左侧从上往下看行动顺序。','两块表盘显示行动进度。','四招分两排，左下角看详情。'],accent:'#175181',back:'#92cde0'},
    {name:'漫画动态分镜',lead:'突出伤害预判',rows:['左下角从左往右看行动顺序。','双方之间显示预计伤害。','斜切色块突出选中的招式。'],accent:'#ae3348',back:'#ff9b8e'}
  ];
  details.forEach(({name,lead,rows,accent,back},i)=>{
    const y=170+632*i,x=1122;
    if(i)line(48,y-28,1492,y-28,'#b5cdce',1.4);
    shadow('#122f4220',3,6,()=>rounded(45,y-3,1030,582,5,WHITE));
    c.drawImage(screens[i],48,y,1024,576);
    at(x,y+62,()=>{
      if(i===0){
        china(0,0,103,84,15);mid('A',51,42,55,'#116a68',900,num);
      }else if(i===1){
        brassPanel(0,0,103,84,15,true,true);mid('B',51,42,55,cyan,900,num);
      }else{
        slashLine(-2,0,116,84,19,yellowC,inkC,5);comic('C',57,40,58,inkC,'center',null,0,num);
      }
    });
    text(name,x,y+203,38,'#102e40','left',850,ui,null,0,367);
    line(x,y+251,x+360,y+251,'#c2d6d8',2);
    rect(x,y+248,89,6,accent);
    text(lead,x,y+303,28,accent);
    rows.forEach((s,k)=>{
      const cy=y+363+k*53;
      rhomb(x+6,cy,5,back,accent,1.2);
      text(s,x+26,cy,23,'#244558','left',500,ui,null,0,345);
    });
  });
  write(sheet,'对比');
}

launch().catch(e=>{console.error(e);process.exitCode=1;});
