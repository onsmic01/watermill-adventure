// Author in shoulder space. Positive local X points toward the chest.
const linen={X:'492839',b:'855047',s:'bb8570',m:'dfb79a',c:'f5ddbf',h:'fff2d8',w:'fff9e8'}
const forest={X:'203f48',b:'226869',s:'397e79',m:'58a493',c:'84ceb0',h:'b4ebc7',w:'dcf6ce'}
// x starts four pixels outside the shoulder, y starts three above it.
// No inner outline between the shoulder cap and the bodice.
const low=[
'',
'.....mc',
'...shhc',
'..Xhhcc',
'..Xhccm',
'..Xccms',
'..Xmccs',
'..Xhhhs',
'..XssbX']
// Turn the shoulder into the upper arm over several rows. The cuff
// rotates toward the elbow while the shoulder stays at the same width.
const falling=[
'','.....mc','...shhc',
'..Xhhcc',
'..Xhccm',
'..Xccms',
'..Xmchb',
'...Xhhs',
'....Xsb']
const mid=[
'','.....mc','...shhc',
'..Xhhcc',
'..Xchccm',
'..Xmcms',
'...Xchhb',
'....Xhsb',
'.....Xb']
const high=[
'','....smc','...shhhc',
'..Xhwhcc',
'..Xhcccm',
'...Xcmchb',
'...Xmchhs',
'....Xshb',
'.....XX']
const raised=[
'','....smc','...shhhc',
'..Xhhccm',
'..Xccmchb',
'...Xmmhhs',
'....Xshb',
'.....XX']

function fitted(p,j,h,sign,palette){
 const jx=-j[0]*sign,jy=j[1]

 const cap=jx<=0?low:jx===1?falling:jx<4?mid:jy<=3?raised:high
 function put(x,y,v){p.data.writeUInt32BE(v,4*((y+16)*32+16-x*sign))}
 // Erase just the old shoulder cap. Preserve the elbow and everything distal.
 for(let y=-4;y<=6;y++)for(let x=-4;x<=7;x++){
   const along=(x*jx+y*jy)/Math.hypot(jx,jy)
   if(along<4.15 && Math.hypot(x+sign*h[0],y-h[1])>3 && Math.hypot(x,y)<6.6)put(x,y,0)
 }
 cap.forEach((line,r)=>[...line].forEach((c,k)=>{if(palette[c])put(k-4,r-3,parseInt(palette[c]+'ff',16))}))

 // Continue the sloped outer contour from the collar to the cuff.
 const edge=(x,y,c)=>put(x,y,parseInt(palette[c]+'ff',16))
 edge(1,-4,'X')
 edge(0,-3,'X');edge(1,-3,'m')
 edge(-1,-2,'X');edge(0,-2,'m')
 edge(-2,-1,'X')
 if(cap===high||cap===raised)edge(-1,-1,'h')
 if(cap===low)edge(-2,7,'X')


}

// Both frontal sleeves use the same stationary cap. The inner columns
// cover the dark coat seam with cloth and a short, single-pixel fold.
function resting(p,out,palette){
 const rows=['...Xmmc','..Xhhhc','.Xhhccc','.Xhcccc','.Xhccmc','.Xcccmc','.Xccmmc','.Xhhsmc','.Xsssm.']
 rows.forEach((row,r)=>[...row].forEach((c,k)=>{
   const x=(3-k)*out,y=r-3
   if(c==='.'&&k>=5&&y>=4)return
   p.data.writeUInt32BE(c==='.'?0:parseInt(palette[c]+'ff',16),4*((16+y)*32+16+x))
 }))
 // Trim the former rounded cap's outside corner above the elbow.
 for(let y=-2;y<=4;y++)p.data.writeUInt32BE(0,4*((16+y)*32+16+4*out))
}

// Anchor the visible shoulder at the collar. No per-pose speckle over
// the underlying tunic: one continuous cap, then only moving arm pixels.
function cap(p,d,palette){
 const rows=d===0?['..Xmmcc','.Xhhhcc','Xhhcccc','Xhcccc.','Xhcc...']:
   ['...Xmc','..Xhhc','.Xhhcc','Xhhccc','Xhcc..']
 for(const [r,line] of rows.entries())for(const [k,c] of [...line].entries()){
   if(c==='.')continue
   const x=d===0?k-2:2-k,y=r-(d===0?3:4)
   p.data.writeUInt32BE(parseInt(palette[c]+'ff',16),4*((y+16)*32+x+16))
 }
}
function soften(p,h,d,out,palette){
 for(let y=-3;y<=5;y++)for(let x=-6;x<=6;x++){
   const inside=d===2?x>=-5&&x<=3:-x*out>=1
   if(!inside||Math.hypot(x-h[0],y-h[1])<=3)continue
   const idx=4*((16+y)*32+16+x)
   const rgba=p.data.readUInt32BE(idx)
   if([0x512e39ff,parseInt(palette.X+'ff',16),parseInt(palette.b+'ff',16)].includes(rgba))
     p.data.writeUInt32BE(parseInt(palette[y<1?'c':y<4?'m':'s']+'ff',16),idx)
 }
 if(d<=1)cap(p,d,palette)
}
// Both profiles use the west resting sleeve in shoulder space. The root
// mirrors it for east. Only the elbow and forearm emerge past the cuff.
const profileSleeve=[
 '.....ccm',
 '....chhcm',
 '...chhhccs',
 '...mchcccs',
 '...mcccccm',
 '...mccccm',
 '...smcccmX',
 '....mccchmX',
 '....smhhhmX',
 '.....ssssX'
]
const slimProfile=[
 '.....ccm','....chhcm','...chhhcs','...mchccs','...mccccs',
 '...mcccmX','...smccmX','....mcchX','....smhhX','.....sssX'
]
function profile(p,j,h,palette,view,male){
 const shield=view===6&&j[0]<0
 const shieldCuff=['...mcccm','...smccm','....mhhhm','....ssss']
 for(let y=-4;y<=7;y++)for(let x=-6;x<=4;x++){
   const idx=4*((16+y)*32+16+x)
   const row=shield&&y>=2?shieldCuff[y-2]:!male?slimProfile[y+4]:y===1?'...mccccmm':profileSleeve[y+4]
   const key=row?.[x+6]
   if(palette[key]&&!(shield&&y>=2&&x>=2)){
     // Follow the back-facing edge only, leaving the chest blend intact.
     const rim=male && y<2 && x+6===row.length-1
     p.data.writeUInt32BE(parseInt(palette[rim?'X':key]+'ff',16),idx)
     continue
   }
   if((view===2||shield)&&y>=2&&x>=2){p.data.writeUInt32BE(0,idx);continue}
   if(y>6||Math.hypot(x-h[0],y-h[1])<=2.8)continue
   if((y<2&&x>=-3)||(y>=2&&x>=Math.min(0,j[0])+3))p.data.writeUInt32BE(0,idx)
 }
}
function finish(p,j,h,dye,{male,d,view,out,near,rest}){
 const palette=dye?forest:linen
 if(d===2)return profile(p,j,h,palette,view,male)
 if(rest)return resting(p,out,palette)
 if(d===1&&j[0]<=1&&j[1]>=3&&h[1]>=-1&&Math.hypot(...h)>7)
   { fitted(p,j,h,1,palette);return soften(p,h,d,out,palette) }
 // The remaining directions use the upper-arm axis for the cuff and folds.
 // Keep the contour on the outer edge, blending only the chest-facing side.
 const len=Math.hypot(...j),ux=j[0]/len,uy=j[1]/len
 const radius=male?2.6:2.18
 for(let y=-9;y<=9;y++)for(let x=-9;x<=9;x++){
   const u=x*ux+y*uy,v=x*uy-y*ux
   const dist=Math.hypot(v,Math.max(-u,0,u-3.4))
   const idx=4*((16+y)*32+16+x)
   const inner=near && u<2.3 && (d===2 || out*x<=0)
   if(dist>radius){
     if(Math.hypot(x,y)<=6.4&&u<4.4&&Math.hypot(x-h[0],y-h[1])>2.5)p.data.writeUInt32BE(0,idx)
     continue
   }
   if(Math.hypot(x-h[0],y-h[1])<3)continue
   const rim=dist>radius-.72
   const fold=u+.18*v
   let shade=fold>4.6?'s':fold>3.45?'h':fold>2.7?'m':v*out>1?'m':y<0?'h':'c'
   if(rim)shade=inner?'m':'X'
   if(inner&&u<1)shade=y<0?'h':'c'
   p.data.writeUInt32BE(parseInt(palette[shade]+'ff',16),idx)
 }
 if(near)soften(p,h,d,out,palette)
}
// Project the same sword cap onto the bow shoulder. Don't overwrite fingers
// when the drawing hand folds back against the chest.
function bowCap(p,j,h,dye,{d,view,male,out,offset}){
 const palette=dye?forest:linen
 const patch={data:Buffer.alloc(p.data.length)}
 if(d===2)profile(patch,[1,6],[0,11],palette,view,male)
 else if(d===0)resting(patch,out,palette)
 else {
   fitted(patch,[-1,6],[-3,11],1,palette)
   soften(patch,[-3,11],1,1,palette)
 }
 // Keep the collar fixed. Turn only the lower sleeve toward the elbow,
 // measuring from the sword shoulder even on the shifted west sockets.
 const [dx,dy]=offset, ax=j[0]-dx, ay=j[1]-dy
 // SW projects the grip shoulder eight pixels across the chest.
 // Join the two sockets with one sleeve, without enclosing the inner seam.
 if(view===7){
   const rows=[
     '......mchhhc',
     '...mmchhhhccm',
     '..shhcccccccm',
     '.Xshcccccccmms',
     'XshccccccmmmsX',
     'XshccmmmsssX',
     '.XsssssXX',
     '..XXX'
   ]
   rows.forEach((row,r)=>[...row].forEach((key,k)=>{
     const x=k-3,y=r-2
     if(Math.hypot(x-h[0],y-h[1])<=2.9)return
     const idx=4*((16+y)*32+16+x)
     if(palette[key])p.data.writeUInt32BE(parseInt(palette[key]+'ff',16),idx)
     else if(y<=0)p.data.writeUInt32BE(0,idx)
   }))
   return
 }
 const length=Math.hypot(ax,ay), cuff=Math.min(4,length-1.5)
 const radius=d===2&&male?2.8:2.45
 for(let y=-6;y<=8;y++)for(let x=-9;x<=9;x++){
   if(Math.hypot(x-h[0],y-h[1])<=2.9)continue
   const X=x-dx,Y=y-dy
   const u=(X*ax+Y*ay)/length,v=(X*ay-Y*ax)/length
   const idx=4*((16+y)*32+16+x)
   const c=patch.data.readUInt32BE(4*((16+Y)*32+16+X))
   const set=key=>p.data.writeUInt32BE(parseInt(palette[key]+'ff',16),idx)
   if(c && Y<=0 && u<2.4){
     p.data.writeUInt32BE(c,idx)
   }else if(u>=0 && u<=cuff && Math.abs(v)<=radius){
     const rim=Math.abs(v)>radius-.8
     const end=cuff-u
     const outer=d===2?Y>0:X*out>0
     set(rim&&outer?'X':end<.85?'s':end<1.65?'h':rim?'m':Y<0?'h':'c')
   }else if(c && Y<=2 && u<1.8){
     p.data.writeUInt32BE(c,idx)
   }else if(Math.hypot(X,Y)<2.9 && u<cuff){
     set(Y>1?'m':'c')
   }
 }
}
module.exports={finish,bowCap}
