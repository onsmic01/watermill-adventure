shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D paint:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D detail:hint_normal,filter_linear_mipmap_anisotropic;
uniform int paint_mode=0;
#include "res://study_skin.gdshaderinc"
uniform bool skin_preview=false;
void fragment(){
 vec3 col=texture(paint,UV,-.35).rgb;
 vec3 bump=texture(detail,UV).xyz*2.-1.;
 vec3 light=normalize(mat3(VIEW_MATRIX)*vec3(-.6,1.,.45));
 vec3 n=normalize(NORMAL*bump.z+TANGENT*bump.x+BINORMAL*bump.y);
 float key=dot(n,light);
 vec3 face=col*(.83+.19*smoothstep(-.55,.75,key)+.035*max(n.z,0.));
 if(paint_mode>0){
  float plane=smoothstep(.06,.19,key);
  face*=mix(vec3(.829,.773,.855),vec3(1.067,1.026,.986),plane);
  if(paint_mode==2)face+=col*.112*smoothstep(.59,.66,key);
 }
 if(skin_preview){
  float mask=smoothstep(.28,.62,col.g)*smoothstep(.04,.135,col.r-col.b);
  vec3 tint=study_tone(n,false)*(.47+.64*col.g);
  face=mix(face,tint,mask*.84);
 }
 ALBEDO=face;
}
