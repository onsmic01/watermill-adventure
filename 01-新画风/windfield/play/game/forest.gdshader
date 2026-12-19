shader_type spatial;
#include "res://sunlight.gdshaderinc"
#include "res://tree_clearance.gdshaderinc"
render_mode ambient_light_disabled,specular_disabled,cull_disabled;
uniform sampler2D art:filter_linear_mipmap,repeat_disable;
uniform sampler2D windmap:filter_linear,repeat_enable;
uniform bool waystone=false;
uniform float breeze;
uniform float clock;
uniform vec3 player;
varying vec3 gap;
varying vec3 tint;
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 // The bottom of the waystone image represents rubble lying on the ground.
 if(waystone && VERTEX.y<0.){
  VERTEX.z=-VERTEX.y/tan(radians(42.));
  VERTEX.y=0.;
 }
 float h=max(VERTEX.y,0.);
 float phase=clock*1.65+dot(root.xz,vec2(.47,.82));
 VERTEX.x+=breeze*(1.+.67*climate.z)*h*(.016*sin(phase)+.004*sin(phase*2.39+VERTEX.x*.63));
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 gap=mat3(VIEW_MATRIX)*(world-player);
 float sun=textureLod(windmap,world.xz*.017+vec2(.01-clock*.006,.025),0.).r;
 tint=mix(vec3(.69,.78,.84),vec3(.98,1.,.98),mix(.48,smoothstep(.23,.82,sun),1.-climate.x));
}
void fragment(){
 vec4 leaf=texture(art,UV);
 if(leaf.a<.42) discard;
 // The oak atlas uses green crowns and warm brown bark.
 vec2 projection=vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]);
 float fade=waystone ? structure_clearance(gap,projection) : tree_clearance(gap,projection,leaf.g>leaf.r);
 if(fade>fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584))))) discard;
 ALBEDO=time_light(leaf.rgb*tint);
 EMISSION=ALBEDO*indirect();
}
