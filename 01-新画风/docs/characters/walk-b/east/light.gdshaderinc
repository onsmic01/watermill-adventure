#include "res://map_source.gdshaderinc"
uniform sampler2D shade_map:filter_linear,repeat_disable;
uniform float clock;
uniform vec2 feet;
float light_at(vec2 p){
 float c=textureLod(clouds,p*.017+vec2(.01-clock*.006,.025),0.).r;
 return smoothstep(.23,.82,c);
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
uniform vec3 sun_ray=vec3(-.675,1.,-.31);
uniform sampler2D actor_mask:filter_linear,repeat_disable,hint_default_black;
uniform vec3 shadow_origin;
uniform vec3 mask_u;
uniform vec3 mask_v;
uniform bool shadow_on=false;

float tree_at(vec2 p){
 vec2 drift=textureLod(clouds,p*.25,0.).rg-.5;
 return textureLod(shade_map,(p+drift*.63+96.)/vec2(288.,192.),0.).r;
}
vec3 sky_paint(vec3 paint,float sun,float cover){
 vec3 tree=mix(vec3(1.),vec3(.48,.63,.69),cover);
 vec3 cool=mix(paint*vec3(.75,.81,.94),vec3(.235,.365,.326),.39);
 return mix(cool,paint,sun)*tree;
}
float mask_at(vec2 uv){
 return textureLod(actor_mask,uv,0.).a;
}
float cast_at(vec3 world){
 vec3 d=world-shadow_origin;
 if(!shadow_on || dot(d.xz,d.xz)>25. || d.y>1.75) return 0.;
 vec2 uv=.5+vec2(dot(d,mask_u),dot(d,mask_v));
 if(any(greaterThan(abs(uv-.5),vec2(.49)))) return 0.;
 vec2 k=vec2(.0105,0.);
 return .28*mask_at(uv)+.18*(mask_at(uv+k)+mask_at(uv-k)+mask_at(uv+k.yx)+mask_at(uv-k.yx));
}
vec3 lit(vec3 color,vec2 p,float sun,vec3 world){
 color=mix(color,vec3(dot(color,vec3(.3,.59,.11))),.16)*vec3(1.02,.972,.965);
 vec2 delta=(p-feet)/actor_scale;
 float core=1.-smoothstep(.0,.44,length(delta*vec2(1.,1.35)));
 float sole=max(contact(p,shoe_l),contact(p,shoe_r));
 float cover=tree_at(p);
 float occlusion=cast_at(world)*(1.-cover);
 float direct=sun*(1.-.91*occlusion);
 vec3 shaded=sky_paint(color,direct,cover);
 return shaded*(1.-(.065+.16*sun)*occlusion)*(1.-.19*core)*(1.-.42*sole);
}

vec3 terrain(vec2 p){
 return textureLod(relief,terrain_uv(p),0.).rgb;
}
vec3 hillside(vec2 slope){
 vec3 normal=normalize(vec3(-slope.x,1.,-slope.y));
 float facing=dot(normal,normalize(sun_ray));
 float bank=smoothstep(.35,1.45,length(slope));
 vec3 ambient=mix(vec3(1.),vec3(.64,.79,.87),bank);
 return ambient*clamp(.68+.49*facing,.56,1.22);
}
