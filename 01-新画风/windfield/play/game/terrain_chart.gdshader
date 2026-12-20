shader_type canvas_item;
render_mode unshaded;
#include "res://atlas_land.gdshaderinc"
uniform vec2 origin;
uniform float map_scale;
void fragment(){
 vec2 p=(UV*vec2(1280.,720.)-origin)/map_scale;
 vec3 land=atlas_land(p);
 vec2 outside=max(vec2(-70.,-448.)-p,p-vec2(799.,64.));
 float fade=smoothstep(0.,65.,max(outside.x,outside.y));
 land=mix(land,vec3(.19,.32,.25),.74*fade);
 vec3 fleck=texture(grain,p/6.).rgb;
 // Only the 30 px surround and its curved corners receive the gilt finish.
 vec2 edge=min(UV,1.-UV)*vec2(1280.,720.);
 float cut=74.-length(max(vec2(104.)-edge,vec2(0.)));
 float gild=1.-smoothstep(-.12,.78,UV.y);
 float crown=1.-abs(UV.x*2.-1.);
 vec3 frame=mix(vec3(.02,.012,.008),vec3(.51,.315,.128),gild*gild);
 frame+=vec3(.25,.19,.069)*crown*crown*gild*gild+.032*(fleck.r-.5)*gild;
 COLOR=vec4(mix(frame,land,smoothstep(-.45,.45,cut)),1.);
}





