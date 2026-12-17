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
const ink=0x211d30,dark=0x403349,shade=0x634652,mid=0x956557,stone=0xbc8661,sun=0xe9b97b,lit=0xffde98,fire=0xff852e
function block(x,y,w,h,t,hot){
let e=x+w,b=y+h,cut=2+R(3),face=[mid,stone,0xa46c53][R(3)]
poly(dark,x,y+2,x+3,y-t,e-4,y-t-1,e,y,e-1,b-2,e-4,b,x+2,b,x,b-3)
poly(shade,x+1,y,x+4,y-t,e-4,y-t,e-1,y,e-4,b-3,x+3,b-1,x+1,b-4)
poly(face,x+1,y,x+cut,y-t,e-6,y-t,e-4,y+3,e-7,b-4,x+4,b-2,x+1,b-5)
poly(stone,x+2,y,x+cut,y-t,e-5,y-t,e-2,y-1,e-7,y+2,x+4,y+2)
poly(sun,x+2,y-1,x+cut,y-t,e-7,y-t,e-4,y-2,e-9,y,x+5,y+1)
path(lit,x+2,y-1,x+cut,y-t,e-9,y-t)
path(mid,x+3,y+3,x+5,y+5,x+7,b-5)
for(let j=0;j<w/2;j++){let a=x+3+R(w-6),f=y+3+R(h-5);line(a,f,a+R(3),f,[mid,shade,stone][R(3)])}
if(h>10){
let a=x+Math.floor(w*0.52)
path(shade,a-3,y-t+1,a,y+1,a-2,y+4,a+1,y+6,a-1,b-4)
path(sun,a-1,y+5,a+2,y+6,a,b-5)
path(dark,e-6,y+2,e-9,y+6,e-6,y+5,e-4,b-4)
if(hot){path(fire,a,y+2,a-2,y+4,a+1,y+6,a,b-4);line(x+3,b-1,e-8,b-2,fire);pixel(a-1,y+4,lit)}
}}
for(let hot of [false,true]){
seed=3842;init(84,46)
for(let [x,y,w,h,t] of [[4,18,17,21,5],[17,10,19,27,4],[34,7,20,30,5],[51,13,16,24,6],[64,16,15,23,4],[3,29,21,11,4],[22,24,14,16,4],[51,26,21,15,5],[68,30,12,11,3]])block(x,y,w,h,t,hot)
poly(dark,32,11,43,8,53,10,53,30,44,40,34,34)
poly(shade,34,12,43,10,51,11,51,29,44,37,36,32)
path(stone,35,13,43,11,50,12,50,28,44,35,37,31,35,13)
path(ink,38,22,44,14,49,22,44,30,38,22)
for(let i=0;i<2;i++)path(i?lit:fire,38,21+i,44,14+i,49,21+i,44,29+i,38,21+i)
line(44,19,44,25,0xfff6c7);line(42,22,46,22,lit)
for(let i=0;i<17;i++){let x=2+R(74),y=38+R(4);block(x,y,5+R(5),3,2,hot)}
outline(ink);save(hot?'magma-wall':'cliff')
}
init(34,44)
poly(dark,3,38,6,27,9,24,11,15,19,3,22,16,21,19,26,25,27,34,31,40,17,42)
poly(mid,4,36,7,27,11,24,12,15,19,3,18,19,14,26,15,30,10,39)
poly(stone,7,33,8,27,12,23,13,15,19,3,15,20,15,24)
poly(shade,19,8,21,15,19,21,23,25,24,32,15,36,18,27,15,26,18,19)
path(lit,8,27,12,23,13,15,19,3)
path(sun,11,32,15,28,13,26,18,20)
path(ink,12,23,14,24,19,20,21,21)
path(stone,17,31,21,26,25,25)
for(let j=0;j<9;j++)block(1+R(23),36+R(5),5+R(4),3,2,false)
outline(ink);save('spire')
init(23,29)
const gem=[
'          a','         aba','        abca','        abcca','       abcdca','      abbcddca','     abbbcddeca','     abbbcdddea','    abbbbcdddeea','   abbbbfcddeeeea','  abbbfffcdeeeefea','  abfffffcdefgffeea',' abffggggcffffgggea','abgggggffffggggggeea',' aeeegggfffgggeeeea','  aeeefffffeeeeeea','  aeeefffffeeeddea','   aeecfffceeddca','    aeecffceddca','    aeecffceddca','     aeccfeddca','      aecfedca','       aecedca','        aecda','        aecda','         aca','          a']
let colors={a:0xfff6c4,b:0xffeda1,c:0xffc443,d:0xf48d33,e:0xbb552e,f:0xffffef,g:0xffdf5a}
gem.forEach((row,y)=>[...row].forEach((ch,x)=>{if(colors[ch])pixel(x+1,y+1,colors[ch])}))
outline(0x804145);save('sunstone')
