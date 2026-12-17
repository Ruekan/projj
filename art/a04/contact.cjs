// Lossless contact prints from native drawing plans for inspection, no resampling.
const {catalog,colors}=require('./base.cjs'),{sheet}=require('./draw.cjs')
const z=require('node:zlib'),fs=require('node:fs')
function uint(n){let out=Buffer.alloc(4);out.writeUInt32BE(n);return out}
function chunk(tag,data){
 const b=Buffer.concat([Buffer.from(tag),data])
 return Buffer.concat([uint(data.length),b,uint(z.crc32(b))])
}
function print(rows,scale,out){
 const w=rows[0].length*scale,h=rows.length*scale,raw=Buffer.alloc((3*w+1)*h)
 const pal=Object.fromEntries(Object.entries({...colors,'.':'#302a3b',' ':'#1b1826'}).map(([k,v])=>[k,parseInt(v.slice(1),16)]))
 for(let y=0;y<h;y++)for(let x=0;x<w;x++)raw.writeUIntBE(pal[rows[Math.floor(y/scale)][Math.floor(x/scale)]],(3*w+1)*y+1+x*3,3)
 fs.writeFileSync(out,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),
  chunk('IHDR',Buffer.concat([uint(w),uint(h),Buffer.from([8,2,0,0,0])])),
  chunk('IDAT',z.deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]))
}
function pack(parts,width){
 let out=[],x=0,y=0
 for(const rows of parts){
  if(x+rows[0].length>width){y=out.length+2;x=0}
  while(out.length<y+rows.length)out.push(Array(width).fill(' '))
  for(let j=0;j<rows.length;j++)for(let i=0;i<rows[0].length;i++)out[y+j][x+i]=rows[j][i]
  x+=rows[0].length+2
 }
 return out
}
if(require.main===module){
 let [name,scale,width,mode,...groups]=process.argv.slice(2),parts=[]
 for(const g of catalog.groups){
  if(!groups.includes(g.id)&&!groups.includes(String(g.priority)))continue
  for(let [i,item] of g.items.entries())for(let v=0;v<=(mode=='all'?g.variantsPerSource:0);v++)
   parts.push(sheet(g.id,i+1,v,item.frames).rows)
 }
 print(pack(parts,+width),+scale,'local-backup/a04/'+name+'.png')
}
module.exports={print,pack}
