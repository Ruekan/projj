const {canvas}=require('./base.cjs')
const skin=['STUVWX','cdUVWX','bcdeVW','abcdeV']
const cloth=['suvwxy','mnopqr','ghijkl','GHIJKL']
const hair=['abcde','bdefy','bcTUV','01234','23v5Y']
function pose(n,f,d){
 const side=d%2===1,back=d===2,walk=[2,3,4].includes(n),run=n===3
 let moving=n===4?[1,0,-1,0]:[1,.52,-.55,-1,-.52,.55]
 const step=walk?moving[f]:0
 let rise=walk?(n===4?4-(f%2):[0,-1,-1,0,-1,-1][f]*(run?2:1)):0
 if(n===1)rise=f
 if(n===5)rise=[6,3,0][f]
 if(n===6)rise=[1,0,2,3][f]
 if(n===7)rise=[1,0,-1,3,2][f]
 if(n===8)rise=[0,1,2,1][f]
 if(n===9)rise=[1,0,-1][f]
 if(n===11)rise=[0,1,2][f]
 if(n===12)rise=f*6
 let x=side?16:15,y=16+rise,face=x+(side&&[3,4,5,7,8,11,12].includes(n)?2:0)
 const hands=[],feet=[],shoulders=[]
 for(let s of [-1,1]){
  let dx=side?Math.round(s*step*(run?7:5)):s*3
  let lift=walk&&(s===1?f===1||f===2:f>=4)?(run?4:2):0
  let X=x+(side?-1:5*s),Y=y+9
  shoulders.push([X,y+1])
  feet.push([x+dx,35+Math.round(side?0:s*step*(back?-2:2))-lift])
  if(walk){X+=side?-Math.round(step*s*(run?6:4)):0;Y+=side?-Math.round(Math.abs(step)*(run?5:1)):Math.round(step*s*2)}
  if(n===5){X=x+(side?5:5*s);Y=[31,25,20][f]}
  if(n===6){X=x+(side?[3,5,8,5][f]:4*s);Y=[21,16,22,25][f]}
  if(n===7&&s===1){X=x+[6,3,0,7,6][f];Y=[21,13,9,23,22][f]}
  if(n===8){X=x+(side?[2,5,9,5][f]+s*2:s*4);Y=[23,21,20,22][f]}
  if(n===9&&s===1){X=face+(side?5:[5,3,1][f]);Y=[24,19,15][f]}
  if(n===11&&s===1){X=x+(side?[3,6,9][f]:[5,5,3][f]);Y=23-f*2}
  hands.push([X,Y])
 }
 if(n===10||n===12&&f===2)return {foot:[16,36],head:[6,31],shoulders:[[10,31],[10,34]],hands:[[17,31],[15,35]],feet:[[28,34],[28,36]],load:[13,30],lying:true}
 return {foot:[16,36],head:[face,y-5],shoulders,hands,feet,load:[x+(side?6:0),hands[1][1]-2],x,y,side,back}
}
function body(t,k,v,q){
 const {x,y,feet,shoulders,hands,head:[X,Y],side,back}=q
 const {b,p,e,l,box,stamp}=t
 let s=skin[v],w=(side?3:4)+[0,1,-1][k-1]
 for(let i=0;i<2;i++){
  const [a,z]=feet[i],a0=x+(side?0:i?2:-2),m=(a+a0)/2+1, knee=Math.min(y+13,z-4)
  l(a0-2,y+7,m-2,knee,'0',4);l(m-2,knee,a-2,z-3,'0',4)
  l(a0-1,y+8,m-1,knee,i?'v':'u',2);l(m-1,knee,a-1,z-2,'v',2)
  b(a-2,z-2,4,3,'b');b(a-1,z-2,3,2,'d')
 }
 box(x-w,y-1,w*2+1,13,'u');b(x-w+1,y,w+1,9,'w')
 for(let i=0;i<2;i++){
  let [a,z]=shoulders[i],[h,j]=hands[i]
  l(a-1,z,h-1,j-1,'b',3);l(a-1,z,h-1,j-2,s[2],2)
  b(h-1,j-1,3,3,s[1]);b(h-1,j-1,2,2,s[4])
 }
 e(X,Y,5,5,'!');e(X,Y,4,5,s[1]);e(X-1,Y-1,4,4,s[2]);e(X-1,Y-1,3,3,s[3])
 if(!back){
  for(let i of side?[2]:[-2,2]){b(X+i,Y-1,1,2,'!');p(X+i-1,Y-1,s[5])}
  b(X+(side?4:0),Y,2,2,s[3]);p(X+(side?5:0),Y,s[4]);b(X+(side?2:-1),Y+3,2,1,s[0])
 }else b(X-3,Y+1,7,3,s[1])
}
function headpiece(t,n,v,q){
 const {head:[x,y],side,back}=q,{p,b,l,e}=t,s=hair[v]
 if(n<9){
  let h=n===3?5:4
  e(x,y-3,5,h,s[0]);e(x-1,y-4,4,h-1,s[1]);b(x-3,y-6,5,2,s[2]);b(x-3,y-6,3,1,s[3])
  if(n===5||n===8){e(x,y-4,n===5?3:4,3,'U');b(x-2,y-6,4,2,'V')}
  if(!back){b(x-4,y-2,side?11:9,5,'.');if(n===1)b(x-4,y-3,2,2,s[1])}
  else e(x,y,5,4,s[1])
  for(let sign of side?[-1]:[-1,1]){
   let X=x+(sign<0?-6:5)
   b(X,y-4,2,n===7?13:n===8?4:6,s[1]);b(X,y-4,1,n===7?11:4,s[2])
   if(n===4)for(let i=0;i<3;i++)e(X,y-4+i*2,2,1,s[i%2+1])
   if(n===3)l(X,y,X+sign*2,y+4,s[2],2)
  }
  if(n===2)for(let i=0;i<6;i++)e(x-6-i%2,y+i*2,1,2,s[i%2+1])
  if(n===6){e(x-4,y-6,3,3,s[0]);e(x-4,y-7,2,2,s[2]);b(x-6,y-5,4,1,'I')}
 }else if(!back){
  let X=x+(side?2:0)
  if(n===9||n===12){for(let i=-4;i<=4;i++)b(X+i,y+2,1,n===9?6-Math.abs(i):2+(i&1),s[1+(i&1)]);b(X-1,y+3,3,1,s[0])}
  if(n===10||n===9){b(X-3,y+1,7,2,s[1]);p(X,y+1,s[2]);p(X+4,y+3,s[3]);p(X-4,y+3,s[3])}
  if(n===11){e(X,y+5,2,2,s[1]);b(X-1,y+4,2,2,s[2])}
 }
}
function outfit(t,n,v,q,uniform=false){
 const {b,l,p,e,box,poly,plank,ring}=t,{x,y,head:[X,Y],feet,side,back}=q
 let s=cloth[v],w=side?3:5
 if(uniform)s=v?'12345Y':['abcdex','uvwxyY','GHIJKL','uvwxyY','mnopqr','012345','012345','GHIJKL','012345','abcdex','bcvwxy','bcdefy'][n-1]
 if(!uniform&&n<=6||uniform&&[1,2,3,5,7,9].includes(n)){
  let h=(uniform?[15,16,15,0,15,0,12,0,18]:[11,14,13,10,18,16])[n-1]
  box(x-w,y,w*2+1,h,s[1]);b(x-w+1,y+1,w+1,h-2,s[2]);b(x-w+1,y+2,1,h-4,s[4])
  if(uniform&&n<=3){b(x-w,y,w*2+1,4,'.');for(let i of [-3,2])b(x+i,y,2,6,s[2]);b(x-w,y+9,w*2,2,'c')}
  if(uniform&&n===1){box(x-3,y+8,6,5,s[2]);p(x-2,y+9,'f')}
  if(uniform&&n===5){b(x-1,y+2,2,7,'f');b(x-3,y+4,6,2,'f');b(x-w,y+h-2,w*2,1,'f')}
  if(uniform&&n===7)for(let j=2;j<11;j+=2)for(let i=-w+1;i<w;i+=2)p(x+i,y+j,s[4])
  if(!uniform&&n===1){box(x-4,y+5,4,4,'p','u');p(x-3,y+5,'y');b(x+2,y+9,3,2,'.')}
  if(!uniform&&n===4){for(let j=2;j<9;j+=2)p(x,y+j,'f');b(x-4,y+8,9,1,'c')}
  if(!uniform&&[3,5].includes(n))b(x-w,y+h-3,2*w,1,'f')
  if(!uniform&&[5,6].includes(n))for(let i=0;i<4;i++)b(x-w-i/2,y+11+i*2,2*w+i,2,s[1+i%2])
  if(!uniform&&n===6)l(x-4,y,x+4,y+8,s[4])
  return
 }
 if(!uniform&&n===7){poly([[x-4,y+8],[x+5,y+8],[x+8,y+18],[x-8,y+18]],s[1]);b(x-4,y+9,8,7,s[2]);b(x-6,y+16,12,1,s[4])}
 if(!uniform&&n>=8&&n<=12)for(let [i,[a,z]] of feet.entries()){
  if(n<10){l(x+(i?1:-3),y+9,a-2,z-4,s[1],4);l(x+(i?2:-2),y+10,a-1,z-4,s[3],2);if(n===9&&i===0)box(a-2,z-7,4,4,'p','u')}
  else{let h=[2,4,7][n-10];box(a-2,z-h+1,5,h,s[2]);b(a-2,z-h+1,4,1,s[4]);b(a-2,z,5,1,s[0]);if(n===10)b(a-1,z-2,2,1,s[3])}
 }
 if(!uniform&&n>=13&&n<=16||uniform&&[4,6,10,12].includes(n)){
  const k=uniform?{4:17,6:18,10:19,12:20}[n]:n
  e(X,Y-4,6,4,s[0]);e(X-1,Y-4,5,3,s[2]);b(X-4,Y-6,6,1,s[4])
  if(k===13||k===15||k===16)for(let i of [-6,5]){b(X+i,Y-4,2,k===13?12:8,s[1]);b(X+i,Y-3,1,7,s[3])}
  if(k===13)b(X-6,Y+4,13,3,s[2])
  if(k===14)e(X-5,Y-4,3,2,s[3])
  if(k===15){e(X-6,Y-3,2,3,s[2]);b(X-4,Y-3,8,1,s[5])}
  if(k===16)l(X-5,Y-3,X-9,Y+6,s[3],2)
  if(k===17)for(let i of [-4,0,4])e(X+i,Y-6,3,3,s[4])
  if(k===18){b(X-7,Y-3,15,2,s[3]);b(X,Y-3,1,5,s[2])}
  if(k===19){b(X-7,Y-3,14,2,'H');l(X+3,Y-3,X+8,Y-9,s[4],2)}
  if(k===20){e(X,Y-3,10,2,s[3]);b(X-5,Y-5,11,1,'c')}
 }
 if(!uniform&&n===17){b(x-w,y+8,2*w+1,3,s[1]);box(x-1,y+8,4,3,s[3],'f')}
 if(!uniform&&n===18){b(x-w,y-1,w*2+1,3,s[1]);b(x-w+1,y-1,6,1,s[3]);l(x-3,y,x-5,y+5,s[2],2)}
 if(!uniform&&n===19){l(x+4,y,x-4,y+9,s[1]);box(x-6,y+7,6,6,s[2]);b(x-4,y+9,2,1,'f')}
 if(uniform&&n===8){poly([[16,19],[27,19],[27,28],[22,32],[16,28]],s[1]);b(21,19,2,11,'f');b(17,22,9,2,'f')}
 if(uniform&&n===11)for(let i=-5;i<6;i++)e(x+i,y+1,1,1+(i&1),s[2+(i&1)])
}

function held(t,n,x=21,y=25){
 let {b,p,e,plank,box,l,poly,ball,ring}=t
 switch(n){
 case 1:l(x-1,y+2,x+1,y-9,'d',2);box(x-3,y-10,10,5,'3');b(x-2,y-9,7,1,'5');break
 case 2:for(let s of [-1,1]){l(x+2*s,y+3,x-s*2,y-7,'4');l(x-s*2,y-7,x-s,y-9,'5')}p(x,y-2,'e');break
 case 3:l(5,25,26,19,'e',2);plank(20,16,11,7);break
 case 4:plank(7,16,18,14);l(9,18,22,27,'e',2);l(9,27,22,18,'d',2);break
 case 5:ball(16,23,8,9,'!uvwx');b(13,13,6,4,'d');break
 case 6:ring(16,21,6,'x');for(let Y of [20,23,26])plank(8,Y,16,4);break
 case 7:ring(x+3,y-2,2,'e');plank(x-3,y-6,7,8);b(x-2,y-5,5,1,'x');break
 case 8:ball(x,y-2,5,3,'!cdef');p(x-2,y-4,'y');break
 case 9:l(x-2,y+2,x+6,y-6,'4');b(x+4,y-6,3,1,'5');break
 case 10:plank(20,13,4,16);box(19,12,6,5,'3');e(22,10,3,4,'C');e(22,11,1,3,'E');break
 case 11:b(22,7,2,30,'d');poly([[20,10],[23,1],[26,10]],'4');b(22,6,1,4,'5');break
 case 12:l(25,6,18,33,'d',2);poly([[15,36],[18,29],[21,29],[23,36]],'x');break
 case 13:l(20,28,23,19,'d',2);poly([[23,20],[26,15],[24,11],[17,9],[26,10],[29,16],[25,21]],'5')
 }
}
function character(t,n,f,d,parts=[['body',1,0],['clothes',1,0],['clothes',12,0],['hair',1,0],['clothes',18,3]],action=0){
 let q=pose(n,f,d)
 if(action===1)q.hands=q.hands.map((p,i)=>[q.x+(q.side?2:i?6:-6),q.y+8])
 if(q.lying){
  const {p,b,e,plank,box,l}=t
  b(8,29,17,7,'u');b(8,30,14,4,'x');b(22,31,7,5,'b')
  e(6,31,4,4,'T');e(6,30,3,3,'W');b(2,27,7,3,'c');b(2,29,2,5,'b');b(5,31,3,1,'a')
  b(9,28,3,8,'I');l(12,31+f,16,33,'v',2);b(16,34,3,2,'V')
  if(n===10){box(14,28+f,14,9-f,'O');b(15,29+f,2,7-f,'Q')}
 }else{
  for(const [g,k,v] of parts){
   const u=canvas(32,40)
   render(u,g,k,v,q)
   t.stamp(0,0,u.rows())
  }
  for(let i of q.side?[1]:[0,1]){
   const [sx,sy]=q.shoulders[i],[hx,hy]=q.hands[i]
   if(q.back&&n>=5&&n!==7)continue
   const x0=sx+(q.side?0:i?1:-1)
   t.l(x0-2,sy,hx-2,hy-2,'!',4)
   t.l(x0-1,sy,hx-1,hy-3,'w',2)
   t.b(x0-1,sy,1,3,'x')
   t.b(hx-1,hy-1,3,3,'b');t.b(hx-1,hy-1,2,2,'V');t.p(hx-1,hy-1,'X')
  }
  let [X,Y]=q.hands[1]
  if(n===7){
   const A=[-.6,-1.7,-2.5,-.05,-.3][f],dx=Math.round(Math.cos(A)*5),dy=Math.round(Math.sin(A)*6)
   t.l(X,Y,X+dx,Y+dy,'e',2);t.box(X+dx-2,Y+dy-2,5,5,'4');t.b(X+dx-1,Y+dy-1,3,1,'5')
  }
  if(n===8){let x=[17,20,23,19][f];t.l(x-11,Y+2,x+5,Y-2,'e',2);t.plank(x,Y-4,7,5)}
  if(n===9&&!action)held(t,8,X,Y)
  if(n===5){let y=[25,20,15][f];t.plank(10,y,13,8);t.l(12,y+1,19,y+6,'e')}
 }
 if(d===3)t.mirror()
 return t
}
function render(t,g,n,v,q){
 if(g==='body')body(t,n,v,q)
 else if(g==='hair')headpiece(t,n,v,q)
 else if(g==='held')held(t,n)
 else outfit(t,n,v,q,g==='uniform')
 t.edge('!')
}
module.exports=function(t,g,n,v,f,d){
 if(g==='motion')return character(t,n,f,d)
 render(t,g,n,v,pose(1,0,0))
}
module.exports.character=character
module.exports.pose=pose
