const {canvas}=require('./base.cjs')
const food=['loaf','flat','apple','cheese','meat','fish','soup','oats','carrot','water','beer','milk']
const raw=['grain','flour','dough','salt','log','board','coal','ore','ingot','wool','yarn','cloth','hide','herbs']
const tools=['hammer','pliers','knife','axe','spade','sickle','needle','shoe','nails','lock','pick','key']
const goods=['shirt','boots','cloak','cap','ring','chain','cup','candle','jug','parcel','letter','potion']
const status=['hunger','drop','bolt','heart','weight','coin','clock','sun','moon','pause','fast','crown','bond','wanted','witness','eye','ear','locked','house','loot','private','open','closed','target','delivery','danger']
const skill=['strong','stamina','craft','trade','stealth','speech','labor','baker','smith','courier','xp','degree','book']
function icon(t,k){
 const {e,b,l,p,poly,box,ball,ring,stamp}=t
 const iron='!1235',brass='!ACDE'
 function heart(x,y,c){e(x-2,y,2,2,c);e(x+2,y,2,2,c);poly([[x-4,y],[x+5,y],[x,y+6]],c);p(x-2,y-1,'X')}
 function coin(x,y){e(x,y,3,2,'A');b(x-2,y-1,5,2,'D');b(x-1,y-1,3,1,'E')}
 function bread(x,y){ball(x,y,6,4,'!cdef');for(let i of [-3,0,3])l(x+i,y-2,x+i-1,y,'y')}
 function eye(){poly([[1,8],[7,4],[10,4],[15,8],[9,12],[6,12]],'Y');e(8,8,3,3,'P');e(8,8,1,2,'!');p(7,7,'Y')}
 switch(k){
 case 'loaf':bread(8,8);break
 case 'flat':ball(8,8,6,5,'!dwxy');for(let x of [5,8,10])p(x,x%2?7:9,'d');break
 case 'apple':e(6,9,4,4,'H');e(10,9,3,4,'I');e(6,8,3,3,'J');b(5,6,2,1,'X');l(8,6,9,2,'d');b(5,3,3,2,'k');break
 case 'cheese':poly([[2,8],[10,3],[14,6],[14,12],[2,13]],'C');poly([[2,8],[10,3],[14,6],[12,8]],'E');b(3,8,9,4,'D');e(7,10,1,1,'B');p(10,9,'A');break
 case 'meat':l(3,13,9,7,'Y',2);ball(9,7,5,5,'!HIJK');e(10,6,2,2,'X');p(10,6,'I');break
 case 'fish':poly([[1,5],[6,8],[1,12]],'p');e(9,8,5,3,'P');b(6,9,7,2,'r');p(12,7,'!');b(7,4,3,2,'O');break
 case 'soup':case 'oats':e(8,9,6,4,'d');e(8,7,6,3,'x');e(8,7,5,2,k==='oats'?'y':'B');b(5,7,2,1,k==='oats'?'w':'k');l(10,7,13,2,'5');break
 case 'carrot':poly([[3,14],[7,4],[12,7]],'C');l(8,5,4,12,'D');l(9,6,10,1,'k',2);l(10,6,13,3,'j',2);break
 case 'water':case 'milk':case 'potion':case 'jug':{
  let c={water:'!NOPQ',milk:'!vwxy',potion:'!hijk',jug:'!bcde'}[k]
  if(k==='jug')ring(11,8,3,'d')
  ball(7,9,5,5,c);b(5,2,5,6,c[2]);b(4,2,7,2,c[4]);b(5,7,1,3,c[4]);if(k==='potion')b(5,1,5,2,'e');break}
 case 'beer':ring(11,9,3,'e');box(2,4,9,10,'d');b(4,6,2,7,'f');e(6,4,4,2,'Y');b(3,11,7,1,'4');break
 case 'grain':for(let x of [4,8,12]){l(8,14,x,3,'d');for(let y of [3,5,7])l(x-1,y,x+1,y+1,'f')}b(5,10,6,1,'H');break
 case 'flour':ball(8,10,5,4,'!vwxy');b(6,3,5,4,'x');b(5,5,6,1,'d');b(7,9,3,2,'Y');break
 case 'dough':e(8,9,6,4,'x');e(7,8,5,3,'y');l(5,9,8,6,'w');break
 case 'salt':case 'coal':case 'ore':for(let [x,y] of [[5,10],[11,10],[8,6]])ball(x,y,3,3,k==='salt'?'!45rY':k==='coal'?'!0012':'!123w');break
 case 'log':for(let [x,y] of [[5,11],[9,11],[6,7]]){l(x-1,y-1,x+3,y-5,'c',3);e(x,y,2,2,'w');p(x,y,'c')}break
 case 'board':for(let i of [0,4]){l(2+i,10,9+i,3,'c',3);l(2+i,10,9+i,3,'e')}break
 case 'ingot':poly([[1,9],[7,4],[13,4],[14,9],[8,12],[2,12]],'3');poly([[2,8],[7,4],[13,4],[8,9]],'5');b(3,9,5,2,'4');break
 case 'wool':for(let [x,y] of [[5,9],[9,10],[11,7],[7,6]])e(x,y,3,3,'y');b(4,6,4,1,'Y');break
 case 'yarn':box(3,2,10,12,'d');for(let i=4;i<12;i+=2)l(4,i,11,i-1,'K',2);b(2,1,12,2,'x');b(2,12,12,2,'x');break
 case 'cloth':box(2,6,12,7,'O');b(3,7,10,1,'Q');box(3,3,10,5,'I');b(5,4,2,8,'x');break
 case 'hide':stamp(3,2,'dd.....dd/.edddddde./.eddddcc../.edddccc../.edddccc../..dddcc.../..dddcc.../.ddddccc../dddccccc../d..cc..cc.');break
 case 'herbs':for(let x of [4,8,12]){l(7,14,x,3,'k');e(x,5,2,3,'j');p(x,3,'l')}b(6,10,4,1,'e');break
 case 'hammer':case 'axe':case 'craft':l(3,12,10,4,'d',2);l(3,12,10,4,'x');l(6,2,12,7,'3',3);l(6,2,12,7,'5')
  if(k==='axe')poly([[6,2],[9,5],[6,10],[2,6]],'4')
  if(k==='craft')l(2,4,12,13,'x',2);break
 case 'pliers':for(let s of [-1,1]){l(8+s*4,13,8-s*3,5,'4',2);l(8-s*3,5,8-s,2,'5')}p(8,8,'e');break
 case 'knife':case 'needle':case 'pick':l(2,13,13,2,'5');if(k==='knife'){l(6,10,12,4,'4',2);l(2,12,6,8,'d',2)}if(k==='needle')ring(4,11,2,'5');if(k==='pick'){b(10,2,4,2,'4');b(2,10,3,4,'d')}break
 case 'spade':case 'labor':l(4,11,12,3,'d',2);ball(5,10,4,4,iron);if(k==='labor')b(2,4,7,2,'f');break
 case 'sickle':ring(8,6,5,'5');b(1,1,7,9,'.');l(3,13,9,9,'d',2);break
 case 'shoe':ring(8,8,5,'4');ring(8,8,4,'3');b(5,10,7,5,'.');p(4,6,'Y');p(12,6,'Y');break
 case 'nails':for(let x of [3,8,12]){l(x,x%3+3,x-1,13,'4');b(x-2,x%3+3,4,2,'5')}break
 case 'lock':case 'locked':case 'private':ring(k==='private'?6:8,6,4,'5');box(3,6,11,8,k==='lock'?'4':k==='locked'?'d':'I');b(7,8,2,4,'!');break
 case 'key':ring(5,6,3,'E');l(7,8,12,13,'f',2);l(10,10,12,8,'x');break
 case 'shirt':case 'cloak':poly([[2,6],[6,3],[11,3],[14,6],[12,8],[11,7],[11,14],[5,14],[5,7],[3,9]],'x');b(7,3,3,3,'c');if(k==='cloak'){poly([[8,3],[14,14],[2,14]],'O');e(8,5,4,3,'P')}break
 case 'boots':for(let x of [3,9]){b(x,4,4,9,'c');b(x,3,4,2,'e');b(x,10,6,3,'d');b(x,12,6,1,'b')}break
 case 'cap':e(8,7,5,4,'H');e(7,6,4,3,'I');b(2,9,12,2,'e');break
 case 'ring':case 'chain':ring(8,8,5,'f');if(k==='chain'){b(5,2,7,3,'.');e(8,12,2,2,'P')}else{e(8,4,2,2,'J');p(7,3,'Y')}break
 case 'cup':e(8,6,5,4,'4');b(7,8,2,5,'5');b(4,12,8,2,'4');e(8,4,5,2,'5');e(8,4,3,1,'2');break
 case 'candle':box(5,6,6,8,'y');e(8,4,2,3,'D');b(8,4,1,2,'F');break
 case 'parcel':case 'delivery':box(2,4,12,10,'d');b(7,5,2,8,'x');b(3,7,10,1,'x');if(k==='delivery')b(1,2,7,2,'f');break
 case 'letter':box(1,4,14,9,'y');l(2,5,8,9,'w');l(13,5,8,9,'w');e(8,9,2,2,'I');break
 case 'hunger':b(4,4,1,10,'5');b(3,5,4,2,'4');for(let x of [2,4,6])b(x,2,1,4,'5');b(11,2,1,12,'y');b(10,2,2,6,'5');break
 case 'drop':case 'stamina':e(8,10,5,4,k==='drop'?'P':'j');poly([[4,9],[8,1],[13,10]],k==='drop'?'Q':'k');b(5,9,2,2,'Y');break
 case 'bolt':poly([[9,1],[3,9],[7,9],[5,15],[14,6],[9,6],[12,1]],'E');break
 case 'heart':heart(8,7,'I');b(7,5,2,6,'Y');b(5,7,6,2,'Y');break
 case 'weight':ring(8,4,2,'5');poly([[2,14],[4,6],[12,6],[14,14]],'3');b(6,7,2,5,'5');break
 case 'coin':ball(8,8,6,6,'!ATVU');ring(8,8,4,'f');b(7,6,2,5,'W');break
 case 'clock':ball(8,8,6,6,'!cwxy');l(8,8,8,4,'b');l(8,8,11,10,'b');break
 case 'sun':for(let i=0;i<8;i++)l(8,8,8+6*Math.cos(i*.785),8+6*Math.sin(i*.785),'D');e(8,8,4,4,'C');e(8,8,3,3,'E');break
 case 'moon':e(8,8,6,6,'r');e(10,6,5,5,'.');p(12,4,'Y');break
 case 'pause':for(let x of [3,10])b(x,3,3,11,'y');break
 case 'fast':for(let x of [2,8])poly([[x,3],[x+6,8],[x,14]],'E');break
 case 'crown':poly([[2,4],[6,8],[8,2],[11,8],[14,4],[12,12],[4,12]],'f');b(5,10,7,1,'E');p(8,7,'I');break
 case 'bond':heart(6,6,'H');heart(10,8,'J');break
 case 'wanted':box(3,2,10,12,'x');e(8,6,2,2,'b');b(5,9,6,3,'c');l(2,12,12,3,'I');break
 case 'witness':eye();b(7,1,2,3,'K');b(7,6,2,4,'H');break
 case 'eye':eye();break
 case 'ear':ring(8,6,5,'W');ring(8,6,3,'V');b(1,7,6,6,'.');l(12,8,7,14,'W',2);break
 case 'house':case 'open':case 'closed':case 'stealth':
  box(3,7,10,7,'w');poly([[1,8],[8,2],[15,8]],'p');b(6,9,4,5,k==='open'?'E':'b')
  if(k==='closed')l(2,12,13,3,'I',2)
  if(k==='stealth'){b(3,6,10,8,'m');b(5,8,2,1,'y');b(9,8,2,1,'y')}
  break
 case 'loot':coin(6,10);coin(10,8);l(3,3,12,12,'I',2);break
 case 'target':for(let r of [2,5])ring(8,8,r,'Y');e(8,8,1,1,'J');break
 case 'danger':poly([[1,14],[8,1],[15,14]],'J');b(7,6,2,4,'Y');b(7,11,2,2,'Y');break
 case 'strong':poly([[2,13],[3,6],[5,3],[8,4],[8,6],[6,6],[6,10],[11,7],[14,9],[13,13]],'V');b(4,6,1,5,'W');break
 case 'trade':for(let x of [4,11]){coin(x,10);l(x,5,x,10,'x')}l(2,5,13,5,'e');b(7,3,2,11,'d');break
 case 'speech':box(2,3,12,9,'y');l(5,11,4,13,'x',2);for(let x of [5,8,11])p(x,7,'b');break
 case 'baker':bread(8,10);for(let x of [5,8,11])e(x,5,2,2,'Y');break
 case 'smith':poly([[1,5],[14,5],[14,9],[10,9],[10,12],[6,12],[6,9]],'4');b(4,12,8,2,'3');b(2,5,11,1,'5');break
 case 'courier':box(6,5,9,8,'x');for(let y of [5,8,11])b(1,y,6,1,'f');l(7,6,11,9,'c');break
 case 'xp':poly([[8,1],[10,6],[15,6],[11,9],[13,14],[8,11],[3,14],[5,9],[1,6],[6,6]],'E');break
 case 'degree':b(5,8,6,6,'I');ball(8,6,5,5,brass);p(8,6,'Y');break
 case 'book':box(2,2,12,12,'H');b(4,3,1,10,'f');b(6,4,6,4,'x');b(3,12,9,1,'y');break
 default:throw Error(k)
 }
 t.edge('!')
}
function widget(t,n,v){
 let {b,p,l,e,box,poly,ring}=t,c=['w','f','Q','3'][v],s=['n','O','b','1'][v]
 if(n<=4||n===9||n===13){
  let x=n===9?6:1,y=[0,1,4,6,5,0,0,0,0,2,0,0,0,2][n]
  if(v===2)y++
  box(x,y,32-2*x,24-2*y,c);box(x+2,y+2,28-2*x,20-2*y,n===13?'.':s)
  if(n===4)b(x,21-y,30,3,s)
  if(n===1||n===13)for(let X of [x+2,29-x])for(let Y of [y+2,21-y])e(X,Y,1,1,c)
  if(n===2)poly([[4,19],[8,23],[12,19]],c)
 }else switch(n){
 case 5:b(1,11,30,2,s);b(5,11,22,1,c);e(16,12,2,2,c);break
 case 6:box(13,1,6,22,s);box(12,4+v,8,9,c);break
 case 7:l(8,11,13,16,c,3);l(13,16,22,6,c,3);break
 case 8:box(2,10,28,5,s);e(16,12,5,5,c);b(16,9,1,6,s);break
 case 10:box(1,8,30,8,s);b(3,10,17,4,c);break
 case 11:poly([[10,4],[23,12],[10,21],[14,12]],c);break
 case 12:poly([[8,2],[23,13],[16,13],[20,20],[17,22],[13,15],[8,19]],c);break
 case 14:poly([[5,5],[26,5],[10,19]],c);break
 case 15:e(16,9,6,6,c);poly([[10,10],[22,10],[16,22]],c);e(16,9,3,3,s);break
 case 16:for(let i=0;i<8;i++){let x=16+8*Math.cos(i*.785),y=12+8*Math.sin(i*.785);e(x,y,2,2,i===0?s:c)}break
 }
 t.edge('!')
}
function word(t,x,y){
 const glyphs={L:[16,16,16,16,16,16,31],O:[14,17,17,17,17,17,14],W:[17,17,17,17,21,21,10],B:[30,17,17,30,17,17,30],R:[30,17,17,30,20,18,17],N:[17,25,25,21,19,19,17]}
 for(let [i,c] of [...'LOWBORN'].entries())for(let j=0;j<7;j++)for(let k=0;k<5;k++)if(glyphs[c][j]&(16>>k)){
  let X=x+18*i+3*k,Y=y+3*j
  t.b(X+1,Y+2,3,3,'a');t.b(X,Y,3,3,j<3?'y':'x');t.b(X,Y,3,1,j<3?'Y':'y')
 }
}
function screen(t,n){
 let {p,b,e,plank,box,l,poly,ring,r,pick}=t
 if(n===1){word(t,10,4);t.edge('!')}
 if(n===2){
  for(let y=0;y<168;y++)b(0,y,248,1,'mnopvwxxuvwuvsonm'[Math.floor(y/10)])
  e(169,79,22,22,'W');e(169,79,19,19,'X')
  for(let i=0;i<65;i++)b(r(248),40+r(48),r(26),1,pick('wyv'))
  for(let i=0;i<4;i++)for(let x=0;x<248;x++){
   let y=96+10*i+Math.sin(x*.05+i)*7+r(3)
   b(x,y,1,168-y,'vpom'[i])
  }
  for(let i=0;i<22;i++){
   let x=r(240),y=96+r(21),w=6+r(9),h=i===5?50:r(18)+5
   b(x,y,w,40,'n');poly([[x-2,y],[x+w/2,y-h],[x+w+2,y]],'m')
   for(let j=0;j<3;j++)b(x+1+r(w-2),y+r(13),1,3,pick('edCD'))
  }
  poly([[101,168],[146,123],[155,123],[222,168]],'u')
  for(let i=0;i<90;i++)b(140+r(32)-r(12),125+r(43),2+r(7),1,pick('vwx3'))
  for(let i=0;i<16;i++){let x=i<8?r(60):190+r(58);poly([[x-24,168],[x,50+r(89)],[x+24,168]],'m')}
  let player=require('./cast.cjs').character(canvas(32,40),1,0,2)
  t.stamp(94,117,player.rows());word(t,63,18)
 }
 if(n===3||n===4){b(0,0,t.w,t.h,'x');for(let i=0;i<t.w*t.h/12;i++)b(r(t.w),r(t.h),r(4),1,pick('wyx'))}
 if(n===3){
  for(let i=0;i<60;i++)e(r(160),r(112),2,3,'w')
  for(let i=0;i<112;i++)b(90+Math.sin(i/15)*18,i,6,1,'P')
  for(let x=0;x<160;x++)b(x,58+Math.sin(x/17)*10,1,3,'y')
  for(let i=0;i<16;i++){let x=25+r(53),y=19+r(69);box(x,y,7,6,'w','d')}
  box(132,10,18,18,'x','e');ring(141,19,6,'d');l(141,11,141,26,'c');l(134,19,148,19,'c')
 }
 if(n===5){for(let i=0;i<5;i++)box(i,i,48-2*i,48-2*i,'.','!cfxb'[i]);for(let x of [4,43])for(let y of [4,43])t.ball(x,y,3,3)}
 if(n===6){t.ball(24,24,22,22,'!bcwx');ring(24,24,18,'c');for(let i=0;i<12;i++)e(24+15*Math.cos(i*Math.PI/6),24+15*Math.sin(i*Math.PI/6),1,1,'b');e(24,24,2,2,'e')}
}
module.exports=function(t,g,n,v){
 if(g==='widgets')widget(t,n,v)
 else if(g==='screen')screen(t,n)
 else icon(t,{food,raw,tools,goods,status,skill}[g][n-1])
}
