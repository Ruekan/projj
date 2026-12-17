// Store reusable draw plans. All coordinates refer to native pixels relative to the canvas.
const {catalog,colors,create}=require('./base.cjs')
const {pose,character}=require('./cast.cjs')
const fs=require('node:fs'),path=require('node:path')
const root=path.resolve(__dirname,'../..'),out=path.join(root,'local-backup/a04')
fs.mkdirSync(out,{recursive:true})
const records={}, ids={...require('../../assets/production.json')}
const id=(group,n,v=0)=>group+'_'+String(n).padStart(2,'0')+(v?'~'+v:'')
for(let g of catalog.groups)if(g.priority<=6){
 const file=path.join(out,g.id+'.records')
 if(fs.existsSync(file))Object.assign(ids,JSON.parse(fs.readFileSync(file)))
}
function plan(group,n,name){
 const pieces=[],meta={}
 let size=[160,128]
 function put(g,k,x,y,v=0,w=0,h=0,frame=0){
  const key=id(g,k,v),data=ids[key]
  if(!data)throw Error(key)
  const [W,H]=data.animation?.cell||data.size
  pieces.push([key,Math.round(x),Math.round(y),w||W,h||H,frame])
 }
 function fill(g,k,x,y,w,h,v=0){
  for(let j=0;j<h;j+=16)for(let i=0;i<w;i+=16)put(g,k,x+i,y+j,v)
 }
 if(group==='buildings'){
  const [span,levels,roof,door,win,board,extra,quality]=[
   [9,2,2,2,3,13,1,2],[8,2,1,2,2,17,5,0],[7,2,2,2,1,8,7,0],
   [10,1,1,5,3,8,7,2],[7,2,2,1,1,5,5,0],[6,2,1,2,3,4,5,0],
   [8,1,2,5,5,6,0,0],[6,2,1,2,1,7,7,2],[9,1,2,5,4,10,0,0],
   [6,2,2,1,1,0,0,2],[7,2,1,1,3,0,5,2],[8,2,2,1,2,0,0,0],
   [6,2,1,1,2,0,0,0],[7,2,2,2,1,0,5,2],[7,2,1,1,1,0,0,0],
   [5,1,3,3,5,0,0,1],[6,1,3,3,6,0,0,1],[5,1,2,3,5,0,5,1],
   [6,1,3,3,6,16,0,1],[9,2,2,6,3,12,6,2],[6,2,2,4,4,13,8,0],
   [8,2,2,4,4,14,9,1],[8,1,3,1,2,9,0,0],[7,1,2,3,1,9,3,0],[9,1,3,5,5,0,0,1]
  ][n-1]
  const width=span*16,top=extra?72:48,H=levels*48,x=16,bottom=top+H
  size=[width+32,bottom+12]
  const dx=x+16*(n%3===0?span-3:n%3===1?1:Math.floor(span/2)-1)+4
  meta.entrance=[dx+12,bottom];meta.door=id('doors',door);meta.sill=bottom
  if(extra&&![7,8,9].includes(extra))put('landmark',extra,extra===5?width-45:x+width/2-32,0)
  for(let level=0;level<levels;level++){
   let y=top+level*48
   fill('facade',n===22||n===21||n===20?2:quality===1||n===25?4:3,x,y,width,48,quality)
   fill('facade',6,x,y-6,width,16,quality)
   for(let j=0;j<=span;j+=2){
    fill('facade',5,x+j*16-8,y,16,48,quality)
    if(level===0&&levels===2&&j<span-1){
     put('facade',7,x+j*16+1,y+5,quality);put('facade',7,x+j*16+16,y+21,quality)
    }
   }
   fill('facade',5,x+width-8,y,16,48,quality)
   for(let j=0;j<span;j+=2){
    let X=x+j*16+9
    if(X+16>x+width||level===levels-1&&X<dx+29&&X+16>dx-5)continue
    put('windows',win,X,y+12,(n+j+level)%3)
   }
  }
  fill('facade',1,x,bottom-16,width,16,quality)
  for(let row=0;row<3;row++)fill('roof',roof,x,top-44+row*16,width,16,quality)
  fill('roof',4,x,top-48,width,16,quality)
  fill('roof',6,x,top-6,width,16,quality)
  if(n%2===0&&span>=6)put('roof',7,x+12,top-27,quality)
  if(extra===8||extra===9)put('landmark',extra,x+width-65,top+4)
  put('wear',n%7+1,x+width-18,bottom-20,n%2)
  put('doors',door,dx,bottom-40,n%2)
  for(let j=0;j<2;j++)put('facade',13,dx-4+j*16,bottom-5,quality)
  if(board){put('sign',1,x+width-8,bottom-56);put('sign',board,x+width-8,bottom-46)}
  if(extra===7)put('landmark',7,dx-20,bottom-87)
  if(n===24)put('landmark',4,x+width/2-32,0)
 }
 if(group==='interiors'){
  const [w,h,floor,wall,items]=[
   [10,8,4,7,'f14 f7 f8 d10 f5 f3 f5 d1'],[12,9,1,8,'t11 t8 t9 f9 f3 f6 f3 f6'],
   [10,8,1,7,'f8 t8 t3 s1 f3 t12'],[12,9,4,6,'t14 t8 f8 f14 t12 t13 f6 f3'],
   [11,9,3,8,'g5 g1 g3 g4 g2 f10 g6 g7'],[10,8,3,9,'s1 t12 t13 f8 s2 s3'],
   [10,8,1,7,'f2 f7 f8 d14 f3 f5 f11 d1'],[8,7,5,6,'f1 f9 s1 f4'],
   [11,9,1,8,'f2 f2 f2 f2 f1 f1 f1 f1'],[11,9,4,6,'d19 d21 d20 d19 f6 f6 f6 f6'],
   [9,8,3,8,'f8 f3 s1 f5 f10 g5'],[8,7,2,9,'d22 f12 d4 f1'],
   [12,9,5,9,'t16 t17 t19 t18 t15 t5 t7 t6'],[10,9,1,8,'b8 b4 b7 b2 b6 b1 b3 b5'],[11,8,5,9,'t17 t19 t17 t12 t13 t15']
  ][n-1]
  size=[w*16,h*16];meta.entrance=[w*8,h*16-6]
  fill('room',floor,0,32,w*16,h*16-32,n%3)
  fill('room',wall,0,0,w*16,32,n%3);fill('room',10,0,18,w*16,16)
  for(let x of [0,w*16-16])fill('room',9,x,0,16,h*16)
  for(let j of [-1,0])put('room',13,w*8+j*16,h*16-16)
  const names={f:'furniture',s:'storage',t:'trade',b:'bake',g:'forge',d:'decor'}
  let list=items.split(' '),cols=Math.ceil(list.length/2)
  for(let [i,k] of list.entries()){
   const cat=names[k[0]],num=+k.slice(1),[W,H]=ids[id(cat,num)].animation?.cell||ids[id(cat,num)].size
   const x0=16+(w*16-32)/cols*(i%cols+.5)
   const Y=(i<cols?49:h*16-30)
   put(cat,num,x0-W/2,Y-H)
  }
 }
 if(group==='people'){
  size=[32,40];meta.anchors=[16,36]
  const f=n-1
  put('body',1+f%3,0,0,(f*3+Math.floor(f/7))%4)
  put('clothes',f===0?9:8,0,0,f%4)
  put('clothes',10+(f+2)%3,0,0,f%4)
  put('clothes',f===0?1:1+f%6,0,0,(f>>1)%4)
  put('hair',1+f%8,0,0,(f*3)%5)
  if(f>0&&f%3===0)put('hair',9+f%4,0,0,(f*3)%5)
  if(f>0&&f<=12)put('uniform',f,0,0)
  if(f>12&&f%3!==0)put('clothes',13+((f+1)%4),0,0,(f>>2)%4)
  if(f===0||f%7===0)put('clothes',18,0,0,3)
  else put('clothes',f%2?17:19,0,0,f%4)
 }
 if(group==='actions'){
  size=[32,40];meta.frames=[4,3,4][n-1]
  const motion=[2,9,6][n-1],held=[4,7,9][n-1]
  meta.sequence=[[0,1,3,4],[0,1,2],[0,1,2,3]][n-1]
  meta.anchor=['load','hand','hand'][n-1]
  put('motion',motion,0,0)
  put('held',held,0,0)
 }
 if(group==='views'){
  size=[248,168];meta.min_size=size;meta.align=n===1?'top':n===6?'bottom':'center'
  meta.label=name
  if(n===9)put('screen',2,0,0)
  const y=n===1?4:n===6?104:n===9?69:20,H=n===1?30:n===6?58:n===9?94:128
  put('widgets',1,21,y,0,206,H)
  if(n===1){for(let i=0;i<4;i++)put('status',[1,2,3,6][i],34+46*i,10)}
  else if(n===8){
   put('screen',3,44,28)
   for(let [x,z] of [[85,68],[118,85],[152,56]])put('widgets',15,x,z,0,16,12)
  }
  else if([2,3,5,15].includes(n)){
   for(let i=0;i<12;i++){
    let x=38+45*(i%4),Y=43+30*(i/4|0)
    put('widgets',9,x,Y,i===0?1:0,32,28)
    put(n===2?'food':n===3?'skill':n===15?'tools':'goods',i+1,x+8,Y+6)
   }
  }else if(n===6||n===4){
   put('screen',5,32,y+(n===6?5:21))
   for(let [g,k] of [['body',1],['clothes',1],['hair',n===6?3:1],['clothes',18]])put(g,k,40,y+(n===6?9:25))
   put('widgets',5,83,y+(n===6?17:33),1,115,6)
   if(n===6)put('widgets',11,191,y+26,0,16,16)
   else for(let j=0;j<3;j++)put('status',[1,2,3][j],38,y+68+j*15)
  }
  else{
   let count=n===9?3:4
   for(let i=0;i<count;i++)put('widgets',n===13?8:3,n===13?135:45,y+22+i*22,i===0?1:0,n===13?72:158,20)
   if(n!==9)put('status',[7,22,17,4,6,13,14,8,9,10,23,22,11,19,5,18,16,26][n-1],28,y+4)
  }
 }
 if(group==='town'){
  if(n===3){
   size=[96,80];for(let x of [8,52]){put('street',10,x-6,17);put('street',12,x-8,31);put('street',13,x-8,24);put('street',11,x-7,1)}
  }else{
   size=[160,96];meta.entrance=[80,88]
   for(let x of [0,112]){fill('wall',1,x,16,48,80,n-1);fill('wall',2,x,0,48,16,n-1);fill('wall',8,x+16,32,16,48,n-1)}
   fill('wall',3,48,16,64,16);put('wall',9,48,29,n-1,64,64)
   put('wall',10,56,52,n-1,48,n===1?16:40);put('wall',11,n===1?25:121,53)
  }
 }
 return {size,meta,pieces}
}

const motionData={}
for(const item of catalog.groups.find(g=>g.id==='motion').items){
 const n=+item.id.slice(-2),frames=[]
 for(let d=0;d<ids[item.id].animation.counts.length;d++){
  const row=[]
  for(let f=0;f<item.frames;f++){
   const q=pose(n,f,d)
   if(d===3){
    for(let p of [q.head,q.load,...q.hands,...q.shoulders,...q.feet])p[0]=31-p[0]
   }
   row.push(q)
  }
  frames.push(row)
 }
 motionData[item.id]=frames
}
for(let group of catalog.groups.filter(g=>g.priority===7)){
 const dir=path.join(root,'lowborn/data',group.id)
 fs.mkdirSync(dir,{recursive:true})
 for(const [i,item] of group.items.entries()){
  const {size,meta,pieces}=plan(group.id,i+1,item.name)
  const deps=[...new Set(pieces.map(p=>p[0]))]
  const file=group.path.replace('{id}',item.id)
  if(group.id==='actions'){
   meta.poses=motionData[deps[0]].map(row=>meta.sequence.map(f=>row[f]))
   // Only replace pixels changed by fixing the arms or removing the baked bread.
   const m=+deps[0].slice(-2)
   meta.patches=meta.poses.map((row,d)=>meta.sequence.map(f=>{
    const body=action=>character(create('motion',m),m,f,d,undefined,action).rows()
    const before=body(0),after=body(i+1),patch=[]
    for(let y=0;y<40;y++)for(let x=0;x<32;x++)if(before[y][x]!==after[y][x])
     patch.push([x,y,colors[after[y][x]]||'#00000000'])
    return patch
   }))
  }
  const lines=['[gd_resource type="Resource" load_steps='+(deps.length+2)+' format=3]','',
    '[ext_resource type="Script" path="res://data/art_recipe.gd" id="1"]',
    ...deps.map((key,j)=>'[ext_resource type="Texture2D" path="'+ids[key].export+'" id="'+(j+2)+'"]'),
    '','[resource]','script = ExtResource("1")','code = "'+item.id+'"','title = "'+item.name+'"',
    'size = Vector2i('+size.join(', ')+')','details = '+JSON.stringify(meta),
    'textures = Array[Texture2D](['+deps.map((key,j)=>'ExtResource("'+(j+2)+'")').join(', ')+'])',
    'parts = '+JSON.stringify(pieces.map(([key,...args])=>[deps.indexOf(key),...args]))]
  fs.writeFileSync(path.join(dir,item.id+'.tres'),lines.join('\n')+'\n')
  records[item.id]={status:'erstellt',export:file,depends:deps}
 }
 fs.writeFileSync(path.join(out,group.id+'.records'),JSON.stringify(Object.fromEntries(Object.entries(records).filter(([k])=>k.startsWith(group.id+'_')))))
}
fs.writeFileSync(path.join(root,'lowborn/data/motion_anchors.json'),JSON.stringify(motionData,null,0)+'\n')
// Keep the proof viewer offline and independent of the development tree.
const groups=['buildings','interiors','town','people','actions','views','audio',
 ...catalog.groups.filter(g=>g.priority<=6).map(g=>g.id)]
const gallery=groups.map(group=>{
 const g=catalog.groups.find(t=>t.id===group)
 return g.items.flatMap(item=>Array.from({length:1+g.variantsPerSource},(_,v)=>{
  const key=item.id+(v?'~'+v:''),info=ids[key]||{}
  const file=g.path.replace('{id}',item.id+(v?'_v'+v:''))
  const entry={path:file,name:item.name+(v?' V'+v:''),frames:item.frames}
  if(info.animation)Object.assign(entry,{dirs:info.animation.counts.length,ms:info.animation.ms})
  if(group==='actions')Object.assign(entry,{dirs:4,ms:[135,250,165][Number(item.id.slice(-2))-1]})
  if(group==='buildings')Object.assign(entry,{frames:3,ms:700})
  return entry
 }))
})
fs.writeFileSync(path.join(root,'lowborn/data/gallery.json'),JSON.stringify(gallery)+'\n')
console.log(Object.keys(records).length,'recipes')
