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
const {sin,cos,abs,hypot,min,max,floor,pow,PI}=Math,T=2*PI
const black=0x130d28,plum=0x311949,grape=0x592480,iris=0x9547cf,li=0xe68bff,steel=0x928bbe,silver=0xe3e4ff
init(100,72)
poly(plum,3,13,18,10,62,10,86,9,88,15,26,15)
path(steel,7,12,32,11,78,11)
for(let x=9;x<70;x+=5){line(x,11,x-3,15,black);line(x+1,11,x-2,14,iris)}
for(let x of [9,26,47,60,64]){
 line(x,10,x,16,steel);line(x+1,10,x+1,16,grape);pixel(x,11,w)
}
poly(iris,2,13,8,10,11,13,7,16)
line(3,13,7,12,li)
poly(plum,63,12,76,3,87,6,96,20,96,35,91,46,80,58,65,66,44,70,61,61,70,52,73,41,69,26)
poly(grape,76,9,88,11,94,25,91,40,83,51,66,63,76,50,81,35,78,23)
poly(iris,82,15,91,23,92,32,88,45,77,55,67,61,83,44,86,29)
poly(li,93,24,94,35,87,48,80,54,88,43)
poly(steel,67,21,80,27,81,39,73,54,60,64,44,70,61,60,70,48,72,37)
poly(silver,69,26,77,32,76,43,70,54,59,63,44,70,61,60,70,48,72,37)
path(w,68,24,72,37,70,47,61,60,44,70)
for(let i=0;i<3;i++){
 let x=84-i*i*2,Y=23+i*10
 poly(plum,x,Y,x+10,Y-5,x+4,Y+3,x-2,Y+6)
 path(li,x,Y,x+7,Y-4)
}
poly(grape,59,7,74,8,82,2,92,3,86,7,96,11,82,16,74,27,67,20,55,18,64,14)
path(li,60,8,73,9,83,3,91,3)
poly(black,63,12,71,6,80,8,84,15,78,23,68,22)
poly(steel,65,12,70,8,78,8,81,13,80,17,76,19,75,23,69,22,69,18,65,16)
poly(silver,66,12,71,8,77,9,79,14,76,17,69,17,66,15)
path(w,67,11,71,9,76,9)
poly(black,67,13,71,15,70,17,67,16)
poly(black,74,15,79,12,78,16,75,17)
pixel(69,15,li);pixel(76,15,li);pixel(72,18,black)
for(let x of [70,72,74])line(x,20,x,22,silver)
outline(black);save('reaper')
// Foam horns, crests and jaws. Refract through the same moving highlights as the stream.
init(84,60)
poly(sea,3,23,23,24,34,16,52,15,62,26,74,24,80,27,76,35,62,36,46,32,38,44,18,45,5,42)
poly(b,4,16,23,22,34,16,45,14,59,23,74,25,78,30,63,34,46,29,30,39,14,40,1,33,25,32)
poly(a,7,11,18,16,34,17,49,16,59,23,50,21,37,20,24,24)
poly(m,20,5,27,12,35,12,31,3,40,11,52,16,35,17,26,14)
path(w,20,5,27,11,34,12,31,3,39,10,52,15)
poly(m,3,13,15,21,30,23,23,26,13,24)
poly(sea,35,22,56,22,47,30)
poly(w,40,22,53,23,46,26)
poly(w,27,17,41,18,56,21,47,22)
poly(a,51,29,63,25,76,24,80,26,75,30,58,32)
path(w,55,27,67,25,75,24,80,26)
line(72,27,75,26,sea)
poly(b,13,43,33,43,45,35,58,44,74,38,68,46,48,50,39,46,23,50,5,48)
poly(m,28,42,44,37,56,44,73,38,64,45,50,46,43,41)
for(let j=0;j<4;j++)poly(m,52+j*6,31+j%2,56+j*6,32+j%2,53+j*6,36+j%2)
for(let j=0;j<4;j++)path(j%2?w:a,42,26+j*4,32,31+j*4,19,32+j*4,8,27+j*5)
path(w,74,30,68,29,57,32,40,44,23,52,12,51,9,48)
path(m,65,32,60,36,41,49,34,54,22,55,18,52)
for(let j=0;j<60;j++)pixel(3+R(42),6+R(46),j%3?m:w)
const head=buf.slice()
for(let f=0;f<16;f++){
 if(!f)init(84*4,60*4)
 let t=f*T/16
 for(let y=0;y<60;y++)for(let x=0;x<84;x++){
  let i=4*(y*84+x)
  if(!head[i+3])continue
  let c=head[i]*65536+head[i+1]*256+head[i+2],r=max(0,1-x/47)
  let k=sin(x*.48-y*.56-2*t+sin(.44*y+t))+cos(.8*y-.31*x+t*3)
  if(c!=w&&k>1.42)c=k>1.78?w:m
  pixel(f%4*84+x,floor(f/4)*60+y+floor(r*3*sin(x*.3-t*2+y*.1)),c,c===w?255:floor(209+22*k))
 }
}
save('tide-head')
init(84,60);buf=head;save('long')
function sheet(name,width,height,frames,fn){
 init(width*8,height*frames/8)
 for(let f=0;f<frames;f++)fn(f*T/frames,(x,y,c,alpha)=>pixel(f%8*width+x,floor(f/8)*height+y,c,alpha))
 save(name)
}
sheet('tide',192,48,32,(t,put)=>{
 for(let x=0;x<192;x++)for(let y=0;y<48;y++){
 let p=x*.16+t*4,dy=y-24+sin(p)*1.6+cos(p*1.7-t*3)
 let d=abs(dy)/19
 let u=dy*.61+sin(x*.095+t*3)*1.3+sin(x*.18+dy*.41+t*4)
 let wave=sin(u)+.62*sin(2*u+.12*x+t*3)+.36*cos(.7*x+y+t*5)
 if(d>1.03+wave*.065)continue
 let c=d>.94?m:d>.81?a:d>.65?b:sea
 if(wave>.3)c=b
 if(wave>.7)c=a
 if(wave>1.2)c=m
 if(wave>1.57||d>.91&&wave>.5)c=w
 put(x,y,c,c==w?255:min(255,174+floor(wave*34+d*56)))
 }
})
// Nested rolling fronts and shear layers advect from the staff into one rounded leading edge.
sheet('round0',184,100,48,(t,put)=>{
 const palette=[0x9b1720,0xcb2314,0xf34311,0xff6e0e,0xff9712,0xffbc20,0xffdb41,0xffee77,0xfff6b2,0xffffef]
 const tx=130+2*sin(3*t),ty=48+2*cos(4*t)
 for(let x=4;x<164;x++)for(let y=12;y<88;y++){
 let u=min(1,(x-4)/(tx-4)),p=x*.17-5*t
 let cy=50+(ty-50)*u+sin(p*.48-.6*t)*sin(PI*u)*2.1
 let v=y-cy
 let r=4+15*u+sin(PI*u)*(1.5*sin(p)+1.2*sin(x*.33-7*t))
 let cap=hypot(x-tx,y-ty)/20.6
 let edge=x>tx?cap:min(abs(v)/r,cap)
 let flow=sin(p+sin(.31*v-2*t))*.74+sin(x*.39+v*.23-8*t)*.54+sin(x*.53-v*.61-9*t)*.27
 let swirl=v*.76+flow*2.1+1.1*sin(p*.6+.49*v)
 let lace=sin(swirl)+.57*sin(.37*x-6*t+sin(v*.57))+.42*cos(swirl*2.12+.48*x-t*4)
 let shear=min(1,max(0,(tx+16-x)/22))
 let d=edge+shear*(flow*.08+lace*.09)*min(1,edge+.18)
 if(d>1.06)continue
 let pulse=pow(.5+.5*cos((x-14*Math.sqrt(max(0,1-edge*edge)))*.39-t*8),4)
 let heat=8.95-7.6*d+lace*.86+flow*.55-pulse*u*.89+sin(p*.6)*.45
 if(x>tx+1)heat+=1.65*Math.exp(-(((cap-.74)/.085)**2))
 let c=palette[min(9,max(0,floor(heat)))]
 put(x,y,c,d>1?134:d>.92?216:255)
 }
 for(let j=0;j<95;j++){
 let k=(j*.618+t*3/T)%1, x=floor(7+k*146),s=j%2?1:-1
 let y=floor(49+s*(4+k*25)*(1.03+.22*sin(j*8+t*4)) - 6*k*k)
 for(let h=0;h<1+j%5;h++)put(x-h,y+floor(h*.38*sin(j)),palette[7-h],floor(240*sin(k*PI)))
 }
})
