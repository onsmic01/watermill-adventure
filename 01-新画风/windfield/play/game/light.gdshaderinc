#include "res://sunlight.gdshaderinc"
#include "res://map_source.gdshaderinc"
uniform sampler2D shade_map:filter_linear,repeat_disable;
uniform float clock;
uniform vec2 feet;
float light_at(vec2 p){
 float c=textureLod(clouds,p*.017+vec2(.01-clock*.006,.025),0.).r;
 return mix(.48,smoothstep(.23,.82,c),solar_state.x*(1.-climate.x));
}
float meadow_wave(vec2 p,float patch,float seed,float wind){
 float flow=textureLod(clouds,p*.055-vec2(clock*.128,clock*.023),0.).r;
 float gust=smoothstep(.32,.9,flow);
 float flutter=sin(dot(p,vec2(3.3,-2.1))-clock*5.+seed*1.5);
 return (gust+.12*flutter+.16*sin(p.x*1.5+p.y*.86-clock*3.+patch*4.))*wind*(1.+.72*climate.z);
}
uniform float actor_scale=1.;
uniform vec3 shoe_l=vec3(0.);
uniform vec3 shoe_r=vec3(0.);
float contact(vec2 p,vec3 shoe){
 return shoe.z*(1.-smoothstep(.035,.205,length(p-shoe.xy)/actor_scale));
}
vec3 lit(vec3 color,vec2 p,float sun){
 color=mix(color,vec3(dot(color,vec3(.3,.59,.11))),.16)*vec3(1.02,.972,.965);
 vec2 delta=(p-feet)/actor_scale;

 // Soft penumbra under the actor and tree crowns supplements fine mesh shadows.
 vec2 axis=normalize(vec2(-solar_state.z,.42));
 float reach=mix(1.42,.32,smoothstep(.62,1.35,solar_state.w));
 float along=clamp(dot(delta,axis)/reach,0.,1.);
 float penumbra=1.-smoothstep(.05,.24+.24*along,length(delta-axis*reach*along));
 float direct=solar_state.x*(1.-climate.x);
 float core=1.-smoothstep(.0,.48,length(delta*vec2(1.,1.35)));
 float sole=max(contact(p,shoe_l),contact(p,shoe_r));
 vec2 drift=textureLod(clouds,p*.25,0.).rg-.5;
 float cover=textureLod(shade_map,(p+drift*.63+vec2(1.35,.62)-axis*reach*2.1+vec2(96.,192.))/vec2(480.,288.),0.).r;
 color*=1.-(.04+.18*direct)*cover;
 return mix(mix(color*vec3(.75,.81,.94),vec3(.235,.365,.326),.39),color*vec3(1.,1.,1.),sun)*((1.-.24*core-.30*direct*penumbra)*(1.-.44*sole));
}

vec3 terrain(vec2 p){
 return textureLod(relief,terrain_uv(p),0.).rgb;
}
vec3 hillside(vec2 slope){
 vec3 normal=normalize(vec3(-slope.x,1.,-slope.y));
 float facing=dot(normal,normalize(vec3(solar_state.z,solar_state.w,-.72)));
 float bank=smoothstep(.35,1.45,length(slope));
 vec3 ambient=mix(vec3(1.),vec3(.64,.79,.87),bank);
 return ambient*clamp(.68+.49*facing,.56,1.22);
}

vec3 lamplight(vec2 p){
 vec2 d=p-feet;
 return (1.-solar_state.x)*vec3(.23,.104,.024)*exp(-dot(d,d)*.59);
}


