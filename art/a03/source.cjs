// A03 reference plates. Coordinates in native pixels, transparent '.'.
const {paper,palette,yard,person}=require('../a02/source.cjs')
const colors=palette(3)
function board(w,h,seed){
 const t=paper(w,h,seed),{p,b,e,l,r,pick,a,rows}=t
 const layers=[]
 function save(name){layers.push([name,rows()]);a.forEach(row=>row.fill('.'))}
 function box(x,y,w,h,c,edge='!'){b(x-1,y-1,w+2,h+2,edge);b(x,y,w,h,c)}
 function wood(x,y,w,h){
  box(x,y,w,h,'c')
  b(x,y,w,1,'e'); b(x,y+1,1,h-1,'d')
  for(let i=0;i<w*h/16;i++){
   let X=x+r(w-2),Y=y+1+r(h-1)
   if(w>h)b(X,Y,2,1,pick('bdde'))
   else b(X,Y,1,Math.min(y+h-Y,4),pick('bdd'))
  }
 }
 function bricks(x,y,w,h){
  b(x,y,w,h,'0')
  for(let j=0;j<h-3;j+=5)for(let i=0;i<w;){
   let W=Math.min(w-i,6+r(9))
   b(x+i,y+j,W-1,4,pick('11222'));b(x+i+1,y+j,W-2,1,pick('2334'))
   i+=W
  }
 }
 return {...t,layers,save,wood,box,bricks}
}
function stones(){
 const {b,p,l,e,r,pick,save,layers}=board(200,136,12345)
 b(0,0,200,136,'u')
 for(let j=0;j<136;j+=4){
  for(let x=0;x<200;){
   let w=Math.min(6+r(8),200-x),c=pick('uuvv33u')
   b(x,j,w-1,3,c);b(x+1,j,w-3,1,pick('3v4vv'))
   if(!r(4))b(x+2,j+3,w-3,1,'s')
   x+=w
  }
 }
 for(let i=0;i<65;i++){
  let x=r(200),y=r(136)
  e(x,y,4+r(10),1+r(3),pick('uvuv33'))
  b(x,y,3,1,'4')
 }
 for(let [x,y] of [[15,60],[154,24],[68,102]]){
  for(let i=0;i<8;i++)b(x+r(9),y+r(6),9+r(14),1,pick('223o'))
  for(let i=0;i<6;i++)b(x+r(18),y+r(4),2+r(6),1,pick('p45'))
 }
 for(let i=0;i<97;i++){
  let x=r(200),y=r(136)
  b(x,y,2,1,pick('siijd4'));p(x+2,y-1,pick('j4v'))
 }
 save("Marktpflaster")
 return layers
}
function market(){
 const t=board(256,256,985),{p,b,l,e,box,wood,stamp,poly,r,pick,save,layers}=t
 const base=yard(3,true).map(x=>x[1])
 const cut=(i,x,y,w,h)=>base[i].slice(y,y+h).map(s=>s.slice(x,x+w))
 stamp(0,0,cut(1,42,0,144,124))
 stamp(144,0,cut(2,48,0,104,128))
 save("Fachwerk und Linde")
 function stall(x,y,kind){
  const dye=['HIJK','MNOP','ACDE'][kind]
  for(let i of [x+8,x+65]){wood(i,y+10,5,50);b(i,y+51,5,3,'1')}
  box(x+12,y+16,53,28,'a')
  for(let i=0;i<8;i++){
   b(x+13+i*6,y+20,5,24,pick('abbbcc'))
   if(i%2)l(x+14+i*6,y+19,x+14+i*6,y+35,'d')
  }
  wood(x+8,y+30,60,4)
  for(let i=0;i<6;i++){
   let X=x+18+7*i,Y=y+25+r(4)
   if(kind==0){b(X,Y-2,4,4,'h');p(X+2,Y-3,'k');e(X+2,Y,2,2,'I');p(X+1,Y-1,'K')}
   if(kind==1){b(X,Y-3,5,7,'N');b(X+1,Y-4,2,3,'4');b(X+1,Y-1,1,4,'P')}
   if(kind==2){e(X,Y+1,3,2,'d');b(X-2,Y,4,1,'f')}
  }
  wood(x+8,y+43,60,13)
  for(let i=0;i<10;i++){let X=x+9+i*6;b(X,y+45,1,11,'b');p(X+2,y+52,'e')}
  wood(x+6,y+41,64,3);wood(x+7,y+55,62,3)
  for(let q=0;q<3;q++){
   let X=x+11+q*18,Y=y+39
   box(X,Y-4,16,6,'b')
   if(kind==0)for(let j=0;j<2;j++)for(let i=0;i<4;i++){
    let u=X+2+i*4,v=Y-4+j*4-r(2),ramp=['HIJK','ijkl','ABCD'][q]
    e(u,v,2,2,ramp[0]);e(u,v-1,1,1,ramp[2]);p(u-1,v-2,ramp[3]);p(u,v-3,'j')
   }
   if(kind==1){
    const c=['HIJ','MOP','def'][q]
    b(X,Y-4,16,6,c[1]);b(X+2,Y-2,12,14,c[0]);b(X+2,Y-2,10,13,c[1])
    b(X+3,Y,2,11,c[2]);b(X+2,Y+8,12,1,'f')
    for(let i=0;i<6;i++)p(X+3+i*2,Y+12,'x')
   }
   if(kind==2)for(let j=0;j<3;j++){
    let u=X+3+j*5;e(u,Y-2,3,5,'b');e(u,Y-3,2,4,'C')
    for(let z=0;z<3;z++)b(u-1,Y-5+z*2,2,1,'E')
   }
  }
  for(let j=0;j<=16;j++){
   let start=x+10-Math.round(j*.5),w=76-2*(start-x)
   b(start-1,y+4+j,w+2,1,'!')
   for(let i=0;i<w;i++){
    let k=Math.floor(i*9/w),tone=k%2?'uwxy':dye
    let pos=i*9/w-k
    p(start+i,y+4+j,tone[pos<.14?3:pos>.85||j>13?1:2])
   }
  }
  for(let i=0;i<9;i++){
   let X=x+2+i*8,c=i%2?'uvwx':dye
   box(X,y+21,7,3,c[1]);b(X+1,y+24,5,2,c[0]);b(X,y+21,7,1,c[3]);b(X+1,y+23,4,1,c[2])
  }
  wood(x+10,y+2,56,2)
  for(let X of [x+9,x+65]){b(X,y+1,3,4,'a');p(X+1,y+1,'f')}
 }
 stall(0,128,0);stall(80,128,1);stall(160,128,2)
 save("Obst, Stoff und Brot")
 stamp(0,192,cut(4,180,61,54,64))
 stamp(54,192,cut(3,37,96,20,24))
 stamp(54,218,cut(3,50,109,28,20))
 // street lantern
 wood(92,202,5,48);wood(87,201,23,4)
 l(97,216,107,205,'b',2);b(92,243,5,3,'1');box(89,248,11,4,'2')
 b(105,205,1,6,'0');box(101,211,9,13,'B');b(102,212,7,10,'D');b(103,214,3,6,'F')
 for(let Y of [210,222])b(99,Y,13,2,'0')
 b(105,212,1,10,'b');b(102,225,7,1,'!')
 // anvil and log stump
 e(136,246,11,5,'a');wood(127,234,18,12);e(136,234,10,4,'d')
 box(126,232,20,3,'1');b(132,224,10,9,'1')
 poly([[118,219],[149,219],[149,227],[130,227],[118,222]],'!')
 b(125,220,23,5,'2');b(119,219,30,2,'4');b(121,219,15,1,'5');b(132,226,3,5,'3')
 // plank workbench with tongs and tools
 for(let x of [162,213])wood(x,232,5,18)
 wood(159,238,62,5);wood(158,225,64,12);b(158,231,64,1,'b')
 stamp(166,224,'444443/322221/333321/..dc../..dc../..dc../..dc../..dc../..eb..')
 l(182,225,193,234,'0',2);l(181,234,192,225,'1',2);p(186,229,'5')
 box(201,226,14,6,'M');b(203,226,11,1,'P')
 // two townspeople, white bonnet, indigo apron and green cap
 for(let k=0;k<2;k++){
   let sprite=person(3,0,-1).map(row=>[...row].map(c=>(k?
     {H:'h',I:'j',J:'k',K:'l',u:'c',v:'d',w:'e',x:'f'}:
     {H:'N',I:'O',J:'P',K:'Q',u:'m',v:'n',w:'o',x:'p'})[c]||c).join(''))
   let x=192+32*k,y=186
   stamp(x,y,sprite)
   if(k===0){
    stamp(x+9,y+6,'....!0000!.../..0yyyyxxw0../.0yyyxxxxww0./.0yxxwwwwvv0./.0xwccccbbc0./.0xw......v0./.0wv......v0./.0v.......u0.')
    poly([[x+11,y+25],[x+19,y+25],[x+22,y+34],[x+8,y+34]],'!')
    b(x+10,y+26,11,7,'n');b(x+12,y+26,7,7,'w');b(x+13,y+26,3,6,'x')
   }else{
    stamp(x+9,y+5,'......!aa!..../....0jkjih0../..0jkjjiih0../.0jkjjiiihh0./.0hhhgghggg0./0jjjkjjjiihh0')
    stamp(x+15,y+17,'....g/....h/...ij/..ijk/..hhj/..ghi')
   }
 }
 save("Brunnen, Laterne, Werkzeug und Personen")
 return layers
}
function forge(){
 const {p,b,e,l,box,wood,bricks,poly,pick,r,save,layers}=board(248,168,751)
 b(0,0,248,168,'!')
 for(let y=53;y<160;y+=7)for(let x=10;x<238;){
  const w=Math.min(238-x,28+r(38))
  b(x,y,w-1,6,pick('bcccu'));b(x+1,y,w-2,1,'d')
  for(let i=0;i<5;i++)b(x+2+r(w-7),y+1+r(5),2+r(4),1,pick('ddbb'))
  p(x+2,y+2,'a');x+=w
 }
 for(let y=62;y<127;y+=8)for(let x=77+(y%3)*3;x<163;x+=16){
  b(x-1,y-1,16,8,'1');b(x,y,15,7,pick('u2223'));b(x+1,y,13,1,'3')
  b(x+r(7),y+2+r(4),4,1,pick('u34'))
 }
 box(176,87,46,49,'G','c');box(179,89,40,44,'H','U')
 for(let x=177;x<221;x+=3)for(let y of [85,136])l(x,y,x,y+1,pick('vwx'))
 for(let y=92;y<133;y+=6)for(let x of [181,216])e(x,y,1,1,'U')
 for(let [d,c] of [[15,'T'],[13,'G'],[9,'V'],[7,'I'],[3,'U']])poly([[199,111-d],[199+d,111],[199,112+d],[199-d,111]],c)
 bricks(10,9,230,54)
 for(let x of [15,72,162,225])wood(x,10,7,53)
 for(let x of [23,172])wood(x,58,51,5)
 for(let x of [8,228]){bricks(x,53,12,105);wood(x-1,50,6,108)}
 for(let x of [9,140]){bricks(x,151,99,10);wood(x,148,99,5);wood(x+1,158,98,4)}
 for(let x of [101,140])wood(x,143,6,18)
 for(let y of [150,155,160]){b(108,y,32,5,'2');b(108,y,32,1,'5')}
 b(4,4,240,6,'a');wood(8,10,232,6)
 for(let x of [20,75,167,229]){l(x,29,x+(x>120?-13:13),16,'a',5);l(x,29,x+(x>120?-13:13),16,'d',2)}
 save('Dielen, Steine und Teppich')
 bricks(85,8,72,60);bricks(80,51,82,20)
 box(93,39,56,28,'a');e(121,40,28,12,'!');b(94,39,54,24,'a')
 for(let i=-5;i<=5;i++){
  let a=i*.265
  box(118+Math.sin(a)*31,40-Math.cos(a)*15,6,7,pick('2334'))
 }
 wood(80,18,82,6);b(82,24,80,2,'0')
 e(121,61,24,6,'S')
 for(let x=100;x<144;x+=2){
  let h=6+r(18)
  for(let [dy,c] of [[0,'A'],[4,'C'],[7,'E'],[12,'F']]){
   if(h<=dy)continue
   poly([[x-4,63],[x+2,57],[x+r(7)-2,63-h+dy],[x+5,64]],c)
  }
 }
 for(let i=0;i<120;i++)b(98+r(47),60+r(6),2,1,pick('aSADEF'))
 for(let i=0;i<26;i++)p(103+r(34),34+r(17),pick('BDC'))
 box(90,65,62,5,'2');b(90,65,62,1,'w');b(95,65,50,1,'W')
 box(35,21,24,26,'p');e(47,22,12,4,'p')
 for(let x=36;x<59;x+=4)for(let y=22;y<47;y+=6)e(x,y,1,2,pick('qrR'))
 wood(31,46,32,3);b(46,18,2,28,'b');b(34,31,26,2,'b')
 wood(177,28,42,4)
 for(let x of [182,192,202,212]){
  box(x,22,2,11,'d');box(x-3,31,8,2,'w')
  box(x-1,34,4,16,'3');b(x,34,1,17,'5');b(x+1,34,1,16,'4');p(x,51,'1')
 }
 for(let x of [71,166]){
  b(x,17,1,13,'!');box(x-3,29,7,11,'B');b(x-2,30,4,9,'E');b(x,30,1,9,'b')
  for(let y of [28,39])box(x-4,y,9,1,'2')
 }
 save('Esse, Fenster und Schwerter')
 return layers
}
function instructions(name){
 const make={markt:market,schmiede:forge,pflaster:stones}
 if(!Object.hasOwn(make,name))throw Error('Expected markt | schmiede | pflaster')
 const layers=make[name]()
 const height = layers[0][1].length, width = layers[0][1][0].length
 const calls = [
  ['new_sprite', {name:'LOWBORN A03 '+name,width,height,palette:'none'}],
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

if(require.main===module) process.stdout.write(JSON.stringify(instructions(process.argv[2])))
module.exports={instructions}
