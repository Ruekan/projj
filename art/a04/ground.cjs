const {canvas}=require('./base.cjs')
const materials=['hijkl','abcde','0abcu','12345','1u34v','bcvwx','abcdn','abcdw','mnOPQ','ijvwx']
function tile(t,n){
 const {p,b,l,r,pick}=t,s=materials[n-1]
 b(0,0,16,16,s[2])
 if(n===5){
  for(let y=0;y<16;y+=4)for(let x=y%8?-4:0;x<16;x+=8){
   b(x,y,8,4,'u');b(x,y,7,3,pick('3vv3'));b(x+1,y,5,1,pick('w44v'))
   p(x,y+2,'2');p(x+6,y,'u');if(r(3))p(x+r(5),y+1,'3')
  }
 }else if(n===8||n===7){
  for(let x=0;x<16;x+=4){
   b(x,0,2,16,'b');b(x+1,0,1,16,'a');b(x+3,0,1,16,'d')
   for(let y=1;y<16;y+=4){
    b(x+2,y,1+r(2),2,'c')
    if(n===7){l(x,y,x+2,y+2,'h');p(x+2,y,'k');p(x+1,y+1,'j')}
   }
  }
 }else if(n===9){
  for(let i=0;i<18;i++)b(r(16),r(16),1+r(6),1,pick('ONOPP'))
  for(let i=0;i<5;i++)b(r(14),r(16),2,1,pick('PQQ'))
 }else{
  for(let i=0;i<34;i++){
   let x=r(16),y=r(16)
   b(x,y,1+r(3),1+r(2),pick(s.slice(1,4)))
   if(n===4||n===10){p(x,y,s[4]);p(x+1,y+1,s[0])}
   if(n===1&&i%3===0){l(x,y,x-1,y-2,'j');p(x+1,y-1,pick('ki'))}
   if(n===3&&i%7===0){b(x,y,4,1,'1');b(x+1,y-1,2,1,'3')}
  }
 }
}
module.exports=function(t,g,n,v){
 const {p,b,e,l,r,pick,plank,box,ball,stone,poly,edge,dye}=t
 if(g==='terrain')return tile(t,n)
 if(g==='edges'){
  const [a,z]=[[1,2],[1,6],[1,5],[1,7],[1,10],[10,9],[2,3],[2,5]][n-1]
  tile(t,a)
  let u=canvas(16,16,887*z+666);tile(u,z)
  // Centre island and four ports. A boundary depends only on its own bit.
  for(let y=0;y<16;y++)for(let x=0;x<16;x++){
   let X=Math.abs(7.5-x),Y=Math.abs(7.5-y)
   let h=(v&(y<8?1:4))?X:99,w=(v&(x<8?8:2))?Y:99
   let dist=Math.min(Math.hypot(X,Y),h,w)
   if(dist<4.8+(X<7&&Y<7?(r(3)-1)*.52:0)){
    p(x,y,dist>4&&X<7&&Y<7?materials[z-1][1]:u.a[y][x])
   }
  }
 }else if(g==='flora'){
  for(let i=0;i<([8,5,4,4,6,6,8,6,3,6,5,1][n-1]);i++){
   let x=3+r(10),y=8+r(6)
   if(n<=5||n>=10){
    let h=n===5||n===10?7:3
    l(x,y,x+1,y-h,n>=10?'w':'i');l(x,y,x-2,y-2,n>=10?'x':'k')
    if(n===2||n===12){e(x+2,y-4,1,1,'j');b(x-2,y-4,2,2,'k');p(x,y-5,'l')}
    if(n===3||n===4){e(x+1,y-4,1,1,n===3?'Y':'I');p(x+1,y-4,'D')}
    if(n===5||n===10){b(x,y-h,2,3,n===5?'d':'f');p(x,y-h,'y')}
   }else if(n===6){b(x,y,3,2,'2');b(x,y,2,1,'4');p(x,y-1,'5')}
   else if(n===9){b(x,y-2,2,3,'w');e(x,y-3,2,1,'A');p(x,y-4,'W')}
   else {e(x,y,2,1,n===7?'j':'d');p(x-1,y,n===7?'k':'f')}
  }
  if(v)dye('ijklywxfYI324dA',v===1?'hijkwvdwKJ213cH':'jklfyefXQK435eJ')
 }else if(g==='wood'){
  function leaves(x,y,R){
   e(x,y,R,R*.75|0,'g')
   for(let i=0;i<R*3;i++){
    let X=x+r(R*2)-R,Y=y+r(R)-R/2|0
    if(Math.hypot(X-x,(Y-y)*1.5)>R-2)continue
    let c=Y-y+(X-x)*.35<0
    e(X,Y,4,3,c?'i':'h');b(X-3,Y-2,4,2,c?'j':'i')
    if(c&&r(3)===0)b(X-2,Y-2,2,1,'k')
    if(n===3&&i%6===0){e(X,Y,1,1,'I');p(X,Y-1,'K')}
   }
  }
  if(n<=3){
   poly([[21,83],[32,71],[33,40],[39,41],[41,75],[50,83],[38,81],[34,85],[32,80]],'b')
   for(let i=0;i<5;i++){l(33+i,74,34+i,39,i<2?'d':'c');l(33+i,64,15+i,47,i<2?'c':'b');l(35+i,59,54+i,42,'c')}
   for(let [x,y,R] of [[22,41,17],[48,41,17],[36,31,20],[20,25,14],[51,26,13],[36,18,14]])
    leaves(x,n===2?y-2:n===3?y+7:y,n===1?R:n===2?R-2:R-3)
   l(35,71,29,79,'d');l(38,70,43,78,'a')
  }else if(n<=5){for(let x of [12,24,36])leaves(x,n===4&&x===24?18:24,10);if(n===5)for(let x of [12,24,36])leaves(x,15,10)}
  else if(n===6){poly([[4,32],[8,20],[19,10],[33,12],[44,29],[33,36],[14,36]],'2');poly([[7,31],[10,20],[19,10],[32,13],[20,23],[16,33]],'4');poly([[17,33],[21,23],[33,13],[36,27]],'3');l(11,20,20,11,'5');b(28,32,8,2,'i')}
  else if(n===7){plank(13,17,22,17);e(24,16,11,4,'b');e(24,16,10,3,'x');e(24,16,6,2,'d');e(24,16,4,1,'w');l(15,26,8,35,'c',2)}
  else for(let j=0;j<3;j++)for(let i=0;i<4-j;i++){let x=7+i*9+j*4,y=30-j*8;plank(x,y-7,10,8);ball(x,y,5,4,'!cdwx')}
  edge('!');if(v)dye('ghijklabcdwx2345',v===1?'mhiijkabuvxy1234':'abcedfbcdeyf345q')
 }else{
  if(n===7)stone(0,3,16,13,'01234',4)
  else if(n===2)plank(0,6,16,6)
  else if(n===3){plank(5,1,6,15);box(4,1,8,4,'4')}
  else{
   for(let x=1;x<16;x+=n===1?5:10)plank(x,2,4,14)
   for(let y of [5,11])plank(0,y,16,4)
   if(n===4)plank(1,0,6,16)
   if(n>=5){l(2,13,13,3,'b',2);l(2,13,13,3,'e');box(n===5?10:4,7,4,4,'3')}
  }
  if(v){dye('bcde234','suvw123');for(let i=0;i<12;i++){let x=r(16),y=r(16);if(t.a[y][x]!=='.')p(x,y,pick('jiu'))}}
 }
}
