module.exports=function(t,g,n,v,f){
 const {e,b,p,l,r,poly,pick,ring,dye}=t
 if(g==='fx'){
  const wave=Math.sin(f*1.32)
  if(n===1){
   for(let i=0;i<5;i++){
    let x=8+i*4,y=10+Math.round(4*Math.sin(f*1.26+i*7)-4*Math.sin(i*.75))
    for(let [j,c] of [...'ABCD'].entries()){
     let z=5-j,tip=x+Math.round(wave*(4-j))
     poly([[x-z,27],[x-z,20],[tip,y+j*4],[x+z,19],[x+z,27]],c)
    }
    e(x,26,3,2,i%2?'D':'E')
   }
   for(let i=0;i<6;i++)p(6+(i*7+f)%20,3+(f*4+i*3)%13,'D')
  }
  if(n===2){
   for(let i=0;i<6;i++){
    let a=(f+i)%6,x=16+Math.round(3*Math.sin(a*1.4+f)),y=26-a*4
    e(x,y,3+a/2|0,3,'uvv334'[a]);e(x-1,y-1,2,2,'vv3445'[a])
   }
  }
  if(n===3)for(let i=0;i<12;i++){
   let x=16+(i%5-2)*(f+1),y=25-(i%4+2)*(f+1)
   l(x,y,x+(i%3-1),y-2,'CDEF'[i%4]);p(x,y-2,'F')
  }
  if(n===4||n===5){
   for(let i=0;i<48;i++){
    let a=i*Math.PI/24
    if((i+f)%9>2)p(16+Math.cos(a)*(6+f*2),23+Math.sin(a)*(2+f),'PQR'[i%3])
   }
   if(n===5)for(let i=-2;i<3;i++)e(16+i*(2+f),[19,12,10,19][f]+Math.abs(i)*2,1,2,'Q')
  }
  if(n===6)for(let i=0;i<8;i++){
   let x=16+(i%4-2)*(f+2),y=25-(i%3+1)*f
   e(x,y,2,1+f%2,'vwwx'[i%4]);p(x+1,y-1,'x')
  }
  if(n===7){e(16,25,11,3,'S');for(let i=0;i<17;i++)b(6+r(19),22+r(5),2,1,'ABCD'[(i+f)%4])}
  if(n===8)for(let i of [-1,1]){let x=16+i*3,y=21+i*(f?3:-3);e(x,y,2,3,'u');b(x-1,y+4,3,2,'v')}
  if(v)dye('ABCDEFuvw345PQRx','mnoPQr123pqr45Yw')
  return
 }
 if(n===1)for(let y=2;y<62;y++)b(32-y*.4,y,1+Math.floor(y*.8),1,'Yyxwv'[y/13|0])
 if(n===2||n===7)for(let i=29;i>0;i--)e(32,32,i,i,(n===2?'Yyxwv2':'YEDCBa')[i/5|0])
 if(n===3)e(32,36,26,8,'!')
 if(n===4)poly([[4,19],[45,19],[61,39],[61,46],[15,46]],'m')
 if(n===5)for(let x of [6,33])for(let y of [6,33])b(x,y,23,23,'y')
 if(n===6){ring(32,32,28,'Q');ring(32,32,27,'R')}
 if(n===8)poly([[32,59],[6,14],[18,6],[32,3],[46,6],[58,14]],'O')
 if(n===9)for(let R of [11,19,27])ring(32,32,R,'r')
}
