const fs=require('fs'),{createCanvas}=require('@napi-rs/canvas')
let seed=93,R=()=>((seed=seed*16807%2147483647)/2147483647),S=[-1,1],P=Math.PI,cos=Math.cos,sin=Math.sin
let cv=createCanvas(1024,1024),ctx=cv.getContext('2d')
function rect(c,x,y,w,h){ctx.fillStyle=c;ctx.fillRect(x,y,w,h)}
function poly(c,points){ctx.fillStyle=c;ctx.beginPath();for(let pt of points)ctx.lineTo(...pt);ctx.closePath();ctx.fill()}
let textures={}
function texture(n){textures[n]=cv.toBuffer('image/png')}
rect('#25424a',0,0,1024,1024)
for(let j=-1;j<8;j++)for(let k=-1;k<=8;k++){
let x=k*128+(j%2)*64,y=j*128,h=138+R()*9
let g=ctx.createLinearGradient(x,y,x+14,y+h)
g.addColorStop(0,'#234852');g.addColorStop(.44,['#3b7174','#397071','#466f72','#477879','#497e7c','#387071'][Math.floor(R()*6)]);g.addColorStop(1,'#52857d')
let shape=[[x+1,y+19],[x+126,y+18],[x+124,y+h-18],[x+103,y+h-4],[x+35,y+h],[x+4,y+h-15]]
poly('#1c4349',shape.map(([u,v])=>[u,v+10]));poly(g,shape)
poly('#b1c99c55',[[x+7,y+h-16],[x+36,y+h-5],[x+104,y+h-9],[x+121,y+h-18],[x+101,y+h-4],[x+35,y+h]])
for(let a=0;a<14;a++){let u=x+7+R()*108,v=y+50+R()*68;poly(a%2?'#ccdfa91a':'#183e4c1a',[[u,v],[u+R()*13,v-32*R()],[u+3,v+10]])}}
texture('Slate')
for(let mat of ['Timber','Lime']){
rect('#f2eee6',0,0,1024,1024)
for(let i=0;i<7600;i++){
let x=R()*1024,y=R()*1024,w=R()*(mat==='Timber'?450:55),h=1+R()*(mat==='Timber'?9:34)
poly(i%2?(mat==='Timber'?'#52251c37':'#9b695211'):'#fffffa45',[[x,y],[x+w*.6,y-h],[x+w,y-6],[x+w*.46,y+h*.23]])}
texture(mat)}
let colors={wall:'ffe5ba',pl:'fff1cc',oak:'78402d',cut:'a86238',lite:'c7864b',deep:'422c2b',under:'342834',slate:'ffffff',cap:'244854',copper:'56968a',gold:'dca04f',sun:'f2cc7b',glass:'34566a',sky:'6cb1b4',white:'fff4dc',stone:'998b78',rock:'cbb99c',sand:'e6d6b3',red:'973e38',ruby:'b54937',cloth:'8a2930',lit:'ffbd54',blue:'233b4c'}
let group='Hall',data={}
const add=(a,b)=>a.map((v,i)=>v+b[i]),sub=(a,b)=>a.map((v,i)=>v-b[i]),mul=(a,t)=>a.map(v=>v*t),unit=a=>mul(a,1/Math.hypot(...a)),cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a]
function face(c,vs,uv=null){
let m=c==='slate'?'Slate':['oak','deep','cut','lite'].includes(c)?'Timber':['wall','pl','sand','rock','stone'].includes(c)?'Lime':'Paint'
let d=((data[group]??={})[m]??={p:[],n:[],u:[],c:[],i:[]})
let a=vs[0],b=sub(vs[1],a),e=sub(vs.at(-1),a),n=unit(cross(b,e)),i=d.p.length/3
let q=colors[c].match(/../g).map(v=>(parseInt(v,16)/255)**1.51)
vs.forEach((v,k)=>{d.p.push(...v);d.c.push(...q);d.n.push(...n);d.u.push(...(uv?uv[k]:[[0,0],[Math.hypot(...b)/3,0],[Math.hypot(...b)/3,Math.hypot(...e)/2],[0,Math.hypot(...e)/2]][k%4]))})
for(let k=1;k<vs.length-1;k++)d.i.push(i,i+k,i+k+1)}
function box(c,o,u,v,w){
let at=(i,j,k)=>add(o,add(mul(u,i/2),add(mul(v,j/2),mul(w,k/2))))
for(let s of S){face(c,[at(-1,-s,s),at(1,-s,s),at(1,s,s),at(-1,s,s)])
face(c,[at(s,-1,-s),at(s,1,-s),at(s,1,s),at(s,-1,s)])
face(c,[at(-s,s,-1),at(-s,s,1),at(s,s,1),at(s,s,-1)])}}
let B=(c,x,y,z,w,h,d)=>box(c,[x,y,z],[w,0,0],[0,h,0],[0,0,d])
function beam(c,a,b,w,d=w){let u=sub(b,a),v=unit(cross(Math.abs(unit(u)[2])>.96?[0,1,0]:[0,0,1],u));box(c,mul(add(a,b),.5),u,mul(v,w),mul(unit(cross(u,v)),d))}
function F(c,z,pts){let vs=pts.map(([x,y])=>[x,y,z]);if(cross(sub(vs[1],vs[0]),sub(vs.at(-1),vs[0]))[2]<0)vs.reverse();face(c,vs)}
function disk(c,x,y,z,r,k=24){F(c,z,Array.from({length:k},(_,i)=>[x+r*cos(2*P*i/k),y+r*sin(2*P*i/k)]))}
function arch(c,x,y,z,r,h){F(c,z,[[x-r,y],[x+r,y],...Array.from({length:17},(_,j)=>[x+r*cos(j*P/16),y+h+r*sin(j*P/16)])])}
function ring(c,x,y,z,r,t,k=16,angle=P){
for(let j=0;j<k;j++){let a=j*angle/k,b=a+angle/k,pt=(f,v)=>[x+f*cos(v),y+f*sin(v)];F(c,z,[pt(r,a),pt(r,b),pt(r-t,b),pt(r-t,a)])}}
function ridge(a,b,w){beam('deep',a,b,w+.09);for(let j=0;j<Math.ceil(Math.hypot(...sub(b,a))/.77);j++){let pt=f=>add(a,mul(sub(b,a),(j+f)/Math.ceil(Math.hypot(...sub(b,a))/.77)));beam('copper',add(pt(0),[0,.1,0]),add(pt(.96),[0,.1,0]),w)}}
function roof(x,y,z,span,depth,rise,front=false){
for(let s of S){
let at=(u,v)=>front?[x+s*v*span,y+rise*(1-v),z+u]:[x+u,y+rise*(1-v),z+s*v*span]
let a=at(-depth/2,0),b=at(depth/2,0),c=at(depth/2,1),d=at(-depth/2,1)
let pts=[a,b,c,d],u=depth/5.6,v=Math.hypot(span,rise)/4.5,uv=[[0,0],[u,0],[u,v],[0,v]]
if(cross(sub(b,a),sub(d,a))[1]<0){pts.reverse();uv.reverse()}
face('slate',pts,uv)
face('deep',pts.map(t=>add(t,[0,-.14,0])).reverse())
beam('deep',add(c,[0,-.18,0]),add(d,[0,-.18,0]),.38)
beam('cut',c,d,.15)
for(let f of S){let a=at(f*depth/2,0),b=at(f*depth/2,1.015)
beam('oak',add(a,[0,-.12,0]),add(b,[0,-.12,0]),.4,.34)
beam('lite',a,b,.12,.36)
if(front&&f>0)beam('gold',add(a,[0,-.23,.19]),add(b,[0,-.23,.19]),.075)}
}ridge(front?[x,y+rise,z-depth/2-.15]:[x-depth/2-.2,y+rise,z],front?[x,y+rise,z+depth/2+.17]:[x+depth/2+.2,y+rise,z],.32)}
function window(x,y,z,r=.82,h=1.35){
arch('deep',x,y,z,r+.18,h);arch('cut',x,y+.08,z+.03,r+.105,h-.08);arch('glass',x,y+.16,z+.05,r,h-.16)
for(let s of S){B('oak',x+s*(r+.07),y+h*.5,z+.08,.14,h,.18)
B('sky',x+s*r*.52,y+h*.44,z+.07,r*.75,h*.52,.04)}
B('gold',x,y+h,z+.1,r*2,.075,.07);B('lite',x,y+(h+r)/2,z+.12,.09,h+r,.09)
for(let s of S)beam('lite',[x,y+h,z+.11],[x+s*r*.69,y+h+r*.69,z+.11],.07)
B('cut',x,y,z+.06,2*r+.64,.18,.48);B('lite',x,y+.09,z+.08,2*r+.7,.08,.51)}
function badge(x,y,z,k){
let pt=(u,v)=>[x+u*k,y+v*k],f=(c,d,a)=>F(c,z+d,a.map(t=>pt(...t)))
for(let s of S)for(let i=0;i<3;i++){
let v=.22-i*.23,u=1.12-i*.2
f(i===0?'sun':'gold',.03,[[s*.12,v],[s*u,v+.31],[s*(u-.2),v+.03],[s*.12,v-.18]])}
f('white',.05,[[0,1.03],[.12,.67],[.075,-.36],[-.075,-.36],[-.12,.67]])
f('gold',.06,[[-.46,-.51],[0,-.29],[.46,-.51],[0,-.46]])
B('gold',x,y-.6*k,z+.07,.086*k,.4*k,.06);disk('sun',x,y-.8*k,z+.12,.105*k,8)}
// main hall with central projecting nave
for(let [w,d,z,h] of [[21.6,8.8,-1.2,8.35],[7.65,10, .35,9.55]]){
B('wall',0,h/2,z,w,h,d)
for(let y of [1.14,4.58,4.97,h-.31]){B('oak',0,y,z,w+.28,.26,d+.26);B('cut',0,y+.13,z,w+.34,.08,d+.32)}
B('stone',0,.55,z,w+.32,1.1,d+.28)
for(let s of S)for(let t of S)B('deep',s*w/2,h/2,z+t*d/2,.36,h,.36)
for(let t of S)for(let i=0;i<3;i++)B('oak',t*w/2,h/2,z+(i-1)*d/4,.25,h,.28)}
for(let s of S){
for(let x of [4.1,7.35,10.72]){
B('oak',s*x,4.48,3.31,.31,7.93,.34)
B('rock',s*x,.65,3.34,.54,1.3,.6)
for(let y of [4.42,8.13])for(let j of S)if(x+j*1.2<11&&x+j*1.2>4)beam('cut',[s*x,y-1.05,3.39],[s*(x+j*1.1),y,3.39],.19,.18)}
for(let x of [5.72,9.01]){
window(s*x,1.6,3.37,.81,1.45);window(s*x,5.48,3.37,.76,1.52)
for(let j=0;j<3;j++)for(let f=0;f<3;f++)B(['rock','sand','stone'][(j+f)%3],s*(x+(f-1)*.96),.18+j*.344,3.38,.935,.32,.16)}
for(let j=0;j<4;j++)B('oak',s*(4.8+1.77*j),8.02,3.74,.21,.29,1.4)
for(let j=0;j<3;j++){let x=s*10.83,z=-4.1+j*2.9;for(let y of [2.65,6.47]){
B('deep',x,y,z,.22,2.07,1.6);B('glass',s*11,y,z,.13,1.8,1.35);B('lite',s*11.1,y,z,.14,.09,1.35);B('oak',s*11.1,y,z,.15,1.8,.11)}}
face('pl',[[s*10.8,8.25,-5.6],[s*10.8,8.25,3.2],[s*10.8,11.45,-1.2]])
}
group='Roof'
roof(0,8.45,-1.2,5.58,23.24,3.35)
roof(0,9.6,1.82,4.55,8.96,4.18,true)
for(let z of [5.37,-2.68])F('pl',z,[[-3.85,9.38],[3.85,9.38],[0,13.67]])
for(let s of S){
beam('deep',[0,13.46,5.51],[s*3.94,9.53,5.51],.3,.33)
for(let x of [1.3,2.47,3.45])B('oak',s*x,9.53+(3.85-x)*.47,5.46,.18,(3.85-x)*.94,.18)
B('oak',s*3.61,5.03,5.41,.42,9.65,.55)
beam('oak',[s*3.6,7.6,5.56],[s*2.08,9.34,5.56],.29)
}
B('deep',0,9.48,5.48,8.34,.4,.47)
B('cut',0,9.63,5.54,8.4,.12,.57)
B('oak',0,11.45,5.59,.32,3.84,.26)
disk('deep',0,10.91,5.78,1.37);disk('gold',0,10.91,5.81,1.23);disk('glass',0,10.91,5.85,1.12)
for(let j=0;j<8;j++){let a=P*j/4;beam('lite',[0,10.91,5.9],[1.1*cos(a),10.91+1.1*sin(a),5.9],.075)}
disk('sun',0,10.91,5.99,.35,8)
// octagonal bell tower and spire
group='Belfry'
function cone(y,r,h,q,c,n=8,z=-2.63){
y+=.75;let pt=(j,r,y)=>[r*sin((j+.5)*2*P/n),y,z+r*cos((j+.5)*2*P/n)]
for(let j=0;j<n;j++){
let a=pt(j,r,y),b=pt(j+1,r,y),d=pt(j,q,y+h),e=pt(j+1,q,y+h)
face(c,[a,b,e,d],[[0,1],[.43,1],[.32,0],[.11,0]])
if(c==='slate')beam('copper',a,d,.1)
}}
cone(10,2.11,3.4,2.11,'pl');cone(13.12,2.23,.39,2.23,'oak')
cone(13.48,2.38,.28,2.17,'gold')
for(let j=0;j<8;j++){let a=(j+.5)*P/4;B('oak',1.84*sin(a),15.56,-2.63+1.84*cos(a),.27,2.4,.27)}
for(let y of [14.48,16.55])face('deep',Array.from({length:8},(_,j)=>[2.15*sin((j+.5)*P/4),y,-2.63+2.15*cos((j+.5)*P/4)]));cone(14.02,.94,.29,.65,'gold');cone(14.31,.65,.76,.55,'lite');cone(15.07,.55,.33,.07,'gold')
cone(15.76,2.44,.28,2.48,'deep');cone(16.04,2.65,1.02,1.47,'slate');cone(17.06,1.47,2.26,.09,'slate')
cone(19.18,.21,.31,.21,'gold');cone(19.49,.19,.55,.02,'sun')
B('gold',0,20.89,-2.63,.065,1.57,.065)
F('red',-2.63,[[0,21.55],[1.3,21.38],[2.07,21.53],[1.58,20.91],[.87,20.8],[0,20.94]])
group='Entrance'
for(let j=0;j<3;j++){B('stone',0,.12+.24*j,6.25-.27*j,6.45-j*.43,.24,1.5-.54*j);B('rock',0,.218+.24*j,6.25-.27*j,6.54-j*.43,.07,1.54-.54*j)}
B('pl',0,5.18,5.61,6.81,8.16,.19)
arch('under',0,.72,5.74,2.38,2.72);ring('stone',0,3.44,5.94,2.39,.6)
for(let s of S){
for(let j=0;j<5;j++)B(j%2?'rock':'sand',s*2.12,.986+j*.54,5.91,.62,.52,.63)
for(let j=0;j<2;j++)B('stone',s*3.57,.69+j*.82,5.54,.75,.79,.85)
B('sand',s*2.13,3.38,5.98,.81,.21,.75)
B('gold',s*1.72,2.09,5.81,.1,2.78,.14)
B('oak',s*3.5,5,5.65,.39,7.63,.49)
B('deep',s*2.92,3.74,6.07,.16,1.14,.78)
B('lit',s*2.92,3.27,6.43,.43,.73,.43)
for(let k of S){B('deep',s*2.92,3.27+k*.41,6.43,.56,.12,.56);B('gold',s*2.92+k*.19,3.27,6.66,.055,.74,.05)}
}
for(let j=0;j<15;j++){
let a=P*(j+.03)/15,b=P*(j+.97)/15,r=j===7?2.6:2.4,pt=(u,v)=>[u*cos(v),3.44+u*sin(v)]
F(j%2?'rock':'sand',6.24,[pt(1.81,a),pt(r,a),pt(r,b),pt(1.81,b)])
}
ring('gold',0,3.44,5.89,1.77,.1)
for(let s of S){
group=s===1?'Door_R':'Door_L'
for(let j=0;j<6;j++){
let x=(j+.5)*.273,top=3.44+Math.sqrt(1.66**2-x*x)
B(j%2?'oak':'cut',s*x,(top+.7)/2,5.79,.263,top-.7,.1)}
for(let y of [1.17,3.14]){B('deep',s*.85,y,5.9,1.56,.17,.12);for(let j of [.24,.85,1.45])disk('gold',s*j,y,5.98,.045,8)}
disk('deep',s*.33,2.18,5.97,.23,8);ring('gold',s*.33,2.16,6.02,.16,.047,16,P*2)
}
group='Crest'
B('oak',0,7.6,5.89,5.48,3.07,.24)
for(let j=-5;j<=5;j++)B('cut',j*.46,7.6,6.04,.443,2.68,.08)
for(let s of S){B('gold',0,7.6+s*1.39,6.15,5.3,.1,.09);B('gold',s*2.6,7.6,6.15,.1,2.78,.09)}
disk('deep',0,7.62,6.19,1.68,12);disk('gold',0,7.62,6.2,1.56,12);disk('cap',0,7.62,6.24,1.43,12);badge(0,7.58,6.28,1.25)
for(let s of S){
for(let j=0;j<3;j++)F('sun',6.18,[[s*1.42,7.6-j*.23],[s*(2.49-j*.2),8.27-j*.39],[s*(2.2-j*.2),7.86-j*.39],[s*1.4,7.38-j*.23]])
group='Standards'
let x=s*7.37
B('oak',x,7.89,3.97,.18,.2,1.68)
B('gold',x,7.89,4.66,1.97,.1,.13)
for(let k of S)disk('gold',x+.99*k,7.89,4.72,.114,8)
for(let [c,z,w,h] of [['cloth',4.66,.82,3.53],['gold',4.69,.746,3.65],['ruby',4.71,.675,3.77]]){
F(c,z,[[x-w,7.84],[x+w,7.84],[x+w,h+.64],[x,h],[x-w,h+.64]])}
badge(x,6.35,4.74,.57)
F('gold',4.75,[[x,5.35],[x+.16,4.85],[x,4.35],[x-.16,4.85]])}
function pack(){
let g={asset:{version:'2.0',generator:'Windfield Guild 01'},scene:0,scenes:[{nodes:[0]}],nodes:[{name:'Guild',children:[]}],meshes:[],materials:[],accessors:[],bufferViews:[],buffers:[],images:[],textures:[]},chunks=[],off=0
function push(b){let i=g.bufferViews.length;g.bufferViews.push({buffer:0,byteOffset:off,byteLength:b.length});let pad=Buffer.alloc((4-b.length%4)%4);chunks.push(b,pad);off+=b.length+pad.length;return i}
for(let [i,m] of ['Slate','Timber','Lime','Paint'].entries()){
let pbr={roughnessFactor:.93,metallicFactor:0}
if(textures[m]){g.images.push({bufferView:push(textures[m]),mimeType:'image/png',name:m});g.textures.push({source:i});pbr.baseColorTexture={index:i}}
g.materials.push({name:m,pbrMetallicRoughness:pbr,doubleSided:true})}
function acc(a,n,pos=false){if(!a.every(Number.isFinite))throw Error('invalid');let i=g.accessors.length,v={bufferView:push(Buffer.from(new (n===1?Uint32Array:Float32Array)(a).buffer)),componentType:n===1?5125:5126,count:a.length/n,type:n===1?'SCALAR':'VEC'+n}
if(pos)for(let f of ['min','max'])v[f]=[0,1,2].map(k=>Math[f](...a.filter((_,j)=>j%3===k)))
g.accessors.push(v);return i}
for(let [name,parts] of Object.entries(data)){
let primitives=[];let pivot=name==='Door_L'?[-1.65,.72,5.79]:name==='Door_R'?[1.65,.72,5.79]:[0,0,0]
for(let [key,d] of Object.entries(parts))primitives.push({material:g.materials.findIndex(m=>m.name===key),attributes:{POSITION:acc(d.p.map((v,k)=>v-pivot[k%3]),3,true),NORMAL:acc(d.n,3),TEXCOORD_0:acc(d.u,2),COLOR_0:acc(d.c,3)},indices:acc(d.i,1)})
g.nodes[0].children.push(g.nodes.length);g.nodes.push({name,translation:pivot,mesh:g.meshes.length});g.meshes.push({name,primitives})}
g.buffers.push({byteLength:off});let j=JSON.stringify(g);j+=' '.repeat((4-j.length%4)%4);let ints=(...a)=>Buffer.from(new Uint32Array(a).buffer)
fs.writeFileSync('lab/Guild.glb',Buffer.concat([ints(0x46546c67,2,28+j.length+off,j.length,0x4e4f534a),Buffer.from(j),ints(off,0x004e4942),...chunks]))
console.log(g.nodes.map(n=>n.name),g.accessors.filter(a=>a.type==='SCALAR').reduce((t,a)=>t+a.count/3,0))}
pack()




