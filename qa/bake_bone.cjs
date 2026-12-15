// Run from the repository root. Generate independent wardrobe tracks and stepped poses.
const fs=require('fs'), crypto=require('crypto')
const {rig,PNG}=require('./bone_lib.cjs')
const art=require('./bone_art.cjs')
const {doc,bone,slot,image,attach,clip,save}=rig('traveler')
const dirs=['down','down_left','left','up_left','up']
const sides=['main','off']
const range=n=>Array.from({length:n},(_,i)=>i)
const polar=(a,r)=>[Math.round(r*Math.cos(a)),Math.round(r*Math.sin(a))]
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


  }
}
pose('mask_bow',{[S('string')]:null})
pose('mask_wand',{[S('effect')]:null})
pose('unmask',{})
pose('no_hair',{[S('hair_front')]:null,[S('hair_back')]:null})
pose('no_coat',{[S('outfit')]:null})
pose('no_cape',{[S('cape')]:null})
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
for(const id of ['none',...catalog.sword,...catalog.wand]) pose('main_'+id,{[S('weapon_main')]:items[id]??null})
for(const id of ['none',...catalog.shield,...catalog.bow]) pose('off_'+id,{[S('weapon_off')]:items[id]??null})
const armNames=['arm_front','arm_back']
function order(d,mir,shield) {
  const arm=i=>{
    const s=sides[i],weapon='weapon_'+s
    const parts=[armNames[i],'upper_'+s,'fore_'+s,'palm_'+s]
    return i&&shield?[...parts,weapon]:[weapon,...parts]
  }
  const far=mir?1:0, near=1-far
  const back=d>=3
  const list=['hair_back','legs','leg_b','pants','boots','torso','outfit','head','face','hair_front','hat','hair_accessory']
  list.splice(back?7:0,0,'cape')
  if(d!==0) list.unshift(...arm(far))
  else list.push(...arm(far))
  if(d===4) list.unshift(...arm(near))
  else if(d===3) list.splice(list.indexOf('hair_front'),0,...arm(near))
  else list.push(...arm(near))
  list.splice(list.indexOf('weapon_off'),0,'string')
  list.splice(list.indexOf('weapon_main'),0,'effect')
  return [...list,'gloves'].map(s=>'slot_'+s)
}
function armPose(i,j,h,split) {
  const s=sides[i],id=armNames[i]
  const frame={...xy('fore_'+s,j),...xy('palm_'+s,sub(h,j))}
  const names=[id,'upper_'+s,'fore_'+s,'palm_'+s]
  for(const n of names) frame[S(n)]=null
  const base=art.arm(j,h,false,split),forest=art.arm(j,h,true,split)
  for(const [k,p] of base.entries()){
    const n=names[split?k+1:k], a='slot_'+n
    const code=[...j,...h].join('x').replaceAll('-','m')
    const key=region(n,n+'_'+code+'_left',p)
    if(!key) throw Error('Empty segment '+n)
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
    for(const guard of [0,1]) pose('view_'+view+'_'+guard,{
      [B('root','scaleX')]:mir?-1:1,'drawOrder.skeleton.order':order(d,mir,guard),
      ...xy('shoulder_main',shoulder[0]),...xy('shoulder_off',shoulder[1])
    })
    for(const mode of ['idle','walk','run']){
      const frames=range(8).map(k=>{
        const sign=[0,1,1,1,0,-1,-1,-1][k]
        const stride=mode==='idle'?0:sign*(mode==='run'?2:1)
        const step=Math.round(side*stride)
        const lift=mode==='idle'?0:mode==='run'?2:1
        return {...xy('leg_a',[step,k===2?-lift:0]),...xy('leg_b',[-step,k===6?-lift:0]),
          [B('body','y')]:mode==='idle'?(k<4?0:-1):k%4===2?-lift:0}
      })
      clip(mode+'_'+d+'_'+mir,frames)
      frames.forEach((p,k)=>pose('step_'+view+'_'+mode+'_'+k,p))
    }
    for(const action of ['idle','walk','run','slash','return','finish','cast','draw','guard','hold','aim']){
      const sword=['slash','return','finish'].includes(action)
      const bow=['draw','aim'].includes(action)
      const count=sword?(action==='finish'?5:4):action==='idle'||action==='hold'||action==='aim'?1:8
      const frames=range(count).map(k=>{
        const frame={[S('string')]:null,[S('effect')]:null}
        const hands=[]
        const pull=action==='aim'?0:[0,.35,.7,1,1,.4,.1,0][k]
        for(const i of [0,1]){
          const s=sides[i],out=d===2?(i===mir?-1:1):Math.sign(shoulder[i][0])
          let angle=Math.PI/2-out*.23, bend=.6
          let rot=i?0:2.9
          if(action==='walk'||action==='run') {
            angle+=Math.sin(k*Math.PI/4)*(i?-1:1)*(action==='walk'?.38:.77)
            bend=action==='walk'?.56:1.12
            rot+=.24*Math.sin(k*Math.PI/4)
          }
          if(sword&&!i){
            const u=(count===4?[-1,-.1,.83,.27]:[-1,-.48,.05,.87,.25])[k]*(action==='return'?-1:1)
            angle=a+u*.92
            rot=a+u*(count===4?1.45:2.1)
            bend=.48+Math.abs(u)*.62
          }
          if(i&&['guard','hold'].includes(action)) {
            angle=a+.52*out
            bend=1.2
          }
          if(action==='cast'&&!i){
            const t=[0,.42,.85,1,1,.72,.42,.1][k]
            angle=2.35+t*1.83
            rot=3+t*1.55
            if(k===4) angle=rot=(4.18+a)/2
            if(k===5) angle=rot=a
            if(k===6) angle=rot=(a+2.55)/2
            if(k>=3&&k<=6) frame[S('effect')]=items.flare
          }
          if(bow) {
            const inward=d===2?0:Math.atan2(-shoulder[i][0]*Math.cos(a),11-shoulder[i][0]*Math.cos(a+Math.PI/2))
            angle=a-inward*.68
            bend=i?.46:1.2+pull*1.23
            if(d===0||d===4){
              const goal=[-shoulder[i][0],(d===0?1:-1)*(i?8:6-pull*7)]
              angle=Math.atan2(goal[1],goal[0])
              bend=2*Math.acos(Math.min(1,Math.hypot(...goal)/11.5))
            }
            rot=i?a:0
          }
          const j=polar(angle+out*bend*.48,6)
          const h=add(j,polar(angle-out*bend*.52,5.5))
          hands.push(add(shoulder[i],h))
          Object.assign(frame,armPose(i,j,h,bow))
          frame[B('angle_'+s,'rotation')]=rot*180/Math.PI
        }
        if(bow){
          const delta=sub(hands[0],hands[1])
          const shot=action==='draw'&&k===5
          frame[S('string')]=region('string','string_'+view+'x'+k+'_'+dirs[d],art.string(delta,a,shot))
        }
        return frame
      })
      clip(action+'_arms_'+view,frames)
      frames.forEach((frame,k)=>pose('pose_'+action+'_'+view+'_'+k,frame))

    }
  }
}
// The shield uses a dedicated off-hand hold, including during all three swings.
for(const v of range(8)){
  const hold=sample('pose_hold_'+v+'_0')
  const off=Object.fromEntries(Object.entries(hold).filter(([key])=>key.includes('_off.')||key===S('arm_back')))
  pose('block_'+v,off)
}
// Standalone full-pose clips for CLI review without the Godot track controller.
function sample(id,k=0) {
  const anim=doc.animations.find(a=>a.id===id)
  return Object.fromEntries(anim.timelines.map(t=>[[t.target,t.id,t.property].join('.'),t.keys.filter(key=>key.time<=k/10).at(-1).value]))
}
for(const d of range(5)){
  const v=(8-d)%8
  for(const action of ['idle','walk','run','attack','cast','draw','guard']){
    const weapon=action==='cast'?'wand':action==='draw'?'none':'sword'
    const off=action==='guard'?'shield':action==='draw'?'bow':'none'
    const frames=range(8).map(k=>({
      ...sample('base_0_'+d),...sample('coat_0_0_'+d),...sample('hair_0_0_'+d),
      ...sample('view_'+v+'_'+Number(action==='guard')),...sample('main_'+weapon),...sample('off_'+off),
      ...sample((['walk','run'].includes(action)?action:'idle')+'_'+d+'_0',k),
      ...sample((['attack','guard'].includes(action)?(k<4?'slash':'return'):action)+'_arms_'+v,['attack','guard'].includes(action)?k%4:k),
      ...(action==='guard'?sample('block_'+v):{})
    }))
    clip(action+'_'+dirs[d],frames)
  }
}
for(const t of doc.images) if(!fs.existsSync('lab/'+t.src)) throw Error('Missing '+t.src)
for(const list of [doc.images,doc.animations]) if(new Set(list.map(o=>o.id)).size!==list.length) throw Error('Duplicate ID')
save()
console.log(doc.images.length,'regions',doc.animations.length,'clips')
