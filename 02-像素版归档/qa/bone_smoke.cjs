const {rig,PNG}=require('./bone_lib.cjs')
const {doc,slot,image,attach,clip,save}=rig('smoke')
for(const id of ['a','b']) slot(id,'root','red')
for(const [id,c] of [['red',0xf18b6aff],['green',0x4fdbadff],['blue',0x6699ffff]]) {
  const p=new PNG({width:10,height:10})
  for(let i=0;i<100;i++) p.data.writeUInt32BE(c,i*4)
  image(id,p)
  for(const s of ['a','b']) attach(s,id,id,s==='a'?-4:4)
}
clip('flip',[{'bone.root.scaleX':-1,'drawOrder.skeleton.order':['b','a']}])
clip('hair',[{'slot.a.attachment':'green'}])
clip('coat',[{'slot.b.attachment':'blue'}])
doc.stateMachines.push({name:'test',id:'test',bindings:[],scripts:[],listeners:[],
  inputs:[{id:'move',name:'move',type:'bool',default:false}],
  layers:[{id:'base',name:'base',entry:'idle',transitions:[],states:[
    {name:'idle',id:'idle',type:'animation',animation:'flip',loop:true,speed:1,x:0,y:0}
  ]}]})
save()
