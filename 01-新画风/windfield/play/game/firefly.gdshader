shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
#include "res://map_source.gdshaderinc"
#include "res://plots.gdshaderinc"
uniform float power=0.;
varying float glow;
void vertex(){
 vec2 p=MODEL_MATRIX[3].xz;
 vec4 terrain=textureLod(relief,terrain_uv(p),0.);
 float path=meadow_at(p).a;
 float paving=textureLod(town_mask,town_uv(p),0.).r;
 glow=power*(1.-smoothstep(.04,.32,max(path,paving)))*smoothstep(1.,1.6,terrain.a)*smoothstep(.65,1.2,grade(p,terrain.r).y);
 MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
}
void fragment(){
 float r=length(UV-.5)*2.;
 float core=1.-smoothstep(.07,.18,r);
 ALBEDO=mix(vec3(1.,.68,.045),vec3(1.,.94,.31),core);
 ALPHA=glow*(core+.32*exp(-5.*r*r))*(1.-smoothstep(.75,1.,r));
}

