const fs=require('fs')
const {PNG}=require('./bone_lib.cjs')
const {GIFEncoder,quantize,applyPalette}=require('../tools/ob/node_modules/gifenc')
const base='qa/local/'
const read=name=>PNG.sync.read(fs.readFileSync(base+name+'.png'))
const poses=read('poses'), eight=read('eight')
function enlarge(src,z,y=0,h=src.height){
  const dst=new PNG({width:src.width*z,height:h*z})
  for(let j=0;j<h;j++) for(let x=0;x<src.width;x++){
    const c=src.data.readUInt32BE(4*((y+j)*src.width+x))
    const bg=(Math.floor(x/128)+Math.floor(j/112))%2?0x203940ff:0x182f35ff
    for(let u=0;u<z;u++) for(let v=0;v<z;v++)
      dst.data.writeUInt32BE(c&255?c:bg,4*((j*z+v)*dst.width+x*z+u))
  }
  return dst
}
fs.writeFileSync(base+'eight-large.png',PNG.sync.write(enlarge(eight,3)))
const gif=GIFEncoder()
for(let i=0;i<16;i++){
  const frame=enlarge(poses,2,112*i,112)
  const palette=quantize(frame.data,256)
  gif.writeFrame(applyPalette(frame.data,palette),frame.width,frame.height,{palette,delay:260})
}
gif.finish()
fs.writeFileSync(base+'actions.gif',gif.bytes())

// Keep the ground line fixed so lift and landing are visible at native timing.
const motion=read('motion')
const preview=GIFEncoder()
for(let i=0;i<8;i++){
  const frame=new PNG({width:184,height:168})
  for(let row=0;row<4;row++){
    const dx=row%2*92,dy=Math.floor(row/2)*84
    for(let y=0;y<84;y++)for(let x=0;x<92;x++){
      const color=motion.data.readUInt32BE(4*((row*112+y+6)*1024+i*128+18+x))
      const ground=((x-46)/15)**2+((y-78)/2.5)**2<=1
      frame.data.writeUInt32BE(color&255?color:ground?0x0d2026ff:row===1||row===2?0x203940ff:0x182f35ff,4*((dy+y)*184+dx+x))
    }
  }
  const scaled=enlarge(frame,4)
  const palette=quantize(scaled.data,256)
  preview.writeFrame(applyPalette(scaled.data,palette),scaled.width,scaled.height,{palette,delay:85})
  if(i===3)fs.writeFileSync(base+'apex.png',PNG.sync.write(scaled))
}
preview.finish()
fs.writeFileSync(base+'motion.gif',preview.bytes())
