const {canvas}=require('./base.cjs')
function arch(t,x,y,w,h,top,c){
 const m=w/2|0
 t.e(x+m,y+top,m,top,c);t.b(x,y+top,w+1,h-top,c)
}
function roof(t,x,y,w,h,pitch=0,ramp='mnoqp'){
 let {b,p,r,pick}=t
 for(let j=0;j<h;j+=4){
  const inset=Math.floor((h-j)*pitch)
  for(let i=inset;i<w-inset;){
   const W=Math.min(w-inset-i,i===inset&&j%8?4:8)
   b(x+i,y+j,W,4,ramp[0]);b(x+i,y+j,W-1,3,pick(ramp.slice(1,3)))
   b(x+i,y+j+2,W-2,1,ramp[4]);if(r(3)===0)p(x+i+1,y+j+2,ramp[3])
   i+=W
  }
 }
}
function window(t,x,y,n,v){
 let {b,p,l,box,plank}=t
 const s=['mnopo','ACDEW','bcdef'][v]
 if(n===6){plank(x+1,y+1,14,22);for(let Y of [5,17])box(x+1,y+Y,14,3,'2');l(x+2,y+16,x+12,y+7,'d',2);b(x+7,y+2,1,19,s[1]);for(let Y of [4,10,14,19])b(x+7,y+Y,1,2,s[3]);return}
 let top=n===5?9:2
 arch(t,x+1,y+top,13,22-top,n===3?6:3,'!')
 arch(t,x+2,y+top+1,11,21-top,n===3?6:3,'d')
 arch(t,x+3,y+top+2,9,20-top,n===3?5:2,s[1])
 for(let X=4;X<=11;X++)for(let Y=top+5;Y<20;Y++)p(x+X,y+Y,s[X===4?4:(X+Y)%4?2:3])
 for(let i=0;i<4;i++){
  if(n===1){for(let j=0;j<4;j++)t.e(x+4+i*2,y+7+j*4,1,1,s[0])}
  else if(n===4)b(x+4+i*2,y+5,1,15,'1')
 }
 b(x+7,y+top+2,1,19-top,'b');b(x+3,y+12,10,1,'b')
 plank(x,y+20,16,4)
}
function wall(t,n){
 const {p,b,e,plank,stone,box,l}=t
 if(n<=8){
  stone(0,n===2?6:0,16,n===2?10:16,'01234',4)
  if(n===2)stone(3,0,10,8)
  if(n===3){plank(0,8,16,5);plank(0,12,16,4)}
  if(n===4||n===5){b(n===4?9:3,0,4,16,'1');b(n===4?8:7,0,1,16,'5')}
  if(n===6||n===7)plank(0,n===6?11:0,16,5,'!1234')
  if(n===8){b(7,2,2,12,'!');b(5,6,6,2,'!');b(9,8,1,6,'4')}
 }else if(n===9){
  stone(0,0,16,16);arch(t,2,3,12,13,7,'!');arch(t,3,5,10,11,6,'.')
 }else if(n===10){
  for(let x=1;x<16;x+=4){b(x,0,2,14,'1');b(x,0,1,13,'4');p(x,14,'2')}
  for(let y of [2,8])box(0,y,16,3,'3')
 }else if(n===11){t.wheel(8,8,7);l(8,8,13,3,'5');e(13,3,1,1,'e')}
 else{for(let x=0;x<16;x+=4)plank(x,0,5,16);for(let y of [2,11])box(0,y,16,3,'3')}
}
function facade(t,n){
 const {b,l,plank,stone,p,r,poly}=t
 if(n===1||n===2)stone(0,n===1?6:0,16,n===1?10:16,'1u345')
 else if(n===3){b(0,0,16,16,'w');for(let i=0;i<12;i++)b(r(16),r(16),2,1,t.pick('vx'))}
 else if(n===4){for(let x=0;x<16;x+=4)plank(x,0,5,16)}
 else if(n===5)plank(5,0,6,16)
 else if(n===6)plank(0,6,16,6)
 else if(n===7||n===8){
  for(let i of n===7?[0]:[0,1])for(let j=-2;j<=2;j++)l(i?0:15,j,i?15:0,15+j,'!edb!'[j+2])
 }else if(n===9){poly([[0,15],[8,2],[16,15]],'x');l(0,14,7,1,'c',2);l(7,1,14,14,'c',2);plank(6,5,4,11)}
 else if(n===10){plank(1,3,14,11);plank(0,1,16,5);b(5,6,6,6,'n');b(7,6,1,6,'e')}
 else if(n===11){l(2,1,12,12,'c',3);plank(1,0,5,16);plank(0,0,16,5)}
 else if(n===12){plank(0,4,16,6);plank(1,9,5,5);plank(10,9,5,5)}
 else{for(let i=0;i<3;i++)plank(2-i,3+i*4,12+i*2,5,'!1234')}
}
function door(t,n,f){
 const {p,b,l,box,plank,e}=t
 let curve=[0,5,3,1,8,1,10][n]
 arch(t,0,0,22,40,curve,'!');arch(t,1,1,20,39,curve,'b');arch(t,2,2,18,38,curve,'!')
 const m=[19,10,2][f],strap=n===4?'3':'b'
 for(let x=2;x<2+m;x++){
  const y=3+Math.round(curve*(1-Math.sqrt(Math.max(0,1-((x-2)*2/m-1)**2))))
  b(x,y,1,39-y,('cddbc'[Math.floor(5*(x-2)*5/m)%5]))
  if(x%4===0)b(x,y+4,1,4,'e')
 }
 if(f<2){
  if(n===2||n===4){box(3,11,m-2,10,n===4?'!':'D');for(let x=5;x<m;x+=3)b(x,11,1,10,strap)}
  for(let y of [9,31]){box(2,y,m,3,strap);p(3,y+1,'5');p(m,y+1,'4')}
  if(n===5)l(3,30,m,12,'e',2)
  if(n===6){b(2+(m>>1),12,2,14,'e');b(4,17,m-4,2,'e')}
  e(m-1,24,2,2,'!');e(m-1,24,1,1,'f');p(m-1,23,'Y')
 }
 b(0,39,24,1,'3');p(23,38,'4')
 if(n===3)t.dye('cde','uvw')
 if(n===4)t.dye('cde','123')
}
function landmark(t,n){
 let {p,b,e,l,plank,stone,poly,box,edge}=t
 switch(n){
 case 1:case 2:case 6:case 10:{
  let h=n===6?54:n===1?34:27
  if(n!==10){stone(14,h,36,77-h);arch(t,21,h+6,21,30,10,'!')
   if(n===2){b(30,34,3,10,'c');e(31,49,6,9,'d');e(31,49,4,7,'f');plank(21,54,21,5);e(31,60,2,2,'y')}
   if(n===1){for(let R of [11,9,7])t.ring(31,55,R,R===9?'f':'d');l(31,55,31,48,'5');l(31,55,37,57,'5')}
   if(n===6)window(t,24,52,3,1)
  }
  roof(t,3,8,58,h,27/h,n===1?'aSTVU':'mnoqp');plank(2,h+6,60,6)
  if(n===6){b(31,1,2,11,'f');b(28,4,8,2,'f')}
  if(n===10)for(let x=6;x<60;x+=8)plank(x,39,6,11)
  break}
 case 3:poly([[8,76],[19,15],[44,15],[56,76]],'w');for(let x of [18,43])plank(x,18,5,58)
  roof(t,9,4,46,22,.95);plank(9,24,46,5);window(t,25,40,2,0);break
 case 4:for(let i=0;i<4;i++){
  let rot=(x,y)=>[[x,y],[-y,x],[-x,-y],[y,-x]][i].map((k,j)=>k+(j?40:32))
  for(let a=0;a<10;a++){let [x,y]=rot(a,7),[X,Y]=rot(a,29);l(x,y,X,Y,a%4?'w':'b')}
  for(let a of [7,14,21,29])l(...rot(0,a),...rot(10,a),'c')
  l(...rot(0,0),...rot(0,30),'d',2)
 }t.ball(32,40,6,6);break
 case 5:stone(20,16,24,60);stone(15,9,34,10);plank(14,6,36,5,'!1234');break
 case 7:roof(t,2,32,60,24,.25,'GHIJK');for(let x of [6,53])plank(x,56,5,16);plank(1,56,62,5);break
 case 8:poly([[16,15],[49,15],[49,54],[32,71],[16,54]],'H');b(20,16,25,36,'I');poly([[20,52],[45,52],[32,64]],'I');b(30,23,4,29,'f');b(23,32,18,4,'f');plank(8,9,48,6);break
 case 9:for(let x=6;x<60;x+=8)plank(x,9,4,62,'!1234');for(let y of [8,36,64])plank(3,y,58,6,'!1234')
 }
 edge('!')
}

function sign(t,n){
 const {p,b,e,plank,box,l,poly,ball,ring,edge}=t
 if(n===1){plank(1,1,6,22);plank(1,2,22,5);l(6,15,14,7,'d',2);for(let x of [10,20])b(x,7,1,5,'2');return}
 if(n===2){plank(1,5,22,14);box(3,7,18,10,'d');return}
 box(1,2,22,20,'d');box(3,4,18,16,'a','x')
 switch(n){
 case 3:case 17:box(13,10,6,6,'a','f');b(7,9,8,8,'d');for(let x of [8,11,14])b(x,9,1,8,'f');e(10,9,4,2,'Y');if(n===17){b(2,2,20,2,'l');b(2,20,20,2,'l')}break
 case 4:ball(12,12,7,4,'!cdef');for(let x of [9,12,15])l(x,9,x-1,12,'x');break
 case 5:poly([[5,9],[18,9],[18,12],[14,12],[14,15],[10,15],[10,13]],'x');b(6,9,12,1,'X');b(8,15,9,2,'y');break
 case 6:b(6,13,13,3,'f');b(9,10,7,4,'d');l(12,12,16,7,'Y',2);break
 case 7:for(let x of [9,15]){ring(x,15,2,'f');l(x,13,24-x,7,'5')}break
 case 8:b(11,7,2,10,'f');b(6,9,13,1,'y');for(let x of [7,17]){l(x,9,x-2,14,'x');l(x,9,x+2,14,'x');b(x-2,14,5,2,'E')}break
 case 9:b(12,7,1,12,'x');for(let y of [8,11,14])for(let s of [-1,1])l(12,y+1,12+s*3,y-2,'f',2);break
 case 10:e(12,14,5,4,'x');b(10,7,5,4,'w');b(9,9,7,1,'f');break
 case 11:for(let i=0;i<8;i++){let x=i%3*3+6,y=15-(i/3|0)*3;b(x,y,5,3,'C');b(x,y,4,1,'E')}break
 case 12:b(11,6,3,12,'y');b(7,9,11,3,'y');break
 case 13:poly([[7,7],[17,7],[17,14],[12,18],[7,14]],'I');b(11,7,2,10,'f');b(7,10,10,2,'f');break
 case 14:for(let x of [7,10,13,16])b(x,7,1,11,'5');b(6,9,13,2,'4');b(6,15,13,2,'4');break
 case 15:ring(9,10,3,'E');l(11,12,16,17,'f',2);l(15,15,17,13,'x');break
 case 16:b(6,9,2,9,'e');b(8,12,10,4,'f');b(16,12,2,6,'e');b(8,10,4,2,'Y')
 }
}
function street(t,n){
 const {p,b,l,e,stone,plank,box,wheel,ball,poly,edge,stamp}=t
 const post=(x,y=9)=>plank(x,y,5,40)
 switch(n){
 case 1:
  post(9);post(34);stone(7,36,33,12);e(23,37,17,5,'4');e(23,37,14,4,'1');e(23,38,12,3,'N');b(16,37,6,1,'P')
  plank(9,21,30,4);b(21,22,1,12,'x');plank(18,30,9,7);roof(t,2,3,44,16,.55);plank(2,18,44,4);break
 case 2:case 12:plank(5,32,38,14);for(let x of [6,36])plank(x,33,6,17)
  if(n===2){box(5,27,38,10,'N','b');b(9,30,17,1,'P')}else plank(2,28,44,8);break
 case 3:for(let x of [9,33])plank(x,33,6,16);plank(6,31,36,8);plank(6,22,36,7);break
 case 4:post(14);plank(11,8,26,5);b(30,13,1,6,'1');box(25,18,11,15,'C');b(27,20,6,11,'E');b(30,19,1,13,'b');for(let y of [17,32])plank(24,y,13,4,'!1234');break
 case 5:post(9);post(33);plank(5,13,37,22);roof(t,2,6,43,9,.4)
  for(let x of [9,19,27]){box(x,16+x%3,10,13,'y');for(let i=0;i<3;i++)b(x+2,21+2*i,4,1,'w')}break
 case 6:for(let y of [22,28,34])plank(4,y,31,7);l(30,36,45,41,'d',3);wheel(17,41,9);break
 case 7:plank(14,26,20,21);e(24,26,10,3,'b');e(24,26,8,2,'d');for(let y of [29,41])plank(13,y,22,5,'!1234');for(let x of [17,23,29])b(x,34,1,7,'b');break
 case 8:plank(10,24,28,24);l(12,26,31,44,'e',2);l(34,26,14,44,'e',2);for(let y of [24,42])plank(10,y,28,6);break
 case 9:ball(23,32,11,12,'!cvwx');b(20,19,8,5,'w');b(20,22,8,2,'b');for(let y of [36,40,44])plank(10, y,27,5);break
 case 10:post(21);ball(23,8,4,4);l(24,12,4,47,'w');break
 case 11:for(let i=0;i<7;i++){let x=2+i*6;b(x,17,6,14,i%2?'w':'I');b(x,16,6,2,i%2?'y':'K');e(x+3,31,3,3,i%2?'x':'H')}break
 case 13:for(let i=0;i<9;i++)ball(7+i*4,32+i%2*4,4,4,['!HIJK','!ijkl','!BCDE'][i%3]);plank(3,38,42,7);break
 case 14:post(21);for(let y of [14,25]){plank(8,y,32,8);let x=y===14?39:8;poly([[x,y],[x+(x===8?-6:6),y+4],[x,y+8]],'d')}break
 case 15:post(7);post(36);plank(4,19,40,17);b(5,27,38,1,'!');for(let x of [12,24,36])e(x,27,x===24?5:3,x===24?5:3,'!');break
 case 16:l(1,14,24,17,'c');l(24,17,46,14,'c');for(let x of [5,17,31]){b(x,16,10,x===17?16:12,x===17?'P':'y');b(x+2,15,2,4,'e');b(x+5,18,2,9,x===17?'O':'x')}
 }
 edge('!')
}
module.exports=function(t,g,n,v,f){
 let {b,p,l,e,r,pick,mirror,dye,plank,stone,poly}=t
 if(g==='wall'){
  wall(t,n)
  if(v){dye('1234','suv4');for(let y=0;y<16;y++){let x=(n+y*3)%16;if(t.a[y][x]!=='.')p(x,y,pick('ijk'))}}
 }else if(g==='facade'){
  facade(t,n);if(v)dye('bcdevwx12345',v===1?'asuvcuv01234':'cdefwxy2345Y')
 }else if(g==='roof'){
  if(n<=3)roof(t,0,0,16,16,0,['aSTVU','mnoqp','bcdef'][n-1])
  if(n===4){plank(0,4,16,8,'!nopq');b(0,6,16,1,'q')}
  if(n===5){for(let i=0;i<5;i++)l(0,i,12,15+i,'!onp!'[i])}
  if(n===6){roof(t,0,0,16,8);plank(0,7,16,6)}
  if(n===7){plank(2,6,12,10);roof(t,0,0,16,8,.75);b(6,9,4,6,'D')}
  if(n===8)stone(3,0,10,16)
  if(n===9){stone(1,4,14,8);plank(0,2,16,5,'!1234')}
  if(v){dye('nopqSTUVcdef234',v===1?'mnopaSTUbcdw123':'gsuvbcdwuvwxuvw');for(let i=0;i<v*7;i++){let x=r(16),y=r(16);if(t.a[y][x]!=='.')p(x,y,pick('ijv'))}}
 }else if(g==='doors'){door(t,n,f);if(v)mirror()}
 else if(g==='windows')window(t,0,0,n,v)
 else if(g==='wear'){
  if(n===1){let x=6;for(let y=0;y<15;y++){x+=r(3)-1;p(x,y,'c');if(y===7)l(x,y,13,4,'u')}}
  if(n===2){b(2,5,10,5,'1');b(3,6,8,3,'s');b(7,10,7,2,'3')}
  if([3,4,6].includes(n)){for(let i=0;i<30;i++)e(4+r(8),n===3?4+r(10):n===4?r(12):7+r(4),1+r(2),1,pick(['!01','v3p','1su'][[3,4,6].indexOf(n)]))}
  if(n===5){for(let i=0;i<14;i++){let x=6+r(5);b(x,i,2,2,pick('ijk'));p(x-1,i,'h')}}
  if(n===7){plank(1,4,12,6);plank(5,9,10,5)}
  if(v)mirror()
 }else if(g==='landmark')landmark(t,n)
 else if(g==='sign')sign(t,n)
 else if(g==='street'){street(t,n);if(v)dye('abcdeHIJKwx1234','0suvwNOPQxy2345')}
}
