const fs=require('fs'),{chromium}=require('playwright')
const sites=[
['冒险者公会',565,276,24,14,'受理任务、交付委托、组队','南门主街正对公会，门前留出集结区。二楼可预留会长室。'],
['旅店',263,303,18,12,'住宿、休息、整理行囊','靠近西岸，避开锻造区。客房设在二楼，出门可直达广场。'],
['餐厅',263,721,16,11,'正餐、料理与出发前增益','靠近集市，食材方便运入。外摆桌席留在门廊一侧。'],
['酒馆',344,508,16,11,'打听传闻、招募队友','面向广场西侧支路，承接公会散场人流。后院与旅店之间留巷道。'],
['武器铺',826,301,16,11,'购置武器、锻造与修理','靠近东侧训练场。炉火和卸货点设在后院，避开主街。'],
['装备铺',810,509,16,11,'防具、饰品与装备调整','与武器铺共用东街。出门向东即可前往野外，向南可补药。'],
['药剂店',793,718,14,10,'购买药剂、解除异常','靠近东门和补给路口，回镇后可以就近治疗。'],
['露天集市',447,730,12,9,'购买杂货、出售战利品','两排摊位沿西侧布置，避免占用南北主街。'],
['驿站马厩',928,891,17,10,'存放坐骑、预留旅行服务','车马从东侧支路进出，不穿过广场。'],
['训练场',1029,407,18,23,'试用武器、练习技能','采用露天围栏，南侧留通道，靶位朝北。'],
['委托板',457,430,4,2,'浏览委托、查询指引','设在广场西北角，避开公会正门。'],
['居民小院',326,915,22,12,'镇民生活与后续支线预留','首版只做街景，院落入口向南，后续按任务逐栋开放。']]
const C=['#2e6964','#af5638','#af5638','#af5638','#46627d','#46627d','#427660','#b58235','#b58235','#b58235','#b58235','#797769']
let id=i=>String(i+1).padStart(2,'0'), mode=i=>i<7?'独立室内':i<9?'顶棚渐隐':i<11?'露天互动':'预留外景'
let t=(x,y,s,n=20,c='#233f3b',a='middle',w=600)=>`<text x="${x}" y="${y}" font-size="${n}" fill="${c}" text-anchor="${a}" font-weight="${w}">${s}</text>`
let r=(x,y,w,h,c,k=0,st='none',sw=1)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${k}" fill="${c}" stroke="${st}" stroke-width="${sw}"/>`
let p=(d,c,w=1,f='none',extra='')=>`<path d="${d}" stroke="${c}" stroke-width="${w}" fill="${f}" stroke-linejoin="round" stroke-linecap="round" ${extra}/>`
let circle=(x,y,z,c,st='none',w=1)=>`<circle cx="${x}" cy="${y}" r="${z}" fill="${c}" stroke="${st}" stroke-width="${w}"/>`
let s=`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1680 1210" font-family="Microsoft YaHei, sans-serif"><defs><pattern id="grain" width="31" height="27" patternUnits="userSpaceOnUse"><circle cx="7" cy="9" r="1" fill="#547658" opacity=".14"/><circle cx="23" cy="21" r=".8" fill="#547658" opacity=".12"/></pattern><clipPath id="frame"><rect x="36" y="129" width="1130" height="1016" rx="20"/></clipPath></defs>`
s+=r(0,0,1680,1210,'#f5f1e5')+t(42,73,'冒险者小镇',50,'#193f39','start',800)+t(350,69,'建筑分布与通行规划',28,'#547067','start')+t(1635,51,'风吹原    /    首个建筑群     01',22,'#265d55','end')+t(1635,91,'概念总平面   ·   方案 A   /   待确认',19,'#846343','end')
s+='<g clip-path="url(#frame)">'+r(36,129,1130,1016,'#dce3c2')
for(let i=0;i<5;i++)s+=p('M 55 '+(340+i*24)+' Q 206 '+(119+i*22)+' 415 '+(145+i*15)+' T 798 '+(136+i*11)+' T 1193 '+(258+i*22),'#bccba4',1.6)
for(let i=0;i<4;i++)s+=p('M 648 '+(1163-i*19)+' Q 691 '+(994-i*24)+' 900 '+(1035-i*17)+' T 1190 '+(866-i*25),'#b8c89f',1.6)
s+=r(36,129,1130,1016,'url(#grain)')
let river='M 49 95 Q 131 239 86 399 T 109 707 Q 136 835 91 965 T 56 1204'
for(let [w,c] of [[111,'#b4cba1'],[89,'#f3e3bc'],[76,'#81b8b7'],[64,'#9ccdc6']])s+=p(river,c,w)
s+=p(river,'#d1e9d9',2,'none','stroke-dasharray="39 32"')
let roads=[['M565 1160 V329',68],['M 186 606 H1184',59],['M 239 605 Q 194 548 203 469 Q 206 398 266 395 H840 Q 922 395 922 464 V602',40],['M 345 600 V552 M 810 610 V553 M 263 397 V346 M 826 393 V343',39],['M 565 812 Q 428 813 263 812 V759 M 565 812 H929 Q 1033 812 1033 896 V950 Q 1033 986 931 986 H565 M 793 810 V757 M 928 983 V929 M 448 812 V764',40],['M 192 605 Q 169 753 190 913 Q 195 1014 322 1014 Q 426 1014 565 986 M326 1014 V957',32],['M 1030 604 V494 M 1033 891 Q 1089 792 1089 604',33],['M 417 394 V604 M 686 394 V812',30]]
for(let [pad,col] of [[9,'#bdad86'],[5,'#f7ebce'],[0,'#e7c993']])for(let [d,w] of roads)s+=p(d,col,w+pad)
s+=r(420,383,278,242,'#e8cd9c',60)+circle(564,506,91,'#e1c28a','#f5e3b9',5)+circle(564,506,79,'#ebd5a9','#cdab74',2)
s+=t(564,502,'集结广场',26)+t(564,535,'保持通行',17,'#755b3e')
s+=t(887,183,'北坡  ·  预留扩建',20,'#60734f')+t(285,189,'西岸生活区',22,'#835433')+t(1023,259,'东侧工坊区',21,'#526574')
s+=t(565,1100,'南门',22)+t(565,1130,'↓',26)+t(1084,613,'东门  →  野外',20)+t(583,888,'主',18)+t(583,916,'街',18)
s+=t(87,490,'河',19,'#326d70')+t(93,522,'湾',19,'#326d70')
s+=p('M1106 212 V158 M1094 180 L1106 158 L1118 180','#204b41',4)+t(1106,236,'北',17)
s+=t(806,1048,'车马绕行',18,'#6c795c')
function roof(x,y,w,h,c){
return r(x-w/2+5,y-h/2+8,w,h,'#29453632',5)+r(x-w/2,y-h/2,w,h,c,4,'#fff5da',3)+p('M'+(x-w/2+3)+' '+(y-h/2+3)+'h'+(w-6)+'l-18 '+(h/2-3)+'h-'+(w-42)+'Z','none',0,'#ffffff22')+p('M'+(x-w/2+2)+' '+(y+h/2-2)+'l20 -'+(h/2-2)+'h'+(w-44)+'l20 '+(h/2-2),'#1a2d3038',2,'#17272c25')+p('M'+(x-w/2+17)+' '+y+'h'+(w-34),'#f5cf8d',4)}
sites.forEach(([name,x,y,a,b],i)=>{
let w=a*8,h=b*8,c=C[i]
s+='<g class="site" data-i="'+i+'" tabindex="0" role="button" aria-label="'+name+'"><title>'+name+' · '+mode(i)+'</title>'
if(i<7||i===8)s+=roof(x,y,w,h,c)
if(i===0)s+=roof(x,y-12,70,h+20,c)
if(i===7){for(let k=-1;k<=1;k+=2){s+=r(x+k*27-19,y-36,38,72,c,4,'#fff5dc',3);for(let j=0;j<4;j++)s+=r(x+k*27-18,y-34+j*17,36,8,'#f8e6b6')}}
if(i===9){s+=r(x-72,y-92,144,184,'#d2bc81',10,'#8c7246',3);for(let u of [-42,0,42])s+=circle(x+u,y-58,12,'#f7edcb','#ae603c',4)+circle(x+u,y-58,4,'#ae603c');s+=p('M986 466 H1072','#aa8b52',3)}
if(i===10)s+=r(x-17,y-8,34,16,'#9a6138',2)
if(i===11)s+=roof(x-41,y-7,89,77,c)+roof(x+49,y+9,75,67,c)
if(i<10||i===11)s+=p('M'+(x-10)+' '+(y+h/2+5)+'h20l-10 13Z','#fff4d5',2,'#253c37')
let yy=i===10?y+10:y,ww=name.length*19+46
s+=r(x-ww/2,yy-18,ww,36,'#fff9e9',17,c,1.5)+circle(x-ww/2+18,yy,15,c)+t(x-ww/2+18,yy+5,id(i),14,'white')+t(x+15,yy+7,name,18,'#263c38')
s+='</g>'})
s+=r(149,1070,265,52,'#f6f0d9',9)+p('M171 1088 v11 h160 v-11 M251 1089 v10','#315b50',3)+t(172,1116,'0',13)+t(251,1116,'10',13)+t(331,1116,'20',13)+t(370,1104,'单位',15)
s+='</g>'
s+=r(1190,129,454,1016,'#fffaf0',18)+t(1220,182,'建筑与用途',29,'#234f46','start')
let rows=['接取与交付任务','住宿、休息','料理与增益','情报、招募','武器、锻造','防具、饰品','药剂、治疗','杂货、回收','坐骑、旅行','试招、练习','任务速览','后续支线']
let yy=190
sites.forEach(([name],i)=>{
if([0,7,9,11].includes(i)){yy+=45;s+=t(1221,yy,['独立室内  /  按 E 进入','开放顶棚  /  走入渐隐','露天互动','暂不开放'][[0,7,9,11].indexOf(i)],18,'#966334','start')+p('M1454 '+(yy-6)+' H1615','#d8ceb6',1)}
yy+=48;s+='<g class="site" data-i="'+i+'">'+circle(1238,yy-7,17,C[i])+t(1238,yy-1,id(i),15,'white')+t(1270,yy,name,21,'#25443d','start')+t(1614,yy,rows[i],18,'#597067','end',400)+'</g>'})
s+=r(1212,978,410,146,'#e7ecdc',12)+t(1231,1012,'推荐出发路线',20,'#24564a','start')+t(1231,1050,'南门 → 公会 → 武器铺 → 装备铺',19,'#325449','start')+t(1231,1086,'→ 药剂店 → 东门出镇',19,'#325449','start')
s+=t(42,1187,'▼  建议入口朝向      /      北上南下，正门优先朝南      /      地形与河湾为示意，未绑定地图坐标',19,'#52695b','start')+t(1638,1187,'01   /   规划稿',18,'#52695b','end')+'</svg>'
fs.writeFileSync('Town.svg',s)
let html=`<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width, initial-scale=1"><title>冒险者小镇 · 选址图</title><style>body{margin:0;background:#f5f1e5;font-family:Microsoft YaHei,sans-serif;color:#214639}svg{display:block;width:100%}.site{cursor:pointer}.site:hover,.active{filter:drop-shadow(0 0 7px #e99e20)}footer{position:sticky;bottom:0;background:#193e38;color:#fff7de;padding:16px 3%;line-height:1.7;font-size:17px}b{color:#ffd386;margin-right:24px}</style>${s}<footer id="detail">点击建筑或右侧名称，查看占地、用途和选址说明。</footer><script>let sites=${JSON.stringify(sites)};function pick(i){let [name,x,y,w,h,use,why]=sites[i];document.querySelectorAll('.site').forEach(e=>e.classList.toggle('active',e.dataset.i==i));document.getElementById('detail').innerHTML='<b>'+name+'　'+w+' × '+h+' 场景单位</b>'+use+'　'+why}document.querySelectorAll('.site').forEach(e=>{e.onclick=()=>pick(e.dataset.i);e.onkeydown=k=>{if(k.key==='Enter')e.click()}})</script>`
fs.writeFileSync('Town.html',html)
fs.writeFileSync('Town.csv','\ufeff编号,名称,中心X向东,中心Z向南,宽,深,入口,类型,用途,选址说明\r\n'+sites.map(([name,x,y,w,h,use,why],i)=>[id(i),name,(x-564)/8,(y-506)/8,w,h,i===10?'就近互动':'南',mode(i),use,why].join(',')).join('\r\n'))
;(async()=>{let b=await chromium.launch({executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'}),page=await b.newPage({viewport:{width:1680,height:1210},deviceScaleFactor:2});await page.setContent(html);await page.addStyleTag({content:'footer{display:none}'});await page.screenshot({path:'Town.png'});await page.locator('.site').first().click();for(let i=0;i<12;i++){await page.locator('.site').nth(i).click(); if(!(await page.locator('footer').textContent()).includes(sites[i][0]))throw Error('check');}console.log('12 sites checked');await b.close();await require('sharp')('Town.png').resize(1050).toFile('review.png')})()

