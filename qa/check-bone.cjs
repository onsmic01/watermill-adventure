// Check the files Godot will load, independently of the pose generator.
const fs=require('fs'),assert=require('node:assert/strict')
const {PNG}=require('./bone_lib.cjs')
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
          if((rgba&255)&&rgba!==0x512e39ff) interior.add((y-16+dy)*64+x-16+dx)
        }
      }
      const seen=new Set([0])
      for(const i of seen) for(const j of [i-1,i+1,i-64,i+64]) if(interior.has(j))seen.add(j)
      assert(interior.has(0)&&seen.has(palm[1]*64+palm[0]),'Disconnected '+a.id+' '+hand)
      paths++
    }
  }
}
console.log('REGION_TEST true images='+images.size+' arm_paths='+paths)
