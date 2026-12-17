const {colors,catalog,canvas,create}=require('./base.cjs')
const recipes=['ground','build','indoors','cast','icons','effects']
function draw(g,n,v=0,f=0,d=0){
 const t=create(g,n,v,f,d)
 require('./'+recipes[gPriority[g]-1]+'.cjs')(t,g,n,v,f,d)
 return t.rows()
}
const gPriority=Object.fromEntries(catalog.groups.map(g=>[g.id,g.priority]))
function sheet(g,n,v,frames){
 const dirs=g==='motion'&&![10,12].includes(n)?4:1
 let rows=[]
 for(let d=0;d<dirs;d++){
  const poses=Array.from({length:frames},(_,f)=>draw(g,n,v,f,d))
  rows.push(...poses[0].map((_,y)=>poses.map(frame=>frame[y]).join('')))
 }
 const w=rows[0].length/frames,h=rows.length/dirs
 if(rows.some(row=>row.length!==w*frames||[...row].some(c=>c!=='.'&&!colors[c])))throw Error(g+n+' invalid pixels')
 return {rows,w,h,dirs}
}
if(require.main===module){
 console.log(JSON.stringify(colors))
 for(const group of catalog.groups){
  const g=group.id
  if(group.priority>6||!process.argv.slice(2).some(x=>x===g||x==group.priority))continue
  for(let [i,item] of group.items.entries()){
   for(let v=0;v<=group.variantsPerSource;v++){
    const {id,frames,name}=item
    const path=group.path.replace('{id}',id+(v?'_v'+v:''))
    console.log(JSON.stringify({g,id,frames,name,path,v,...sheet(g,i+1,v,frames)}))
   }
  }
 }
}
module.exports={draw,sheet}
