// LOWBORN A02. Reproduce the indexed drawing instructions for OpenPixel, without writing files.
// node art/a02/source.cjs schiefer hof   (or apfelhof / abendwacht / schieferlicht, hof / figuren)
'use strict'
function paper(w,h,seed=901){
 const a=Array.from({length:h},()=>Array(w).fill('.'))
 const r=n=>Math.floor((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296*n)
 const round=Math.round,pick=s=>s[r(s.length)]
 function p(x,y,c){x=round(x);y=round(y);if(a[y]&&x>=0&&x<w)a[y][x]=c}
 function b(x,y,W,H,c){x=round(x);y=round(y);for(let j=y;j<y+H;j++)if(a[j]&&x+W>0)a[j].fill(c,Math.max(0,x),Math.min(w,x+W))}
 function l(x,y,X,Y,c,stroke=1){let n=Math.max(Math.abs(X-x),Math.abs(Y-y),1);for(let k=0;k<=n;k++)b(x+(X-x)*k/n,y+(Y-y)*k/n,stroke,stroke,c)}
 function e(x,y,W,H,c){for(let j=-H;j<=H;j++){let v=round(W*Math.sqrt(1-(j/(H+.3))**2));b(x-v,y+j,2*v+1,1,c)}}
 function poly(points,c){let yy=points.map(pt=>pt[1]);for(let y=Math.min(...yy);y<=Math.max(...yy);y++){let q=[]
 for(let i=0;i<points.length;i++){let [x0,y0]=points[i],[x1,y1]=points[(i+1)%points.length];if((y0<=y&&y<y1)||(y1<=y&&y<y0))q.push(round(x0+(x1-x0)*(y-y0)/(y1-y0)))}
 q.sort((u,v)=>u-v);for(let k=1;k<q.length;k+=2)b(q[k-1],y,q[k]-q[k-1]+1,1,c)}}
 function stamp(x,y,rows,flip=false){if(typeof rows==='string')rows=rows.split('/');rows.forEach((s,j)=>[...s].forEach((ch,i)=>{if(ch!='.'&&ch!=' ')p(x+(flip?s.length-i-1:i),y+j,ch)}))}
 const rows=()=>a.map(t=>t.join(''))
 function edge(c){let u=rows();for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(u[y][x]=='.'&&[u[y+1]?.[x],u[y-1]?.[x],u[y][x-1],u[y][x+1]].some(v=>v&&v!='.'))p(x,y,c)}
 return {w,h,a,r,round,pick,p,b,l,e,poly,stamp,rows,edge}
}

const keys="!012345abcdefghijklmnopqrsuvwxyABCDEFGHIJKLM NOPQRSTUVWXYZ".replace(" ","")
const tones=[
['12171c','20252a 333739 4a5050 70746a 959584 bfbda2','281c1c 422c26 604234 825938 a77c4a d7a86c','1c302c 2f4940 50613c 777c3c 9e984f cdc16a','1c2633 2b3b48 405563 567182 79919b 9eafb1','564539 75604b 967f61 b9a17c d2c19a e6d8b7','9b4924 c36a26 e99732 ffc454 ffdf84 fff1bd','441f26 68252a 9c3430 cb4932 ee6940 f9955c','123238 225353 377371 5b9691 93bdbc c4d8c5','552d29 8b4630 b86b43 df9059 f5ba7b ffda9f','e6e2ce d33729'],
['251831','382339 53384a 82595a ac8575 d7ac87 ffe4b0','411e31 672c31 903e2b b9582c e1813d ffac51','133d40 186044 418841 75af36 b5d641 e4ed75','60203b 9e2b39 ca3932 ee5531 ff8141 ffaa56','a55338 c77542 e49a56 f7bc6c ffe399 fff6ce','bf5624 ec8219 ffad16 ffd640 fffa86 fffff0','6b1e44 9f2044 e53243 ff5251 ff8991 ffc7a7','133653 1a5765 20878a 3bb9a5 7be4ca bbf2d4','6d2733 ab4230 d36d38 f89654 ffbb77 ffd9a2','fff5e0 e03437'],
['0b0c1a','15172c 20243e 343855 4c5671 708099 97a2af','1b1323 352032 56303c 844039 bc5e36 e79144','101e2c 11313c 16484c 25685a 468452 8fa85a','141931 252c4c 394769 4f648d 668dba 8abed0','302438 513548 744451 986159 c28a66 e7b675','a73423 d6571b fd851b ffb034 ffdf6b fff3bd','341431 6b1a38 a42637 d83e30 f46433 ffaa56','12263b 1c4051 256076 397f91 55b5bc 91d3cc','522331 91373a b85636 eb8650 f6a35c f7c581','e3e1cb ff7132']]
tones.push(['100f1c','19192b 282837 3d4153 545a68 727d8a a8aeb0',
 '211825 372331 56343a 835040 b5734b e8a663','0d222b 163036 234340 42604a 7a8649 aca34e',
 '121c30 21304a 334860 506b87 7694ae a7bec9','302936 4a4145 655557 917260 b4936c e5c697',
 '993b24 c35621 eb7a25 ffab3f ffdb72 fff3c0','401525 792232 ae3032 dc4830 f8763c ffaa58',
 '152736 193c4b 2c5b66 52868b 82b6bb b0d5ce','612b2c 93422f ba643a e38a50 f6b271 ffdda0','ece4ce d83429'])
function palette(i){let colors=tones[i].join(' ').split(' ');if(colors.length!=keys.length)throw Error([colors.length,keys.length]);return Object.fromEntries([...keys].map((k,j)=>[k,'#'+colors[j]]))}

function yard(kind, parts=false){
 const dusk=kind===3,A=kind==0||dusk,B=kind==1,C=kind==2
 const {r,pick,round,a,p,b,l,e,poly,stamp,rows}=paper(248,168,746+(dusk?0:kind)),layers=[]
 function commit(name){layers.push([name,rows()]);a.forEach(row=>row.fill('.'))}
 function box(x,y,w,h,c,edge='!'){b(x-1,y-1,w+2,h+2,edge);b(x,y,w,h,c)}
 function wood(x,y,w,h,light=0){
  let base=light?'d':'c',lit=light?'e':'d'
  b(x,y,w,h,'a'); b(x,y,w-1,h-1,base)
  if(w>h){b(x,y,w,1,lit);for(let i=0;i<w/6;i++)b(x+r(w-2),y+1+r(Math.max(1,h-2)),1+r(3),1,pick('bcde'))}
  else {b(x,y,1,h-1,lit);for(let i=0;i<h/9;i++)b(x+1+r(Math.max(1,w-2)),y+r(h-2),1,2+r(3),pick('bbcd'))}
 }
 function stone(x,y,w,h,lit=false){
  b(x,y,w,h,'1')
  for(let j=0;j<h;j+=4){
   for(let i=0;i<w;){let W=Math.min(w-i,5+r(7)),H=Math.min(3,h-j),col=lit?pick('3344'):pick('22233')
    b(x+i,y+j,W-1,H,col);b(x+i+1,y+j,W-2,1,lit?'5':col=='3'?'4':'3')
    if(r(2))p(x+i,y+j,'2')
    i+=W}
  }
 }
 function turf(x,y,R,num){for(let z=0;z<num;z++){
   let i=x+r(R*2)-R,j=y+r(R)-R/2|0
   b(i,j,3+r(4),1,pick('ghhi'));l(i,j-1,i-1,j-r(3)-1,'i');b(i+1,j-1,2,1,pick('ijj'));p(i+3,j-2,'k')
 }}
 function flower(x,y){b(x,y,1,3,'h');p(x+1,y+1,'j');b(x-1,y-1,3,2,pick(B?'JKKYLDF':'kCDC5'));p(x,y-1,pick('FE'))}
 function bush(x,y,w,h,dark=false,fall=false){
   let ramp=fall?'abcdeBCD':dark?(C&&x<55&&y>9?'mgMNNOPQ':'0gghhiij'):'ghijklll'
   function tuft(X,Y,size,shade){
    let z=Math.min(5,Math.max(0,shade))
    e(X,Y,size,Math.ceil(size*.68),ramp[z])
    for(let i=0;i<size*2;i++){
      let dx=r(2*size+1)-size,dy=r(size+1)-size/2|0
      let col=ramp[Math.max(0,z+(dy<1?1:0)+(dx<-1&&dy<0?1:0))]
      b(X+dx,Y+dy,2+r(2),r(2)+1,col)
      if(!r(3))b(X+dx+1,Y+dy-1,2,1,col)
    }
   }
   e(x,y,w,h,ramp[0])
   let k=Math.max(2,round(w*h/27))
   let parts=[]
   for(let j=0;j<k*2;j++){let i=r(2*w)-w,t=r(2*h)-h;if(i*i/w/w+t*t/h/h<1)parts.push([i,t,2+r(Math.min(8,Math.ceil(w/2)))])}
   parts.sort((a,b)=>b[1]-a[1])
   for(let [i,t,s] of parts)tuft(x+i,y+t,s,round(1.3-i/w-t/h+r(2)*.65))
 }
 function leaf(x,y,c){b(x,y,2,1,c);p(x+2,y-1,c)}
 // Lanes and field margins
 b(0,0,248,168,'h')
 for(let j=0;j<270;j++)e(r(248),r(168),r(19)+2,r(8)+1,pick('hhiiij'))
 for(let j=0;j<450;j++)turf(r(248),r(168),5,3)
 for(let y=0;y<168;y++){
  let left=171+round(9*Math.cos(y*.067)),w=12+round(y*.38)
  b(left,y,w+r(5),1,B?'v':A?'u':'2')
 }
 for(let x=0;x<248;x++){
   let t=round(114+4*Math.cos(x*.033)+3*Math.cos(x*.066))-r(5),d=round(152+7*Math.sin(x*.042)+3*Math.cos(x*.07))+r(5)
   if(x>72&&x<133) d+=round(28*Math.sin((x-72)/61*Math.PI))
   b(x,t,1,d-t,A?'u':B?'v':'1')
 }
 for(let y=48;y<168;y+=C?4:3)for(let x=-5;x<248;){
  let w=4+r(B?8:6),dy=y+r(2),col=a[dy]?.[x+3]
  if(col=='u'||col=='v'||col=='1'||col=='2'){
   let shade=A?pick('uuvv33s'):B?pick('wwwwxvv'):pick('22322n')
   b(x,dy,w,2,shade);b(x+1,dy-1,w-2,1,C?pick('332oo'):A?pick('uv4v'):pick('xww'))
   if(C)b(x+1,dy+2,w-1,1,'2')
  }
  x+=w+1+r(3)
 }
 if(A||C)for(let [x,y,w] of [[15,140,21],[210,138,22],[82,160,17],[189,87,9],[52,135,8]]){
    for(let j=-3;j<=3;j++){let dx=r(6);b(x+dx-w,y+j,2*w-r(8),1,C?pick('mnno'):pick('233o'))}
    for(let k=0;k<8;k++)b(x+r(w*2)-w,y+r(7)-4,2+r(8),1,pick(C?'pNOB':'q454'))
 }
 for(let j=0;j<4;j++){let t=j%2;for(let i=0;i<248;i+=3+r(12))b(i,127+j*5+round(Math.sin(i*.05)*2),r(7)+1,1,pick(A?'su2v':B?'vvuw':'2n3'))}
 for(let i=0;i<40;i++){let x=r(248),y=109+r(12);if(x<50||x>186)turf(x,y,6,5)}
 if(C)for(let [x,y,w] of [[98,118,20],[135,116,31],[204,118,14]]){
  e(x,y,w,9,'s');e(x-3,y,w-9,6,'u')
  for(let j=0;j<40;j++)b(x+r(w*2)-w,y+r(17)-8,3+r(4),1,pick('svud'))
 }
 e(119,117,64,7,C?'0':'1');e(31,112,37,8,'g');e(213,118,24,8,'0')
 e(62,125,18,4,'1')
 // Distant orchard or rampart
 for(let x=-10;x<248;x+=20)bush(x,r(18),22,18,true)
 for(let x=-5;x<248;x+=26)bush(x,38+r(8),19,15,true)
 stone(151,57,99,15)
 for(let x=160;x<251;x+=13){wood(x,46,5,21);wood(x-1,45,7,3,1)}
 wood(158,49,92,4);wood(158,57,92,4)
 for(let [x,y] of [[159,68],[238,70],[45,74]])bush(x,y,16,6)
 if(C)for(let y=119;y<152;y++)for(let x=45;x<240;x++){
  let beam=Math.max(...[73,115,137,219].map(i=>1-((x-i)/15)**2-((y-122)/24)**2))
  if(beam>.05 && a[y][x]!='0' && a[y][x]!='!'){
    let tint={'1':'s','2':'u','3':'v',o:'w',n:'v',m:'s'}
    if(beam>.45 || (x+y)%3!==0)p(x,y,tint[a[y][x]]||a[y][x])
    if(beam>.55&&a[y][x]=='w' && y%3===0)p(x,y,'f')
  }
 }
 if(dusk){
   // Directional pools of light across the paving below the windows.
   for(let y=116;y<156;y++)for(let x=45;x<240;x++){
     const amount=Math.max(...[[70,121,15,20],[120,122,22,29],[215,123,14,18]].map(
      ([cx,cy,w,h])=>1-((x-cx-(y-cy)*.14)/w)**2-((y-cy)/h)**2))
     const index='2su3v4'.indexOf(a[y][x])
     if(amount<.08||index===-1)continue
     const power=amount+(y%3===0?.045:0)
     const glow=power>.78?'cdddfe':power>.43?'bccded':'sucvwd'
     p(x,y,glow[index])
   }
   for(const [x,y,w] of [[74,132,5],[81,135,3],[115,132,5],[124,138,3],[123,134,8],[217,135,4],[213,139,8],[212,142,5]]){
     b(x,y,w,1,'e');b(x,y,2,1,'f')
   }
 }
 commit("Hof und Weg")

 function roof(x,y,w,h,spread,night=C){
   let step=A?3:B?5:4
   for(let j=0;j<h;j++){let d=round(j*spread/h),tile=A?5:B?8:6,X=x-d,sz=w+d*2
     b(X-1,y+j,sz+2,1,'!')
     for(let i=0;i<sz;i++){
       let v=i+tile*4-d+Math.floor(j/step)*(tile>>1)
       let z=(Math.floor(v/tile)*17+Math.floor(j/step)*31)%13
       let k=(i>sz*.80||z==1?1:2)+(z==4||z==11?1:0)
       let stripe=v%tile,yy=j%step
       if(yy==0)k++
       if(stripe==0||yy==step-1)k--
       if(stripe==0&&yy==step-1)k=0
       if(B&&stripe==1&&yy<=2)k++
       p(X+i,y+j,'mnopqr'[Math.max(0,k)])
     }
     p(X,y+j,'q');b(X+sz-2,y+j,2,1,'m')
   }
   box(x-1,y-2,w+2,3,'m');b(x,y-2,w,1,'q')
   for(let i=0;i<w;i+=7)b(x+i,y-1,5,1,'o')
   wood(x-spread-1,y+h,w+2*spread+2,4)
 }
 function diagonal(x,y,X,Y,lit=false){
    for(let i=-2;i<=2;i++)l(x+i,y,X+i,Y,(lit?'edcba':'dcbaa')[i+2])
 }
 function gable(x,y,W,h,clr='w'){
   for(let j=0;j<h;j++){
     let w=round(j/h*W)
     b(x-w,y+j,2*w+1,1,j<10?'u':clr);b(x+w-4,y+j,5,1,'v')
   }
   for(let k=1;k<=2;k++){let row=round(h*k/3),half=round(W*k/3);wood(x-half,y+row,half*2,4)}
   wood(x-2,y+2,5,h)
   for(let sign of [-1,1]){
    diagonal(x,y+3,x+sign*(W+2),y+h+4)
    for(let j=-3;j<=3;j++)l(x+j,y,x+sign*(W+2)+j,y+h,(sign==-1?'qpomnma':'nmmabc!')[j+3])
    if(kind!=1)diagonal(x+sign*7,y+h-1,x+sign*(W-8),y+h-12)
   }
   b(x-3,y-1,7,3,'m');b(x-2,y-1,4,1,'q')
 }
 function arch(x,y,w,h,c,pointed=false){
   for(let j=0;j<w;j++){let f=Math.abs((j+.5)/w*2-1),off=round(w*.5*(pointed?f:1-Math.sqrt(1-f*f)))
     b(x+j,y+off,1,h-off,c)}
 }
 function win(x,y,w,h,on=false,shut=false){
   const relight=dusk&&((x===78&&y===24)||x===65||x===146||x===199)
   let glow=on||relight?'ABCDEF':B?'!MNOPQ':'!mnopr'
   if(shut)for(let s of [-1,1]){
    let X=x+(s<0?-7:w+1);box(X,y+1,5,h-2,B?'O':'c');b(X,y+1,1,h-2,B?'P':'e');b(X+3,y+1,1,h-2,B?'N':'b')
    for(let z of [y+3,y+h-4])b(X,z,5,1,'a')
   }
   arch(x-2,y-2,w+4,h+4,'a',C);arch(x-1,y-1,w+2,h+2,C?'v':'d',C)
   arch(x,y,w,h,'!',C)
   for(let i=1;i<w-1;i++)for(let j=1;j<h-1;j++){
    if(a[y+j]?.[x+i]!='!')continue
    let pos=(i+j)%6,neg=(i-j+30)%6,k=(on?2:1)+round((1-i/w)*1.5)+(j>h*.55?1:0)
    if((C||A)&&(pos==0||neg==0))k--
    if(B&&j<5)k=4
    if(!on&&r(8)==1)k--
    if(relight)k+=1
    p(x+i,y+j,glow[Math.max(0,Math.min(5,k))])
   }
   b(x+Math.floor(w/2)-1,y+1,2,h-1,'a');b(x,y+Math.floor(h*.38),w,1,'a')
   wood(x-3,y+h,w+6,3,true)
 }
 function planter(x,y,w){wood(x,y,w,5);b(x,y+1,w-1,1,'e')
  for(let i=0;i<w;i++)b(x+i,y-r(3)-1,2,3,pick('ghij'))
  for(let i=1;i<w-1;i+=3)flower(x+i,y-3-r(3))}
 function lamp(x,y){
  b(x-1,y-4,2,6,'!');box(x-3,y,7,10,'1')
  b(x-2,y+1,5,8,'B');b(x-1,y+1,3,7,'D');b(x-1,y+3,2,4,'F')
  b(x-4,y+1,9,1,'a');b(x-4,y+8,9,1,'a');b(x-2,y+10,5,1,'d')
  p(x,y+12,'a')
 }
 function vine(x,y,h,d=1){
  for(let j=0;j<h;j++){let X=x+round(2*Math.sin(j/3))*d
    b(X,y+j,2,2,'h');let w=round(4*(1-j/h))+1
    for(let z=0;z<w;z++){let k=X+r(2*w+1)-w
     leaf(k,y+j+r(3),pick('ghhij'))
     if(!r(4))b(k,y+j,2,1,pick('jk'))}}
 }
 // Receding rooftops and chimney stacks
 for(let x of [-36,176]){
   b(x,17,73,30,A?'2':'v')
   for(let j=0;j<5;j++)wood(x+2+j*16,22,3,23)
   roof(x+5,-12,60,37,8)
   for(let j=0;j<4;j++)win(x+7+j*16,30,7,10,C&&j%2==1)
   if(C)for(let j=0;j<4;j++)b(x+8+j*16,27,6,2,'5')
 }
 if(B){for(let i=0;i<98;i++){let y=39+round(8*Math.sin(i/98*Math.PI));p(150+i,y,'a');if(i%12<8){let d=i%12;b(150+i,y+1,1,8-Math.abs(4-d)*2,['K','Q','D','Y'][Math.floor(i/12)%4])}}}
 if(parts)a.forEach(row=>row.fill('.'))
 // Shadow and foundation
 b(55,68,110,51,'!');stone(56,76,108,42)
 if(!C){b(59,76,102,31,A?'w':'x')
   for(let j=0;j<(A?50:9);j++)b(59+r(99),82+r(23),r(4)+1,r(2)+1,pick('vvux'))
   for(let x of [57,80,113,139,159])wood(x,76,5,35)
   wood(56,106,108,4)
 }else{for(let x of [56,111,157]){stone(x,75,7,41,true);stone(x-2,108,11,10)}}
 // Arched entrance and black ironwork
 let dx=84,dy=78
 arch(dx-4,dy-4,32,43,'a',C);arch(dx-3,dy-3,30,42,C?'4':'u',C)
 arch(dx-1,dy,26,38,'!',C);arch(dx+1,dy+2,22,36,'b',C)
 for(let i=2;i<23;i++){let y=dy+3+round((C?9:5)*Math.pow(Math.abs(i-12)/10,C?1:2))
   b(dx+i,y,1,115-y,(B?'MNPO':'bcdd')[i%4])
   if(!r(2))b(dx+i,97+r(12),1,4,B?'P':'e')}
 for(let y of [94,108]){b(dx+1,y,9,2,'!');b(dx+3,y,4,1,'2');p(dx+8,y-1,'a');p(dx+8,y+2,'a');p(dx+2,y,'4')}
 b(dx+18,100,3,4,'a');b(dx+18,100,2,2,'D');p(dx+18,100,'F')
 b(80,115,31,6,'!');b(81,115,29,2,'4');b(81,117,29,2,'2');b(78,119,35,3,'1');b(78,119,35,1,'5')
 win(65,85,11,16,C||B)
 if(A){win(121,85,13,16,true);win(142,85,13,16,false)}
 if(B||C){box(121,87,33,16,'a');for(let x=122;x<=146;x+=8)win(x,87,7,15,true)}
 if(B)planter(120,103,34)
 // Jetty, timbers and infill
 b(50,72,120,7,'!');wood(51,72,118,5,true)
 for(let x=54;x<169;x+=18){box(x,76,5,6,'b');b(x,76,5,1,'e');p(x+1,79,'d')}
 b(52,42,116,30,'a');b(54,44,112,26,A?'w':B?'y':'u');b(55,46,110,6,A?'v':B?'x':'s')
 for(let x of [52,79,107,136,163])wood(x,43,5,30)
 for(let x of [57,84,112,141]){
   diagonal(x+1,69,x+8,56);diagonal(x+14,56,x+20,69)
 }
 wood(52,69,116,4)
 for(let x of [61,89,117,146])win(x,50,13,15,C||x==89,A&&x==117)
 if(B){planter(58,66,20);planter(85,66,22);planter(112,66,23);planter(143,66,19)}
 // Roof silhouette
 roof(58,B?16:12,102,B?29:33,12)
 stone(138,5,13,19);b(147,5,4,20,'1');box(136,3,17,4,'2');b(136,3,15,1,'4');b(138,1,13,2,'1')
 if(A){gable(84,4,33,42,'w');win(78,24,12,16,false,true);wood(52,44,66,4);vine(52,42,23);vine(159,47,19)
   for(let i=0;i<32;i++){let x=r(41)+122,y=26+r(18);if('mnopr'.includes(a[y][x]))b(x,y,2,1,pick('hii3'))}
 }else if(B){gable(105,6,34,40,'y');win(98,22,14,18,true);wood(72,43,68,4,true);planter(94,41,23);vine(57,44,21);vine(164,44,26)
 }else{gable(77,1,26,47,'u');gable(136,12,22,35,'s');win(71,21,12,20,true);win(131,27,10,14,true);wood(52,44,116,4);b(76,0,2,9,'!')}
 if(C){for(let x of [55,107,162]){box(x-1,48,7,29,'G','a');b(x,48,5,28,'I');b(x+1,48,1,29,'J');for(let j=0;j<5;j++)b(x+j,76,1,5-Math.abs(j-2),'H');stamp(x,55,'..D../.DED./DEDED/.DED./..D..')}}
 // Hanging smith sign
 wood(156,57,27,4);l(166,70,176,60,'a',2)
 for(let x of [171,181])b(x,60,1,8,'!')
 box(168,66,16,14,'c');box(169,67,14,12,B?'M':'a','e');stamp(170,69,'.....E....../....EEEEE.../.EEEEEED..../..EEEDD...../...DFE....../..DE.DD...../.DE..DD...../DE..........')
 lamp(115,86);if(C)lamp(80,86)
 if(A||C)vine(156,66,31)
 if(dusk){
   // Warm timber and plaster in the window recesses, keeping the ironwork dark.
   for(const [x,y] of [[84,32],[95,57],[152,57],[70,93],[127,93],[115,90]]){
     for(let j=y-13;j<=y+14;j++)for(let i=x-12;i<=x+12;i++){
       let distance=((i-x)/12)**2+((j-y)/15)**2
       if(distance>1)continue
       const m='abcduvw1234'.indexOf(a[j][i])
       if(m>=0)p(i,j,(distance<.58?'bcdevwxbcde':'abcdvwxbccw')[m])
     }
   }
   for(let x of [65,121,89,146,78]){
     let y=x===78?40:x===89||x===146?65:101
     b(x-1,y,x===65?12:14,1,'f');b(x+2,y,4,1,'D')
   }
   b(110,91,1,16,'e');b(108,96,1,14,'d')
   b(105,115,5,1,'f');b(106,119,7,1,'e')
 }
 commit("Haus und Gasse")

 // Trunk, roots, irregular tiers in canopy
 function tree(x,y,w,flip){
   for(let [i,j,u,v,m] of [[0,0,-15,2,4],[0,-3,14,0,4],[-2,-3,-5,5,3],[0,-5,5,4,3],[0,-3,1,-57,8],[0,-23,-19,-44,5],[0,-31,17,-47,5],[0,-38,11,-63,3]]){
    for(let k=-m;k<=m;k++)l(x+i+k,y+j,x+u+round(k/3),y+v,k==-m?'a':k<-m/2?'d':k<0?'c':k>=m-1?'!':'b')
   }
   for(let j=0;j<20;j++){let i=x-6+r(10),v=y-7-r(24);l(i,v,i+r(3)-1,v+r(7),pick('abce'))}
   turf(x+9,y-1,6,9)
   let pos=[[0,-71,26,27],[-15,-57,17,15],[17,-58,17,14],[-22,-73,14,16],[11,-83,18,14],[1,-94,19,15],[-7,-68,18,12],[13,-50,13,7]]
   for(let [i,j,ww,hh] of pos){
    let cx=x+(flip?-i:i),cy=y+j+(flip?10:1)
    if(B){e(cx,cy,ww,hh,'g');e(cx-1,cy-2,ww-1,hh-1,'h')}
    bush(cx,cy,ww-3,hh-3,C&&!flip,A&&flip||C&&flip)
   }
   if(B)for(let q=0;q<24;q++){
    let i=x+r(49)-24,j=y-97+r(45)
    if('hijk'.includes(a[j]?.[i])){b(i,j,3,3,'I');b(i,j,2,2,'J');p(i,j,'L');p(i+2,j-1,'g')}}
 }
 if(parts){
   tree(100,122,26,false)
   commit("Baum")
 }else{
 tree(235,90,25,true);tree(25,109,26,false)
 bush(8,108,14,7,false);bush(242,101,12,10,true);bush(42,112,8,6,false)
 for(let i=0;i<30;i++){let x=r(57),y=100+r(21);if(r(3)==0)flower(x,y);else leaf(x,y,pick('ijk'))}
 }
 // Extras: cask, log pile, trunk
 function barrel(x,y){e(x,y,8,3,'!');b(x-7,y-14,15,14,'!')
  for(let i=-6;i<=6;i++){b(x+i,y-13,1,14,(i<1?'dedc':'cbac')[(i+8)%4])}
  for(let j of [-3,-11]){b(x-7,y+j,15,3,'0');b(x-7,y+j,13,1,'3');b(x-5,y+j,4,1,'4')}
  e(x,y-14,7,3,'a');e(x,y-14,6,2,'d');e(x,y-13,5,1,'b')}
 barrel(173,112);barrel(47,115)
 for(let i=0;i<5;i++){let x=168+r(12),y=115+r(5);e(x,y,3,2,'a');e(x,y,2,1,'e');p(x,y,'c')}
 let cx=52,cy=111
 box(cx,cy+3,23,11,'c');box(cx+1,cy,21,6,'d');b(cx+1,cy,20,1,'f')
 for(let j of [3,9,12])b(cx,cy+j,22,1,'b')
 b(cx,cy+6,23,2,'!')
 for(let i of [2,18]){b(cx+i,cy,3,14,'1');b(cx+i,cy,1,13,'3');p(cx+i,cy+2,'5');p(cx+i,cy+10,'5')}
 box(cx+10,cy+6,3,4,'C');b(cx+10,cy+6,3,1,'E');p(cx+11,cy+8,'b')
 if(parts)commit("Fass und Truhe")
 // Stone well
 let x=207,y=104
 e(x,y+9,17,7,'!');b(x-17,y,35,12,'!')
 for(let i=-16;i<=16;i++)for(let j=0;j<3;j++){
   let Y=y+round(5*Math.sqrt(1-(i/17)**2))+j*4,k=(i+33+4*j)%8
   b(x+i,Y,1,4,k==0?'1':i<2?'3':'2')
   if(k>0)p(x+i,Y,i<2?'4':'3');p(x+i,Y+3,'1')
 }
 e(x,y,18,7,'1');e(x,y-1,18,6,'4');e(x-1,y-2,17,5,'5')
 for(let i=0;i<12;i++){
   let t=i*Math.PI/6;l(x+round(12*Math.cos(t)),y-1+round(4*Math.sin(t)),x+round(18*Math.cos(t)),y-1+round(6*Math.sin(t)),'2')}
 e(x,y-1,13,4,'!');e(x,y,12,3,'M');b(x-7,y,9,1,'O');b(x-5,y+1,3,1,'Q')
 for(let X of [x-14,x+10]){wood(X,77,5,27,true);b(X,97,5,3,'1');b(X+1,97,3,1,'4')}
 wood(x-16,88,35,4,true)
 b(x+18,89,2,8,'1');b(x+18,95,5,2,'d')
 for(let i=-5;i<2;i++)b(x+i,87,1,6,i%2?'f':'d')
 b(x,92,1,6,'e')
 stamp(x-4,96,'!dddddde!/!4344433!/!cdeedcb!/.cddedca./.bccddca./.2333331./.aaaaaaa.')
 roof(x-12,65,25,15,8)
 if(C||dusk)lamp(x+10,85)
 if(parts){commit("Brunnen");return layers}
 // Path litter and foreground borders
 for(let i=0;i<82;i++){let X=r(249),Y=123+r(44)
   if(X<64||X>165||Y>156)leaf(X,Y,pick(A?'ijked':B?'ikw4Y':'Copdn'))}
 for(let i=0;i<60;i++){let X=r(248),Y=156+r(13)
   if(X<72||X>142)turf(X,Y,4,3)}
 if(B||C){for(let i=0;i<22;i++)flower(i%2?r(67):174+r(75),152+r(16))}
 for(let i=0;i<5;i++){bush(i*12,169,10,7,true);bush(245-i*9,169,9,7,true,A)}
 if(C){for(let x of [115,80,217]){
  for(let j=0;j<16;j++){let i=x+r(13)-6,y=90+r(13)-5;if(a[y]?.[i]=='.'&&r(6)==0)p(i,y,'C')}
 }}
 if(dusk){
   b(212,103,5,1,'f');b(216,106,5,1,'e');b(220,104,4,1,'f')
   b(209,104,3,1,'D');p(206,105,'e')
   b(196,74,6,1,'q')
   for(const [X,Y] of [[23,118],[32,112],[13,123],[52,149],[188,145],[236,132],[202,159],[36,148]]){
     b(X,Y,2,1,'e');p(X+1,Y-1,'D')
   }
 }
 commit("Bäume, Brunnen und Truhe")
 return layers
}

function person(kind,dir,frame,smith=false){
 const B=kind===1,C=kind===2, side=dir%2===1, back=dir===2
 const {p,b,l,e,stamp,poly,rows,edge,round}=paper(32,40)
 const step=frame<0?0:[1,.62,-.48,-1,-.62,.48][frame]
 const lift=frame<0?0:[0,-1,-1,0,-1,-1][frame]
 const foot=36, waist=foot-(smith?B?10:13:B?8:11)+lift,neck=waist-(smith?10:B?6:9)
 const x=15+(side?1:0), width=smith?7:side?3:B?5:4
 const cloth=smith?'abcd':kind===3?'uvwx':B?'MNOP':C?'mnop':'suvw'
 const [dark,mid,base,lit]=cloth
 const scarf=B?'ABDE':'HIJK'
 function legs(s){
  const swing=step*s,dx=side?round(swing*(B?4:5)):s*(smith?4:3)
  const X=x+dx,Y=foot-(side?0:1)+round((back?-1:1)*(side?0:swing*1.65))
    -(frame>=0&&(s===1?frame==1||frame==2:frame==4||frame==5)?2:0)
  const kx=side?x+round(dx*.65)+1:X,ky=round((waist+Y)*.5)
  l(x+(side?0:s*2)-2,waist,kx-2,ky,'0',4)
  l(kx-2,ky,X-2,Y-3,'0',4)
  l(kx-1,ky,X-1,Y-3,s===1?'4':'1',2)
  if(kind===3&&!smith){
   l(kx-1,ky,X-1,Y-3,s===1?'x':'4',2)
   b(X-1,Y-4,2,1,s===1?'y':'5')
   p(X-2,Y-5,'w')
  }
  b(X-2,Y-3,4,4,'a');b(X-2,Y-3,3,2,'c');p(X-2,Y-3,'e')
  b(X+(side?0:s==-1?-3:-1),Y-1,4,2,'a');b(X+(side?1:s==-1?-3:-1),Y-1,3,1,s===1?'d':'b')
 }
 function sleeve(s){
  let dx=side?-round(step*4)*s:0, ax=side?x-1:x+s*(width+1), ay=neck+1
  let X=ax+dx+(smith?2*s:0),Y=waist+(B?1:0)+(side?-round(Math.abs(step)):round(step*s*2.5)*(back?-1:1))
  l(ax-1,ay,X-1,Y-2,smith?'T':dark,smith?5:3)
  l(ax-1,ay,X-1,Y-3,smith?'V':base,smith?3:2)
  l(ax-1,ay,X-1,ay+2,smith?'W':lit)
  b(X-1,Y-1,smith?5:3,2,smith?'a':'b')
  b(X-1,Y+1,smith?4:3,2,'T');b(X-1,Y+1,2,1,'W');p(X-1,Y+2,'U')
 }
 legs(-1);legs(1)
 if(side)sleeve(-1);else{sleeve(-1);sleeve(1)}
 b(x-width,neck,width*2+1,waist-neck+4,dark)
 b(x-width,neck,width*2-1,waist-neck+3,mid)
 b(x-width+1,neck,width+1,waist-neck+3,base)
 b(x-width+1,neck+1,1,waist-neck-1,lit)
 if(smith){
  b(x-5,neck,11,6,'4');b(x-3,neck,7,5,'T')
  b(x-5,neck,2,7,'b');b(x+4,neck,2,7,'b')
  b(x-5,neck+4,11,12,'b');b(x-4,neck+4,7,10,'c')
  p(x-4,neck+5,'f');p(x+4,neck+5,'e')
  b(x-2,waist+2,4,2,'b')
 }else{
  b(x-width,waist+3,2,2,dark);p(x+1,waist+4,mid)
  b(x+width-2,waist+2,3,2,dark)
  b(x-width+1,waist+1,3,3,B?'e':C?'u':'q');p(x-width+1,waist+2,'5');p(x-width+3,waist+3,'2')
  if(!side)l(x+width-1,neck+1,x-width+1,waist-1,'b',2)
 }
 b(x-width,waist-1,width*2+1,2,'a');b(x-width,waist-1,width+2,1,'c')
 if(!back)stamp(x+(side?2:-1),waist-1,'fC/ea')
 if(!side)stamp(x+width-2,waist,'eddc/dccb/cecb/.bb.')
 if(side){sleeve(1);b(x-2,neck+3,3,2,B?'Q':C?'q':'4')}
 if(smith){
  stamp(2,waist-8,'544444432/543322222/433211112/222111111/...ed/...ed/...ec/...ec/...Sb/...VT/...UT/...dc/...dc/...bc')
  stamp(x-6,neck-9,'...eddccc../..edddcccb./.ddcccbbbbc/.ccbbUUUTTb/.bVVWVVVUUb/VVbbaUUTbbTU/UVV!VWVU!UTT/.TVVVXWVUTS/.bcddcbccba/.cddbaaadcb/..cedccbcb/..cddccbb/....cbbb')
 }else{
  let sx=x-(side?3:width)
  if(side||back){
    let x0=side?x-4:x+1,len=C?9:7,j=frame<0?0:round(step*1.6)
    if(C){poly([[x0,neck],[x0+3,neck+6],[x0-4,waist+4],[x0-8+j,waist+4],[x0-7,neck+4]],'G')
     l(x0-2,neck+1,x0-7+j,waist+2,'I',2);l(x0,neck+1,x0-5+j,waist+2,'H',2)}
    l(x0,neck,x0-len,neck+3+j,scarf[0],2);l(x0,neck,x0-len,neck+2+j,scarf[2])
  }
  b(sx-1,neck-1,(side?8:width*2+3),3,scarf[0]);b(sx,neck,(side?6:width*2),2,scarf[1])
  b(sx,neck,side?3:width+1,1,scarf[2]);p(sx+1,neck,scarf[3])
  if(!side&&!back){p(x,neck+2,scarf[1]);p(x-1,neck+2,scarf[2])}
  let head
  if(B)head=side?
   '.....db..c/..deedcdcccd./.efeddddddccb/eddddcddcccbc/.cddccbccbbW/.ccbVbbcWWXX/.bcVWUccW!XW/.bbVUVVWV!WWV/..aabUVWWWW/...abTUVVV':
   back?'.....dc...c/...edddcccbc./.deffeedddccb/eddddccddccbb/.dcdddccccbbb/cccccbbcccbbba/.bcccbbbcbbba/.bbbbbaababa/..baabaabba/....aaaba':
   '.....dc...c/...edddcccbc./.deffeedddccb/eddddccddccbb/.dcccbcccbVba/ccbWWccWWWWba/.bW!!XWW!!Wb/VVV!!XWW!!VVU/.UVVWWWWWVVU/...UVWWWVU'
  else if(C)head=side?
   '....KKJJI/...KJIIIHH/..KJIIHGGGI/.KJIHGaaaGGI/.JIHGaaVVVT/.JIHGabW!WV/IJHGaaSV!VVX/IHGGaaTUVVT/HGGGbbSTUT/HGGGHH':
   back?'....KJJII/...KJJIIHH/..KJIIIHHH/.KJIIIHHHHG/.JIHHHIHHHG/IJIHHHHHHHGG/IHHIHHHHHHGG/IHHHHHHHHGGG/HHHHGGGGGGGG/HHGGGHHHHGGG':
   '....KJJII/...KJJIIHH/..KJIHHHHH/.KJIHaaaGHH/.JHGacbbbaG/IJGaVWWVUaGG/IHGa!VV!TaGG/IHaTVWVVUaGG/HGaSTUVTSaGG/GGHHHGHHHHGG'
  else head=side?
   '...e..dd/.eddddcbb/dedcccccbb/.ccbcbcbba/.ccbbbcVW/.bVUbW!WV/.bTUUV!VVW/..bTUVVVT/....STUT':
   back?'...e..dd/.eddddcbb/dedcccccbb/.cccbbccba/.bccbbcbba/abcbbaabba/.bbbababa/..abaab':
   '...e..dd/.eddddcbb/dedcccccbb/.ccbcbcbba/.bWWbWWWb/VV!WWV!VVU/UU!VWV!UUT/.TVVVVVUT/...UVVU'
  let hh=head.split('/')
  stamp(x-(B?6:C?5:4),neck-hh.length,hh)
 }
 if(kind===3&&!smith){
  b(x-(side?3:width),neck,3,1,'J')
  p(x-(side?3:width),neck,'K')
 }
 edge('!')
 const pixels=rows()
 return dir===3?pixels.map(t=>[...t].reverse().join('')):pixels
}
function cast(kind){
 const sheet=paper(192,200)
 sheet.stamp(0,0,person(kind,0,-1));sheet.stamp(32,0,person(kind,0,-1,true))
 for(let i=0;i<4;i++)for(let f=0;f<6;f++)sheet.stamp(32*f,40*(i+1),person(kind,i,f))
 return [['Stand, Schmied und Gang',sheet.rows()]]
}

function instructions(name, subject) {
 const kind = ['schiefer','apfelhof','abendwacht','schieferlicht'].indexOf(name)
 if(kind < 0 || !['hof','figuren'].includes(subject)) throw Error('Expected [schiefer|apfelhof|abendwacht|schieferlicht] [hof|figuren]')
 const colors = palette(kind)
 const layers = subject === 'hof' ? yard(kind) : cast(kind)
 const height = layers[0][1].length, width = layers[0][1][0].length
 const calls = [
  ['new_sprite', {name:'LOWBORN '+name+'_'+subject,width,height,palette:'none'}],
  ['set_palette', {colors:Object.values(colors)}],
 ]
 for(const [layer,[title,rows]] of layers.entries()) {
  if(layer) calls.push(['add_layer',{name:title}])
  const used = [...new Set(rows.join(''))].filter(c=>c!=='.')
  if(used.some(c=>!colors[c]))throw Error('Missing palette entry')
  calls.push(['paint_slice',{rows,legend:Object.fromEntries(used.map(c=>[c,colors[c]])),layer}])
 }
 return calls
}
if(require.main===module) process.stdout.write(JSON.stringify(instructions(process.argv[2],process.argv[3])))
module.exports = {instructions, paper, palette, yard, person}
