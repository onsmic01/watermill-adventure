shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://map_source.gdshaderinc"
#include "res://plots.gdshaderinc"
global uniform vec2 art_wind;
global uniform vec4 solar_state;
global uniform vec4 climate;
uniform float clock;
varying float opacity;

void vertex(){
 vec4 seed=INSTANCE_CUSTOM;
 float cycle=clock/(4.8+3.8*seed.y)+seed.x;
 float age=fract(cycle);
 float phase=clock*(1.4+seed.z)+TAU*seed.w;
 // Reset the drift only while invisible, and stagger the next flight.
 float lane=sin(floor(cycle)*4.31+seed.y*TAU);
 vec2 drift=art_wind*((age-.5)*(3.2+3.8*seed.y)+.15*sin(phase));
 drift+=vec2(-art_wind.y,art_wind.x)*(.34*cos(phase*.72)+lane);
 // Sample at the drifting position, including the editor height texture.
 vec2 p=MODEL_MATRIX[3].xz+drift;
 vec4 ground=textureLod(relief,terrain_uv(p),0.);
 float base=grade(p,ground.r).x;
 float height=base+.49+1.07*seed.w+.21*sin(phase)+.44*age;
 float angle=.47+.53*sin(phase*1.27);
 vec2 axis=vec2(cos(angle),sin(angle));
 vec2 petal=mat2(axis,vec2(-axis.y,axis.x))*VERTEX.xy*(.54+.68*seed.z);
 VERTEX=vec3(drift.x,height,drift.y);
 VERTEX.xy+=petal*vec2(.79,1.35);
 opacity=smoothstep(.0,.19,age)*(1.-smoothstep(.71,1.,age));
 opacity*=1.-smoothstep(.86,2.,length(ground.gb));
 opacity*= (.78+.21*sin(phase*1.67))*solar_state.x*(1.-.86*climate.x);
}
void fragment(){
 vec2 d=UV*2.-1.;
 d.x*=1.+.36*d.y;
 float r=length(d);
 float core=1.-smoothstep(.20,.42,r);
 float halo=1.-smoothstep(.26,.96,r);
 ALBEDO=vec3(1.,.985,.72);
 ALPHA=opacity*(.88*core+.12*halo);
}
