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
// Connected timber hall with a projecting central porch
function timber(x,z,w,d,h){
B('wall',x,h/2,z,w,h,d)
B('stone',x,.53,z,w+.28,1.06,d+.26)
for(let y of [1.08,4.49,h-.27]){B('deep',x,y,z,w+.31,.28,d+.31);B('cut',x,y+.16,z,w+.41,.08,d+.39)}
for(let s of S)for(let t of S)B('oak',x+s*w/2,h/2,z+t*d/2,.38,h,.38)}
timber(.65,-2.3,17.3,6.6,7.27)
timber(0,1.1825,7.36,8.365,9.54)
for(let s of S){
B('oak',s*3.57,5,5.46,.39,9.7,.49)
beam('oak',[s*3.59,7.69,5.59],[s*2.16,9.26,5.59],.27)
B('deep',s*3.74,4.65,3.49,.34,9.3,.32)}
for(let x of [-5.6,5.14,7.89])window(x,4.88,1.12,.71,1.15)
for(let z of [-4,-1.5]){B('oak',9.4,4,z,.23,7,.27);B('glass',9.37,3.1,z+.83,.18,2,1.05)}
// Curved roof courses 
group='SweptRoof'
function tile(a,b,c,d,u,v,U,V){
let pts=[a,b,c,d],uv=[[u,v],[U,v],[U,V],[u,V]]
if(cross(sub(b,a),sub(d,a))[1]<0){pts.reverse();uv.reverse()}
face('slate',pts,uv)
face('deep',pts.map(t=>add(t,[0,-.15,0])).reverse())}
for(let s of S){
function main(t,e){return [.66+e*(5.71+3.87*t),10.51-4.42*t+1.26*t*t,-2.3+s*4.46*t]}
for(let j=0;j<8;j++){
let t=j/8,k=(j+1)/8
tile(main(t,-1),main(t,1),main(k,1),main(k,-1),0,t*1.24,3.26,k*1.24)
let hip=(t,h)=>[.66+s*(5.71+3.87*t),10.51-4.42*t+1.26*t*t,-2.3+h*4.46*t]
tile(hip(t||.001,-1),hip(t||.001,1),hip(k,1),hip(k,-1),0,t*1.24,1.6,k*1.24)
for(let f of S)beam('copper',main(t,f),main(k,f),.18)}
for(let [a,b] of [[main(1,-1),main(1,1)],[[.66+s*9.58,7.35,-6.76],[.66+s*9.58,7.35,2.16]]]){
beam('deep',add(a,[0,-.2,0]),add(b,[0,-.2,0]),.41)
beam('lite',a,b,.14)}
function at(t,z){return [s*4.66*t,14.16-7.34*t+2.78*t*t,z]}
for(let j=0;j<12;j++){
let t=j/12,k=(j+1)/12
tile(at(t,-2.7),at(t,6.26),at(k,6.26),at(k,-2.7),0,t*1.52,1.64,k*1.52)
let a=at(t,6.26),b=at(k,6.26)
beam('oak',add(a,[0,-.14,0]),add(b,[0,-.14,0]),.39,.44)
beam('lite',a,b,.14,.5)
beam('gold',add(a,[0,-.24,.24]),add(b,[0,-.24,.24]),.07)
for(let z of [-2.68,5.39]){
let v=at(t,z),w=at(k,z);face('pl',[[v[0],9.44,z],[w[0],9.44,z],w,v])}
beam('oak',add(at(t,5.54),[0,-.19,0]),add(at(k,5.54),[0,-.19,0]),.21)}
for(let x of [1.43,2.53,3.39]){let h=at(x/4.66,0)[1]-9.45;B('cut',s*x,9.45+h/2,5.48,.16,h,.22)}
beam('deep',at(1,-2.7),at(1,6.41),.29)
}
ridge([-5.11,10.51,-2.3],[6.51,10.51,-2.3],.35)
ridge([0,14.16,-2.8],[0,14.16,6.54],.33)
B('oak',0,9.42,5.51,8.94,.38,.42)
B('lite',0,9.56,5.6,9.08,.095,.5)
B('oak',0,11.58,5.57,.27,4.63,.31)
disk('deep',0,10.86,5.76,1.27);disk('gold',0,10.86,5.8,1.14);disk('glass',0,10.86,5.84,1.05)
for(let j=0;j<8;j++){let a=P*j/4;beam('lite',[0,10.86,5.9],[cos(a),10.86+sin(a),5.9],.08)}
disk('sun',0,10.86,5.99,.28,8)
// local radial frame for stonework, wraparound windows and bell louvres
function roundhouse(x,z,n){
let angle=2*P/n
let pt=(i,y,r)=>[x+sin((i-.5)*angle)*r,y,z+cos((i-.5)*angle)*r]
function course(y,r,Y,R,c,v=0,V=1){
for(let j=0;j<n;j++){
let a=pt(j,y,r),b=pt(j+1,y,r),d=pt(j,Y,R),e=pt(j+1,Y,R)
face(c,[a,b,e,d],[[0,V],[.42,V],[.42,v],[0,v]])}}
function level(y,r,c){face(c,Array.from({length:n},(_,j)=>pt(j,y,r)))}
function band(y,r,h,c){course(y,r,y+h,r,c);level(y+h,r,c);face(c,Array.from({length:n},(_,j)=>pt(j,y,r)).reverse())}
function windows(r,y,h,w,indices){
for(let i of indices){
let a=i*angle
let temp='pane'+i,last=group;group=temp
window(0,y,.035,w,h)
group=last
for(let [k,d] of Object.entries(data[temp])){
let dst=((data[group]??={})[k]??={p:[],n:[],c:[],u:[],i:[]})
let base=dst.p.length/3
for(let j=0;j<d.p.length;j+=3){
let X=d.p[j],Z=d.p[j+2]+r*cos(angle/2),A=d.n[j],D=d.n[j+2]
dst.p.push(x+X*cos(a)+Z*sin(a),d.p[j+1],z-X*sin(a)+Z*cos(a))
dst.n.push(A*cos(a)+D*sin(a),d.n[j+1],-A*sin(a)+D*cos(a))}
dst.c.push(...d.c);dst.u.push(...d.u);dst.i.push(...d.i.map(v=>v+base))}
delete data[temp]}}
function roof(layers){
let [y,r]=layers[0]
band(y-.25,r,.23,'deep');band(y-.04,r+.015,.09,'cut')
for(let j=1;j<layers.length;j++){
let [b,q]=layers[j], [a,p]=layers[j-1]
course(a,p,b,q,'slate',(layers.at(-1)[0]-b)/4.08,(layers.at(-1)[0]-a)/4.08)
for(let i=0;i<n;i++)beam('copper',pt(i,a,p),pt(i,b,q),.096)}
level(...layers.at(-1),'copper')}
function posts(y,Y,r,w){for(let i=0;i<n;i++)beam('oak',pt(i,y,r),pt(i,Y,r),w)}
return {course,band,windows,roof,level,pt,posts}}
group='WestTower'
let west=roundhouse(-7.67,1.69,10)
west.course(.02,3.57,1.31,3.32,'stone')
west.band(.02,3.6,.35,'rock')
west.course(1,3.27,11.06,3.27,'wall')
west.posts(1.04,11.14,3.27,.24)
for(let y of [1.21,4.92,8.43,11.03]){
west.band(y,3.43,.29,'oak');west.band(y+.26,3.51,.11,'lite')}
west.windows(3.27,1.97,1.5,.66,[-3,-2,-1,0,1,2])
west.windows(3.27,5.65,1.44,.63,[-3,-2,-1,1,2])
west.windows(3.27,9.04,1.09,.57,[-3,-2,-1,0,1,2])
west.band(11.34,3.65,.19,'deep');west.band(11.53,3.7,.1,'cut')
west.posts(11.58,14.6,3.12,.25)
west.band(14.44,3.59,.24,'deep')
let bell=roundhouse(-7.67,2.24,14)
bell.course(12.03,1.37,12.48,.99,'gold');bell.course(12.48,.99,13.96,.69,'lite');bell.course(13.96,.69,14.54,.14,'gold')
bell.band(12.02,1.34,.11,'sun')
group='Spire'
west.roof([[14.78,4.06],[15.33,3.14],[16.17,2.23],[17.32,1.48],[18.85,.76],[20.31,.13]])
west.band(20.21,.26,.32,'gold')
B('gold',-7.67,21.19,1.69,.086,1.68,.086)
F('ruby',1.69,[[-7.67,21.97],[-6.39,21.81],[-4.9,22.02],[-5.68,21.36],[-6.63,21.14],[-7.67,21.27]])
group='EastBay'
let east=roundhouse(7.23,2.56,12)
east.course(0,3.78,1.13,3.57,'stone');east.band(.03,3.92,.36,'rock')
east.course(1,3.55,4.93,3.55,'pl');east.posts(1,5,3.55,.21)
east.band(1.09,3.76,.29,'oak');east.band(1.33,3.81,.09,'lite');east.band(4.55,3.79,.32,'oak')
east.windows(3.55,1.84,1.65,.66,[-2,-1,0,1,2,3,4])
group='BayRoof'
east.roof([[5.17,4.26],[5.54,3.46],[6.17,2.5],[7.21,1.39],[8.31,.32]])
east.band(8.25,.38,.34,'gold');east.course(8.59,.31,9.21,.035,'sun')
// stone chimney
group='Chimney'
B('stone',7.81,9.51,-3.55,1.36,4.21,1.46)
for(let j=0;j<5;j++)for(let i of S)B((j+(i===1?1:0))%3?'rock':'stone',7.81+.33*i,9.77+.38*j,-2.8,.62,.36,.14)
B('deep',7.81,11.62,-3.55,1.69,.18,1.73)
B('sand',7.81,11.84,-3.55,1.77,.31,1.82)
B('under',7.81,12.01,-3.55,1.13,.05,1.17)
group='Standards'
let x=-7.67
B('oak',x,8.46,5.12,.2,.21,.99)
B('gold',x,8.46,5.49,2.38,.11,.11)
for(let s of S)disk('gold',x+s*1.22,8.46,5.55,.13,8)
for(let [c,z,w,h] of [['cloth',5.5,1.02,3.51],['gold',5.53,.94,3.65],['ruby',5.57,.86,3.76]])F(c,z,[[x-w,8.4],[x+w,8.4],[x+w,h+.81],[x,h],[x-w,h+.81]])
badge(x,6.85,5.61,.71)
F('gold',5.65,[[x,5.72],[x+.2,5.1],[x,4.48],[x-.2,5.1]])
group='Entrance'
for(let j=0;j<3;j++){
let a=3.54-.37*j,b=1.56-.31*j
for(let k=0;k<16;k++){
let at=(t,y)=>[a*sin(t*P/16-P/2),y,5.54+b*cos(t*P/16-P/2)],y=j*.24
face('stone',[at(k,y),at(k+1,y),at(k+1,y+.24),at(k,y+.24)])
face(k%3?'rock':'sand',[[0,y+.24,5.54],at(k,y+.24),at(k+1,y+.24)])}}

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
}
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




