import fs from 'node:fs'
import {encodePNG} from '../../pixelfx/tools/lib/png.mjs'
let W,H,buf,seed=3842
const rand=()=> (seed=seed*16807%2147483647)/2147483647, R=n=>Math.floor(rand()*n)
function init(w,h){W=w;H=h;buf=new Uint8Array(w*h*4)}
function save(id){fs.writeFileSync('project/fx/'+id+'.png',encodePNG(W,H,buf))}
function pixel(x,y,c,a=255){x=Math.round(x);y=Math.round(y);if(x<0||x>=W||y<0||y>=H)return
let j=(y*W+x)*4;buf[j]=c>>16;buf[j+1]=c>>8;buf[j+2]=c;buf[j+3]=a}
function line(x,y,u,v,c){let n=Math.max(1,Math.abs(x-u),Math.abs(y-v));for(let i=0;i<=n;i++)pixel(x+(u-x)*i/n,y+(v-y)*i/n,c)}
function path(c,...pts){for(let i=2;i<pts.length;i+=2)line(pts[i-2],pts[i-1],pts[i],pts[i+1],c)}
function poly(c,...pts){for(let y=0;y<H;y++){
let hits=[]
for(let i=0;i<pts.length;i+=2){let j=(i+2)%pts.length,a=pts[i+1],b=pts[j+1]
if((a<=y&&b>y)||(b<=y&&a>y))hits.push(pts[i]+(y-a)*(pts[j]-pts[i])/(b-a))}
hits.sort((a,b)=>a-b);for(let i=0;i<hits.length;i+=2)for(let x=Math.ceil(hits[i]);x<=hits[i+1];x++)pixel(x,y,c)}
path(c,...pts,pts[0],pts[1])}
function outline(c){let copy=buf.slice();for(let i=1;i<W*H-1;i++)if(!copy[i*4+3]&&[-1,1,-W,W].some(d=>copy[(i+d)*4+3]))pixel(i%W,Math.floor(i/W),c)}
const navy=0x0b214f,sea=0x1158a1,b=0x188fd4,a=0x31d7ec,m=0x9cfff6,w=0xffffff,g=0xffc568,y=0xfff6b9,v=0x55347d,t=0x9662db
init(58,19)
poly(sea,14,9,21,5,46,6,56,9,46,12,21,13)
poly(m,16,9,22,6,46,7,55,9)
path(w,19,8,23,6,45,7,55,9)
path(a,20,10,49,10,55,9)
path(w,24,9,42,9)
for(let i=2;i<15;i++)line(i,8,i,10,i%3?g:v)
for(let s of [-1,1]){
 poly(g,12,9,14,9+s*5,20,9+s*7,17,9+s*3,25,9)
 path(y,13,9,15,9+s*4,20,9+s*7)
}
poly(navy,12,9,16,6,22,9,16,12)
poly(a,14,9,16,7,19,9,16,11)
pixel(16,8,w);outline(navy);save('jian')
init(92,66)
for(let i=3;i<82;i++)line(i,8,i,12,i%8<2?g:v)
path(t,5,9,81,9)
poly(navy,69,11,75,2,86,7,89,24,87,38,79,51,57,63,71,47,74,31)
poly(v,70,11,76,4,86,9,88,23,85,35,77,48,59,62,73,44,76,28)
poly(a,71,13,79,19,82,31,78,44,70,54,58,63,71,46,74,31)
poly(m,71,14,76,22,77,34,72,47,58,63,70,46,74,30)
path(w,71,15,74,30,70,46,58,63)
for(let i=0;i<4;i++)poly(t,81,12+i*7,89-i,10+i*7,84-i,20+i*7)
poly(g,55,10,72,2,84,11,73,20)
poly(navy,59,10,72,4,81,11,73,18)
poly(a,64,10,73,6,78,11,73,15)
line(72,7,73,14,w);outline(0x160e38);save('reaper')
init(29,27)
for(let i=0;i<2;i++){
 let h=i?-1:1
 let wing=(c,...p)=>poly(c,...p.map((z,j)=>j%2?z:14+h*z))
 wing(v,0,13,6,6,13,2,12,11,8,14,11,18,5,24,1,17)
 wing(t,1,13,6,7,12,4,10,10,7,13)
 wing(a,1,14,6,14,9,17,5,22)
 wing(m,2,13,6,9,10,7,7,11)
 for(let j=0;j<3;j++)pixel(14+h*(10-j),10+j,w)
 pixel(14+h*6,17,w);pixel(14+h*5,19,v)
 line(14,12,14+h*3,7,m)
}
line(14,10,14,19,g);outline(0x261957);save('dream')
init(30,36)
poly(sea,2,21,5,9,10,6,3,1,22,7,27,16,25,25,14,32,5,29)
poly(b,6,13,9,8,5,2,21,8,26,15,20,24,12,25)
poly(m,5,2,22,7,24,11,16,8)
for(let j=0;j<3;j++)for(let i=0;i<3;i++){
 let x=5+i*6+j%2*3,Y=11+j*5
 path(j==0?w:j==1?a:b,x,Y,x+3,Y+3,x+6,Y)
}
poly(a,4,26,11,30,24,25,17,31,9,33)
outline(navy);save('scale')
init(77,56)
for(let j=0;j<6;j++){
 let k=j*6
 poly(j%2?sea:b,38,16+k*.6,3+j%2*7,k+3,15,k+10,6,k+13,37,30+k*.5)
 path(j%2?m:a,34,17+k*.6,5+j%2*7,k+4,17,k+10)
}
poly(sea,19,24,32,13,51,17,56,24,71,25,73,32,56,36,44,32,32,44,17,44)
poly(a,21,21,33,14,50,18,57,25,70,26,72,30,55,31,43,27,31,32)
poly(m,24,22,31,15,49,17,57,26,67,24,72,27,55,28,50,23)
poly(navy,31,19,51,22,43,28,38,26)
line(39,23,47,23,y);line(43,23,43,25,g);pixel(40,23,w)
poly(w,26,14,39,18,54,19,49,22,35,20)
poly(g,38,16,22,4,25,11,8,6,29,16)
path(y,8,6,27,13,23,5,37,16)
poly(navy,46,30,58,33,69,33,55,43,40,37)
poly(t,45,33,57,36,51,41,42,37)
for(let i=0;i<4;i++)poly(w,50+i*5,31+i%2*2,53+i*5,32+i%2*2,51+i*5,36+i%2*2)
poly(a,32,34,51,41,68,38,62,44,46,46,21,51)
path(w,34,34,53,42,67,38);line(65,27,68,27,navy)
for(let i=0;i<3;i++)path(m,37,27+i*3,24,35+i*4,12,32+i*4)
path(y,66,29,55,25,40,33,27,38,11,36,4,28)
outline(navy);save('long')
