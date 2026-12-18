shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
#include "res://map_source.gdshaderinc"
global uniform vec4 solar_state;
global uniform vec4 climate;
uniform float layer;
uniform float amount;
uniform vec2 offset;
uniform vec2 focus;
uniform float base;
varying vec3 location;
void vertex(){
 vec2 p=VERTEX.xz+floor(focus);
 float h=textureLod(relief,terrain_uv(p),0.).x;
 float curl=textureLod(clouds,(p+offset)*.054+layer*.21,0.).r;
 float height=mix(h,base,.16+.055*layer)+.31+layer*.83+(curl-.5)*1.35;
 VERTEX=vec3(p.x,height,p.y);
 location=VERTEX;
}
void fragment(){
 vec2 p=location.xz;
 vec2 q=p+offset*(1.+layer*.19);
 float a=texture(clouds,q*.035+layer*.26).r;
 float b=texture(clouds,q*vec2(.068,.127)+a*.17).g;
 float hollow=smoothstep(-3.,3.,base-location.y);
 float vapor=smoothstep(.18,.83,.58*a+.42*b+.14*hollow);
 float bank=texture(relief,terrain_uv(p)).a;
 float veil=amount*(.042+.30*vapor+.047*(1.-smoothstep(0.,6.,bank)));
 // Shallow banks gather at the waterline. Most of the opacity stays below eye height.
 veil*=mix(1.45,.58,smoothstep(.2,3.7,layer));
 veil*=.53+.69*texture(clouds,(p+offset)*.033).r;
 vec3 fog=mix(vec3(.34,.42,.51),vec3(.82,.865,.87),solar_state.x);
 ALBEDO=fog+solar_state.y*solar_state.x*vec3(.078,.006,-.09)+climate.w*.24;
 ALPHA=veil;
}

