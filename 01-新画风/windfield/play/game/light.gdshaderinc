#include "res://sunlight.gdshaderinc"
#include "res://map_source.gdshaderinc"
uniform sampler2D shade_map:filter_linear,repeat_disable;
// Grove shade has eight texels per metre and a fixed southern edge at Z=96.
float grove_cover(vec2 p){
 vec2 extent=vec2(textureSize(shade_map,0))/8.;
 vec2 uv=(p+vec2(96.,extent.y-96.))/extent;
 return textureLod(shade_map,uv,0.).r;
}
uniform sampler2D placed_cover:hint_default_black,filter_linear,repeat_disable;
vec2 cover_uv(vec2 p){return (p+vec2(96.,480.))/vec2(928.,576.);}
global uniform float original_palette;
uniform float clock;
uniform vec2 feet;
float light_at(vec2 p){
 float c=textureLod(clouds,p*.017+vec2(.01,.025)-cloud_drift()*.006,0.).r;
 if(p.x>411.){
  float sky=textureLod(clouds,p*.005+vec2(.12,.32)-cloud_drift()*.002,0.).r;
  c=mix(c,.56+.48*(sky-.5),smoothstep(411.,526.,p.x)*.87);
 }
 // Share the same slowly drifting sun patches between grass, walls and ground.
 vec2 streak=vec2(p.x+.57*p.y,p.y-.29*p.x);
 float bank=textureLod(clouds,streak*vec2(.0083,.0127)+vec2(.3,.74)-cloud_drift()*.003,0.).r;
 float fleck=textureLod(clouds,streak*vec2(.079,.033)-cloud_drift()*.009,0.).r;
 float exposure=smoothstep(.12,.96,.44*c+.36*bank+.20*fleck);
 return mix(.48,mix(exposure,smoothstep(.23,.82,c),original_palette),solar_state.x*(1.-climate.x));
}
vec3 meadow_pigment(vec3 pigment,float road,float sun){
 // Keep the hand-painted variation in value, but move mint towards olive and gold.
 float value=dot(pigment,vec3(.25,.63,.12));
 vec3 grass=mix(vec3(.22,.381,.285),vec3(.535,.653,.252),sun*sun);
 grass*=clamp(.56+.78*value,.63,1.24);
 float amount=.81*(1.-smoothstep(.015,.64,road));
 return mix(pigment,grass,amount*(1.-original_palette));
}
float meadow_wave(vec2 p,float patch,float seed,float wind){
 float flow=textureLod(clouds,p*.055-wind_turn(vec2(clock*.128,clock*.023)),0.).r;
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
 float cover=grove_cover(p+drift*.63+vec2(1.35,.62)-axis*reach*2.1);
 vec2 placed=textureLod(placed_cover,cover_uv(p+drift*.52-axis*reach*2.7),0.).rg;
 float canopy=max(placed.r,cover);
 float masonry=textureLod(placed_cover,cover_uv(p+drift*.18),0.).b;
 color*=1.-(.055+.235*direct)*canopy-.11*placed.g;
 color*=mix(vec3(1.),vec3(.61,.69,.76),direct*masonry);
 vec3 shade=mix(vec3(.187,.326,.277),vec3(.235,.365,.326),original_palette);
 vec3 highlight=mix(vec3(1.045,1.,.949),vec3(1.),original_palette);
 return mix(mix(color*vec3(.75,.81,.94),shade,mix(.30,.39,original_palette)),color*highlight,sun)*((1.-.24*core-.30*direct*penumbra)*(1.-.44*sole));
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
