const fs=require('fs'),{PNG}=require('pngjs')
let seed=75612,rand=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296),cl=x=>Math.min(1,Math.max(x,0)),mix=(x,y,f)=>x+(y-x)*f,sm=x=>cl(x)**2*(3-2*cl(x))
let base=Float32Array.from({length:65536},rand)
function n(x,y,mask=255){let X=Math.floor(x),Y=Math.floor(y),u=sm(x-X),v=sm(y-Y),a=(i,j)=>base[(i&mask)+(j&mask)*256];return mix(mix(a(X,Y),a(X+1,Y),u),mix(a(X,Y+1),a(X+1,Y+1),u),v)}

const N=1536,T=new PNG({width:N,height:N}),C=new PNG({width:256,height:256})
for(let y=0;y<256;y++)for(let x=0;x<256;x++){
 let i=(y*256+x)*4,p=.68*n(x/64,y/64,3)+.22*n(x/32,y/32,7)+.1*n(x/16,y/16,15)
 C.data.fill(Math.round(255*cl(p*1.6-.14)),i,i+3);C.data[i+3]=255
}
// Stamp distance to the winding gravel track in world units.
const knots=[[-78,25],[-56,27],[-39,23],[-24,20],[-11,16],[-6,11],[-9,5],[-6,1],[6,-2],[12,-7],[9,-14],[14,-19],[29,-21],[41,-26],[56,-29],[78,-27]]
const distance=new Float32Array(N*N).fill(10)
const earth=new Float32Array(N*N).fill(10)
const paving=new PNG({width:N,height:N})
function stamp(knots,distance){
for(let k=1;k<knots.length-2;k++)for(let step=0;step<512;step++){
 const t=step/512
 function at(axis){
  const [a,b,c,d]=knots.slice(k-1,k+3).map(pt=>pt[axis])
  return b+.5*t*(c-a+t*(2*a-5*b+4*c-d+t*(3*(b-c)+d-a)))
 }
 const u=N/2+at(0)*16-.5,v=N/2+at(1)*16-.5
 for(let j=Math.max(0,Math.floor(v)-36);j<=Math.min(N-1,v+36);j++)
 for(let i=Math.max(0,Math.floor(u)-36);i<=Math.min(N-1,u+36);i++){
  const r2=(i-u)**2+(j-v)**2
  if(r2<distance[j*N+i]**2*256)distance[j*N+i]=Math.sqrt(r2)/16
 }
}
}
stamp(knots,distance)
// New branches are packed earth. Keep the old gravel mask independent.
const paths=[
 [[18,-19],[14,-19],[8,-22],[1,-24],[-9,-21],[-18,-23],[-27,-24],[-33,-19],[-36,-14],[-42,-9],[-53,-12],[-65,-16]],
 [[-4,4],[-8,3],[-14,1],[-19,-2],[-26,-2],[-33,-5],[-36,-14],[-37,-19]],
 [[-10,12],[-6.5,12],[3,14],[12,12],[19,8],[26,7],[30,1],[26,-6],[19,-8],[12,-7],[8,-4]],
 [[20,8],[26,7],[34,10],[42,9],[52,4],[60,4]],
 [[2,12],[6,14],[11,18],[16,23],[25,25],[32,30],[40,42],[51,53],[52,60]]
]
for (const trail of paths) stamp(trail,earth)
for(let y=0;y<N;y++)for(let x=0;x<N;x++){
 let X=(x+.5-N/2)/16,Z=(y+.5-N/2)/16,i=(y*N+x)*4,f=n(X*.19+83,Z*.19+82),g=n(X*.62+35,Z*.68),q=n(x*.12,y*.12),r=rand(),a=sm(.55*f+.31*g+.14*q+.30*Math.sin(X*.12-Z*.21+.9)),d=distance[y*N+x],trail=sm((1.83-d+(q-.5)*.38+(g-.5)*.75+(r-.5)*.19)/.51)
 let v=(r-.5)*10+(q-.5)*13+12*Math.sin(X*.37+Z*.27)+(g-.5)*14
 const dist=earth[y*N+x]
 const dirt=sm((1.38-dist+(g-.5)*.62+(q-.5)*.40+(r-.5)*.30)/.62)
 const wear=7*Math.sin(dist*8+f*3)+12*(g-.5)+11*(q-.5)
 for(let j=0;j<3;j++){
  const meadow=mix([83,143,111][j],[154,198,119][j],a)
  T.data[i+j]=Math.round(mix(mix(meadow,[199,165,122][j]+wear,dirt),[202,184,154][j],trail)+v)
 }
 T.data[i+3]=Math.round(255*Math.max(trail,dirt))
 paving.data.fill(Math.round(255*trail),i,i+3);paving.data[i+3]=255
}
for(let [k,a] of [['ground',T],['wind',C],['paving',paving]])fs.writeFileSync(require('path').join(__dirname,k+'.png'),PNG.sync.write(a))

// Seamless 8 m tile. Rounded, uneven stones with a sunlit lip and buried edge.
const S=1024,gravel=new PNG({width:S,height:S})
function stones(u,v,count){
 let x=u*count,y=v*count*1.25,first=10,second=10,key,dx,dy
 for(let j=Math.floor(y)-1;j<=Math.floor(y)+1;j++)
 for(let i=Math.floor(x)-1;i<=Math.floor(x)+1;i++){
  const id=((j+count*1.25)%(count*1.25))*128+(i+count)%count
  let a=x-i-.1-.8*base[id],b=y-j-.1-.8*base[id+18000],r=a*a+b*b
  if(r<first){second=first;first=r;key=base[id+36000];dx=a;dy=b}
  else if(r<second)second=r
 }
 const edge=Math.min((Math.sqrt(second)-Math.sqrt(first))*.56,.48+.23*key-Math.sqrt(first))
 const lip=(1-sm((edge-.06)*7))*(-dx-dy)*59
 return [sm((edge-.035)*18), (key-.48)*63+lip+11, key]
}
for(let j=0;j<S;j++)for(let i=0;i<S;i++){
 const u=i/S,v=j/S,o=(i+j*S)*4
 const patch=n(u*8,v*8,7),grit=n(u*128,v*128,127),grain=(rand()-.5)*15
 const a=u+.0023*(grit-.5),b=v+.0023*(n(u*128+57,v*128,127)-.5)
 const [big,light,hue]=stones(a,b,32),[tiny,chip]=stones(a,b,96)
 const cover=big*sm((patch+.35*hue-.27)*2.45)
 const sand=(grit-.5)*18+tiny*(chip+10)-7
 for(let ch=0;ch<3;ch++){
  const earth=[189,166,134][ch]+sand
  const rock=[185,175,155][ch]+light+(hue<.35?[-10,1,15][ch]:0)
  gravel.data[o+ch]=Math.round(255*cl((mix(earth,rock,cover)+grain)/255))
 }
 gravel.data[o+3]=255
}
fs.writeFileSync(require('path').join(__dirname,'gravel.png'),PNG.sync.write(gravel))

// Seamless brush grain: broken ripples, rock grain, fine sand.
const L=512, detail=new PNG({width:L,height:L})
for(let y=0;y<L;y++) for(let x=0;x<L;x++){
 const u=x/L,v=y/L,i=(y*L+x)*4
 const noise=(scale,a=u,b=v)=>n(scale*a,scale*b,scale-1)
 const w=u+.057*noise(8)+.014*noise(32), t=v+.043*noise(8,v,u)+.013*noise(32,v,u)
 const paint=.53*noise(16,w,t)+.28*noise(32,w,t)+.14*noise(64,w,t)+.05*noise(128,w,t)
 const grit=.39*noise(32)+.31*noise(64)+.20*noise(128)+.1*noise(256)
 detail.data[i]=Math.round(255*cl(1.48*paint-.24))
 detail.data[i+1]=Math.round(255*cl(1.55*grit-.275))
 detail.data[i+2]=Math.round(rand()*255)
 detail.data[i+3]=255
}
fs.writeFileSync(require('path').join(__dirname,'grain.png'),PNG.sync.write(detail))
