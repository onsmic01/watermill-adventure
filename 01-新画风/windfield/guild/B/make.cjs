const fs=require('fs'),{createCanvas}=require('@napi-rs/canvas')
let seed=93,R=()=>((seed=seed*16807%2147483647)/2147483647),S=[-1,1],P=Math.PI,cos=Math.cos,sin=Math.sin
let cv=createCanvas(1024,1024),ctx=cv.getContext('2d')
function rect(c,x,y,w,h){ctx.fillStyle=c;ctx.fillRect(x,y,w,h)}
function poly(c,points){ctx.fillStyle=c;ctx.beginPath();for(let pt of points)ctx.lineTo(...pt);ctx.closePath();ctx.fill()}
let textures={}
function texture(n){textures[n]=cv.toBuffer('image/png')}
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
let m=c==='slate'?'Slate':['oak','deep','cut','lite'].includes(c)?'Timber':['wall','pl','sand','rock','stone','pine','jade','mint','russet','berry','denim','flax','moss'].includes(c)?'Lime':'Paint'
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

Object.assign(colors,{pine:'28575a',jade:'42817a',mint:'73ada0',denim:'304d5a',russet:'b86236',berry:'a93b31',flax:'f3d7a3',moss:'748e66',hide:'89422d',amber:'ffac4d',linen:'ffe6b0',ocean:'275670'})
const mix=(a,b,t)=>add(mul(a,1-t),mul(b,t))
function tube(c,a,b,r,q=r,n=16,cap=true){
let w=unit(sub(b,a)),u=unit(cross(w,Math.abs(w[1])>.94?[0,0,1]:[0,1,0])),v=cross(w,u)
let pt=(o,s,j)=>add(o,add(mul(u,s*cos(j*2*P/n)),mul(v,s*sin(j*2*P/n))))
let A=[],D=[]
for(let j=0;j<n;j++){let a0=pt(a,r,j),b0=pt(b,q,j);A.push(a0);D.push(b0);face(c,[a0,pt(a,r,j+1),pt(b,q,j+1),b0])}
if(cap){face(c,A.reverse());face(c,D)}}
function line(c,pts,r,n=7){for(let j=1;j<pts.length;j++)tube(c,pts[j-1],pts[j],r,r,n,false)}
function hull(c,x,z,layers,n=40,p=.48){
let sp=a=>Math.sign(a)*Math.abs(a)**p
let pts=layers.map(([y,w,d,dx=0,dz=0])=>Array.from({length:n},(_,j)=>[x+dx+w*sp(sin(j*2*P/n)),y,z+dz+d*sp(cos(j*2*P/n))]))
face(c,pts[0].slice().reverse())
for(let j=1;j<pts.length;j++)for(let i=0;i<n;i++){let k=(i+1)%n;face(c,[pts[j-1][i],pts[j-1][k],pts[j][k],pts[j][i]])}
face(c,pts.at(-1))}
function roundWindow(x,y,z,r){
for(let [i,c] of ['deep','lite','gold','blue','amber'].entries())tube(c,[x,y,z+i*.055],[x,y,z+.06+i*.055],r*[1.12,1,.9,.84,.75][i],undefined,24)
let h=z+.36
for(let j of S){
beam('oak',[x+j*r*.265,y-r*.72,h],[x+j*r*.265,y+r*.72,h],r*.115)
beam('oak',[x-r*.72,y+j*r*.22,h],[x+r*.72,y+j*r*.22,h],r*.108)}
B('cut',x,y-r*1.02,z+.1,r*2.39,.2,.69)
B('lite',x,y-r*.93,z+.19,r*2.44,.07,.6)}
// stitched travelling pack
group='Rucksack'
hull('jade',0,-.86,[[.3,6.4,3.64],[1.1,7.3,4.1],[5.4,7.7,4.58],[9.7,7.25,4.15],[11.16,6.67,3.42],[11.74,5.9,2.75]])
hull('deep',0,-.8,[[0,6.93,4.06],[.35,7.31,4.22],[1.38,7.46,4.36],[1.53,7.3,4.21]])
hull('oak',0,3.86,[[.02,5.9,1.66],[.45,6.33,1.85],[5.62,6.37,1.8],[6.5,5.98,1.49],[7.22,5.34,1.1]],40,.32)
hull('russet',0,3.86,[[.89,6.4,1.85],[4.94,6.5,1.84],[5.62,6.4,1.69]],44,.33)
hull('deep',0,3.71,[[5.22,6.5,1.96],[5.44,6.7,2.07],[5.76,6.66,2.03],[6.3,6.1,1.67]])
hull('jade',0,3.66,[[5.6,6.72,2.16],[5.82,6.74,2.14],[6.75,6.09,1.82],[7.28,5.28,1.06]])
for(let s of S){
roundWindow(s*4.57,3.09,5.64,1.18)
for(let j=0;j<11;j++)B('linen',s*(3+j*.28),5.04,5.73,.145,.05,.035)
for(let j=0;j<4;j++)B('cut',s*(3.2+j*.8),.49,5.65,.75,.67,.27)}
// curving flap over the pack
group='Flap'
function flap(x,j){
let f=(x/7.63)**2,k=Math.abs(x/7.63)**6
let [y,z]=[[7.06+1.43*f,4.93-1.24*k],[7.36+1.43*f,5.05-1.24*k],[9.76+.27*f,4.51-.85*k],[11.41-.26*f,3.62-.51*k],[12.15-.52*f,2.19],[12.4-.6*f,.51],[12.14-.63*f,-3.19],[11.5-.68*f,-4.72],[10.36,-5.24]][j];return [x,y,z]}
for(let i=0;i<36;i++){
let x=(i-18)*7.63/18,X=(i-17)*7.63/18
for(let j=0;j<8;j++)face(j===0?'pine':j===3?'jade':'jade',[flap(x,j),flap(X,j),flap(X,j+1),flap(x,j+1)])
for(let j of [0,1])line(j?'lite':'deep',[flap(x,j),flap(X,j)],j?.069:.18)
let f=a=>add(mix(flap(a,1),flap(a,2),.116),[0,0,.04]);line('linen',[f(x),f(x+.245)],.026)}
for(let s of S){
let e=Array.from({length:9},(_,i)=>flap(7.63*s,i))
line('oak',e,.14)
for(let j=0;j<8;j++)face('pine',[e[j],e[j+1],add(e[j+1],[-s*.89,-1.05,-.42]),add(e[j],[-s*.89,-1.05,-.42])])
let x=s*4.57
let path=[[x,6.09,5.9],[x,7.4,5.36],...Array.from({length:6},(_,i)=>add(flap(x,i+1),[0,i>=3?.13:0,i<3?.23:.1]))]
for(let j=1;j<path.length;j++){
let a=path[j-1],b=path[j]
let side=t=>[t*.56,0,0]
face('oak',[add(a,side(-1)),add(a,side(1)),add(b,side(1)),add(b,side(-1))])
for(let t of S)line('lite',[add(a,side(t)),add(b,side(t))],.066)}
for(let t of S){B('gold',x+t*.74,8.64,5.32,.15,1.42,.18);B('sun',x,8.64+t*.65,5.32,1.59,.15,.2)}
B('gold',x,8.59,5.39,.17,1.05,.17)
for(let y of [6.39,7.04,9.86,10.46])disk('gold',x,y,y<8?5.87-(y-6.39)*.42:4.93-(y-9.86)*.42,.122,10)}
// rolled quilt, wound ends
group='Bedroll'
let mid=[-.53,13.44,-1.42],dir=unit([1,.032,-.205]),other=unit(cross(dir,[0,1,0])),up=cross(other,dir)
let at=(a,r=0,t=0)=>add(add(mid,mul(dir,a)),add(mul(other,r*cos(t)),mul(up,r*sin(t))))
function roll(c,a,b,r,q=r){tube(c,at(a),at(b),r,q,36)}
roll('berry',-8.05,8.05,1.96)
for(let s of S){
roll('ruby',s*7.61,s*8.29,1.98,1.88)
roll('cloth',s*8.28,s*8.33,1.82)
for(let i of [6.91,7.33,7.66])roll(i===7.33?'gold':'linen',s*i,s*(i+.096),1.995)
for(let i of [3.97,4.99])roll('lite',s*i,s*(i+.1),2.05)
roll('oak',s*4,s*5.03,2.04)
let pts=Array.from({length:94},(_,j)=>at(s*8.36,.13+1.59*j/93,j*.19))
line('russet',pts,.125,6)
for(let j=0;j<10;j++){
let a=j*.32-.6;let x=at(s*4.54,2.05,a)
tube('gold',x,at(s*4.54,2.115,a),.072,.061,8)}}
for(let k=0;k<17;k++){
let t=k*P/8
line('red',[at(-3.95,1.965,t),at(3.95,1.965,t)],.025)}
// explorer's compass, tilted to the camera
group='Compass'
let O=[0,8.92,5.35],N=[0,.5,.8660254],V=[0,.8660254,-.5]
let cpt=(x,y,h)=>add(add(O,[x,0,0]),add(mul(V,y),mul(N,h)))
function dial(c,a,b,r,q=r){tube(c,cpt(0,0,a),cpt(0,0,b),r,q,48)}
dial('deep',-1.23,.08,2.03,2.29);dial('gold',.075,.29,2.3,2.19);dial('sun',.29,.34,2.19,2.08);dial('pine',.34,.38,2.03);dial('blue',.38,.39,1.76)
for(let j=0;j<32;j++){
let a=j*P/16,pt=(r,h)=>cpt(r*sin(a),r*cos(a),h)
beam('sun',pt(1.83,.41),pt(1.98,.41),j%4?.04:.109)}
for(let j=0;j<8;j++){
let a=j*P/4+.32,b=j%2?1.05:1.74
for(let s of S)face(j===0?(s>0?'ruby':'red'):(s>0?'linen':'gold'),[cpt(0,0,.58),cpt(.39*sin(a)+s*.226*cos(a),.39*cos(a)-s*.226*sin(a),.43),cpt(b*sin(a),b*cos(a),.44)])}
dial('gold',.56,.65,.26,.227);dial('sky',.65,.73,.18,.12)
// two outer pocket rooms
group='BayWindows'
for(let s of S){
let x=s*8.44,y=s===1?5.68:6.39
hull('deep',x,.41,[[0,2.19,2.81],[.42,2.43,3.05],[1.31,2.43,3.1]],32,.69)
hull(s===1?'moss':'jade',x,.41,[[.96,2.44,3.13],[y-.78,2.68,3.24],[y,2.4,3.12]],32,.69)
hull('oak',x,.41,[[y-.79,2.74,3.3],[y-.54,2.87,3.4],[y-.29,2.83,3.36],[y+.15,2.48,3.1]],32,.69)
hull('lite',x,.41,[[y-.56,2.9,3.44],[y-.42,2.88,3.41]],32,.69)
hull('under',x,.41,[[y+.12,2.47,3.08],[y+.19,2.44,3.04]],32,.69)
roundWindow(x,y*.475,3.62,1.35)
for(let t of S)for(let j=0;j<3;j++)disk('gold',x+t*1.75,y*.47+.47*(j-1),3.35,.085,8)
for(let j=0;j<4;j++)B('cut',x+(j-1.5)*.88,.62,3.44,.82,.65,.31)}
group='Maps'
function scroll(a,b,r){
let step=(s,t,c,k=1,q=k)=>tube(c,mix(a,b,s),mix(a,b,t),k*r,q*r,24)
step(0,.99,'flax');step(.99,1,'sand',1.02);step(1,1.003,'cut',.81);step(1.003,1.006,'linen',.62);step(1.006,1.009,'oak',.49);step(1.009,1.011,'deep',.37)
for(let j of [.68,.91,.946])step(j,j+.017,'lite',1.02)
step(.39,.54,'red',1.04)
step(.445,.477,'gold',1.06)}
scroll([-8,5,.1],[-11.76,12.74,.61],1.04)
scroll([-8.98,5,1.8],[-9.42,10.94,2.4],.83)
scroll([-8.1,5,-.92],[-10.04,14.14,-1.26],.81)
group='Quill'
let shaft=t=>[8.18+3.24*t+2.82*t*t,5.17+13.89*t,.91-1.28*t+1.02*sin(t*P)]
for(let s of S){
let edge=(t,w)=>add(shaft(t),[s*w,-s*w*(.28+.35*t),-.23*w])
let width=t=>Math.pow(Math.max(.001,sin((t-.25)*P/.75)),.81)*(s===1?1.63:1.9)
for(let j=0;j<30;j++){
let a=.25+.025*j,b=a+.025,m=b-.021
let k=([3,6,14,16,23].includes(j+(s===1?2:0)))?.59:.96
let color=j>25?'mint':j<7?'denim':s===1?['jade','jade','pine','jade'][j%4]:['sky','mint','sky'][j%3]
let f=(t,w)=>edge(t+.072*(1-t),width(t)*w)
face(color,[shaft(a),f(a,k),f(b,1),shaft(b)])
if(j%3===1)face('linen',[add(shaft(a),[0,0,.045]),add(f(b,.83),[0,0,.045]),add(shaft(m),[0,0,.045])])}}
for(let j=0;j<29;j++)tube(j<8?'gold':'linen',shaft(j/29),shaft((j+1)/29),.193-j*.005,.188-j*.005,9)
let lens=(t,h,w,c)=>tube(c,[8.16+2.5*t,5.4+5*t,1.97+1.74*t],[8.16+2.5*(t+h),5.4+5*(t+h),1.97+1.74*(t+h)],w,w,20)
lens(0,.96,.79,'deep');lens(.34,.5,.87,'cut');for(let t of [.33,.76,.9])lens(t,.07,.94,'gold')
lens(.97,.038,.74,'blue');lens(1.008,.006,.59,'sky')

// Cartography stitched on the curved lid
group='Trail'
function mapPoint(x,u){
let j=Math.floor(u),p=mix(flap(x,j),flap(x,j+1),u-j)
return add(p,[0,.056,.076])}
function stitch(c,points,w){
let vs=[]
for(let j=1;j<points.length;j++)for(let i=0;i<5;i++){
let [x,u]=mix(points[j-1],points[j],i/5);vs.push(mapPoint(x,u))}
vs.push(mapPoint(...points.at(-1)));line(c,vs,w,5)}
let path=[[-3.45,1.56],[-3.18,1.74],[-2.68,1.96],[-2,2.13],[-1.77,2.4],[-1.39,2.71],[-.68,2.78],[-.21,2.68],[.22,2.41],[.72,2.28],[1.39,2.24],[2.03,2.41],[2.35,2.67],[2.72,2.76]]
for(let i=1;i<path.length;i++){
let a=path[i-1],b=path[i];for(let j=0;j<2;j++)stitch('flax',[mix(a,b,j*.5),mix(a,b,j*.5+.285)],.034)}
for(let j of S)stitch('gold',[[-3.52,1.51+j*.155],[-2.99,1.51-j*.155]],.07)
for(let [x,y,r] of [[3.13,2.61,.72],[-3.04,2.69,.55]]){
stitch('linen',[[x-r,y],[x,y+r*.73],[x+r,y]],.056)
stitch('linen',[[x-r*.34,y+r*.48],[x,y+r*.35],[x+.32*r,y+r*.49]],.038)
stitch('gold',[[x-r*.26,y+.08],[x-r*.82,y+.39*r],[x-r*1.35,y]],.04)}
for(let [x,u,r] of [[-1,3.12,.23],[.89,2.85,.17],[3.33,1.62,.25],[2.79,1.84,.12],[-5.98,2.65,.22],[5.85,2.46,.26],[6.44,2.15,.12]]){
stitch('sun',[[x,u-.14*r*4],[x,u+.14*r*4]],.038)
stitch('sun',[[x-r,u],[x+r,u]],.037)}
group='Entrance'
for(let j=0;j<3;j++){B('stone',0,.12+.24*j,6.25-.27*j,5.8-j*.35,.24,1.5-.54*j);B('rock',0,.218+.24*j,6.25-.27*j,5.9-j*.35,.07,1.54-.54*j)}

arch('under',0,.72,5.74,2.38,2.72);ring('stone',0,3.44,5.94,2.39,.6)
for(let s of S){
for(let j=0;j<5;j++)B(j%2?'rock':'sand',s*2.12,.986+j*.54,5.91,.62,.52,.63)

B('sand',s*2.13,3.38,5.98,.81,.21,.75)
B('gold',s*1.72,2.09,5.81,.1,2.78,.14)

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
function pack(){
let g={asset:{version:'2.0',generator:'Windfield Guild 01'},scene:0,scenes:[{nodes:[0]}],nodes:[{name:'Guild',children:[]}],meshes:[],materials:[],accessors:[],bufferViews:[],buffers:[],images:[],textures:[]},chunks=[],off=0
function push(b){let i=g.bufferViews.length;g.bufferViews.push({buffer:0,byteOffset:off,byteLength:b.length});let pad=Buffer.alloc((4-b.length%4)%4);chunks.push(b,pad);off+=b.length+pad.length;return i}
for(let [i,m] of ['Timber','Lime','Paint'].entries()){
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





