const fs = require('fs')
const {PNG} = require('../tools/ob/node_modules/pngjs')
const {createDocument} = require('../tools/ob/node_modules/@openbone/core')
function rig(name) {
  const doc = createDocument(name,{width:112,height:112,originX:56,originY:88,fps:10,textureFilter:'nearest'})
  const {bones,slots,skins} = doc.skeleton
  bones[0].id='root'
  function bone(id,parent='root',x=0,y=0) {
    bones.push({...bones[0],id,name:id,parent,x,y})
  }
  function slot(id,bone='root',attachment=null) {
    slots.push({id,name:id,bone,attachment,blend:'normal',color:'#ffffffff'})
    skins[0].attachments[id]={}
  }
  function image(id,png) {
    const src='art/'+id+'.png'
    fs.mkdirSync('lab/art',{recursive:true})
    fs.writeFileSync('lab/'+src,PNG.sync.write(png))
    doc.images.push({id,name:id,src,width:png.width,height:png.height})
  }
  function attach(slot,name,image,x=0,y=0) {
    const {width,height}=doc.images.find(i=>i.id===image)
    skins[0].attachments[slot][name]={name,type:'region',image,x,y,rotation:0,scaleX:1,scaleY:1,width,height,color:'#ffffffff'}
    return name
  }
  function clip(id,frames) {
    const timelines=[]
    for(const path of Object.keys(frames[0])) {
      const [target,key,property]=path.split('.')
      const keys=[]
      frames.forEach((frame,i)=>{
        const value=frame[path]
        if(value===undefined) throw Error(id+' missing '+path)
        if(value!==keys.at(-1)?.value) keys.push({time:i/10,value,curve:'stepped'})
      })
      timelines.push({target,id:key,property,keys})
    }
    doc.animations.push({id,name:id,duration:frames.length/10,timelines,events:[]})
  }
  function save() {
    // Author in Godot screen coordinates, export in OpenBone Y-up space.
    for(const s of skins) for(const group of Object.values(s.attachments))
      for(const a of Object.values(group)) a.y=-a.y
    for(const a of doc.animations) for(const t of a.timelines)
      if(['y','rotation'].includes(t.property)) for(const key of t.keys) key.value=-key.value
    // Keep one record per line so regenerated changes stay reviewable.
    const data=JSON.stringify(doc).replaceAll('},{"id":','},\n{"id":')
    fs.writeFileSync('lab/'+name+'.obone',data+'\n')
  }
  return {doc,bone,slot,image,attach,clip,save}
}
module.exports={rig,PNG}
