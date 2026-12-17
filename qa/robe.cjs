// Region art in design pixels. The two shoulder panels never follow the elbow.
const {PNG}=require('./bone_lib.cjs')
const palette={
  X:'202039',s:'303056',v:'494683',p:'7166aa',l:'aa9ad6',
  t:'226068',m:'368a82',j:'64bfaa',h:'adedd0',g:'e8ae5e',G:'fff0a4',
  b:'754045',K:'512e39',f:'ffdbc3',r:'de927c',w:'fff0d8'
}
function paint(p,x,y,c){
  p.data.writeUInt32BE(parseInt(palette[c]+'ff',16),4*(p.width*y+x))
}
function coat(d,m){
  const p=new PNG({width:48,height:64})
  const side=d===2, back=d>=3
  const center=[24,22,21,23,24][d]
  const seam=center+[0,-3,-5,-3,0][d]
  const belt=m?43:42
  for(let y=31;y<=57;y++){
    const w=(side?6:8)+(y<34?y-34:y<belt?-1:Math.floor((y-belt)/3))
    for(let x=center-w;x<=center+w;x++){
      const u=x-center,r=Math.abs(u),f=Math.abs(x-seam)
      const hem=56-Math.floor(r/5)-(f<=1&&!back?2:0)
      if(y>hem)continue
      let c=u<0?'v':'s'
      if(y<belt){
        const fall=y-33-Math.floor((w-r)*.65)
        c=fall<0?'j':fall===0?'G':fall===1?'g':f<=1?'p':u<0?'v':'s'
        if(!back&&f===0)c='g'
        if(f+Math.abs(y-38)<=1)c=f?'g':y===38?'h':'G'
      }else if(y<=belt+2){
        c=y===belt?'g':y===belt+1?'b':'X'
        if(f<=1)c=f===0&&y===belt+1?'j':'G'
      }else{
        const fold=Math.round((x-center)*9/w)
        c=['s','v','v','p','v','s'][Math.abs(fold)%6]
        if(!back&&f<=2)c=f===2?'g':f===1?'m':'t'
        if(y===hem-2)c='t'
        if(y===hem-1)c=(r%4===1?'G':'g')
      }
      paint(p,x,y,r===w||y===hem?'X':c)
    }
  }
  return p
}

const low=[
  '....XggX','...XGhhjg','..XhhjjjmX','..XjjjmmmX','..XjmmmmtX',
  '.XhjmmttmX','.XjmmttjmX','.XjmmttjmmX','XhjmmttjmmtX','XjmmttjmmmtX',
  'XggGggmmmtgX','XssvpgGgggX','.XXsssvvXX','...XXXXX'
]
const high=[
  '....XgggX','...XGhhjjX','..XhhjjjmmX','.XjjjmmmmtX','.XjmmmttmtX',
  'XjmmttjmmX','XmmttjmmtX','XgttjmmgX','XgGgggGX','.XvpssX','..XXX'
]
function shoulder(raised,sign,[dx,dy]){
  const p=new PNG({width:32,height:32})
  for(let x=-2;dx>0&&x<=dx;x++)for(let y=0;y<7;y++)
    paint(p,x+16,15+dy+y,'jmmttgX'[y])
  const panel=raised?high:low
  panel.forEach((row,y)=>[...row].forEach((c,x)=>{
    if(c!=='.')paint(p,16+dx+(x-6)*sign,12+dy+y,c)
  }))
  return p
}

// A short, rigid cuff follows the palm. Bucket its direction and reach to
// overlap the shoulder panel, including the folded drawing hand.
function cuff(h){
  const p=new PNG({width:32,height:32})
  const a=Math.round(Math.atan2(h[1],h[0])*8/Math.PI)*Math.PI/8
  const len=Math.hypot(...h)
  const reach=len>9?9:len>6?6:3
  for(let y=-14;y<=14;y++)for(let x=-14;x<=14;x++){
    const u=-x*Math.cos(a)-y*Math.sin(a),v=-x*Math.sin(a)+y*Math.cos(a)
    const width=5.8-u*.33
    if(u<1||u>reach||Math.abs(v)>width)continue
    const c=Math.abs(v)>width-.85?'X':u<2?'s':u<3.5?v<0?'G':'g':
      v<-2?'j':v<0?'m':v<2?'t':'m'
    paint(p,16+x,16+y,c)
  }
  ;['.KKK.','KwffK','KfffK','KrrrK','.KKK.'].forEach((row,y)=>
    [...row].forEach((c,x)=>{if(c!=='.')paint(p,x+14,y+14,c)}))
  return p
}
module.exports={coat,shoulder,cuff}
