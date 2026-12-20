shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
#include "res://map_source.gdshaderinc"
#include "res://plots.gdshaderinc"
uniform float strength;
uniform float slant;
uniform float seconds;
varying vec4 seed;

void vertex(){
 seed=INSTANCE_CUSTOM;
 vec2 p=MODEL_MATRIX[3].xz;
 float base=grade(p,textureLod(relief,terrain_uv(p),0.).r).x;
 float h=(1.-UV.y)*(23.+17.*seed.y);
 // Local origin stays at the same patch of ground at every camera scale.
 VERTEX=vec3((UV.x-.5)*(13.+9.*seed.x)+h*slant,base+h,-h*.26);
}
float band(float x,float width){
 return exp(-x*x/(width*width));
}
void fragment(){
 float h=1.-UV.y;
 float x=(UV.x-.5)*(seed.z>.5?-1.:1.)*(.85+.35*h);
 float shafts=.62*band(x+.09,.125)+.52*band(x-.108,.032)
   +.24*band(x-.175,.014)+.24*band(x+.26,.026)+.19*band(x-.25,.068);
 float envelope=smoothstep(0.,.085,h)*(1.-smoothstep(.44,1.,h));
 float shimmer=.94+.06*sin(seed.z*TAU+seconds*.35+44.*x);
 ALBEDO=vec3(1.,.871,.53);
 ALPHA=shafts*envelope*strength*(.12+.34*seed.w)*shimmer;
}
