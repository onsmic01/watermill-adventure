const {createCanvas}=require('@napi-rs/canvas'),fs=require('fs'),sharp=require('sharp')
const {sin,cos,hypot,abs,PI,min,max,floor}=Math
let seed=3819,R=()=>((seed=seed*16807%2147483647)/2147483647),rand=(a,b)=>a+(b-a)*R(),pick=a=>a[floor(R()*a.length)],sat=n=>max(0,min(1,n)),lerp=(x,y,t)=>x+(y-x)*t
let W=5760,H=4608,S=48,canvas=createCanvas(W,H),c=canvas.getContext('2d')
c.translate(W/2,H/2);c.scale(S,S)
const smooth=(a,b,x)=>{let t=sat((x-a)/(b-a));return t*t*(3-2*t)}
function hash(x,y){let n=(Math.imul(x,73856093)^Math.imul(y,19349663));n=Math.imul(n^n>>>16,0x7feb352d);n=Math.imul(n^n>>>15,0x846ca68b);return ((n^n>>>16)>>>0)/4294967296}
function noise(x,y){let i=floor(x),j=floor(y),u=smooth(0,1,x-i),v=smooth(0,1,y-j);return lerp(lerp(hash(i,j),hash(i+1,j),u),lerp(hash(i,j+1),hash(i+1,j+1),u),v)-.5}
const rgb=(a,k=1)=>'rgb('+a.map(v=>max(0,min(255,Math.round(v*k)))).join(',')+')'
function path(pts,close=true){c.beginPath();pts.forEach(([x,y],i)=>i?c.lineTo(x,y):c.moveTo(x,y));if(close)c.closePath()}
function line(pts,color,w){path(pts,false);c.strokeStyle=color;c.lineWidth=w;c.stroke()}
function fill(pts,color){path(pts);c.fillStyle=color;c.fill()}
function circle(x,y,r,col){c.beginPath();c.arc(x,y,r,0,PI*2);c.fillStyle=col;c.fill()}
const road=x=>1.68-1.28*sin(x*.21+.22)+.58*sin(x*.39+.7)
const plaza=[0,0],cx=plaza[0],cy=plaza[1]
function distance(x,y){
let a=max(abs(y-road(x))-3.69-.43*sin(x*.63),abs(x)-53.4)
let b=hypot(x-cx,y-cy)-34.62
let d=max(abs(x+42.15)-5.83,abs(y+4.39)-3.84)
let e=max(abs(x+1.3+.07*y)-2.68,abs(y+35.5)-8.37)
return min(a,b,d,e)}
let stamp=Buffer.alloc(W*H*4),mask=Buffer.alloc(W*H*3),elev=Buffer.alloc(W*H)
for(let j=0;j<H;j++)for(let i=0;i<W;i++){
let x=(i-W/2)/S,y=(j-H/2)/S,d=distance(x,y),l=j*W+i
if(d>4)continue
let n=noise(x*.67,y*.67),m=noise(x*2.6,y*2.6),f=noise(x*10,y*10),t=noise(x*27,y*27)
let edge=d+1.18*n+.52*m+.28*f+.14*t
let blend=1-smooth(.5,2.82,edge),dry=smooth(-.48,1.23,edge),k=.98+.24*m+.14*f+.18*t+.2*n+.11*(R()-.5)
let a=sat(blend)
stamp[4*l]=k*(139+31*dry);stamp[4*l+1]=k*(123+24*dry);stamp[4*l+2]=k*(94+12*dry);stamp[4*l+3]=255*a
elev[l]=Math.round(255*(1-smooth(-.65,2.7,d+.27*n)))
mask[3*l]=Math.round(255*(1-smooth(.13,2.57,edge)))
}
let img=c.createImageData(W,H);img.data.set(stamp);c.putImageData(img,0,0)
const palette=[[184,166,141],[168,159,143],[192,177,152],[167,155,136],[164,157,144],[186,174,153],[155,151,140],[190,163,136]]
let counts={stones:0,broken:0,polished:0,planks:0}
function crack(x,y,w,h){
let a=rand(.17,.83),b=rand(.22,.78),pts=[[x+w*a,y-.03]]
for(let k=1;k<7;k++)pts.push([x+w*(lerp(a,b,k/7)+rand(-.083,.083)),y+h*k/7])
pts.push([x+w*b,y+h+.03])
let p=pts[3]
for(let seg of [pts,[p,[p[0]+w*.09,p[1]-.055],[p[0]+w*.16,p[1]+.02],[p[0]+w*.28,p[1]-.05]]]){
line(seg.map(([u,v])=>[u+.024,v+.015]),'#ffedc486',.025);line(seg,'#594f43c4',.026)}}
function stone(pts,col,wear=.5,broken=false,small=false){
let x=min(...pts.map(p=>p[0])),y=min(...pts.map(p=>p[1])),w=max(...pts.map(p=>p[0]))-x,h=max(...pts.map(p=>p[1]))-y
let k=rand(.92,1.06),b=small?.02:.048+wear*.033
fill(pts.map(([u,v])=>[u+.012,v+b]),'#584b3999')
let g=c.createLinearGradient(x,y,x+w*.23,y+h)
g.addColorStop(0,rgb(col,k*1.06));g.addColorStop(.64,rgb(col,k));g.addColorStop(1,rgb(col,k*.91))
fill(pts,g);c.save();c.clip()
for(let i=0;i<pts.length;i++){
let p=pts[i],q=pts[(i+1)%pts.length]
line([p,q],q[0]-p[0]>q[1]-p[1]?'#fff5cf77':'#4b3e3466',b*rand(.62,1.32))}
if(!small){
counts.stones++
if(broken){crack(x,y,w,h);counts.broken++}else if(wear<.32){counts.polished++;line([[x+.15*w,y+.25*h],[x+.57*w,y+.19*h],[x+.73*w,y+.21*h]],'#fff9df31',.056)}
for(let j=0;j<wear*19;j++){let u=rand(x,x+w),v=rand(y,y+h);circle(u,v,rand(.007,.032),pick(['#62533f44','#fff6da66','#6055373a']))}
}
c.restore()}
function block(x,y,w,h,wear){
let gap=.017+.031*wear,u=x+gap,v=y+gap,X=x+w-gap,Y=y+h-gap
let chip=()=>rand(.024,.067)+wear*rand(.005,.145)
let a=chip(),b=chip(),d=chip(),e=chip()
let pts=[[u+a,v],[X-b,v+rand(-.025,.025)],[X,v+b],[X,Y-d],[X-d,Y],[u+e,Y],[u,Y-e],[u,v+a]]
if(R()<wear*.34){let q=.13*w;pts.splice(1,0,[u+w*.46-q*.33,v],[u+w*.46,v+q*.41],[u+w*.46+q*.6,v+.014])}
stone(pts,pick(palette),wear,R()<.045+wear*.17)}
// Loose gravel in patches along the verge.
for(let i=0;i<175000;i++){
let x=rand(-57,57),y=rand(-46,38),d=distance(x,y)
if(d<-.6||d>2.24||R()>1.19-.43*d+noise(x,y))continue
let r=rand(.032,.185)*(1-.17*d),pts=[]
for(let j=0;j<6;j++){let a=j*PI/3;pts.push([x+r*cos(a)*rand(.6,1.3),y+r*sin(a)*rand(.48,1)])}
stone(pts,pick(palette),.8,false,true)}
// Different row heights, irregular joints and individual fracture paths.
for(let y=-44.9;y<36.2;){
let h=rand(.61,1.08)
for(let x=-55;x<55;){
let w=rand(.75,1.94),u=x+w/2,v=y+h/2,d=distance(u,v)
let traffic=abs(v-road(u)),wear=sat(.14+.55*smooth(1.18,3.98,traffic)+rand(-.14,.23))
if(d<.84&&hypot(u-cx,v-cy)>33.4&&!(abs(u+42.15)<5.1&&abs(v+4.4)<3.1)){
let chance=smooth(-.54,.77,d+noise(u*.8,v*.8)*.83)
if(R()>chance)block(x,y,w,h,wear)
else if(R()<.75)block(x+.1,y+.05,w*.62,h*.79,.95)
}
x+=w}
y+=h}
function board(x,y,w,h){
counts.planks++
let col=pick([[162,105,62],[182,129,77],[147,94,61],[175,114,68],[172,119,79],[152,105,72]])
let k=rand(.94,1.07)
c.fillStyle=rgb(col,k);c.fillRect(x+.015,y+.015,w-.03,h-.03)
line([[x+.03,y+h-.028],[x+w-.033,y+h-.028]],'#402e246b',.047)
line([[x+.035,y+.041],[x+w-.035,y+.041]],'#ffdf9d8a',.041)
let knot=x+rand(.2,.8)*w
for(let i=0;i<14;i++){
let pts=[],q=rand(.1,.9)
for(let j=0;j<=20;j++){let u=x+.04+(w-.08)*j/20;pts.push([u,y+q*h+sin(u*2+i)*.014+rand(-.009,.009)+Math.exp(-((u-knot)**2)*10)*.105*(q-.5)])}
line(pts,i%2?'#4f301f3a':'#ffe6b42a',rand(.008,.026))}
if(R()<.34){c.beginPath();c.ellipse(knot,y+h*.48,.129,.039,0,0,PI*2);c.strokeStyle='#52301f99';c.lineWidth=.022;c.stroke()}
for(let u of [x+.102,x+w-.102])for(let v of [y+.129,y+h-.129]){circle(u,v,.032,'#4b3830');circle(u-.007,v-.009,.013,'#d6b884')}}
function floorboards(x,y,w,h,rows){
c.fillStyle='#503b2c';c.fillRect(x,y,w,h)
for(let j=0;j<rows;j++){
let k=x
while(k<x+w-.02){let len=min(rand(2.5,5.1),x+w-k)
if(x+w-k-len<1.2)len=x+w-k
board(k,y+j*h/rows,len,h/rows);k+=len}}}
// Timber forecourt with inset framing and a stone threshold.
floorboards(-47.51,-7.78,10.65,6.54,12)
for(let y of [-7.86,-1.53])board(-47.63,y,10.94,.45)
for(let x of [-47.68,-37.25]){c.save();c.translate(x,-7.4);c.rotate(PI/2);board(0,-.47,5.94,.47);c.restore()}
// Circular mixed paving, a stone mariner's star set into oak.
function pt(a,r){return [cx+r*cos(a),cy+r*sin(a)]}
function ring(r,h,n,cols){
for(let i=0;i<n;i++){
let a=i*2*PI/n+.021/r,b=(i+1)*2*PI/n-.021/r,m=(a+b)/2
stone([pt(a,r+.018),pt(a,r+h-.018),pt(m,r+h-.018),pt(b,r+h-.018),pt(b,r+.018),pt(m,r+.018)],pick(cols),rand(.12,.54),R()<.036)}}
const radius=6.9*5
circle(cx,cy,radius,'#66594a')
for(let i=0;i<5;i++)ring(33.62-i*.88,.88,192-i*5,palette)
for(let j=0;j<3;j++)ring(29.6-j*.5,.5,164-j*3,[[110,105,94],[123,113,91],[135,126,106]])
c.save();circle(cx,cy,28.61,'#6a4329');c.clip()
c.translate(cx,cy);c.rotate(-PI/4);floorboards(-29.1,-29.1,58.2,58.2,97);c.restore()
circle(cx,cy,17.15,'#746351')
for(let i=0;i<4;i++)ring(16.30-i*.85,.85,90-i*4,[[203,186,151],[192,175,144],[193,180,158]])
// Neutral, replaceable stone infill. No artwork specified.
c.save();circle(cx,cy,13.75,'#948572');c.clip()
for(let y=-14.1;y<14;){
 let h=rand(.74,1.02)
 for(let x=-15;x<14;){
  let w=rand(.97,1.92)
  if(hypot(x+w*.5,y+h*.5)<15)block(x,y,w,h,rand(.07,.33))
  x+=w
 }
 y+=h
}
c.restore()
// Moss occupies damp, broken seams in patches, with exposed aggregate outside.
for(let i=0;i<43000;i++){
 let x=rand(-57,57),y=rand(-46,38),d=distance(x,y)
 if(d<-.84||d>1.88||noise(x*.86,y*.86)+noise(x*3,y*3)*.43<.07)continue
 for(let j=0;j<7;j++)circle(x+rand(-.155,.155),y+rand(-.09,.09),rand(.012,.068),pick(['#6974409a','#9da56594','#7077447e','#64734b96']))
}
let data=c.getImageData(0,0,W,H).data
for(let j=0;j<H;j++)for(let i=0;i<W;i++){
let l=j*W+i;if(!data[l*4+3])continue
let x=i/S,y=j/S,a=noise(x*2,y*2),b=noise(x*7,y*7),m=noise(x*19,y*19),q=noise(x*.42,y*.42)
let delta=21*a+19*b+14*m+20*q+16*(R()-.5)
for(let k=0;k<3;k++)data[l*4+k]+=delta
mask[l*3+1]=elev[l];mask[l*3+2]=data[l*4+3]
}
console.log(counts)
sharp(Buffer.from(data),{raw:{width:W,height:H,channels:4}}).png().toFile('game/paving.png')
sharp(mask,{raw:{width:W,height:H,channels:3}}).resize(2400,1920).png().toFile('game/coverage.png')


