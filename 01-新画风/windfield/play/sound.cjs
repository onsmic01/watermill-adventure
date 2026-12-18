const fs=require('fs'),rate=24000;
let seed=14245;
function rnd(){seed=(Math.imul(1664525,seed)+1013904223)>>>0;return seed/2147483648-1}
for(const thunder of [false,true]){
 const N=rate*(thunder?6:12),buf=Buffer.alloc(N*2+44);
 buf.write('RIFF');buf.writeUInt32LE(buf.length-8,4);buf.write('WAVEfmt ',8);
 [16,1,1,rate,rate*2,2,16].forEach((v,i)=>buf.writeUIntLE(v,[16,20,22,24,28,32,34][i],[4,2,2,4,4,2,2][i]));
 buf.write('data',36);buf.writeUInt32LE(N*2,40);
 let a=0,b=0,c=0,slow=0,hit=0,f=0,ph=0;
 for(let i=0;i<N;i++){
  let t=i/rate,x=rnd();
  a+=.28*(x-a);b+=.041*(a-b);c+=.031*(b-c);slow+=.006*(c-slow);
  if(rnd()>.991){hit=.18+.16*rnd();f=.45+.28*rnd()}
  ph+=f;hit*=.989;
  let envelope=(1-Math.exp(-32*t))*Math.exp(-t*.64)*(.68+.18*Math.sin(6*t)+.14*Math.cos(13*t));
  let v=thunder?Math.tanh((7*(c-slow)+.7*b+.05*a)*envelope):(.37*a+.18*b+.047*x+hit*Math.sin(ph))*(.92+.08*Math.sin(Math.PI*t/3));
  buf.writeInt16LE(Math.round(30000*v*Math.min(1,i/200,(N-1-i)/200)),44+2*i)
 }
 fs.writeFileSync('game/'+(thunder?'thunder':'rain')+'.wav',buf)
}
