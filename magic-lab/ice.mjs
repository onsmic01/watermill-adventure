import fs from 'node:fs'
import {encodePNG} from '../../pixelfx/tools/lib/png.mjs'
const w=118,h=51,buf=new Uint8Array(w*h*4)
const palette=[0x10204d,0x243e8e,0x315eb7,0x278eda,0x55cafe,0xa0f6ff,0xffffff,0x2d4583,0x90b8ff,0xe2faff,0x4246b0,0xd5bfff]
function px(x,y,c){x=Math.round(x);y=Math.round(y);if(x<0||x>=w||y<0||y>=h)return;const n=4*(y*w+x),k=palette[c];buf[n]=k>>16;buf[n+1]=k>>8;buf[n+2]=k;buf[n+3]=255}
function line(c,x,y,X,Y){let n=Math.max(1,Math.abs(X-x),Math.abs(Y-y));for(let j=0;j<=n;j++)px(x+j/n*(X-x),y+j/n*(Y-y),c)}
function path(c,...a){for(let i=2;i<a.length;i+=2)line(c,...a.slice(i-2,i+2))}
function poly(c,...a){for(let y=0;y<h;y++){let xs=[]
for(let i=0;i<a.length;i+=2){let j=(i+2)%a.length,A=a[i+1],B=a[j+1]
if((A<=y&&B>y)||(B<=y&&A>y))xs.push(a[i]+(a[j]-a[i])*(y-A)/(B-A))}
xs.sort((a,b)=>a-b);for(let j=0;j<xs.length;j+=2)for(let x=Math.ceil(xs[j]);x<=xs[j+1];x++)px(x,y,c)}
path(c,...a,a[0],a[1])}
for(let y=23;y<=27;y++)line([1,5,3,2,1][y-23],7,y,90,y)
for(let x=13;x<67;x+=7){line(1,x,23,x+3,27);line(4,x+1,23,x+4,27)}
for(let x of [12,16,38,62,67]){line(1,x,22,x,28);line(8,x+1,22,x+1,28);px(x+1,23,6)}
poly(2,1,25,11,20,15,25,11,30)
poly(4,1,25,11,20,8,25)
path(6,4,25,12,24)
for(let s of [-1,1]){
 const a=arr=>arr.map((v,i)=>i%2?25+s*v:v)
 const P=(c,...v)=>poly(c,...a(v)),L=(c,...v)=>path(c,...a(v))
 P(2,52,2,69,8,61,12,73,11,79,17,79,9,87,4,81,1)
 P(4,52,2,69,7,65,4,77,5,72,2)
 L(6,59,3,72,6,78,11)
 P(3,65,11,75,9,80,14,78,18,85,12,96,14,104,22,88,18,82,18,85,8,81,4,73,8)
 P(2,70,9,81,18,91,19,104,22,89,15,80,14,78,9)
 P(5,73,11,81,20,91,19,104,22,91,16,83,16)
 L(6,75,14,81,20,91,19,104,22)
 P(4,83,14,95,13,104,22,89,16)
 P(3,82,2,95,8,91,4,116,0)
 P(5,81,2,96,6,113,0)
 L(6,83,1,115,0)
 L(1,88,0,106,0)
}
poly(1,66,25,77,14,88,25,77,36)
path(5,66,25,77,14,88,25,77,36,66,25)
poly(3,68,25,77,17,86,25,77,33)
for(let j=0;j<6;j++){
 let a=j*Math.PI/3, X=(r,b)=>Math.round(77+r*Math.cos(a+b)), Y=(r,b)=>Math.round(25+r*Math.sin(a+b))
 line(6,77,25,X(8,0),Y(8,0))
 for(let b of [-.33,.33])line(5,X(4,0),Y(4,0),X(6,b),Y(6,b))
}
let copy=buf.slice();for(let i=0;i<w*h;i++)if(!copy[4*i+3]&&[-1,1,-w,w].some(d=>copy[(i+d)*4+3]))px(i%w,Math.floor(i/w),0)
fs.writeFileSync('project/fx/ice-crest.png',encodePNG(w,h,buf))
