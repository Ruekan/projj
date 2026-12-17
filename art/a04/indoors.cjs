function room(t,n){
 const {p,b,l,plank,stone,r,pick}=t
 if(n<=8)b(0,0,16,16,n===2?'v':n===6?'x':'b')
 if(n===1)for(let y=0;y<16;y+=4)plank(-1,y,18,5)
 if(n===2||n===6)for(let i=0;i<30;i++)b(r(16),r(16),2,1,pick(n===2?'uv3':'wwy'))
 if(n===3)stone(0,0,16,16,'12345',8)
 if(n===4)for(let x of [0,8])for(let y of [0,8]){t.box(x,y,8,8,(x+y)===8?'O':'w','1');t.e(x+4,y+4,2,2,(x+y)===8?'P':'x')}
 if(n===5)for(let i=0;i<60;i++){let x=r(16),y=r(16);l(x,y,x+2,y+(r(2)?1:-1),pick('dewxf'))}
 if(n===7||n===9){for(let x=0;x<16;x+=5)plank(x,0,6,16);plank(0,n===7?11:0,16,5)}
 if(n===8){b(0,0,16,16,'w');l(0,14,14,0,'c',3);plank(0,0,5,16);plank(0,11,16,5)}
 if(n===10)plank(0,10,16,6)
 if(n===11)for(let y=0;y<16;y+=4)plank(0,y,16,5,'!uvwx')
 if(n===12){for(let x of [1,10])plank(x,4,5,12);plank(0,3,16,5)}
 if(n===13){stone(0,6,16,10);plank(0,4,16,5)}
}
function chest(t,n,f){
 const {b,plank,box,p}=t
 let x=n===1?1:n===2?5:3,W=24-x*2,h=n===1?10:7
 if(n===3){
  for(let X of [3,17])plank(X,12,4,7)
  plank(2,2,20,13);box(4,4+f*3,16,7,'b')
  for(let i=0;i<6;i++)b(6+i*2,5+f*3+i%3,2,1,'E')
  plank(3,8+f*3,18,5);b(11,10+f*3,3,2,'x');return
 }
 let y=19-h
 box(x,y,W,h,'c');box(x,y-2,W,5,'a')
 if(f)for(let X=x+3;X<x+W-4;X+=3)b(X,y,3,1,n===2?'D':'v')
 plank(x,y-2-f*3,W,6+f)
 for(let X of [x+2,x+W-4]){b(X,y-1-f*3,2,4+f,'3');b(X,y+3,2,h-4,'2');p(X,y+4,'5')}
 box(10,y+2,4,5,'f');p(11,y+4,'!')
}
function object(t,g,n){
 const {p,b,e,plank,stone,poly,l,box,ball,wheel,stamp,edge,r,pick}=t
 const H=t.h-3
 function table(x,y,w,h){
  for(let X of [x+2,x+w-7])plank(X,y+3,5,h-3)
  plank(x,y,w,8);b(x+1,y+4,w-2,1,'b')
 }
 function tub(x,y,w,h){
  plank(x,y,w,h)
  for(let X=x+4;X<x+w-2;X+=4)b(X,y+2,1,h-3,'b')
  for(let Y of [y+3,y+h-5])plank(x-1,Y,w+2,4,'!1234')
  e(x+w/2,y,w/2,4,'b');e(x+w/2,y,w/2-2,3,'N');b(x+4,y,6,1,'P')
 }
 function barrel(x,y){plank(x,y,19,21);for(let Y of [y+3,y+14])plank(x-1,Y,21,5,'!1234');e(x+9,y,9,3,'c');e(x+9,y,7,2,'d')}
 function bag(x,y,s='!cvwx'){
  ball(x,y,8,10,s);box(x-3,y-11,7,4,s[3]);b(x-3,y-8,7,2,s[1]);b(x-6,y+5,9,1,s[2])
 }
 function stove(x,y,w,h){
  stone(x,y,w,h);e(x+w/2,y+11,w/2-5,8,'!');b(x+5,y+11,w-9,6,'a')
  for(let i=0;i<20;i++)b(x+7+r(w-14),y+14+r(4),2,1,pick('ABCD'))
  plank(x-1,y+18,w+2,6,'!1234')
 }
 function bottle(x,y,s='!hijk'){ball(x,y,4,5,s);b(x-1,y-8,3,6,s[2]);b(x-2,y-9,5,2,s[4]);p(x-1,y-3,s[4])}
 function straw(x,y,w,h){
  b(x,y,w,h,'d')
  for(let i=0;i<w*h*.45;i++){let X=x+r(w-2),Y=y+r(h);l(X,Y,X+2,Y+r(3)-1,pick('efxw'))}
 }
 if(g==='furniture')switch(n){
 case 1:straw(5,16,38,12);e(12,18,6,3,'w');break
 case 2:table(4,13,40,16);box(7,11,33,13,'x');box(7,12,10,9,'y');box(16,10,25,15,'O');b(18,11,3,13,'Q');b(8,24,33,3,'c');for(let x of [3,40])plank(x,7,5,22);break
 case 3:table(5,11,38,18);break
 case 4:table(16,16,16,13);break
 case 5:for(let x of [15,29])plank(x,4,4,22);plank(14,5,20,6);table(14,15,20,14);break
 case 6:table(3,17,42,12);break
 case 7:plank(10,3,28,26);for(let x of [12,24]){plank(x,6,12,21);box(x+2,8,8,10,'c','b');b(x+4,19,3,2,'f')}plank(8,2,32,5);break
 case 8:box(8,3,32,26,'a');for(let y of [3,14,24])plank(7,y,34,5);for(let x=12;x<28;x+=4)box(x,8,4,7,pick('HcO'));break
 case 9:stove(9,4,30,25);break
 case 10:table(3,12,42,18);plank(7,23,34,4);b(12,13,2,6,'w');b(9,13,8,3,'4');box(34,8,7,8,'2');break
 case 11:plank(15,13,18,16);plank(14,14,20,7);b(22,16,4,2,'f');break
 case 12:tub(11,17,26,12);break
 case 13:for(let i=0;i<3;i++){let x=6+12*i,y=3+i%2*2;plank(x,y,12,24);box(x+2,y+2,8,18,'H','x');b(x+4,y+8,4,4,'I')}break
 case 14:plank(17,12,14,16);plank(13,25,22,5);plank(11,9,26,10);box(16,10,16,7,'y');b(24,11,1,6,'w');break
 case 15:table(13,20,22,10);b(15,21,18,3,'H')
 }
 if(g==='decor'){
  const c=n===2?'y':'d'
  if([2,3,4,19].includes(n)){
   if(n===4){plank(12,13,8,15);box(11,16,10,6,'2')}
   else{plank(9,24,14,5);b(14,11,4,14,c)}
   for(let x of n===19?[8,16,24]:[16]){
    if(n===19){b(8,18,18,3,'d');b(x-1,12,3,7,'x')}
    if(n===3){ball(16,20,8,6);b(7,16,11,3,'e')}
    e(x,10,n===4?4:2,4,'B');e(x,11,1,2,'E');p(x+1,6,'D')
   }
  }else switch(n){
  case 1:box(2,5,28,22,'H','w');box(5,8,22,16,'I','f');poly([[8,16],[16,10],[24,16],[16,22]],'H');e(16,16,3,3,'f');break
  case 5:for(let x of [7,24])t.ring(x,18,3,'4');ball(16,20,9,8,'!1234');box(7,12,18,4,'4');break
  case 6:for(let i=0;i<4;i++)e(16,21,11-i,5-i,'!ywx'[i]);break
  case 7:ball(16,20,9,7,'!uvwx');e(16,17,9,3,'y');e(16,17,7,2,'v');break
  case 8:case 11:t.ring(22,20,5,'e');if(n===11)ball(15,21,7,7);else plank(9,14,12,14)
   box(10,n===11?9:13,10,n===11?9:4,'d');b(11,14,7,1,'x');break
  case 9:for(let x of [10,16,22]){b(x,12,1,14,'5');b(x-1,18,3,9,'c')}e(10,11,2,4,'4');b(15,8,3,7,'5');for(let x=20;x<=24;x+=2)b(x,8,1,6,'4');break
  case 10:box(7,11,19,16,'x');box(6,8,20,16,'H');b(9,9,2,14,'d');box(14,12,8,7,'I','f');break
  case 12:bottle(16,21);break
  case 13:plank(2,4,28,4);for(let x of [4,20]){b(x,8,8,21,'H');b(x+2,8,2,20,'I');b(x,18,8,2,'x')}break
  case 14:box(4,6,24,20,'d');box(6,8,20,16,'p');e(12,13,3,3,'y');poly([[7,23],[16,13],[25,23]],'i');break
  case 15:l(11,24,22,3,'d',2);poly([[5,28],[11,19],[15,20],[17,28]],'x');b(10,20,6,2,'c');break
  case 16:box(5,14,22,13,'O');b(6,20,20,2,'P');b(9,15,2,11,'x');break
  case 17:box(6,14,20,11,'x');box(8,15,16,8,'y','w');break
  case 18:for(let i=0;i<11;i++){let x=8+r(16),y=6+r(10);l(16,21,x,y,'j');e(x,y,2,2,pick('jklIJ'))}plank(10,19,12,10);break
  case 20:b(14,5,4,22,'e');b(8,11,16,4,'f');b(15,5,1,21,'y');break
  case 21:stone(6,15,20,14);plank(3,11,26,6,'!1234');b(14,17,4,10,'H');break
  case 22:straw(4,20,24,8)
  }
 }

 if(g==='forge')switch(n){
 case 1:stone(13,3,22,22);stove(5,16,38,28);plank(4,11,40,6);break
 case 2:barrel(15,23);box(18,16,12,10,'2');poly([[3,11],[41,11],[41,19],[15,19]],'!');b(13,12,26,5,'2');b(5,11,35,2,'4');b(8,11,12,1,'5');break
 case 3:poly([[5,30],[28,14],[42,20],[42,37],[26,38]],'c');for(let y of [20,32])l(4,29,41,y,'e',2);box(3,27,9,5,'3');break
 case 4:tub(8,24,32,20);break
 case 5:for(let x of [6,36])plank(x,12,6,32);plank(6,15,36,6);for(let x of [15,24,33]){b(x,12,2,23,'d');box(x-3,10,9,6,x===24?'3':'4')}break
 case 6:case 8:for(let i=0;i<22;i++)ball(12+r(24),25+r(13),4,4,n===6?'!1234':'!0012')
  if(n===6)for(let y of [31,37])plank(7,y,34,7);break
 case 7:table(7,31,34,13);ball(24,22,14,14,'!1234');t.ring(24,22,10,'3');e(24,22,3,3,'b');l(24,22,34,28,'d',2)
 }
 if(g==='bake')switch(n){
 case 1:e(24,21,17,14,'v');stove(5,16,38,28);b(15,27,19,3,'f');break
 case 2:tub(6,31,36,12);e(24,30,14,3,'y');break
 case 3:table(3,22,42,22);for(let x of [11,21,34])e(x,24,5,3,'x');break
 case 4:bag(23,33,'!vwxy');b(21,30,2,9,'d');for(let y of [31,34])l(22,y+2,25,y,'d');break
 case 5:for(let x of [12,22,33]){ball(x,30,6,8,'!cdef');l(x-3,30,x,26,'x')}
  for(let y of [34,39])plank(6,y,36,6);break
 case 6:l(10,38,39,9,'d',3);ball(14,32,10,9);break
 case 7:plank(5,28,38,13);e(24,33,12,5,'y');l(13,27,37,35,'e',2);break
 case 8:e(24,34,17,8,'2');e(24,29,17,9,'4');e(24,29,4,3,'1');l(24,28,37,20,'c',2)
 }
 if(g==='trade')switch(n){
 case 1:table(3,23,42,21);b(19,24,14,12,'O');b(21,24,3,12,'P');box(10,16,7,9,'I');break
 case 2:plank(21,8,6,35);plank(15,39,18,5);poly([[14,14],[33,14],[30,25],[34,33],[14,33],[18,25]],'w');b(16,24,16,3,'d');e(23,19,5,4,'x');break
 case 3:for(let i=0;i<3;i++){let x=i*10+9;box(x,15-i*2,11,29+i*2,'HIP'[i]);e(x+5,16-i*2,5,3,'x');e(x+5,16-i*2,3,2,'c')}break
 case 4:table(5,32,38,12);wheel(17,21,13);plank(35,12,4,23);l(19,11,36,14,'x');break
 case 5:for(let x of [5,28]){l(x,21,x+13,42,'c',3);l(x,42,x+13,21,'d',3)}plank(4,26,40,6);break
 case 6:table(3,21,42,23);plank(5,17,31,5);box(31,20,10,13,'2');b(35,24,2,13,'e');break
 case 7:for(let i=0;i<5;i++)plank(3+r(6),15+i*6,36,6);break
 case 8:for(let i=0;i<6;i++)plank(5+i*6,23,7,20);plank(2,18,44,9);plank(3,39,42,6);break
 case 9:barrel(15,22);box(21,28,7,7,'w');b(24,31,7,3,'e');break
 case 10:box(12,21,11,11,'c');b(17,25,17,4,'f');b(30,26,4,9,'d');b(24,19,2,10,'e');box(19,16,12,5,'x');break
 case 11:for(let x of [9,19,29,39])bottle(x,29,x===19?'!cdef':'!hijk');plank(3,34,42,6);break
 case 12:for(let x of [7,36])plank(x,20,5,24);for(let y of [20,27,34])plank(4,y,40,6);break
 case 13:bag(14,33);bag(32,33);bag(24,20);break
 case 14:plank(20,11,6,30);plank(14,39,18,5);plank(5,12,38,5);for(let x of [10,37]){l(x,14,x-6,29,'x');l(x,14,x+6,29,'x');e(x,30,7,2,'e')}break
 case 15:plank(6,22,24,12);l(12,35,43,26,'d',3);wheel(13,38,7);l(27,34,31,43,'e',2);break
 case 16:l(7,38,39,30,'d',3);l(25,34,36,16,'c',3);poly([[5,41],[15,28],[22,40]],'4');break
 case 17:straw(6,23,36,20);for(let x of [15,32])b(x,23,2,20,'c');break
 case 18:l(11,7,28,42,'d',2);poly([[11,8],[30,10],[43,23],[29,15],[11,13]],'4');l(11,8,30,10,'5');break
 case 19:tub(4,30,40,14);straw(7,26,34,6)
 }
 edge('!')
}
module.exports=function(t,g,n,v,f){
 if(g==='room')room(t,n)
 else if(g==='storage')chest(t,n,f)
 else object(t,g,n)
 if(v&&g==='decor'&&n===12)t.dye('hijk','NOPQ')
 if(v)t.dye('bcdefuvwxynOPHIJ12345',v===1?'asuvw1suvehiiclkmnopq':'cdefyvwxyYMIJOPQ2345Y')
}
