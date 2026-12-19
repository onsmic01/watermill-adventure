shader_type spatial;
#include "res://sunlight.gdshaderinc"
#include "res://tree_clearance.gdshaderinc"
render_mode ambient_light_disabled,specular_disabled,cull_disabled;
uniform sampler2D windmap:filter_linear,repeat_enable;
uniform float clock;
uniform float breeze;
uniform vec3 player;
uniform bool is_tree=false;
varying float foliage_mask;
varying vec3 paint;
varying vec3 gap;
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 foliage_mask=COLOR.g-COLOR.r;
 float phase=clock*1.65+dot(root.xz,vec2(.47,.82));
 float h=max(VERTEX.y,0.);
 VERTEX.x+=breeze*(1.+.67*climate.z)*h*(.029*sin(phase)+.009*sin(phase*2.39+VERTEX.x*2.));
 vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 gap=mat3(VIEW_MATRIX)*(pos-player);
 float sun=textureLod(windmap,pos.xz*.017+vec2(.01-clock*.006,.025),0.).r;
 paint=pow(max(COLOR.rgb,vec3(0.)),vec3(.45455))*mix(vec3(.69,.78,.84),vec3(.98,1.,.98),mix(.48,smoothstep(.23,.82,sun),1.-climate.x));
}
void fragment(){
 float clear=(1.-smoothstep(.48,1.45,length(gap.xy*vec2(1.,.65))))*smoothstep(.0,.45,gap.z);
 if(is_tree) clear=tree_clearance(gap,vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]),foliage_mask>0.);
 if(clear>fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584))))) discard;
 ALBEDO=time_light(paint);
 EMISSION=ALBEDO*indirect();
}

