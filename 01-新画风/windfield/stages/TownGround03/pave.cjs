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
let b=max(abs(x)-34.5,abs(y)-34.5,(abs(x)+abs(y)-47.8)*.7071)
let d=max(abs(x+42.15)-5.83,abs(y+4.39)-3.84)
let e=max(abs(x+1.3+.07*y)-2.68,abs(y+35.5)-8.37)
return min(a,b,d,e,max(abs(x)-3.45,abs(y-36)-7.5))}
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
let x=rand(-57,57),y=rand(-46,46),d=distance(x,y)
if(d<-.6||d>2.24||R()>1.19-.43*d+noise(x,y))continue
let r=rand(.032,.185)*(1-.17*d),pts=[]
for(let j=0;j<6;j++){let a=j*PI/3;pts.push([x+r*cos(a)*rand(.6,1.3),y+r*sin(a)*rand(.48,1)])}
stone(pts,pick(palette),.8,false,true)}
// Different row heights, irregular joints and individual fracture paths.
for(let y=-44.9;y<44.6;){
let h=rand(.61,1.08)
for(let x=-55;x<55;){
let w=rand(.75,1.94),u=x+w/2,v=y+h/2,d=distance(u,v)
let traffic=abs(v-road(u)),wear=sat(.14+.55*smooth(1.18,3.98,traffic)+rand(-.14,.23))
if(d<.84&&max(abs(u)-34.5,abs(v)-34.5,(abs(u)+abs(v)-47.8)*.7071)>-1.6&&!(abs(u+42.15)<5.1&&abs(v+4.4)<3.1)){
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
// Chamfered gathering court. Keep the centre free for future artwork.
function oct(x,y,w,h,k){return [[x-w+k,y-h],[x+w-k,y-h],[x+w,y-h+k],[x+w,y+h-k],[x+w-k,y+h],[x-w+k,y+h],[x-w,y+h-k],[x-w,y-h+k]]}
function band(v,w,col,segment=1.18){
 for(let i=0;i<v.length;i++){
 let a=v[i],b=v[(i+1)%v.length],len=hypot(b[0]-a[0],b[1]-a[1]),n=Math.max(1,Math.round(len/segment))
 let dx=-(b[1]-a[1])/len,dy=(b[0]-a[0])/len
 let at=(j,f)=>[lerp(a[0],b[0],j/n)+dx*f,lerp(a[1],b[1],j/n)+dy*f]
 for(let j=0;j<n;j++)stone([at(j+.012,0),at(j+.988,0),at(j+.988,w),at(j+.012,w)],pick(col),rand(.04,.34),R()<.018)
 }}
let pale=[[215,198,163],[201,182,154],[214,191,149]],blue=[[90,108,106],[106,121,115],[110,124,119]]
function field(poly,x,y,w,h,turn=0,wood=false){
 c.save();path(poly);c.clip();c.translate(x,y);c.rotate(turn)
 if(wood)floorboards(-w,-h,2*w,2*h,Math.round(h*3.45))
 else{
 c.fillStyle='#897b68';c.fillRect(-w,-h,2*w,2*h)
 for(let j=-h;j<h;){let height=rand(.68,1.07)
 for(let i=-w;i<w;){let len=rand(.92,1.88);block(i,j,len,height,rand(.05,.47));i+=len}
 j+=height}}
 c.restore()}
let perimeter=oct(0,0,34.5,34.5,21.2)
field(perimeter,0,0,35,35)
band(perimeter,.85,pale)
band(oct(0,0,33.6,33.6,20.66),.43,blue)
for(let s of [-1,1]){
 for(let t of [-1,1]){
 // Four fan-shaped gathering decks, each with crossbeams and stone aprons.
 let v=[[6,12],[12,6],[32,6],[32,12],[12,32],[6,32]].map(([x,y])=>[s*x,t*y])
 if(s*t<0)v.reverse()
 field(v,16*s,16*t,19,19,Math.PI/4*s*t,true)

 c.save();path(v);c.clip();c.translate(16*s,16*t);c.rotate(Math.PI/4*s*t)
 for(let d of [-8,0,8]){c.save();c.translate(d,0);c.rotate(Math.PI/2);board(-16,-.26,32,.52);c.restore()}
 c.restore()
 band(v,.71,blue);band(v,.31,pale)
 }
}
// Stone avenues with contrasting edging, flush thresholds and a broad raised-looking apron.
for(let j=0;j<4;j++){
 c.save();c.rotate(j*Math.PI/2)
 field([[-5.45,-34.53],[5.45,-34.53],[5.45,-11],[-5.45,-11]],0,-23,6,12)
 for(let t of [-1,1]){
 for(let k=0;k<17;k++){
 let y=-34.48+k*1.25
 stone([[3.46*t,y],[4.11*t,y],[4.11*t,y+1.21],[3.46*t,y+1.21]],pick(blue),.17)
 stone([[4.16*t,y],[4.64*t,y],[4.64*t,y+1.21],[4.16*t,y+1.21]],pick(pale),.17)}
 }
 for(let d of [-32.9,-31.95,-20.4])for(let a=-4;a<4;a++)block(a*1.31,d,1.31,.91,.22)
 c.restore()
}
field(oct(0,0,15.65,15.65,8.4),0,0,16,16)
band(oct(0,0,15.65,15.65,8.4),.94,pale)
band(oct(0,0,14.65,14.65,7.82),.44,blue)
band(oct(0,0,14.10,14.10,7.5),.33,pale)
// Moss occupies damp, broken seams in patches, with exposed aggregate outside.
for(let i=0;i<43000;i++){
 let x=rand(-57,57),y=rand(-46,46),d=distance(x,y)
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
sharp(Buffer.from(data),{raw:{width:W,height:H,channels:4}}).png().toFile('game/town.png')
sharp(mask,{raw:{width:W,height:H,channels:3}}).resize(2400,1920).png().toFile('game/coverage.png')




