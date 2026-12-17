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
