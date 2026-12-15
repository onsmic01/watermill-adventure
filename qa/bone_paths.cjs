// Plot actual Godot-space sockets for each exposure in the baked document.
const fs=require('fs')
const {animations}=JSON.parse(fs.readFileSync('lab/traveler.obone'))
const keys=new Map(animations.map(a=>[a.id,Object.fromEntries(a.timelines.map(t=>[t.id+'.'+t.property,t.keys[0].value]))]))
const add=(p,q)=>p.map((x,i)=>x+q[i])
const gold='#f8c979',mint='#7fe6cc',cream='#fff2d7'
let svg='<svg xmlns="http://www.w3.org/2000/svg" width="1440" height="970" viewBox="0 0 1440 970" font-family="Microsoft YaHei, sans-serif"><title>试装间动作轨迹</title><rect width="1440" height="970" fill="#10232b"/>'
function label(x,y,text,size=20,color=cream) {
  svg+='<text x="'+x+'" y="'+y+'" font-size="'+size+'" fill="'+color+'">'+text+'</text>'
}
function line(points,color,width=3,dash=''){
  svg+='<polyline points="'+points.join(' ')+'" stroke="'+color+'" fill="none" stroke-width="'+width+'" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="'+(dash||'none')+'"/>'
}
function dot(p,color,r=6){
  svg+='<circle cx="'+p[0]+'" cy="'+p[1]+'" r="'+r+'" fill="'+color+'"/>'
}
label(42,52,'水车村   /   肩、肘与握点',31)
label(765,51,'●  肩',19)
label(865,51,'●  肘',19,gold)
label(965,51,'●  握点',19,mint)
label(1090,51,'虚线为瞄准方向',19,'#9fbcc0')
for(const [row,[v,name,title,frames,tags]] of [
  [2,'slash','东向挥击',[-1,0,1,2,3],['待机','抬手','挥出','下落','回收']],
  [1,'draw','东南出射',[0,3,4,5,6],['搭箭','拉开','蓄力','离弦','出射']],
  [7,'draw','西南出射',[0,3,4,5,6],['搭箭','拉开','蓄力','离弦','出射']]
].entries()){
  const bow=name==='draw',view=keys.get('view_'+v+'_'+(bow?2:0))
  const scale=bow?4:9,sign=view['root.scaleX']
  label(37,128+row*288,title,23,gold)
  for(const [i,k] of frames.entries()){
    const x=i*253+148,y=row*288+87
    svg+='<rect x="'+x+'" y="'+y+'" width="245" height="270" rx="8" fill="#1d3840"/>'
    label(x+19,y+35,'0'+(i+1)+'    '+tags[i],18)
    const origin=[x+(bow?122+sign*23:75),y+(bow?104:100)+view['shoulder_main.y']*scale]
    const p=keys.get(k<0?'pose_idle_'+v+'_0':'pose_'+name+'_'+v+'_'+k)
    const point=(obj,id)=>[sign*scale*obj[id+'.x'],-scale*obj[id+'.y']]
    const hands=[]
    for(const s of bow?['off','main']:['main']){
      const a=add(origin,point(view,'shoulder_'+s))
      const b=add(a,point(p,'fore_'+s)),c=add(b,point(p,'palm_'+s))
      hands.push(c)
      line([a,b,c],s==='off'?'#6da09b':cream,4)
      dot(a,cream);dot(b,gold);dot(c,mint)
    }
    if(bow){
      const [center,pull]=hands
      const vec=n=>[sign*-n*scale,n*scale]
      line([add(center,vec(-18)),add(center,vec(24))],'#8bb8be',2,'5 6')
      const tail=k<5?pull:add(center,vec(k===5?-3:7))
      line([tail,add(tail,vec(17))],gold,3)
      dot(center,mint,5);dot(add(tail,vec(17)),gold,4)
    } else {
      const angle=-p['angle_main.rotation']*Math.PI/180
      line([hands[0],add(hands[0],[sign*38*Math.cos(angle),38*Math.sin(angle)])],'#9bdafa',5)
      dot(hands[0],mint)
    }
  }
}
label(38,955,'以肩高为基线，按设计像素绘制。蓝线仅表示朝向。每行独立放大，省略身体、弓身与遮挡。',17,'#9fbcc0')
fs.writeFileSync('qa/local/review/gallery/paths.svg',svg+'</svg>\n')
