// Physical samples from the approved 1254 px guild sprite. All coordinates are
// fixed in the art plane. Explicit mip selection prevents shimmer at map scale.
uniform sampler2D guild_surface:source_color,filter_linear_mipmap,repeat_disable;
float material_seed(vec2 p){
 return fract(52.982*fract(dot(p,vec2(.06711,.005838))));
}
float joinery_noise(vec2 p){
 vec2 a=floor(p),u=fract(p);
 u=u*u*(3.-2.*u);
 vec4 f=fract(52.982*fract(dot(a,vec2(.06711,.005838))+vec4(0.,.06711,.005838,.072948)));
 return mix(mix(f.x,f.y,u.x),mix(f.z,f.w,u.x),u.y)-.5;
}
float sample_tone(vec2 uv,vec4 crop,float lod){
 vec2 flip=abs(2.*fract(uv*.5)-1.);
 vec2 tap=crop.xy+flip*crop.zw;
 return dot(textureLod(guild_surface,tap/1254.,clamp(lod,0.,2.)).rgb,vec3(.27,.61,.12));
}
vec3 guild_surface_at(vec3 c,vec2 p,float slope,float indoor,float roof){
 vec2 q=vec2(p.x,p.y-slope*p.x);
 float px=max(.001,length(fwidth(p))*.707);
 float lod=log2(px*55.);
 float fine=1.-smoothstep(.056,.23,px);
 float l=dot(c,vec3(.27,.61,.12));
 float high=max(c.r,max(c.g,c.b));
 float chroma=high-min(c.r,min(c.g,c.b));
 float grey=1.-smoothstep(.26,.45,chroma);
 float warm=c.r-c.b;
 float masonry=smoothstep(.38,.65,l)*grey*smoothstep(-.085,.025,warm);
 float wood=smoothstep(.048,.17,warm)*(1.-smoothstep(.59,.78,l))*(1.-smoothstep(.36,.51,chroma));
 float tile=roof*smoothstep(.018,.085,-warm)*(1.-smoothstep(.19,.32,chroma));
 float brass=smoothstep(.37,.58,warm)*smoothstep(.45,.76,c.g);
 // Mortar, split edges and mineral grain from the left face of the chimney.
 vec2 brick=q/vec2(.84,.38);
 brick.y+=.037*joinery_noise(q*7.);
 brick.x+=mod(floor(brick.y),2.)*.48+.08*joinery_noise(q*5.);
 float age=material_seed(floor(brick))-.5;
 float grit=sample_tone(q*vec2(.84,1.72)+age,vec4(954.,394.,60.,29.),lod)-.565;
 vec2 seam=fract(brick);
 vec2 edge=min(seam,1.-seam)*vec2(.84,.38);
 float dist=min(edge.x,edge.y);
 float joint=1.-smoothstep(.002,.016+px*.41,dist);
 float bevel=(1.-smoothstep(.012,.033+px*.3,dist))*(1.-joint);
 vec3 rock=vec3(1.054,.985,.907)*(.022+l*.926);
 rock*=1.+fine*(.145*age+1.22*grit-.31*joint+.118*bevel);
 // Longitudinal grain from the left leaf of the entrance door. Mirror the
 // sample at seams, offset individual boards and keep their grain aligned.
 vec2 plank=indoor>.5?q:vec2(p.y,p.x);
 float board=floor(plank.y/.246);
 float seed=material_seed(vec2(board,13.));
 float knots=joinery_noise(plank*vec2(1.3,3.1));
 vec2 cut=vec2(2.04*plank.y+.085*knots,plank.x*.49+seed);
 float fibre=sample_tone(cut,vec4(502.,952.,27.,71.),lod)-.296;
 float streak=joinery_noise(plank*vec2(1.34,41.)+knots*1.35);
 vec3 oak=mix(c,vec3(1.218,.952,.716)*l,.66)*.91;
 oak*=1.+fine*(1.79*fibre+.21*streak+.115*knots);
 // A roof field from the guild's right-hand slope.
 vec2 shingle=vec2(q.x+.21*q.y,q.y-.093*q.x);
 float flake=sample_tone(shingle*vec2(.36,.57),vec4(710.,495.,111.,62.),lod)-.36;
 vec3 slate=vec3(.836,.941,1.075)*l*(.93+fine*1.87*flake);
 vec3 finish=mix(c,oak,wood);
 finish=mix(finish,rock,masonry);
 finish=mix(finish,slate,tile);
 float weave=sample_tone(p*vec2(1.42,2.4),vec4(257.,873.,41.,19.),lod)-.164;
 finish*=1.+fine*(1.-grey)*(1.-brass)*weave*2.5;
 finish=mix(finish,vec3(1.28,.966,.525)*l*(.92+fine*grit),brass*.68);
 return max(vec3(.006),finish);
}
vec3 interior_finish(vec3 c,vec2 p){
 return guild_surface_at(c,p,0.,1.,0.);
}
vec3 guild_finish(vec3 c,vec2 p){
 return guild_surface_at(c,p,0.,0.,1.);
}
// Ambient contact on the dark side of mouldings and recesses.
float relief_shade(sampler2D art,vec2 uv,vec2 texel){
 vec3 weights=vec3(.27,.61,.12);
 vec4 a=texture(art,uv-texel);
 vec4 b=texture(art,uv+texel);
 return 1.+clamp(dot(b.rgb-a.rgb,weights)*.55*a.a*b.a,-.21,.14);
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
