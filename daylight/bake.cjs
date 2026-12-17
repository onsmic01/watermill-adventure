const fs=require('fs'),{PNG}=require('pngjs')
let seed=75612,rand=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296),cl=x=>Math.min(1,Math.max(x,0)),mix=(x,y,f)=>x+(y-x)*f,sm=x=>cl(x)**2*(3-2*cl(x))
let base=Float32Array.from({length:65536},rand)
function n(x,y,mask=255){let X=Math.floor(x),Y=Math.floor(y),u=sm(x-X),v=sm(y-Y),a=(i,j)=>base[(i&mask)+(j&mask)*256];return mix(mix(a(X,Y),a(X+1,Y),u),mix(a(X,Y+1),a(X+1,Y+1),u),v)}
function path(x){return -6+2.4*Math.sin(x*.24)+1.4*Math.sin(x*.11+.4)}
const N=1536,T=new PNG({width:N,height:N}),C=new PNG({width:256,height:256})
for(let y=0;y<256;y++)for(let x=0;x<256;x++){
 let i=(y*256+x)*4,p=.68*n(x/64,y/64,3)+.22*n(x/32,y/32,7)+.1*n(x/16,y/16,15)
 C.data.fill(Math.round(255*cl(p*1.6-.14)),i,i+3);C.data[i+3]=255
}
for(let y=0;y<N;y++)for(let x=0;x<N;x++){
 let X=(x-N/2)/16,Z=(y-N/2)/16,i=(y*N+x)*4,f=n(X*.19+83,Z*.19+82),g=n(X*.62+35,Z*.68),q=n(x*.12,y*.12),r=rand(),a=sm(.55*f+.31*g+.14*q+.30*Math.sin(X*.12-Z*.21+.9)),d=Math.abs(Z-path(X)),trail=sm((1.36-d+(q-.5)*.38+(g-.5)*.75+(r-.5)*.19)/.51)
 let v=(r-.5)*10+(q-.5)*13+12*Math.sin(X*.37+Z*.27)+(g-.5)*14
 for(let j=0;j<3;j++)T.data[i+j]=Math.round(mix(mix([83,143,111][j],[154,198,119][j],a),[202,184,154][j],trail)+v)
 T.data[i+3]=Math.round(255*trail)
}
for(let [k,a] of [['ground',T],['wind',C]])fs.writeFileSync(require('path').join(__dirname,k+'.png'),PNG.sync.write(a))
