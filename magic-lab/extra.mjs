import fs from 'node:fs'
import {loadEffect,renderFrames,spriteSheet,save} from '../../pixelfx/tools/lib/fxlib.mjs'
let map=JSON.parse(fs.readFileSync("project/spells.json"))
for(let id of ['water/geyser','shadow/black-hole','melee/scythe-reap','melee/double-slash','water/wave-crash']){
 const fx=await loadEffect(id),key=id.split('/')[1]
 const s=spriteSheet(fx,renderFrames(fx,{actor:false,bg:'none',fps:24}),key)
 save('project/fx/'+key+'.png',s.png)
 map[key]=s.json.meta.pixelfx
}
save('project/spells.json',JSON.stringify(map,null,2))
import {pathToFileURL} from 'node:url'
for(let id of ['shadow/shadow-tendrils','explosions/big-explosion','holy/smite','arcane/star-fall']){
 const fx=await loadEffect(id),key=id.split('/')[1]
 const src=fs.readFileSync(fx.file,'utf8').replace(/from "(.+?)"/g,(_,p)=>'from "'+new URL(p,pathToFileURL(fx.file)).href+'"')
 .replace(/(?:band|oval)\(p, .+?;$/gm,'void 0;').replace(/p\.ring\(.+?;$/gm,'void 0;')
 fx.mod={...await import('data:text/javascript;base64,'+Buffer.from(src).toString('base64')),meta:fx.meta}
 const s=spriteSheet(fx,renderFrames(fx,{actor:false,bg:'none',fps:24}),key)
 save('project/fx/'+key+'.png',s.png)
 map[key]=s.json.meta.pixelfx
}
save('project/spells.json',JSON.stringify(map,null,2))
