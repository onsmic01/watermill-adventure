// Match the guild's limestone, slate and oak. Keep fittings and window
// lights separate so their colour can still change at dusk.
vec3 guild_finish(vec3 c,vec2 metres){
 float l=dot(c,vec3(.27,.61,.12));
 float chroma=max(c.r,max(c.g,c.b))-min(c.r,min(c.g,c.b));
 float stone=smoothstep(.39,.67,l)*(1.-smoothstep(.22,.36,chroma))*smoothstep(-.04,.04,c.r-c.b);
 float timber=smoothstep(.045,.17,c.r-c.b)*(1.-smoothstep(.47,.69,l));
 float slate=smoothstep(.035,.11,c.b-c.r);
 vec3 stone_rgb=mix(vec3(.43,.405,.38),vec3(.89,.86,.805),smoothstep(.40,.97,l));
 vec3 oak=mix(vec3(.21,.167,.14),vec3(.67,.50,.355),smoothstep(.12,.72,l));
 vec3 roof=mix(vec3(.17,.21,.26),vec3(.46,.52,.586),smoothstep(.16,.66,l));
 vec3 result=mix(c,oak,.57*timber*(1.-smoothstep(.34,.54,chroma)));
 result=mix(result,roof,.67*slate*(1.-smoothstep(.23,.37,chroma)));
 result=mix(result,stone_rgb,.84*stone);
 // Coarse triangular planes are fixed to the art, independent of camera and sun.
 vec2 grid=metres*vec2(2.3,2.9);
 vec2 cell=floor(grid);
 float triangle=step(1.,fract(grid.x)+fract(grid.y));
 float facet=fract(52.982*fract(dot(cell+triangle*17.,vec2(.06711,.005838))))-.5;
 float tone=dot(result,vec3(.27,.61,.12));
 return result*(1.+.078*facet*stone)+.48*(floor(tone*22.+.5)/22.-tone);
}

// Use the same limestone, oak and slate ranges on the cutaway paintings.
// Sample in painting space, so neither the camera nor clouds move the grain.
float joinery_noise(vec2 p){
 vec2 a=floor(p),u=fract(p);
 u=u*u*(3.-2.*u);
 vec4 f=fract(52.982*fract(dot(a,vec2(.06711,.005838))+vec4(0.,.06711,.005838,.072948)));
 return mix(mix(f.x,f.y,u.x),mix(f.z,f.w,u.x),u.y)-.5;
}
vec3 interior_finish(vec3 c,vec2 p){
 float l=dot(c,vec3(.27,.61,.12));
 float sat=max(c.r,max(c.g,c.b))-min(c.r,min(c.g,c.b));
 float neutral=1.-smoothstep(.32,.49,sat);
 float wood=smoothstep(.045,.17,c.r-c.b)*(1.-smoothstep(.60,.8,l))*neutral;
 float stone=smoothstep(.49,.76,l)*(1.-smoothstep(.18,.32,sat))*smoothstep(-.08,.03,c.r-c.b);
 vec3 base=guild_finish(c,p);
 // A slightly greyer oak in indirect light, with the end grain kept dark.
 vec3 oak=mix(vec3(.205,.158,.13),vec3(.72,.586,.474),smoothstep(.12,.78,l));
 float grain=joinery_noise(p*vec2(1.7,31.)+vec2(0.,sin(p.x*2.+p.y)*.36));
 float plane=joinery_noise(p*vec2(2.7,5.));
 base=mix(base,oak,.56*wood);
 base*=1.+wood*(.058*grain+.038*plane);
 vec2 block=p*vec2(1.12,2.32);
 block.x+=.5*mod(floor(block.y),2.);
 vec2 joint=min(fract(block),1.-fract(block));
 float seam=1.-smoothstep(.007,.033,min(joint.x,joint.y));
 base*=1.+stone*(.074*joinery_noise(floor(block))-.086*seam);
 // Saturated textiles, brass and light sources retain their painted hues.
 return mix(c,base,clamp(neutral+.2,0.,1.))*vec3(.95,.97,1.);
}
// Shade the floor behind raised furniture and the undersides of step noses.
// Sample fixed physical distances in the packed depth painting.
float recess_tone(sampler2D depths,vec2 uv,float z,float span){
 vec2 step_uv=vec2(.115,.16)/span;
 vec2 pack_scale=vec2(256.,1.)/257.;
 vec2 a=textureLod(depths,uv+step_uv*vec2(-1.,-.63),0.).rg;
 vec2 b=textureLod(depths,uv+step_uv*vec2(.84,-1.),0.).rg;
 vec2 d=textureLod(depths,uv+step_uv*vec2(.37,1.),0.).rg;
 vec3 offset=(vec3(.5)-vec3(dot(a,pack_scale),dot(b,pack_scale),dot(d,pack_scale)))*44.-z;
 vec3 shade=smoothstep(vec3(.16,.16,.34),vec3(.63,.63,.91),offset);
 return 1.-dot(shade,vec3(.116,.12,.067));
}