// Bake rigid, pixel-aligned regions offline. All coordinates are relative to the centre.
const fs=require('fs')
const {PNG}=require('./bone_lib.cjs')
const blank=(width,height=width)=>new PNG({width,height})
const src=PNG.sync.read(fs.readFileSync('game/assets/people/parts.png'))
const ink='512e39', dark='26233c', gold='efb869', mint='7cf5ed'
function pixel(p,x,y,c) {
  x=Math.round(x)+p.width/2
  y=Math.round(y)+p.height/2
  if(x<0||x>=p.width||y<0||y>=p.height) throw Error('outside '+[x,y])
  p.data.writeUInt32BE(parseInt(c+'ff',16),4*(y*p.width+x))
}
function line(p,a,b,c,r=0) {
  const dx=b[0]-a[0],dy=b[1]-a[1]
  for(let y=Math.floor(Math.min(a[1],b[1])-r);y<=Math.max(a[1],b[1])+r;y++)
    for(let x=Math.floor(Math.min(a[0],b[0])-r);x<=Math.max(a[0],b[0])+r;x++){
      const t=Math.max(0,Math.min(1,((x-a[0])*dx+(y-a[1])*dy)/(dx*dx+dy*dy||1)))
      if(Math.hypot(x-a[0]-t*dx,y-a[1]-t*dy)<=r+.49) pixel(p,x,y,c)
    }
}
function path(p,points,c,r) {
  for(let i=1;i<points.length;i++) line(p,points[i-1],points[i],c,r)
}
// Shade each leg before bending it, so the folds follow the knee.
function trousers(p,d,n) {
  const near=n===7
  const tones=near?['262338','36354c','474963','60617a']:['211e31','302e45','404159','53556e']
  for(let y=46;y<56;y++){
    const xs=[]
    for(let x=0;x<48;x++) if(p.data[4*(y*48+x)+3]) xs.push(x)
    const width=xs.length
    for(const [i,x] of xs.entries()){
      const u=d===3||d===4?width-1-i:i
      let tone=u===width-1?0:u<2?2:1
      if(y===46||y===55) tone=Math.min(tone,1)
      const fold=51+(u>=3?1:0)
      if(y===fold && u>=1 && u<=Math.min(4,width-2)) tone=3
      if(y===fold+1 && u>=2 && u<=width-2) tone=0
      if(y===54 && u>=2 && u<=3) tone=2
      pixel(p,x-24,y-32,tones[tone])
    }
  }
}
function cell(m,d,n,dye=false) {
  const p=blank(48,64)
  PNG.bitblt(src,p,[0,7,6,5,4][d]*48,(m+n*2)*64,48,64,0,0)
  // Original male gloves spill into the leg partition at the bottom of the hand.
  if(m && n>=6) {
    for(let x=0;x<48;x++) if(x<16||x>31) p.data.writeUInt32BE(0,4*(50*48+x))
    if(d===2&&n===6) for(let y=46;y<=50;y++) for(let x=22;x<29;x++)
      p.data.writeUInt32BE(x>26?0:x===26?0x221c2dff:0x363449ff,4*(y*48+x))
    trousers(p,d,n)
  }
  // The diagonal source assigns columns 15–17 to the old sleeve. Finish the
  // newly exposed seam and carry the belt through it before dyeing the coat.
  if(d===1 && n===3) {
    for(let y=36;y<=(m?45:49);y++){
      const belt=y-(m?43:41)
      const start=y===36||y===37?15:16
      for(let x=start;x<18;x++){
        let color=x===16?'d3ad92':'f4dec4'
        if(belt>=0 && belt<(m?3:2)) color=['643328','935938','542924'][belt]
        if(!m && y===49) color='39222e'
        pixel(p,x-24,y-32,x===start?'502d34':color)
      }
    }
    // Original glove highlights along the opposite seam belong to the moving arm.
    if(!m) for(let y=40;y<=44;y++){
      pixel(p,5,y-32,'472636')
      pixel(p,6,y-32,'472636')
    }
  }
  // The side-view source stops at column 21 under the resting sleeve.
  // Continue only the covered cloth, belt and hem, before applying the dye.
  if(d===2 && n===3) {
    for(let y=36;y<(m?46:50);y++) {
      const belt=m?y>=43:y===41||y===42
      const edge=m?(y<39?28:27):(y<39||y>44?27:26)
      for(let x=22;x<=edge;x++){
        const shade=x>=edge-1
        let color=shade?'bc8e78':x===22?'fbebcf':'e4c4aa'
        if(belt) color=shade?'542f30':y===(m?44:42)?'955b3d':'74412c'
        if(!m && y===49) color='432c36'
        if(x===edge) color='422639'
        pixel(p,x-24,y-32,color)
      }
    }
  }
  // Crop the resting sleeves and glove fragments on the coat layer only.
  // The moving upper arm owns the sleeve, including its outside contour.
  if(n===3) {
    const [left,right]=[[17,30],[16,29],[13,28],[16,29],[17,30]][d]
    for(let y=29;y<(m?46:50);y++){
      for(let x=0;x<48;x++) if(x<left||x>right)
        p.data.writeUInt32BE(0,4*(y*48+x))
      if(y>=33 && y<40) for(const x of [left,right]){
        if(p.data[4*(y*48+x)+3]) pixel(p,x-24,y-32,'502d34')
      }
    }
  }
  // Underpaint the exposed side of the blouse once. No hand-coloured
  // fragments, belt gaps or per-frame patches on the moving sleeve.
  if(n===3 && d===0){
    const belt=m?43:41
    for(let y=33;y<belt;y++){
      for(let x=17;x<=20;x++){
        const cloth=['d5b398','f2dcc1','f5e1c9','f5e1c9']
        const waist=['916050','d3ac91','e4c5a6','edd5b9']
        pixel(p,x-24,y-32,(y>=belt-1?waist:cloth)[x-17])
      }
    }
    if(!m)for(let y=41;y<=48;y++){
      const row=y===41?['4c2831','683529','693729']:y===42?['4c2831','905838','915a3b']:
        ['4c2831','d6b598','f0d9bd']
      row.forEach((tone,k)=>pixel(p,k-7,y-32,tone))
    }
  }
  if(n===3 && d===1){
    // The seam is inside the silhouette between the far arm and chest.
    for(let y=33;y<=39;y++)pixel(p,-8,y-32,y<38?'dfbda1':'bf917a')
    for(let y=33;y<=40;y++)for(let x=26;x<=29;x++)
      pixel(p,x-24,y-32,['f1dec3','f1dec3','dfbc9f','c8957c'][x-26])
  }
  if(!m && d===2 && n===3){
    // Fixed profile rows, retaining the source trim and belt. All coats use
    // this stencil, independent of the arm frame and the equipment tracks.
    for(let y=33;y<50;y++){
      const row=Buffer.from(p.data.subarray(192*y,192*(y+1)))
      // Retain the original front curve at x=13, taking the two pixels
      // from the covered back panel. Taper to the 11 px waist at the belt.
      const waist=y>=39 && y<45
      const left=y<35||y>=45?14:waist?15:13
      const columns=y<35?[14,15,16,17,18,19,20,21,22,23,25,26,27]:
        waist?[y<43?14:13,15,16,17,18,19,20,21,22,25,26]:
        [13,14,15,16,17,18,19,20,21,22,23,26,27]
      p.data.fill(0,192*y,192*(y+1))
      columns.forEach((src,i)=>p.data.writeUInt32BE(row.readUInt32BE(4*src),4*(48*y+left+i)))
    }
  }
  const palette=n<2?['3a3050','634777','9975ac','d5b1dc','ffedf8']:['224352','226869','3a9790','84ceb0','dcf6ce']
  if(dye) for(let i=0;i<p.data.length;i+=4) {
    const [r,g,b,a]=p.data.subarray(i,i+4)
    const l=(r*.21+g*.72+b*.07)/255
    if(!a||l<.23||(n===3&&i/192>=41&&i/192<45&&g<153)) continue
    const v=Math.min(4,Math.max(0,Math.round((l-(m&&n<2?.17:.28))*(m&&n<2?7:5.5))))
    p.data.writeUInt32BE(parseInt(palette[v]+'ff',16),i)
  }
  return p
}
// Use the trimmed coat as a stencil. The armour never paints over the sleeve,
// belt or leg slots, even when the arm turns away from the viewer.
function armour(m,d,steel) {
  const p=cell(m,d,3), waist=m?43:41
  const cx=[24,21,17,21,24][d]
  for(let y=30;y<(m?46:50);y++) for(let x=0;x<48;x++){
    if(!p.data[4*(48*y+x)+3]) continue
    const u=x-cx,v=y-33,r=Math.abs(u)
    const edge=[-1,1].some(dx=>!p.data[4*(48*y+x+dx)+3])
    let c
    if(y>=waist && y<waist+(m?3:2)){
      c=y===waist+1?'955333':'432636'
      if(r<2 && d<2) c=r===1||y!==waist+1?'f1bb65':'5b3932'
    } else if(y>=waist){
      c=y===49?'292337':y===48?'dfaa61':steel?['284469','386089','203551'][x%3]:['285453','316761','1e4145'][x%3]
    } else if(steel){
      const plate=(v+12-Math.floor((7-r)*.42))%4
      c=plate===0?'2d3d5a':plate===1?'a6d5e0':u<0?'648daa':'486988'
      if(v<2) c=v===1?'e2ac58':'203853'
      if(r===0&&d!==2)c='cfe9ec'
      if(d<2 && r+Math.abs(v-4)<=2)c=r+Math.abs(v-4)===2?'ffd585':u===0&&v===3?'e1ffff':'1cb8bd'
    } else {
      c=u<0?'ad5c38':'87402d'
      if(v<2+Math.max(0,3-r)) c=v<1?'57b5a1':'237574'
      const strap=u+(d>2?-1:1)*(v-4)
      if(Math.abs(strap)<=1)c=strap===-1?'dda064':'542834'
      if(Math.abs(strap)<2&&v===5)c='ffcd70'
    }
    pixel(p,u+cx-24,y-32,edge?'322437':c)
  }
  return p
}

// A slim band follows the hairline. The plume changes side with the root.
function headwear(m,d,steel){
  const p=blank(48,64),cx=[0,-2,-3,-1,0][d],w=m?12:13
  const band=12+(m?0:1)
  const stone=cx+[0,-6,-10,-6,0][d]
  for(let u=-w;u<=w;u++){
    const y=band-Math.floor(3*u*u/(w*w))
    for(let q=-1;q<=2;q++)pixel(p,cx+u,y+q-32,
      (steel?['26354b','c2eeff','6183a9','333d59']:['34233b','ea9954','b64538','612939'])[q+1])
  }
  const x=cx+w-3,y=band-2-32
  if(!steel){
    path(p,[[x,y-1],[x+2,y-5],[x+6,y-8],[x+5,y-4],[x,y]],'222943',1)
    path(p,[[x,y-1],[x+2,y-5],[x+6,y-8],[x+4,y-4],[x,y]],'39a49a')
    line(p,[x,y],[x+5,y-6],'a2efcc')
  }
  for(const a of steel?[cx-w+2,cx+w-2]:[x]){
    const sign=Math.sign(a-cx)
    if(steel)for(let k=0;k<3;k++){
      const top=[a+sign*(4-k),y-5+3*k]
      line(p,[a,y+k],top,'26354b',1)
      line(p,[a,y+k],top,k===0?'e2f6ff':'9bc6dd')
    }
    line(p,[a,y+1],[a,y+1],gold,1)
    pixel(p,a,y+1,'933b32')
  }
  if(steel&&d<3)for(let u=-3;u<=3;u++)for(let v=-3;v<=3;v++){
    const r=Math.abs(u)+Math.abs(v)
    if(r<=3)pixel(p,stone+u,band-(d===2?2:0)+v-32,r===3?'403044':r===2?gold:v<0?'d0fff8':'18b9c4')
  }
  return p
}
function weapon(id,exposeGrip=false) {
  const p=blank(64), o=[0,0]
  if(id==='sword') {
    line(p,[-4,0],[4,0],dark,1)
    line(p,[3,0],[26,0],'32577c',2)
    line(p,[3,0],[27,0],'84e3ff',1)
    line(p,[4,0],[29,0],'efffff')
    line(p,[3,-3],[3,3],'485782',1)
    line(p,[3,-3],[3,3],'c1ecff')
    pixel(p,3,0,'39c6ee')
  } else if(id==='wand') {
    line(p,[-5,0],[17,0],dark,1)
    line(p,[-4,0],[16,0],gold)
    for(const s of [-1,1]) path(p,[[15,0],[18,4*s],[22,4*s],[24,2*s]],gold,1)
    line(p,[20,0],[22,0],'583f87',2)
    line(p,[20,0],[22,0],'d791fe',1)
    pixel(p,21,-1,'fffbee')
  } else if(id==='shield') {
    for(let y=-10;y<=11;y++){
      const w=Math.min(9,12-y,6+Math.abs(y+10))
      for(let x=-w;x<=w;x++){
        const edge=Math.min(w-Math.abs(x),y+10,11-y)
        pixel(p,x,y,edge===0?dark:edge===1?gold:x<0?'39758c':'305270')
      }
    }
    path(p,[[0,-6],[4,-1],[0,5],[-4,-1],[0,-6]],gold)
    line(p,[0,-2],[0,1],mint,1)
  } else if(id==='bow') {
    for(const s of [1,-1]){
      const pts=[[0,0],[2,s*7],[0,s*12],[-4,s*16],[-4,s*18]]
      path(p,pts,dark,1)
      path(p,pts,gold)
      line(p,[-4,s*17],[-4,s*18],mint,1)
    }
    line(p,[0,-3],[0,3],'714335',1)
    // The SE bow crosses the tunic, but fingers outside the seam are behind
    // its centre. Leave just the knuckle area clear in this rigid region.
    if(exposeGrip) for(let y=-1;y<=1;y++) for(let x=-1;x<=1;x++)
      p.data.writeUInt32BE(0,4*((y+32)*64+x+32))
  } else {
    for(let i=0;i<8;i++){
      const a=i*Math.PI/4
      path(p,[3, i%2?6:10].map(r=>[Math.round(r*Math.cos(a)),Math.round(r*Math.sin(a))]),i%2?'e894ff':'fff7cf')
    }
    line(p,o,o,'f1acff',2)
    line(p,o,o,'ffffff',1)
  }
  return p
}
// Draw the near facets explicitly on the same 64 px grip canvas.
const gem={oblique:16,front:10}
function projected(id,depth) {
  const close=depth==='front'
  const p=blank(64)
  if(id==='sword'){
    const tip=close?12:20
    line(p,[-3,0],[3,0],dark,1)
    for(const s of [-1,1]){
      const rail=[[3,0],[3,3*s],[4,4*s]]
      path(p,rail,'35436a',1)
      path(p,rail,'a1ddff')
    }
    for(let x=4;x<=tip;x++){
      const w=Math.min(close?3:2,tip-x)
      for(let y=-w;y<=w;y++){
        const edge=Math.abs(y)===w
        const face=tip-x<=3-Math.abs(y)
        pixel(p,x,y,edge?'335d86':face?'b5f6ff':y<0?'84e3ff':'419ecc')
      }
      pixel(p,x,0,'efffff')
    }
    pixel(p,4,0,'39c6ee')
    pixel(p,tip-2,-1,'ffffff')
    pixel(p,tip-2,1,'82eaff')
  } else if(id==='wand'){
    const x=gem[depth]
    line(p,[-4,0],[x,0],dark,1)
    line(p,[-3,0],[x,0],gold)
    for(const s of [-1,1]){
      const arc=[[x-5,0],[x-3,4*s],[x+1,5*s],[x+4,3*s],[x+5,0]]
      path(p,arc,'764559',1)
      path(p,arc,gold)
      pixel(p,x,5*s,'fff4be')
    }
    for(let i=-3;i<=3;i++) for(let j=-3;j<=3;j++){
      const r=Math.abs(i)+Math.abs(j)
      if(r<=4) pixel(p,x+i,j,r>=4?'583f87':j>0?'9258cb':'d791fe')
    }
    line(p,[x-1,-1],[x,-2],'fffbee')
  } else if(id==='bow'){
    for(const s of [-1,1]){
      const limb=[[0,0],[1,6*s],[-1,12*s],[-4,18*s]]
      path(p,limb,dark,1)
      path(p,limb,gold)
      line(p,[-4,17*s],[-4,18*s],mint,1)
      line(p,[1,5*s],[1,7*s],'fff4be')
    }
    line(p,[0,-3],[0,3],'714335',1)
  } else {
    // Raised central boss and a lit upper rim when the shield faces the viewer.
    const shield=weapon('shield')
    line(shield,[-5,-9],[5,-9],'fff2bf')
    for(const s of [-1,1]) path(shield,[[s*7,-6],[s*7,2],[s*3,7]],s<0?'5eacbc':'23445e')
    path(shield,[[-2,0],[0,-3],[2,0],[0,3],[-2,0]],mint)
    pixel(shield,0,-1,'ffffff')
    return shield
  }
  return p
}
function cape(d) {
  const p=blank(48,64)
  if(d===2){
    for(let y=33;y<=55;y++){
      const x=y<36?3:y<41?4:y<48?5:y<53?6:7
      pixel(p,x-1,y-32,y===54?gold:'8f3854')
      pixel(p,x,y-32,y===55?'47273e':y===54?gold:'ba4755')
      pixel(p,x+1,y-32,'47273e')
    }
    return p
  }
  for(let y=33;y<=55;y++){
    const w=7+Math.floor((y-33)*.3)
    for(let x=-w;x<=w;x++){
      const hem=54+Math.round(1.5*Math.cos(x*.55))
      if(y>hem) continue
      pixel(p,x+Math.round(Math.sin(d*Math.PI/4)*7),y-32,
        Math.abs(x)===w||y===hem?'47273e':y===hem-1?gold:x%7< -3||x%7>3?'8f3854':'ba4755')
    }
  }
  return p
}
// Paint one continuous outline. Split the interior at overlapping, unoutlined seams for archery.
const sleeves=require('./sleeves.cjs')
function arm(j,h,dye,split,style) {
  const p=blank(32),o=[0,0],c=j.map(v=>v*.56)
  path(p,[o,j,h],ink,2)
  if(!style?.bow)line(p,o,c,ink,2.8)
  path(p,[o,j,h],'e6a38d',1.3)
  path(p,[o,j,h],'ffdbc3',.85)
  if(style?.bow){
    // Underpaint the sleeve first. The returning forearm crosses in front.
    sleeves.bowCap(p,j,dye,style)
    line(p,j,h,'e6a38d',1.3)
    line(p,j,h,'ffdbc3',.85)
  }else{
    line(p,o,c,dye?'397e79':'bb8f78',1.95)
    line(p,o,c,dye?'85d8b8':'fae6c5',1.1)
  }
  // A closed fist occupies five pixels across at the grip. Overlap the wrist
  // with the same skin tones, leaving no dark seam through the joint.
  const wrist = h.map((v,i)=>v+(j[i]-v)*.38)
  for(let y=-2;y<=2;y++) for(let x=-2;x<=2;x++){
    if(Math.abs(x)+Math.abs(y)>3) continue
    const edge=Math.max(Math.abs(x),Math.abs(y))===2
    pixel(p,h[0]+x,h[1]+y,edge?ink:y===1?'de927c':'ffdbc3')
  }
  line(p,wrist,h,'e6a38d',1.3)
  line(p,wrist,h,'ffdbc3',.85)
  pixel(p,h[0],h[1]-1,'fff0d8')
  pixel(p,h[0]+1,h[1]+1,'de927c')
  if(style?.clasp){
    // Mark the knuckles without a closed seam through the wrist.
    pixel(p,h[0]-1,h[1]-1,'fff0d8')
    pixel(p,h[0]-1,h[1]+1,'c77b65')
    pixel(p,h[0]+1,h[1],'df9279')
  } else if(style?.softHand){
    // Include the wrist overlap, but leave the upper arm and cuff alone.
    for(let y=-4;y<=4;y++) for(let x=-4;x<=4;x++){
      if(Math.hypot(x,y)>4 || Math.hypot(h[0]+x,h[1]+y)<6) continue
      const i=4*((16+h[1]+y)*32+16+h[0]+x)
      if(p.data.readUInt32BE(i)===0x512e39ff)
        pixel(p,h[0]+x,h[1]+y,y>0?'975956':'b47764')
    }
  } else if(style&&!style.bow) sleeves.finish(p,j,h,dye,style)

  if(!split) return [p]
  const parts=[blank(32),blank(32),blank(32)]
  for(let y=-16;y<16;y++) for(let x=-16;x<16;x++){
    const i=4*((y+16)*32+x+16)
    if(!p.data[i+3]) continue
    // Only upper_arm has a dyed attachment. Never copy fabric into
    // the shared palm/forearm when the hand comes back over the shoulder.
    if(sleeves.isFabric(p.data.readUInt32BE(i))){
      parts[0].data.writeUInt32BE(p.data.readUInt32BE(i),i)
      continue
    }
    const u=((x-j[0])*h[0]+(y-j[1])*h[1])/Math.hypot(...h)
    const v=((x-h[0])*(h[0]-j[0])+(y-h[1])*(h[1]-j[1]))/5.5
    for(const [k,at] of [o,j,h].entries()){
      if([u<=.75,u>=-.75&&v<=-1,v>=-2.5][k])
        parts[k].data.writeUInt32BE(p.data.readUInt32BE(i),4*((y-at[1]+16)*32+x-at[0]+16))
    }
  }
  return parts
}
function string(hand,angle,released,front=false) {
  const p=blank(80)
  const vec=(x,y)=>[Math.round(Math.cos(angle)*x-Math.sin(angle)*y),Math.round(Math.sin(angle)*x+Math.cos(angle)*y)]
  const nock=released?vec(-4,0):hand
  path(p,[vec(-4,-18),nock,vec(-4,18)],'fff1ce',.21)
  // Keep the nock on the same lane. Paint a shorter shaft and a visible end face.
  if(released<3) {
    const tail=released===2?vec(10,0):nock
    const tip=vec(front?16:24,0).map((v,i)=>v+tail[i])
    line(p,tail,tip,'bc7a47')
    line(p,tip,tip,mint,front?2:1)
    if(front){
      pixel(p,tip[0],tip[1]+1,'3986a4')
      pixel(p,tip[0],tip[1]-1,'ffffff')
    }
  }
  return p
}
module.exports={cell,arm,string,cape,weapon,projected,gem,armour,headwear}

// Underpaint only within the contours of the source head and coat.
module.exports.underlay=function(m,d,head) {
  const p=blank(48,64)
  const cx=[0,-2,-4,-1,0][d]
  if(head) {
    for(let y=-12;y<=12;y++) for(let x=-12;x<=12;x++){
      const r=Math.hypot(x,y)
      if(r<=11.6) pixel(p,cx+x,y-14,r>10.8?ink:y>6?'e6a38d':'ffdbc3')
    }
  } else {
    const w=d===2?5:d===1?6:7
    for(let y=32;y<(m?48:52);y++) for(let x=-w;x<w;x++)
      pixel(p,cx+x,y-32,y>=(m?45:49)?'363449':Math.abs(x)===w?'bb8f78':'f0d9b9')
  }
  return p
}

// Anchor the hip to the tunic, bend the knee forward and keep each boot rigid.
// The bone places the sole. Only the trouser rows need a new silhouette.
module.exports.flexLeg=function(m,d,n,dx,dy,bodyY,bend){
  const src=cell(m,d,n), p=blank(48,64)
  const top=m?46:50, boot=m?56:57
  const hip=top+bodyY-dy
  const knee=Math.round((hip+boot)/2)
  for(let y=hip;y<64;y++){
    const t=Math.min(1,(y-hip)/(boot-hip))
    const from=y>=boot?y:Math.round(top+t*(boot-top))
    const curve=y<=knee?(y-hip)/(knee-hip):Math.max(0,(boot-y)/(boot-knee))
    const shift=Math.round(-dx*(1-t)-bend*curve)
    const start=from*192
    src.data.copy(p.data,y*192+Math.max(0,shift)*4,start+Math.max(0,-shift)*4,start+192+Math.min(0,shift)*4)
  }
  return p
}
