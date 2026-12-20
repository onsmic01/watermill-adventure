shader_type spatial;
#include "res://sunlight.gdshaderinc"
#include "res://tree_clearance.gdshaderinc"
render_mode depth_prepass_alpha,ambient_light_disabled,specular_disabled,cull_disabled;
uniform sampler2D windmap:filter_linear,repeat_enable;
uniform float clock;
uniform float breeze;
uniform vec3 player;
uniform bool lab_cast=false;
uniform bool is_tree=false;
varying float foliage_mask;
varying vec3 paint;
varying float object_fade;
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 foliage_mask=COLOR.g-COLOR.r;
 float phase=clock*1.65+dot(root.xz,vec2(.47,.82));
 float h=max(VERTEX.y,0.);
 float sway=breeze*(1.+.67*climate.z)*h*(.029*sin(phase)+.009*sin(phase*2.39+VERTEX.x*2.));
 vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 offset=vec3(art_wind.x,0.,art_wind.y)*sway*length(MODEL_MATRIX[1].xyz);
 VERTEX+=inverse(mat3(MODEL_MATRIX))*offset;
 pos+=offset;

 float s=length(MODEL_MATRIX[1].xyz);
 vec3 center=mat3(VIEW_MATRIX)*(root-player);
 vec2 extent=is_tree?vec2(2.1,3.8):vec2(1.05,.85);
 center.y+=extent.y*s;
 object_fade=whole_fade(center,extent*s,root.z-player.z);
 if(lab_cast && center.z>1.6 && abs(INV_VIEW_MATRIX[2].y)<.18)object_fade=1.;
 float sun=textureLod(windmap,pos.xz*.017+vec2(.01,.025)-cloud_drift()*.006,0.).r;
 paint=pow(max(COLOR.rgb,vec3(0.)),vec3(.45455))*mix(vec3(.69,.78,.84),vec3(.98,1.,.98),mix(.48,smoothstep(.23,.82,sun),1.-climate.x));
}
void fragment(){
 ALPHA=1.-object_fade;
 ALBEDO=time_light(paint);
 EMISSION=ALBEDO*indirect();
}
