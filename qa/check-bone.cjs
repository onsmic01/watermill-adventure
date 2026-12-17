// Check the files Godot will load, independently of the pose generator.
const fs=require('fs'),assert=require('node:assert/strict')
const {PNG}=require('./bone_lib.cjs')
const {isFabric}=require('./sleeves.cjs')
const doc=JSON.parse(fs.readFileSync('lab/traveler.obone'))
const {bones,slots,skins}=doc.skeleton
assert.equal(doc.textureFilter,'nearest')
const images=new Map()
for(const {id,src,width,height} of doc.images){
  assert(!images.has(id),'Duplicate image '+id)
  const path='lab/'+src
  assert(fs.existsSync(path),'Missing '+path)
  assert(fs.readFileSync(path+'.import','utf8').includes('mipmaps/generate=false'),path)
  const p=PNG.sync.read(fs.readFileSync(path))
  assert.deepEqual([p.width,p.height],[width,height],path)
  images.set(id,p)
}
for(const b of bones) assert.deepEqual([b.scaleX,b.scaleY,b.shearX,b.shearY,b.rotation],[1,1,0,0,0])
for(const skin of skins) for(const group of Object.values(skin.attachments)) for(const a of Object.values(group)){
  assert.equal(a.type,'region')
  const p=images.get(a.image)
  assert.deepEqual([a.width,a.height,a.scaleX,a.scaleY],[p.width,p.height,1,1],a.name)
}
let paths=0
for(const a of doc.animations){
  const pose={}
  for(const t of a.timelines){
    for(const k of t.keys){
      assert.equal(k.curve,'stepped')
      if(t.target==='drawOrder') assert.deepEqual([...k.value].sort(),slots.map(s=>s.id).sort())
      if(t.target==='slot'&&k.value!==null) assert(skins[0].attachments[t.id][k.value],a.id+' missing '+k.value)
      if(t.target==='bone'){
        assert(['x','y','scaleX','rotation'].includes(t.property))
        if(t.property==='rotation') assert(t.id.startsWith('angle_'))
        if(t.property==='scaleX') assert(t.id==='root'&&Math.abs(k.value)===1)
      }
    }
    pose[t.id+'.'+t.property]=t.keys[0].value
  }
  if(!a.id.startsWith('pose_')) continue
  for(const hand of ['main','off']){
    const joint=[pose['fore_'+hand+'.x'],-pose['fore_'+hand+'.y']]
    const palm=[joint[0]+pose['palm_'+hand+'.x'],joint[1]-pose['palm_'+hand+'.y']]
    const whole='slot_arm_'+(hand==='main'?'front':'back')
    if(hand==='main' && /^pose_(m_)?(draw|aim)_6_/.test(a.id)){
      for(const slot of [whole,'slot_upper_main','slot_fore_main','slot_palm_main'])
        assert.equal(pose[slot+'.attachment'],null,'West draw hand visible')
      continue
    }
    const selected=pose[whole+'.attachment']?[[whole,[0,0]]]:
      [['slot_upper_'+hand,[0,0]],['slot_fore_'+hand,joint],['slot_palm_'+hand,palm]]
    for(const skin of skins){
      const interior=new Set()
      for(const [id,[dx,dy]] of selected){
        const key=pose[id+'.attachment']
        const tex=(skin.attachments[id]?.[key]??skins[0].attachments[id][key]).image
        const p=images.get(tex)
        for(let y=0;y<32;y++)for(let x=0;x<32;x++){
          const rgba=p.data.readUInt32BE((y*32+x)*4)
          if(id.startsWith('slot_fore_')||id.startsWith('slot_palm_'))
            assert(!isFabric(rgba),'Fabric in shared '+id+' '+a.id)
          if((rgba&255)&&rgba!==0x512e39ff) interior.add((y-16+dy)*64+x-16+dx)
        }
      }
      const seen=new Set([0])
      for(const i of seen) for(const j of [i-1,i+1,i-64,i+64]) if(interior.has(j))seen.add(j)
      assert(interior.has(0)&&seen.has(palm[1]*64+palm[0]),'Disconnected '+a.id+' '+hand)
      for(let y=-1;y<=1;y++) for(let x=-1;x<=1;x++) {
        assert(interior.has((palm[1]+y)*64+palm[0]+x),'Hollow grip '+a.id+' '+hand)
      }
      paths++
    }
  }
}
console.log('REGION_TEST true images='+images.size+' arm_paths='+paths)

// Independent screen-space checks on the exported keys. All authored profiles face left.
const keys=new Map(doc.animations.map(a=>[a.id,Object.fromEntries(
  a.timelines.map(t=>[t.id+'.'+t.property,t.keys[0].value]))]))
const point=(p,id)=>[p[id+'.x'],-p[id+'.y']]
const plus=(a,b)=>a.map((x,i)=>x+b[i])
const mul=(p,n)=>p.map(x=>x*n)
for(let m=0;m<2;m++) for(let d=0;d<5;d++) for(const style of ['steel','ranger']){
  const hat=images.get(keys.get('hat_'+m+'_'+style+'_'+d)['slot_hat.attachment'])
  assert(hat.data.subarray(0,48*18*4).some((v,i)=>i%4===3&&v),'Missing headwear')
  assert(!hat.data.subarray(48*18*4).some((v,i)=>i%4===3&&v),'Headwear below brow')
}
const delta=(a,b)=>plus(a,mul(b,-1))
const cross=(a,b)=>a[0]*b[1]-a[1]*b[0]
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]
// Body and wardrobe are independent of the arm clips. Check their actual
// combined alpha bounds, including the cloth underneath the removable coat.
const torso=images.get(keys.get('base_0_2')['slot_torso.attachment'])
for(let coat=0;coat<4;coat++){
  const outfit=images.get(keys.get('coat_0_'+coat+'_2')['slot_outfit.attachment'])
  for(let y=35;y<=49;y++){
    const columns=Array.from({length:48},(_,x)=>x).filter(x=>
      [torso,outfit].some(p=>p.data[4*(48*y+x)+3]))
    assert.equal(columns.length,y<39||y>=45?13:11,'Female profile '+[coat,y])
    assert.equal(columns.at(-1),y>=45?26:25,'Back edge '+[coat,y])
    if(y<39)assert.equal(columns[0],13,'Original chest contour')
  }
}
for(const [id,pose] of keys) if(/^(pose_|brace_|block_|carry_)/.test(id))
  assert(!Object.keys(pose).some(k=>/^(body|slot_torso|slot_outfit)\./.test(k)),id+' moves torso')
let bows=0, bends=0
for(let v=0;v<8;v++){
  let view=keys.get('view_'+v+'_0')
  const dir=[[0,1],[-1,1],[-1,0],[-1,-1],[0,-1]][Math.min(v,8-v)]
  const pose=(name,k=0)=>keys.get('pose_'+name+'_'+v+'_'+k)
  const hand=(p,s)=>plus(point(view,'shoulder_'+s),plus(point(p,'fore_'+s),point(p,'palm_'+s)))
  const rest=pose('idle')
  if(v===0) for(const s of ['main','off']){
    const [x,y]=delta(hand(rest,s),point(view,'shoulder_'+s))
    assert(Math.abs(x)<=1&&y>=10,'Splayed '+s)
  }
  for(const [name,n] of Object.entries({idle:1,hold:1,walk:8,run:8,jump:8,slash:4,return:4,finish:5,cast:8})){
    for(let k=0;k<n;k++){
      const p=pose(name,k), upper=point(p,'fore_main'), fore=point(p,'palm_main')
      if(v!==0&&v!==4) {
        assert(cross(upper,fore)>0,'Reversed elbow '+[v,name,k])
        if(!['walk','run'].includes(name)) assert(fore[0]<0,'Wrist behind elbow '+[v,name,k])
        bends++
      }
      if(k && !['walk','run'].includes(name)){
        const prev=pose(name,k-1)
        assert(Math.hypot(...delta(hand(p,'main'),hand(prev,'main')))<=13,'Hand jump '+[v,name,k])
        assert(Math.abs((p['angle_main.rotation']-prev['angle_main.rotation']+900)%360-180)<=90,'Prop jump '+[v,name,k])
      }
    }
  }
  if([1,2,6,7].includes(v)){
    const y=[0,1,2].map(k=>hand(pose('slash',k),'main')[1])
    assert(y[2]>y[1] && y[2]>y[0],'Downstroke '+v)
  }
  view=keys.get('view_'+v+'_2')
  let last=0
  for(let k=0;k<8;k++){
    const p=pose('draw',k), bow=hand(p,'off')
    const nock=delta(hand(p,'main'),bow)
    if(v===3) assert(bow[0]<=-12,'NE bow too close')
    if(v===7) assert(bow[0]<=-10,'SW hand hidden')
    if(v===6){
      const order=view['skeleton.order']
      assert(order.indexOf('slot_palm_main')<order.indexOf('slot_fore_off'),'West arm crossing')
      assert(order.indexOf('slot_palm_off')>order.indexOf('slot_string'),'West grip')
    }
    if(v===7){
      // Signed elbow distance from the shoulder-to-grip line, in sprite pixels.
      const upper=point(p,'fore_off'), fore=point(p,'palm_off')
      const bend=cross(upper,fore)/Math.hypot(...plus(upper,fore))
      assert(bend>=1 && bend<=2,'SW bow elbow '+[k,bend])
    }
    const ready=hand(pose('aim'),'off')
    const raised=hand(pose('draw',2),'off')
    assert.equal(ready[1]-raised[1],2,'Missing lift '+v)
    assert(Math.abs(ready[0]-raised[0])<=1)
    if(k===1) assert(bow[1]===raised[1]+1 && Math.abs(bow[0]-raised[0])<=1)
    else assert.deepEqual(bow,k===0||k===7?ready:raised,'Bow drift '+v)
    if(k===5) assert(dot(dir,delta(hand(p,'main'),hand(pose('draw',4),'main')))<0,'Release '+v)
    if(k<=4){
      assert(cross(dir,nock)===0 && dot(dir,nock)<0,'Off axis '+[v,k])
      const reach=Math.hypot(...nock)
      assert(k<4?reach>last:reach===last,'Draw/hold '+[v,k])
      last=reach
    }
    const png=images.get(p['slot_string.attachment'])
    const shaft=[]
    for(let y=0;y<png.height;y++) for(let x=0;x<png.width;x++){
      if(png.data.readUInt32BE(4*(y*png.width+x))!==0xbc7a47ff) continue
      const pt=[x-png.width/2,y-png.height/2]
      assert(cross(dir,pt)===0,'Arrow axis '+[v,k])
      shaft.push(dot(dir,pt)/Math.hypot(...dir))
    }
    if(k===7) assert.equal(shaft.length,0,'Arrow reappeared '+v)
    else {
      const tail=Math.min(...shaft)
      assert(Math.abs(tail-(k<5?-last:k===5?-4:10))<.75,'Arrow tail '+[v,k])
      assert(Math.abs(Math.max(...shaft)-tail-(v===0?13:22))<1.5,'Shaft length '+[v,k])
      if(k<=5) assert(shaft.includes(0),'Missed centre '+[v,k])
    }
    bows++
  }
}
console.log('MOTION_TEST true bends='+bends+' bow_frames='+bows)

// Check the rendered extent around the grip, independent of the bake thresholds.
const south=JSON.parse(fs.readFileSync('lab/south.json'))
for(const [action,ticks] of Object.entries(south)){
  for(const [k,suffix] of ticks.entries()){
    const angle=-keys.get('pose_'+action+'_0_'+k)['angle_main.rotation']
    if(!['idle','walk','run','jump','hold','guard'].includes(action)){
      assert.equal(suffix,'','Weapon changed mid-action '+action+' '+k)
      continue
    }
    if(Math.abs(angle-90)<35) assert.equal(suffix,'_front')
    if(angle>165) assert.equal(suffix,'')
  }
}
assert.equal(south.idle[0],'_oblique')
assert.equal(south.hold[0],'_oblique')
assert.equal(south.cast.length,8)
const casts=doc.animations.filter(a=>a.id.startsWith('cast_')&&!a.id.startsWith('cast_arms_'))
assert.equal(casts.length,5)
for(const clip of casts){
  const weapon=clip.timelines.find(t=>t.id==='slot_weapon_main'&&t.property==='attachment')
  const tip=clip.timelines.find(t=>t.id==='tip'&&t.property==='x')
  assert.deepEqual(weapon.keys.map(k=>k.value),['prop_wand_right'],clip.id)
  assert.deepEqual(tip.keys.map(k=>k.value),[21],clip.id)
}
for(const action of ['slash','return','finish']){
  const tips=south[action].map((_,k)=>{
    const p=keys.get('pose_'+action+'_0_'+k)
    const wrist=plus(point(p,'fore_main'),point(p,'palm_main'))
    return -8+wrist[0]+29*Math.cos(p['angle_main.rotation']*Math.PI/180)
  })
  // The first exposure gathers the arm. Each cut starts at the right extreme.
  assert(tips[1]>20 && tips.at(-1)<-30 && tips.slice(2).every((x,k)=>x<tips[k+1]),action+' direction')
  console.log('SOUTH_SWEEP',action,tips.map(Math.round))
}
for(const id of ['sword','wand']){
  const extents=['_front','_oblique',''].map(suffix=>{
    const track=keys.get('main_'+id+suffix)
    const png=images.get(track['slot_weapon_main.attachment'])
    if(id==='wand') assert.equal(track['tip.x'],suffix==='_front'?10:suffix?16:21)
    let end=0
    for(let x=32;x<64;x++) for(let y=0;y<64;y++)
      if(png.data[(y*64+x)*4+3]) end=Math.max(end,x-32)
    return end
  })
  assert(extents[0]<extents[1] && extents[1]<extents[2],id+' perspective')
  console.log('PROJECTION_TEST',id,...extents)
}

// A static sleeve must never remain outside the torso when the arm lifts.
for(let d=0;d<5;d++) for(let m=0;m<2;m++) for(let dye=0;dye<2;dye++){
  const p=images.get(keys.get('coat_'+m+'_'+dye+'_'+d)['slot_outfit.attachment'])
  const [lo,hi]=[[17,30],[16,29],[13,28],[16,29],[17,30]][d]
  for(let y=29;y<(m?46:50);y++) for(let x=0;x<48;x++)
    if(x<lo||x>hi) assert.equal(p.data[4*(48*y+x)+3],0,'Sleeve remnant '+[m,d,x,y])
}
for(let v=0;v<8;v++)for(let k=0;k<8;k++){
  const step=(mode,t)=>keys.get('step_'+v+'_'+mode+'_'+t)
  const run=step('run',k),jump=step('jump',k)
  assert.deepEqual(point(run,'leg_a'),point(step('run',(k+4)%8),'leg_b'))
  assert.equal(run['leg_a.y']>0&&run['leg_b.y']>0,k%4===3)
  for(const leg of ['leg_a','leg_b']){
    assert.equal(jump[leg+'.y']>0,k>=1&&k<=5)
    if(k===7)assert.deepEqual(point(jump,leg),point(step('idle',0),leg))
  }
}
console.log('SLEEVE_GAIT_TEST true outfits=20 steps=64')
