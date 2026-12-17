// Run from the repository root. Generate independent wardrobe tracks and stepped poses.
const fs=require('fs'), crypto=require('crypto')
const {rig,PNG}=require('./bone_lib.cjs')
const art=require('./bone_art.cjs')
const robe=require('./robe.cjs')
const {doc,bone,slot,image,attach,clip,save}=rig('traveler')
const dirs=['down','down_left','left','up_left','up']
const sides=['main','off']
const range=n=>Array.from({length:n},(_,i)=>i)
const motion=require('./bone_motion.cjs')
const add=(a,b)=>a.map((v,i)=>v+b[i])
const sub=(a,b)=>a.map((v,i)=>v-b[i])
const S=id=>'slot.slot_'+id+'.attachment'
const B=(id,key)=>'bone.'+id+'.'+key
const xy=(id,[x,y])=>({[B(id,'x')]:x,[B(id,'y')]:y})
const pose=(name,frame)=>clip(name,[frame])
const skin=doc.skeleton.skins[0]
const dyed={id:'forest',name:'forest',attachments:{}}
doc.skeleton.skins.push(dyed)
bone('body')
bone('head','body')
bone('leg_a')
bone('leg_b')
for(const s of sides){
  bone('shoulder_'+s,'body')
  bone('upper_'+s,'shoulder_'+s)
  bone('fore_'+s,'upper_'+s)
  bone('palm_'+s,'fore_'+s)
  bone('grip_'+s,'palm_'+s)
  bone('angle_'+s,'grip_'+s)
}
bone('assist','angle_main',5)
bone('tip','angle_main',21)
bone('nock','grip_main')
for(const id of ['cape','hair_back','torso','outfit','head','face','hair_front','hat','hair_accessory','gloves'])
  slot('slot_'+id,['head','face','hair_front','hat','hair_accessory'].includes(id)?'head':'body')
for(const id of ['legs','leg_b','pants','boots']) slot('slot_'+id,id==='leg_b'?'leg_b':'leg_a')
for(const [i,s] of sides.entries()){
  slot('slot_weapon_'+s,'angle_'+s)
  slot('slot_arm_'+(i?'back':'front'),'shoulder_'+s)
  for(const id of ['upper','fore','palm']) slot('slot_'+id+'_'+s,id+'_'+s)
}
slot('slot_string','grip_off')
slot('slot_effect','tip')
const textures=new Map()
function region(slotName,id,png,x=0,y=0) {
  if(!png.data.some((v,i)=>i%4===3&&v)) return null
  const key=png.width+'-'+crypto.createHash('sha256').update(png.data).digest('hex')
  if(!textures.has(key)) {
    textures.set(key,id)
    image(id,png)
  }
  const s='slot_'+slotName, texture=textures.get(key)
  if(!skin.attachments[s][texture]) attach(s,texture,texture,x,y)
  return texture
}
for(const [d,dir] of dirs.entries()){
  const cape=region('cape','cape_ruby_'+dir,art.cape(d),0,-32)
  pose('cape_'+d,{[S('cape')]:cape})
  for(const m of range(2)){
    const tag=m+'_'+dir
    const part=(id,n,t=0)=>region(id,id+'_'+m+t+'_'+dir,art.cell(m,d,n,t),0,-32)
    pose('base_'+m+'_'+d,{[S('head')]:region('head','head_'+tag,art.underlay(m,d,true),0,-32),[S('torso')]:region('torso','torso_'+tag,art.underlay(m,d,false),0,-32),[S('face')]:part('face',2),[S('legs')]:part('legs',6),[S('leg_b')]:part('leg_b',7)})
    for(const t of range(2)){
      pose('hair_'+m+'_'+t+'_'+d,{[S('hair_back')]:part('hair_back',0,t),[S('hair_front')]:part('hair_front',1,t)})
      pose('coat_'+m+'_'+t+'_'+d,{[S('outfit')]:part('outfit',3,t)})
    }
    for(const [i,id] of ['ranger','steel'].entries()){
      pose('coat_'+m+'_'+(i+2)+'_'+d,{[S('outfit')]:region('outfit',id+'_'+tag,art.armour(m,d,i),0,-32)})
      pose('hat_'+m+'_'+id+'_'+d,{[S('hat')]:region('hat','hat_'+id+'_'+tag,art.headwear(m,d,i),0,-32)})
    }
    pose('coat_'+m+'_4_'+d,{[S('outfit')]:region('outfit','robe_'+tag,robe.coat(d,m),0,-32)})
  }
}
pose('mask_bow',{[S('string')]:null})
pose('mask_wand',{[S('effect')]:null})
pose('unmask',{})
pose('no_hair',{[S('hair_front')]:null,[S('hair_back')]:null})
pose('no_coat',{[S('outfit')]:null})
pose('no_cape',{[S('cape')]:null})
pose('no_hat',{[S('hat')]:null})
const items={}
for(const id of ['sword','wand','bow','shield','flare']){
  const s=id==='flare'?'effect':id==='shield'||id==='bow'?'weapon_off':'weapon_main'
  items[id]=region(s,'prop_'+id+'_right',art.weapon(id))
}
const catalog={sword:['sword'],wand:['wand'],bow:['bow'],shield:['shield']}
// Optional same-grip props use a right-facing, centred 64 px canvas.
const extras='lab/props'
if(fs.existsSync(extras)) for(const file of fs.readdirSync(extras).sort()){
  if(!file.endsWith('.png')) continue
  const match=/^(sword|wand|bow|shield)_([a-z0-9]+)_right\.png$/.exec(file)
  if(!match) throw Error('Invalid prop filename '+file)
  const [,kind,id]=match
  if(id in items||id==='none') throw Error('Duplicate ID '+id)
  const png=PNG.sync.read(fs.readFileSync(extras+'/'+file))
  if(png.width!==64||png.height!==64||!png.data[4*(32*64+32)+3]) throw Error('Missing grip at (32,32) '+file)
  items[id]=region(['bow','shield'].includes(kind)?'weapon_off':'weapon_main','prop_'+id+'_right',png)
  catalog[kind].push(id)
}
fs.writeFileSync('lab/catalog.json',JSON.stringify(catalog,null,2)+'\n')
// Front views use separate pixel paintings, never scale the grip or its parent.
for(const id of ['none',...catalog.sword,...catalog.wand]) pose('main_'+id,{[S('weapon_main')]:items[id]??null,[B('tip','x')]:21})
for(const id of ['none',...catalog.shield,...catalog.bow]) pose('off_'+id,{[S('weapon_off')]:items[id]??null})
for(const id of ['sword','wand','bow','shield']){
  const hand=['bow','shield'].includes(id)?'off':'main'
  for(const depth of hand==='main'?['oblique','front']:['front']){
    const key=id+'_'+depth, slot='weapon_'+hand
    const attachment=region(slot,'prop_'+key,art.projected(id,depth))
    const frame={[S(slot)]:attachment}
    if(hand==='main') frame[B('tip','x')]=id==='wand'?art.gem[depth]:21
    pose(hand+'_'+key,frame)
  }
}
const south={}
pose('off_bow_se',{[S('weapon_off')]:region('weapon_off','prop_bow_se',art.weapon('bow',true))})
const armNames=['arm_front','arm_back']
function order(d,mir,guard) {
  const arm=i=>{
    const s=sides[i],weapon='weapon_'+s
    const parts=[armNames[i],'upper_'+s,'fore_'+s,'palm_'+s]
    return i&&(guard===1||guard===3)?[...parts,weapon]:[weapon,...parts]
  }
  // South cuts cross in front of the free hand or shield. Keep rest order intact.
  const far=mir||guard===3?1:0, near=1-far
  const back=d>=3
  const list=['hair_back','legs','leg_b','pants','boots','torso','outfit','head','face','hair_front','hat','hair_accessory']
  list.splice(back?7:0,0,'cape')
  if(d===1) list.splice(list.indexOf('legs'),0,...arm(far))
  else if(d===2 && guard===2) list.splice(list.indexOf('head'),0,...arm(far))
  else if(d!==0) list.unshift(...arm(far))
  else list.push(...arm(far))
  if(d===4) list.unshift(...arm(near))
  else if(d===3) list.splice(list.indexOf('hair_front'),0,...arm(near))
  else list.push(...arm(near))
  // On diagonals only the bow and string cross the coat. The distant hand
  // stays with its sleeve behind the body, including after root reflection.
  if(guard===2 && (d===1||d===2)) {
    // Keep both bow tips and the string in the same plane, below the face.
    // West: the drawing fingers stay behind the near holding arm.
    const late=d===1?['palm_'+sides[near]]:mir?['palm_off','palm_main']:['palm_off']
    for(const key of late) list.splice(list.indexOf(key),1)
    list.splice(list.indexOf('weapon_off'),1)
    list.splice(list.indexOf('head'),0,'weapon_off','string')
    list.push(...late)
  } else if(guard===2 && d===3) {
    // The near sleeve stays visible, but the bow plane is beyond the back.
    list.splice(list.indexOf('weapon_off'),1)
    list.unshift('weapon_off','string')
  } else list.splice(list.indexOf('weapon_off'),0,'string')
  list.splice(list.indexOf('weapon_main'),0,'effect')
  return [...list,'gloves'].map(s=>'slot_'+s)
}
function armPose(i,j,h,split,style) {
  const s=sides[i],id=armNames[i]
  const frame={...xy('fore_'+s,j),...xy('palm_'+s,sub(h,j))}
  const names=[id,'upper_'+s,'fore_'+s,'palm_'+s]
  for(const n of names) frame[S(n)]=null
  const base=art.arm(j,h,false,split,style),forest=art.arm(j,h,true,split,style)
  for(const [k,p] of base.entries()){
    const n=names[split?k+1:k], a='slot_'+n
    const code=(style?style.code+'_':'')+[...j,...h].join('x').replaceAll('-','m')
    const key=region(n,n+'_'+code+'_left',p)
    if(!key) throw Error('Empty segment '+n+JSON.stringify({j,h,style}))
    frame[S(n)]=key
    if(k===0) {
      const tex=region(n,n+'_green'+code+'_left',forest[k])
      dyed.attachments[a]??={}
      dyed.attachments[a][key]={...skin.attachments[a][tex],name:key}
    }
  }
  return frame
}

for(const d of range(5)){
  const a=(2+d)*Math.PI/4,side=Math.sin(d*Math.PI/4)
  for(const mir of (d===0||d===4?[0]:[0,1])){
    const view=mir?d:((8-d)%8)
    const x=[-8,-7,3,7,8][d]*(mir?-1:1)
    // Both side-view sockets sit inside the narrow profile. Swap depth with the root flip.
    const shoulder=d===2?[[mir?-1:-4,-28],[mir?-4:-1,-28]]:[[x,-28],[-x,-28]]
    // Project the shoulders forward only in these three bow views.
    const bowShoulder=({3:[[-7,-28],[-2,-28]],6:[[-1,-28],[-5,-26]],7:[[-9,-28],[-1,-28]]})[view]??shoulder
    for(const guard of (view===0?[0,1,2,3]:[0,1,2])) pose('view_'+view+'_'+guard,{
      [B('root','scaleX')]:mir?-1:1,'drawOrder.skeleton.order':order(d,mir,guard),
      ...xy('shoulder_main',(guard===2?bowShoulder:shoulder)[0]),...xy('shoulder_off',(guard===2?bowShoulder:shoulder)[1])
    })
    for(const mode of ['idle','walk','run','jump']){
      const frames=range(8).map(k=>{
        // Stance, passing, push-off, flight. Opposite legs share a half-cycle delay.
        if(mode==='run'){
          const foot=t=>[Math.round((d===2?1:side*.58)*[-3,-1,1,3,3,1,-1,-3][t]),[0,0,0,-2,-4,-4,-3,-1][t]]
          return {...xy('leg_a',foot(k)),...xy('leg_b',foot((k+4)%8)),
            [B('body','y')]:[-1,0,-1,-2][k%4]}
        }
        if(mode==='jump'){
          const y=[2,-4,-9,-12,-11,-7,1,0][k]
          const stride=Math.round(side*[0,1,2,2,2,1,0,0][k])
          const floor=Math.min(0,y)
          return {...xy('leg_a',[-stride,floor-[0,0,1,2,2,1,0,0][k]]),
            ...xy('leg_b',[stride,floor-[0,1,3,4,3,1,0,0][k]]),[B('body','y')]:y}
        }
        const sign=[0,1,1,1,0,-1,-1,-1][k]
        const stride=mode==='idle'?0:sign
        const step=Math.round(side*stride)
        const lift=mode==='idle'?0:1
        return {...xy('leg_a',[step,k===2?-lift:0]),...xy('leg_b',[-step,k===6?-lift:0]),
          [B('body','y')]:mode==='idle'?(k<4?0:-1):k%4===2?-lift:0}
      })
      if(!mir && (mode==='run'||mode==='jump')) frames.forEach((frame,k)=>{
        for(const m of [0,1]){
          const base={...sample('base_'+m+'_'+d)}
          for(const i of [0,1]){
            const leg=i?'leg_b':'leg_a', slot=i?'leg_b':'legs'
            const dx=frame[B(leg,'x')],dy=frame[B(leg,'y')],bodyY=frame[B('body','y')]
            const bend=side*(mode==='jump'?[1,1,2,3,3,2,1,0][k]:[0,1,0,0,1,2,3,2][(k+4*i)%8])
            const png=art.flexLeg(m,d,i+6,dx,dy,bodyY,bend)
            base[S(slot)]=region(slot,[slot,m,d,mode,k].join('_'),png,0,-32)
          }
          pose(['base',m,d,mode,k].join('_'),base)
        }
      })
      clip(mode+'_'+d+'_'+mir,frames)
      frames.forEach((p,k)=>pose('step_'+view+'_'+mode+'_'+k,p))
    }
    // Brace only overrides the shield arm. Keep the main hand in its hold pose.
    for(const k of range(8)){
      const {j,h,rot}=motion.solve(view,d,1,shoulder[1],'brace',k)
      if(k===0||k===7) continue
      pose('brace_'+view+'_'+k,{...armPose(1,j,h,false,null),[B('angle_off','rotation')]:rot})
    }
    for(const male of [false,true]) for(const action of ['idle','walk','run','jump','slash','return','finish','cast','draw','guard','hold','aim']){
      const sword=['slash','return','finish'].includes(action)
      if(male && !sword && view!==3 && !(d===2 && ['idle','hold','aim','draw'].includes(action))) continue
      const bow=['draw','aim'].includes(action)
      const count=sword?(action==='finish'?5:4):action==='idle'||action==='hold'||action==='aim'?1:8
      const frames=range(count).map(k=>{
        const frame={[S('string')]:null,[S('effect')]:null}
        if(action==='cast' && k>=3 && k<=6) frame[S('effect')]=items.flare
        const hands=[]
        for(const i of [0,1]){
          const s=sides[i]
          // Keep R6 joint transforms. The resting sleeve stays identical throughout a cut.
          const socket=bow?bowShoulder[i]:shoulder[i]
          const {j,h,rot}=motion.solve(view,d,i,socket,action,k)
          const rest=d===0 && (action==='idle'||action==='hold'||(sword&&i===1))
          // On SW the stationary off arm is the near sleeve. On SE it is the main arm.
          const diagonal=d===1 && i===(mir?0:1) && (sword||action==='idle'||action==='hold')
          const profile=d===2 && i===(mir?0:1) && (sword||action==='idle'||action==='hold')
          const bowSeam=bow && (d===0 || (d<=2 && i===(mir?0:1)))
          const style=bowSeam ? {bow:true,clasp:i===1&&[6,7].includes(view),d,view,male,
            out:Math.sign(shoulder[i][0]),offset:sub(shoulder[i],socket),code:'join'+view+i+Number(male)} :
          rest || diagonal || profile || (sword && i===0 && view===0) ? {
            rest,
            male,d,view,out:Math.sign(shoulder[i][0]),near:true,
            code:rest?'rest'+i:'cut'+view+(male?'m':'f')
          } : male && view===3 && i===1 ? {softHand:true,code:'neHand'} : null
          hands.push(add(socket,h))
          if(bow && view===6 && i===0){
            // The nock still follows the right hand; the entire far arm is occluded.
            Object.assign(frame,xy('fore_main',j),xy('palm_main',sub(h,j)))
            for(const id of ['arm_front','upper_main','fore_main','palm_main'])frame[S(id)]=null
          } else Object.assign(frame,armPose(i,j,h,bow,style))
          frame[B('angle_'+s,'rotation')]=rot
        }
        if(bow){
          const delta=sub(hands[0],hands[1])
          const shot=action==='draw'?Math.max(0,k-4):0
          frame[S('string')]=region('string','string_'+view+'x'+k+'_'+dirs[d],art.string(delta,a,shot,d===0))
        }
        return frame
      })
      if(view===0&&!male) south[action]=frames.map(frame=>{
        // Only non-attacking poses may use perspective art. New actions
        // default to the equipped region for the entire swing or cast.
        if(!['idle','walk','run','jump','hold','guard'].includes(action)) return ''
        const angle=frame[B('angle_main','rotation')]
        const distance=Math.abs(angle-90)
        return distance<=36?'_front':distance<=65?'_oblique':''
      })
      if(!male) clip(action+'_arms_'+view,frames)
      frames.forEach((frame,k)=>pose((male?'pose_m_':'pose_')+action+'_'+view+'_'+k,frame))

    }
  }
}
fs.writeFileSync('lab/south.json',JSON.stringify(south,null,2)+'\n')
// The shield uses a dedicated off-hand hold, including during all three swings.
for(const v of range(8)){
  for(const prefix of [2,3,6].includes(v)?['','m_']:['']){
    const support=action=>Object.fromEntries(Object.entries(sample('pose_'+prefix+action+'_'+v+'_0'))
      .filter(([key])=>key.includes('_off.')||key===S('arm_back')))
    pose('block_'+prefix+v,support([3,4,5].includes(v)?'guard':'hold'))
    pose('carry_'+prefix+v,support('hold'))
  }
}
// Replace only the visible arm regions. The same clocks, joint coordinates,
// handedness, draw order and support overrides drive both coat variants.
for(const {id} of [...doc.animations]){
  if(!/^(pose_|block_|carry_|brace_)/.test(id)||id.includes('_m_'))continue
  const frame=sample(id)
  for(const [i,s] of sides.entries()){
    const upper=S('upper_'+s),fore=S('fore_'+s),palm=S('palm_'+s),whole=S(armNames[i])
    if(!frame[whole]&&!frame[upper])continue
    const h=['x','y'].map(axis=>frame[B('fore_'+s,axis)]+frame[B('palm_'+s,axis)])
    const raised=h[1]<8 && !/^pose_(idle|walk|run)_/.test(id)
    const view=Number(id.split('_').at(/^(block|carry)_/.test(id)?-1:-2))
    const rest=sample('view_'+view+'_0')
    const sign=rest[B('shoulder_'+s,'x')]<0?1:-1
    const bow=i===1 && [6,7].includes(view) && !!frame[upper]
    const shift=['x','y'].map(axis=>{
      const bone=B('shoulder_'+s,axis)
      return bow?rest[bone]-sample('view_'+view+'_2')[bone]:0
    })
    const code='mantle_'+Number(raised)+'_'+(sign<0?'l':'r')+(bow?view:'')
    frame[whole]=region(armNames[i],code,robe.shoulder(raised,sign,shift))
    frame[upper]=null
    frame[fore]=null
    frame[palm]=region('palm_'+s,'cuff_'+h.join('x').replaceAll('-','m'),robe.cuff(h))
  }
  pose('robe_'+id,frame)
}
// Standalone full-pose clips for CLI review without the Godot track controller.
function sample(id,k=0) {
  const anim=doc.animations.find(a=>a.id===id)
  return Object.fromEntries(anim.timelines.map(t=>[[t.target,t.id,t.property].join('.'),t.keys.filter(key=>key.time<=k/10).at(-1).value]))
}
for(const d of range(5)){
  const v=(8-d)%8
  for(const action of ['idle','walk','run','jump','attack','cast','draw','guard']){
    const weapon=action==='cast'?'wand':action==='draw'?'none':'sword'
    const off=action==='guard'?'shield':action==='draw'?'bow':'none'
    const frames=range(8).map(k=>{
      const arm=['attack','guard'].includes(action)?(k<4?'slash':'return'):action
      const tick=action==='idle'?0:['attack','guard'].includes(action)?k%4:k
      const projection=v===0 && weapon!=='none'?south[arm][tick]:''
      const orderId=v===0 && ['attack','guard'].includes(action)?3:action==='draw'?2:Number(action==='guard')
      return {
        ...sample('base_0_'+d+(['run','jump'].includes(action)?'_'+action+'_'+k:'')),...sample('coat_0_0_'+d),...sample('hair_0_0_'+d),
        ...sample('view_'+v+'_'+orderId),
        ...sample('main_'+weapon+projection),...sample('off_'+off+(v===0 && off!=='none'?'_front':'')),
        ...sample((['walk','run','jump'].includes(action)?action:'idle')+'_'+d+'_0', ['attack','guard'].includes(action)?0:k),
        ...sample(arm+'_arms_'+v,tick),
        ...(action==='guard'?sample('block_'+v):{})
      }
    })
    clip(action+'_'+dirs[d],frames)
  }
}
for(const t of doc.images) if(!fs.existsSync('lab/'+t.src)) throw Error('Missing '+t.src)
for(const list of [doc.images,doc.animations]) if(new Set(list.map(o=>o.id)).size!==list.length) throw Error('Duplicate ID')
save()
console.log(doc.images.length,'regions',doc.animations.length,'clips')
