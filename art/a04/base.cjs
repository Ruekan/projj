// Native pixel units. No resampling. Shared Schieferlicht ramps.
const {paper,palette}=require('../a02/source.cjs')
const colors=palette(3)
const catalog=require('../../assets/catalog.json')
function canvas(w=16,h=16,seed=731){
 const t=paper(w,h,seed),{p,b,e,l,r,pick,a,poly}=t
 function box(x,y,W,H,c,d='!'){b(x,y,W,H,d);b(x+1,y+1,W-2,H-2,c)}
 function plank(x,y,W,H,s='!bcde'){
  box(x,y,W,H,s[2],s[0]);b(x+1,y+1,W-2,1,s[4]);b(x+1,y+2,1,H-3,s[3])
  for(let i=0;i<W*H/15;i++){
   let X=x+1+r(W-2),Y=y+2+r(H-3)
   b(X,Y,Math.min(x+W-X-1,W>=H?3:1),Math.min(y+H-Y-1,W>=H?1:3),pick(s[1]+s[3]))
  }
  if(W>10)for(let X of [x+2,x+W-3])p(X,y+2,s[0])
 }
 function stone(x,y,W,H,s='01234',step=5){
  b(x,y,W,H,s[0])
  for(let j=0;j<H;j+=step)for(let i=0;i<W;){
   let n=Math.min(W-i,5+r(7)),m=Math.min(step,H-j),k=1+r(2)
   b(x+i,y+j,n-1,m-1,s[k]);b(x+i+1,y+j,n-2,1,s[k+1]);p(x+i,y+j+1,s[3])
   if(n>=5)p(x+i+2,y+j,s[4]);i+=n
  }
 }
 function ball(x,y,u,v,s='!bcde'){
  e(x,y,u,v,s[0]);e(x,y,u-1,v-1,s[1]);e(x-1,y-1,u-2,v-2,s[2])
  e(x-1,y-1,Math.max(0,u-3),Math.max(0,v-3),s[3]);b(x-u+2,y-2,2,1,s[4])
 }
 function ring(x,y,r,c){for(let i=0;i<6.3;i+=0.05)p(x+Math.cos(i)*r,y+Math.sin(i)*r,c)}
 function wheel(x,y,R=7){
  for(let i=0;i<8;i++)l(x,y,x+(R-1)*Math.cos(i*.785),y+(R-1)*Math.sin(i*.785),'d')
  ring(x,y,R,'!');ring(x,y,R-1,'d');ring(x,y,R-2,'b');e(x,y,2,2,'!');e(x,y,1,1,'4');p(x,y,'2')
 }
 function mirror(){for(const row of a)row.reverse()}
 function dye(from,to){for(let row of a)for(let x=0;x<w;x++){let i=from.indexOf(row[x]);if(i>=0)row[x]=to[i]}}
 return {...t,box,plank,stone,ball,ring,wheel,mirror,dye}
}
const sizes={doors:[24,40],storage:[24,20],sign:[24,24],windows:[16,24],wood:[72,88],landmark:[64,80],
 street:[48,52],furniture:[48,32],decor:[32,32],forge:[48,48],trade:[48,48],bake:[48,48],
 body:[32,40],hair:[32,40],clothes:[32,40],uniform:[32,40],held:[32,40],motion:[32,40],
 fx:[32,32],light:[64,64],widgets:[32,24],screen:[160,96]}
function create(g,n,v=0,f=0,d=0){
 let size=sizes[g]||[16,16]
 if(g==='wood'&&n>3)size=[48,40]
 if(g==='screen')size=[[144,32],[248,168],[160,112],[64,64],[48,48],[48,48]][n-1]
 const t=canvas(...size,887*n+(g==='terrain'?v*6521:0)+666)
 return t
}
module.exports={colors,catalog,canvas,create}
