#include "res://sunlight.gdshaderinc"
#include "res://map_source.gdshaderinc"
uniform sampler2D shade_map:filter_linear,repeat_disable;
uniform float clock;
uniform vec2 feet;
float light_at(vec2 p){
 float c=textureLod(clouds,p*.017+vec2(.01-clock*.006,.025),0.).r;
 return mix(.44,smoothstep(.23,.82,c),solar_state.x);
}
float meadow_wave(vec2 p,float patch,float seed,float wind){
 float flow=textureLod(clouds,p*.055-vec2(clock*.128,clock*.023),0.).r;
 float gust=smoothstep(.32,.9,flow);
 float flutter=sin(dot(p,vec2(3.3,-2.1))-clock*5.+seed*1.5);
 return (gust+.12*flutter+.16*sin(p.x*1.5+p.y*.86-clock*3.+patch*4.))*wind;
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
 float shade=1.-smoothstep(.1,1.,length((delta-vec2(-.74*solar_state.z,.27))*vec2(1.05,2.1)));
 float core=1.-smoothstep(.0,.48,length(delta*vec2(1.,1.35)));
 float sole=max(contact(p,shoe_l),contact(p,shoe_r));
 vec2 drift=textureLod(clouds,p*.25,0.).rg-.5;
 float cover=textureLod(shade_map,(p+drift*.63+96.)/vec2(288.,192.),0.).r;
 color*=mix(vec3(1.),vec3(.48,.63,.69),cover);
 return mix(mix(color*vec3(.75,.81,.94),vec3(.235,.365,.326),.39),color*vec3(1.,1.,1.),sun)*((1.-(.11+.23*solar_state.x)*shade-.24*core)*(1.-.44*sole));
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
// Ripples are fixed to the surface, independent of camera and wind.
global uniform vec2 precipitation;
float rain_hit(vec2 pos){
 if(precipitation.x<.01) return 0.;
 vec2 cell=mat2(vec2(.8,.6),vec2(-.6,.8))*pos*1.51;
 vec2 id=floor(cell);
 float phase=fract(dot(fract(id*.1031),fract(id.yx*.11369))*41.31);
 float tick=precipitation.y*(1.55+.42*phase)+phase;
 vec3 h=fract(vec3(id,floor(tick))*vec3(.1031,.11369,.13787));
 h+=dot(h,h.yzx+19.19);
 vec3 seed=fract((h.xxy+h.yzz)*h.zyx);
 float t=fract(tick);
 float d=length(fract(cell)-.5-(seed.rg-.5)*.56);
 float ring=1.-smoothstep(.004,.044,abs(d-.205*t));
 return ring*(1.-t)*smoothstep(.0,.09,t)*smoothstep(seed.b,seed.b+.14,precipitation.x*.85);
}
