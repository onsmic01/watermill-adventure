import {loadEffect,renderFrames,spriteSheet,save} from '../../pixelfx/tools/lib/fxlib.mjs'
const map={}
for(const id of 'ice/ice-lance fire/fireball fire/flamethrower water/whirlpool holy/holy-pillar lightning/thunderclap ice/frost-nova explosions/small-explosion water/splash shadow/dark-explosion holy/feather-burst arcane/mana-burst lightning/zap-hit nature/earth-spike impacts/ground-slam lightning/lightning-strike water/water-orb shadow/void-orb'.split(' ')){
 const fx=await loadEffect(id), name=id.split('/')[1]
 await adapt(fx,name)
 console.log(name,fx.meta.size,fx.meta.origin,fx.meta.duration,fx.meta.loop,fx.meta.desc)
 const r=renderFrames(fx,{fps:24,actor:false,bg:'none',options:name==='mana-burst'?{palette:['#260e49','#521882','#8437b1','#cd429c','#ff759b','#ffc880','#fff2bf','#ffffff']}:name==='whirlpool'?{palette:['#092657','#04559a','#0589cb','#079cdb','#17c6fa','#71eaff','#c2faff','#ffffff']}:{}}), s=spriteSheet(fx,r,name)
 save('project/fx/'+name+'.png',s.png)
 map[name]=s.json.meta.pixelfx
}
save('project/spells.json',JSON.stringify(map,null,2))


import {smokePuff} from '../../pixelfx/src/fx/fire/_lib.js'
import {hex} from '../../pixelfx/src/core/index.js'
const meta={name:"Cooling smoke",size:[48,48],origin:[24,24],duration:1,loop:false,fps:24,options:{}}
const mod={meta,draw(p,t){smokePuff(p,0,0,1-t,12,hex("#bdb2aa"),true,1.24)}}
const fx={mod,meta,id:"fire/smoke"}
const smoke=spriteSheet(fx,renderFrames(fx,{fps:24,bg:"none",actor:false}),'smoke')
save('project/fx/smoke.png',smoke.png)
map.smoke=smoke.json.meta.pixelfx
save('project/spells.json',JSON.stringify(map,null,2))




import {readFileSync} from "node:fs"
import {pathToFileURL} from "node:url"
async function adapt(fx,name){
 if(!['holy-pillar','mana-burst','water-orb','thunderclap','dark-explosion','ground-slam','lightning-strike','small-explosion'].includes(name))return
 const src=readFileSync(fx.file,'utf8').replace(/from "(.+?)"/g,(_,p)=>'from "'+new URL(p,pathToFileURL(fx.file)).href+'"')
     .replace(/^\s*(?:for \(const r of rings\) floorRing|sigil|ring)\(p, .*?(true|false)\);/gm,'').replace(/p\.ring\(.+?;$/gm,'void 0;').replace(/  \/\/ drips:[\s\S]*/, '}\n')
 fx.mod={...await import('data:text/javascript;base64,'+Buffer.from(src).toString('base64')),meta:fx.meta}
 if(name==='water-orb')delete fx.mod.drawBack
}

function custom(name,size,origin,draw){
 const meta={name,size,origin,duration:1,loop:true,fps:24,options:{}}
 const fx={mod:{meta,draw},meta,id:'arena/'+name}
 const s=spriteSheet(fx,renderFrames(fx,{fps:24,actor:false,bg:'none'}),name)
 save('project/fx/'+name+'.png',s.png)
 map[name]=s.json.meta.pixelfx
}
const {PI,sin,cos}=Math, tau=2*PI
for(const [name,colors] of Object.entries({
 comet:'5a286e ac378d f95888 ff9d64 fff09e ffffff',
 ray:'ae5425 e79226 ffc04a ffe39b fff9cc ffffff',
 surge:'12396d 1863b9 039ae7 51cffa a9f6ff ffffff',
 shade:'230d3a 441462 7130b7 b854d6 f9a8ff fffaff'
})){
 const c=colors.split(' ').map(v=>hex('#'+v))
 custom(name,[140,64],[112,32],(p,t)=>{
  const a=t*tau
  p.glowLine(-80,0,0,0,24,c[2],.26)
  for(let j=0;j<6;j++) for(let i=90;i>=2;i--){
   const v=i/90,k=1-v,y=sin(v*7+a+j*2.3)*(4+v*9)+sin(i*.28+j+a*2)*2
   p.circle(-i,y,k*(5-j*.55),c[j<3?1:j-1],k*.75)
  }
  for(let j=0;j<54;j++){
   const u=(t+j*.618)%1,x=-u*106,y=sin(41*j+u*4)*(8+u*17)
   p.line(x,y,x+2+4*(1-u),y+cos(j),c[2+j%4],1-u)
  }
  if(name==='surge'||name==='shade')return
  p.glow(0,0,27,c[3],.8)
  for(let i=0;i<3;i++){
   const r=(19+sin(a*2)*2)*(1-i*.25)
   let pts=[]
   for(let j=0;j<16;j++){
    const b=j*PI/8+(name==='ray'?0:a),l=j%2?r*.27:j%4?r*.56:r
    pts.push([cos(b)*l,sin(b)*l*(name==='ray'?.52:1)])
   }
   p.poly(pts,c[i+3])
  }
 })
}
custom('drain',[256,60],[0,30],(p,t)=>{
 for(let j=0;j<6;j++)for(let x=0;x<256;x++){
  const u=x/256,k=sin(PI*u),a=u*14-t*tau+j*2.1
  const y=k*(sin(a)*10+sin(6*u+t*tau)*5+sin(3*a+j)*2)
  const r=1.7+1.5*sin(2*a+j)
  p.glow(x,y,10,hex('#8c18a2'),.06)
  p.circle(x,y,r+1,hex('#230b40'),.75)
  p.circle(x,y,r,hex(j%2?'#a04aff':'#cf288e'),.8)
  if(r>1.6)p.dot(x,y-1,hex(j%2?'#ffd1ff':'#ff8bc4'))
 }
})
save('project/spells.json',JSON.stringify(map,null,2))
