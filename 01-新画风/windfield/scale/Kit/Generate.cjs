const fs=require('fs')
const colors={oak:'79452e',cut:'ae6539',honey:'d8914f',deep:'472e29',plaster:'ffe3ad',cream:'fff1d4',roof:'356060',edge:'203e46',tile:'437672',brass:'e9ab4a',stone:'91887a',light:'bfb29a',shade:'605f5a',glass:'36505a',blue:'639293',red:'ac4231',warm:'ffbc55',fabric:'28777b'}
let boxes=[]
function b(c,x,y,z,w,h,d,a=0){boxes.push([c,x,y,z,w,h,d,a])}
function save(name){
let chunks=[],g={asset:{version:'2.0',generator:'Windfield | Scale study'},scene:0,scenes:[{nodes:[0]}],nodes:[{name,mesh:0}],meshes:[{primitives:[]}],materials:[],accessors:[],bufferViews:[],buffers:[]},offset=0
function add(data,n){let m=g.accessors.length,buf=Buffer.from(new Float32Array(data).buffer),acc={componentType:5126,type:'VEC3',bufferView:m,count:data.length/3};if(!n){for(let f of ['min','max'])acc[f]=[0,1,2].map(i=>Math[f](...data.filter((_,j)=>j%3==i)))}
g.bufferViews.push({buffer:0,byteOffset:offset,byteLength:buf.length});chunks.push(buf);offset+=buf.length;g.accessors.push(acc);return m}
for(let [key,col] of Object.entries(colors)){
let pos=[],norm=[]
for(let [c,x,y,z,w,h,d,a] of boxes)if(key===c){
let rot=([i,j,k])=>[i,j*Math.cos(a)-k*Math.sin(a),k*Math.cos(a)+j*Math.sin(a)]
for(let i=0;i<3;i++)for(let s of [-1,1])for(let [u,v] of [[-1,-1],[1,-1],[1,1],[-1,-1],[1,1],[-1,1]]){
let p=[0,0,0];p[i]=s;norm.push(...rot(p));p[(i+1)%3]=u*s;p[(i+2)%3]=v
pos.push(...rot(p.map((t,j)=>t*[w,h,d][j]/2)).map((t,j)=>t+[x,y,z][j]))}}
if(!pos.length)continue
g.meshes[0].primitives.push({attributes:{POSITION:add(pos),NORMAL:add(norm,true)},material:g.materials.length})
g.materials.push({name:key,pbrMetallicRoughness:{baseColorFactor:[...col.match(/../g).map(x=>(parseInt(x,16)/255)**2.2),1],metallicFactor:0,roughnessFactor:.9}})}
g.buffers.push({byteLength:offset});let j=JSON.stringify(g);j+=' '.repeat((4-j.length%4)%4)
let ints=(...a)=>Buffer.from(new Uint32Array(a).buffer)
fs.writeFileSync('Kit/'+name+'.glb',Buffer.concat([ints(0x46546c67,2,28+j.length+offset,j.length,0x4e4f534a),Buffer.from(j),ints(offset,0x004e4942),...chunks]));boxes=[]
}
function roof(w,d,y,r){
let a=Math.atan2(r,d/2),l=Math.hypot(d/2,r)
for(let s of [-1,1]){
b('edge',0,y+r/2,0+s*d/4,w,.26,l,s*a)
for(let i=0;i<9;i++){let f=(i+.5)/9;b(i%3?'roof':'tile',0,y+r*(1-f)+.148,s*d*f/2,w-.12,.11,l/9+.025,s*a)}
for(let i=0;i<=Math.round(w/.52);i++)b('tile',(i/Math.round(w/.52)-.5)*(w-.15),y+r/2+.2,s*d/4,.068,.1,l,s*a)
b('cut',0,y-.14,s*d/2,w+.06,.19,.21)
for(let t of [-1,1])b('oak',t*w/2,y+r/2+.07,s*d/4,.17,.37,l+.18,s*a)}
b('edge',0,y+r+.22,0,w+.55,.32,.39)
for(let t of [-1,1])b('brass',t*(w/2+.18),y+r+.25,0,.13,.36,.43)
}
function post(x,y,z,h){b('oak',x,y+h/2,z,.35,h,.38);b('stone',x,y+.27,z,.51,.54,.53);b('light',x,y+.55,z,.56,.11,.57);b('cut',x,y+h-.36,z,.56,.24,.58);b('honey',x,y+h-.55,z,.4,.12,.43)}
function lantern(x,y,z){b('deep',x,y+.56,z,.06,.62,.06);b('warm',x,y,z,.45,.67,.45);for(let t of [-1,1]){b('red',x,y+t*.34,z,.54,.13,.54);b('cut',x+t*.2,y,z+.23,.04,.65,.04)}b('red',x,y-.59,z,.11,.4,.11)}
function win(x,y,z){
b('deep',x,y,z,2.31,2.12,.19)
b('blue',x,y,z+.11,2.05,1.87,.08)
for(let j of [-1,0,1])b('oak',x+j*.53,y,z+.18,.07,1.9,.09)
for(let j of [-.45,.45])b('oak',x,y+j,z+.18,2.11,.08,.1)
b('cut',x,y-1.07,z+.1,2.62,.18,.49)
b('oak',x,y+1.07,z+.08,2.51,.18,.4)
}
function house(n){
let w=n===1?10.8:14.4,d=n===1?7.8:10,z=d/2,h=n*4.5
for(let i=0;i<n;i++){
let y=i*4.5
b('plaster',0,y+2.25,0,w,4.5,d-.3)
for(let s of [-1,1]){
b('cream',0,y+2.25,s*(z-.09),w,4.5,.18)
for(let x of [-w/2, -1.4,1.4,w/2])post(x,y,s*z,4.5)
for(let j of [.23,3.94,4.37])b('oak',0,y+j,s*z,w+.4,.23,.28)
for(let j of [.23,3.94,4.37])b('oak',s*w/2,y+j,0,.27,.23,d)
for(let j of [-1,0,1])post(s*(w/2+.015),y,j*d/4,4.5)
for(let t of [-1,1]){let x=t*(w/4+.7);if(s>0)win(x,y+2.16,z);else b('cut',x,y+2.1,-z,.2,4.2,.23)}
}
if(i)win(0,y+2.16,z)
}
for(let s of [-1,1]){
let r=n===1?2.42:2.94;for(let j=0;j<30;j++)b('plaster',s*(w/2-.1),h+(j+.5)*r/30,0,.2,r/30,Math.min(d,(d+1.85)*(1-j/30)))
b('cut',s*1.21,1.86,z+.18,.26,3.72,.36)
b('oak',s*.53,1.83,z+.085,1.05,3.66,.16)
for(let i=0;i<5;i++)b('cut',s*(.13+i*.2),1.83,z+.18,.177,3.55,.07)
for(let j of [.35,2.91,3.35])b('deep',s*.54,j,z+.23,1.06,.12,.08)
b('brass',s*.21,1.54,z+.28,.13,.21,.11)
b('oak',s*1.91,3.95,z+.33,.16,.16,.9);lantern(s*1.91,3.09,z+.55)
}
b('oak',0,3.81,z+.19,2.98,.3,.54)
b('light',0,.07,z+.39,2.91,.14,.83)
if(n===2){b('oak',0,4.51,z+.77,w+.5,.26,1.85);for(let s of [-1,1])post(s*(w/2-.15),0,z+1.43,4.5)
for(let j=-14;j<=14;j++)b('cut',j*.5,5.17,z+1.49,.11,1.22,.12)
b('oak',0,5.84,z+1.49,w+.38,.16,.25)
for(let j=-2;j<=2;j++)b(j%2?'cream':'fabric',j*.57,4,z+1.66,.56,.67,.08)}
roof(w+1.74,d+1.85,h+.11,n===1?2.42:2.94)
save(n===1?'01_Cottage':'02_Inn')}
house(1);house(2)
for(let s of [-1,1]){post(s*2.48,0,0,4.94);lantern(s*2.96,3.42,.12)}
b('oak',0,4.5,0,6.7,.48,.53);b('cut',0,4.86,0,7,.19,.75);roof(7.4,3,5.16,1.08);save('03_Gate')
for(let s of [-1,1]){b('oak',s*2.12,.77,0,.26,1.54,.26);b('honey',s*2.12,1.55,0,.32,.12,.32)}
for(let y of [.46,1.18])b('cut',0,y,0,4.5,.22,.17)
for(let i=-3;i<=3;i++)b('oak',i*.52,.83,-.11,.25,1.24,.12)
save('04_Fence')
for(let j=0;j<4;j++){b('stone',0,.135*(j+1),.81-j*.54,4.5,.27*(j+1),.54);b('light',0,.27*(j+1)-.045,.81-j*.54,4.58,.09,.56)}
save('05_Steps')


