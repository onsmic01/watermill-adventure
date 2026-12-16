// Run after qa/bone_frames.gd. Use its untouched SubViewport pixels at integer scale.
const fs=require('fs'), path=require('path')
const {createCanvas,loadImage}=require('../tools/ob/node_modules/@napi-rs/canvas')
const {GIFEncoder,quantize,applyPalette}=require('../tools/ob/node_modules/gifenc')
const source=process.argv[2]||'qa/local/review'
const before=process.argv[3]||'build/Review-R2-c1bce71/review'
const dest=path.join(source,'gallery')
fs.mkdirSync(dest,{recursive:true})
const names=['单手剑','弓箭','魔杖','剑盾']
const ids=['sword','bow','wand','shield']
const dirs=['南','东南','东','东北','北','西北','西','西南']
const gaits=['idle','walk','run']
const mint='#86e1c1',gold='#ffd086',paper='#fbefd7',dark='#10232b'
const cache=new Map()
async function read(dir,body,mode,gait='idle'){
  const file=path.join(dir,[body,mode,gait].join('-')+'.png')
  if(!cache.has(file)) cache.set(file,await loadImage(file))
  return cache.get(file)
}
function panel(width,height){
  const canvas=createCanvas(width,height),c=canvas.getContext('2d')
  c.imageSmoothingEnabled=false
  function rect(x,y,w,h,color){c.fillStyle=color;c.fillRect(x,y,w,h)}
  function label(x,y,s,size=20,color=paper,align='left'){
    c.font='bold '+size+'px "Microsoft YaHei", sans-serif'
    c.fillStyle=color;c.textAlign=align;c.fillText(s,x,y)
  }
  function title(t,r){
    rect(0,0,width,height,dark)
    rect(25,20,5,29,gold)
    label(45,44,t,25)
    label(width-28,43,r,18,mint,'right')
  }
  function cell(pic,v,k,x,y,z,alt){
    const w=108*z,h=100*z
    rect(x,y,w,h,alt?'#203c44':'#193139')
    c.drawImage(pic,128*k+10,v*112+10,108,100,x,y,w,h)
  }
  function save(name){fs.writeFileSync(path.join(dest,name+'.png'),canvas.toBuffer('image/png'))}
  return {title,cell,label,save,raw:()=>c.getImageData(0,0,width,height).data,width,height}
}
async function eight(body){
  const p=panel(3560,1760)
  p.title('水车村   /   '+(body?'男':'女')+'旅人    ·    八向动作','独立试装间     /     4 ×     /     逐帧实机采样')
  for(let v=0;v<8;v++)p.label(310+432*v,99,dirs[v],23,mint,'center')
  for(let m=0;m<4;m++){
    const img=await read(source,body,m)
    p.label(47,315+m*400,names[m],22,gold,'center')
    for(let v=0;v<8;v++)p.cell(img,v,[8,12,13,9][m],94+432*v,118+m*400,4,(v+m)%2)
  }
  p.save(body?'male-eight':'female-eight')
}
async function compare(id,cols){
  const p=panel(112+432*cols.length,932)
  p.title('水车村   /   '+(id==='depth'?'斜前方远手遮挡':'南向道具透视'),'同朝向  ·  同动作帧     /     4 ×')
  for(const [i,[note,b,m,v,k,gait]] of cols.entries()){
    const x=94+432*i
    p.label(x+216,98,note,21,paper,'center')
    for(const [j,folder] of [before,source].entries()){
      const y=115+400*j
      p.cell(await read(folder,b,m,gait),v,k,x,y,4,i%2)
      if(!i)p.label(46,y+196,j?'R3':'R2',20,j?mint:gold,'center')
    }
  }
  p.save('compare-'+id)
}
async function slow(mode){
  const p=panel(1296,726),gif=GIFEncoder()
  let remainder=0
  for(const [g,gait] of gaits.entries()){
    const last=[21,16,16,21][mode]
    const sheets=await Promise.all([0,1].map(b=>read(source,b,mode,gait)))
    for(let k=g?0:7;k<=last;k++){
      const phase=k<8?['待机','行走','奔跑'][g]:k===last?'回位':
        mode===1?['搭箭','拉弦','拉弦','蓄力','蓄力','离弦','出射','收势'][k-8]:
        mode===2?['举杖','举杖','引导','引导','引导','释放','余光','收势'][k-8]:
        k<12?'挥击':k<16?'回锋':'终击'
      p.title('水车村    /    '+names[mode]+'     ·     '+['原地','行走','奔跑'][g],
        phase+'     /     '+(k+1).toString().padStart(2,'0')+'     /     ¼ 速')
      for(let j=0;j<8;j++){
        const v=[0,1,2,3,4,7,6,5][j],x=j%4*324,y=66+Math.floor(j/4)*330
        const b=(j+g)%2
        p.cell(sheets[b],v,k,x,y,3,(j+Math.floor(j/4))%2)
        p.label(x+162,y+322,dirs[v]+'  ·  '+(b?'男':'女'),16,mint,'center')
      }
      const raw=p.raw(),palette=quantize(raw,256)
      const ms=k<8?[800,400,4000/12][g]:k===last?700:last===16?400:k<12?345:k<16?348:392
      const delay=Math.round((ms+remainder)/10)*10
      remainder+=ms-delay
      gif.writeFrame(applyPalette(raw,palette),p.width,p.height,{palette,delay})
    }
  }
  gif.finish()
  fs.writeFileSync(path.join(dest,ids[mode]+'.gif'),gif.bytes())
  console.log('GIF',ids[mode],gif.bytes().length)
}
async function main(){
  for(const body of [0,1]) await eight(body)
  if(fs.existsSync(path.join(before,'0-0-idle.png'))){
    await compare('depth',[['东南 · 跑步',0,0,1,6,'run'],['西南 · 跑步',1,2,7,2,'run'],['东南 · 剑盾',1,3,1,9],['西南 · 拉满',0,1,7,12],['东南 · 拉满',1,1,1,12]])
    await compare('south',[['南 · 待机',0,0,0,0],['南 · 侧挥',0,0,0,8],['南 · 回锋',0,3,0,12],['南 · 释放',1,2,0,13],['南 · 离弦',1,1,0,13]])
  }
  if(process.argv.includes('--stills'))return
  for(let i=0;i<4;i++)await slow(i)
}
main().catch(e=>{console.error(e);process.exitCode=1})
