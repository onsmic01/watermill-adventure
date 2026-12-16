import {encodePNG} from '../../pixelfx/tools/lib/png.mjs'
import fs from 'node:fs'
let w=640,h=250,data=new Uint8Array(w*h*4),seed=798
let rnd=()=> (seed=seed*16807%2147483647)/2147483647, r=n=>Math.floor(rnd()*n),rgb=c=>Array.isArray(c)?c:[c>>16,c>>8&255,c&255],mix=(a,b,t)=>rgb(a).map((x,i)=>x+(rgb(b)[i]-x)*t)
function dot(x,y,c,a=1){x=Math.round(x);y=Math.round(y);if(x<0||y<0||x>=w||y>=h)return
let j=4*(y*w+x),b=rgb(c);for(let i=0;i<3;i++)data[j+i]=data[j+i]*(1-a)+b[i]*a; data[j+3]=255}
function box(x,y,u,v,c,a){for(let i=0;i<u;i++)for(let j=0;j<v;j++)dot(x+i,y+j,c,a)}
function line(x,y,X,Y,c,a){let n=Math.max(1,Math.ceil(Math.max(Math.abs(X-x),Math.abs(Y-y))));for(let i=0;i<=n;i++)dot(x+(X-x)*i/n,y+(Y-y)*i/n,c,a)}
function oval(x,y,u,v,c,a=1,glow=false){for(let i=-u;i<=u;i++)for(let j=-v;j<=v;j++){let t=(i/u)**2+(j/v)**2;if(t<=1)dot(x+i,y+j,c,glow?a*(1-Math.sqrt(t))**2:a)}}
for(let y=0;y<h;y++)box(0,y,w,1,mix(0x111737,0x6786a4,Math.min(1,y/120)))
for(let i=0;i<450;i++){let x=r(w),y=r(98);dot(x,y,0xe1faff,rnd());if(i%33==0){line(x-1,y,x+1,y,0xc2eeff);line(x,y-2,x,y+2,0xc2eeff)}}
oval(160,42,87,87,0x8adfff,.55,true);oval(160,42,18,18,0xd0ecf8);oval(166,38,15,15,0x334e75)
for(let i=0;i<72;i++){let x=r(w),y=35+r(70);for(let j=0;j<9;j++)box(x+r(50),y+r(6),10+r(31),1+r(2),0x97b0d0,.09)}
function pine(x,y,s,c){box(x-1,y-s,2,s,c);for(let i=1;i<s*.92;i++){let b=i*.24*(.6+.4*(i%(s/6))/(s/6));for(let d of [-1,1])line(x,y-s+i,x+d*b,y-s+i+b*.4+r(3),c)}}
for(let k=0;k<4;k++){
 let c=[0x3b5276,0x2b4665,0x193650,0x10233c][k]
 for(let x=0;x<w;x++){let y=95+k*16+12*Math.sin(x*.031+k*5)+5*Math.sin(x*.09)+3*Math.sin(x*.18)-Math.abs(x-320)*.09+r(3);box(x,y,1,180,c);if(k&&r(5)==0)pine(x,y+5,8+r(10+k*5),c)}
}
for(let x=0;x<w;x+=4)if(x<141||x>500)pine(x,160,44+r(64)+Math.abs(x-320)*.12,0x0c1a30)
for(let y=133;y<250;y++)box(0,y,w,1,mix(0x223d4c,0x0d182a,(y-133)/117))
for(let i=0;i<13000;i++){let x=r(w),y=134+r(116);box(x,y,r(5),1,r(2)?0x296061:0x091829,.36)}
for(let i=0;i<3400;i++){let x=r(w),y=133+r(117);if(y>156&&y<218&&x>80&&x<560)continue
line(x,y,x+r(5)-2,y-r(6),[0x183e45,0x256061,0x0e2836][r(3)]);if(!r(16))box(x,y-4,2,2,r(2)?0x9181bd:0x74b7be)}
function stone(x,y,b,d){box(x-1,y-1,b+2,d+2,0x0b1829);box(x,y,b,d,0x293854);box(x,y,b,2,0x51617a);box(x,y,3,d,0x405470);box(x+b-4,y,4,d,0x1c2941);for(let i=0;i<b;i++)box(x+r(b),y+r(d),r(3),1,0x121c34,.28)}
for(let [x,y,s] of [[25,163,106],[610,167,113],[100,143,54],[531,143,46],[205,137,25],[454,137,23],[53,236,48],[586,239,49]]){
 oval(x,y,26,6,0x07132a,.68);for(let i=0;i<s;i+=12)stone(x-10,y-i-10,20,12)
 stone(x-14,y-7,28,8);stone(x-14,y-s-6,28,7)
 for(let i=0;i<28;i++)box(x-13+r(24),y-s-7,r(6),r(6),0x1d5351)
 for(let i=-1;i<=1;i++){line(x,y-s+7,x+i*4,y-s+14,0x68dcd4);line(x,y-s+21,x+i*4,y-s+14,0x68dcd4)}
 oval(x,y-s+14,18,18,0x36ffde,.36,true)
}
for(let y=144;y<239;y++)for(let x=68;x<575;x++){
 let d=Math.hypot((x-320)/245,(y-186)/47)
 if(d<1.02)dot(x,y,0x0c1727)
 if(d<1){let b= Math.floor((y-144)/10),q=(x+(b%2)*19)%38
 let c=(q==0||y%10==4)?0x16233a:mix(0x192a41,0x425273,rnd()*.18+.12*Math.sin(Math.floor((x+(b%2)*19)/38)*77+b*16)+.12)
 dot(x,y,d>.96?0x435573:d>.93?0x273a55:c)
 }}
for(let a=0;a<6.284;a+=.001)for(let d of [199,220,226])dot(320+Math.cos(a)*d,186+Math.sin(a)*d*.19,0x6aa4aa,.4)
for(let i=0;i<48;i++){let t=i*Math.PI/24,x=320+210*Math.cos(t),y=186+40*Math.sin(t);line(x-3,y,x,y-1,0x76b2bc);line(x,y-1,x+3,y,0x76b2bc);dot(x,y+1,0x76b2bc)}
for(let x of [76,564,220,422]){let y=(x==76||x==564)?187:146;stone(x-6,y-17,12,18);stone(x-9,y-21,18,5);oval(x,y-24,38,38,0xff9940,.7,true);for(let i=0;i<13;i++)box(x-5+r(9),y-22-r(9),2,7,0xff8837);oval(x,y-24,4,4,0xffe393)}
for(let i=0;i<1100;i++){let x=r(w),y=230+r(35)+15*Math.sin(x*.04);oval(x,y,2+r(6),2+r(4),[0x0a1829,0x10263a,0x0d2030][r(3)])}
fs.writeFileSync('project/garden.png',encodePNG(w,h,data))
