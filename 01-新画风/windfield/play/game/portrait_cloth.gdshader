shader_type spatial;
uniform bool study=false;
render_mode unshaded,cull_disabled;
uniform sampler2D atlas:source_color,filter_linear_mipmap;
uniform vec3 hair_follow;
uniform vec3 hair_tip;
#include "res://brush.gdshaderinc"
void vertex(){
 float loose=UV2.x;
 VERTEX+=inverse(mat3(MODEL_MATRIX))*(.56*loose*mix(hair_follow,hair_tip,loose));
}
uniform int paint_mode=0;
void fragment(){
 // Read painted values at three scales to follow the original locks.
 vec3 base=texture(atlas,UV,-.38).rgb;
 float value=dot(base,vec3(.31,.53,.16));
 float dist=log2(max(1.,length(fwidth(UV)*vec2(textureSize(atlas,0)))*.55));
 float broad=dot(textureLod(atlas,UV,max(3.45,dist+.42)).rgb,vec3(.31,.53,.16));
 float soft=dot(textureLod(atlas,UV,max(1.9,dist)).rgb,vec3(.31,.53,.16));
 float grain=wash(UV*1870.);
 float bristle=wash(UV*vec2(570.,136.));
 float hue=value*.55+.22*soft+.23*broad+.014*bristle+.004*grain;
 vec3 dye=mix(vec3(.355,.267,.38),vec3(.61,.485,.57),cut(hue,.417,.019));
 dye=mix(dye,vec3(.811,.683,.715),cut(hue,.64,.022));
 dye=mix(dye,vec3(.968,.875,.827),cut(hue,.76,.019));
 float stroke=max(broad-value,(soft-value)*1.42);
 float line=cut(stroke,.073,.026)*(1.-.92*smoothstep(2.,3.68,dist));
 dye=mix(dye,vec3(.261,.187,.259),line*.68);
 float shine=max(cut(value+.022*bristle,.91,.012),cut(value-broad,.101,.015)*.76);
 dye=mix(dye,vec3(1.,.993,.931),shine);
 dye+=.037*bristle+.021*grain+.08*(value-soft);
 vec3 far_dye=mix(vec3(.59,.473,.55),vec3(.982,.876,.811),smoothstep(.385,.825,value));
 ALBEDO=mix(dye,far_dye,.56*smoothstep(2.55,4.,dist));
 if(paint_mode==2 && !study){
  // Use the painted lock masses to break up the warm light ribbon.
  float v=.30*value+.42*soft+.28*broad;
  float drag=wash(UV*vec2(313.,66.)+vec2(.0,bristle*.37));
  float mass=v+.032*drag+.013*bristle;
  vec3 locks=mix(vec3(.255,.185,.275),vec3(.505,.409,.583),cut(mass,.47,.028));
  locks=mix(locks,vec3(.754,.675,.781),cut(mass,.66,.023));
  locks=mix(locks,vec3(.956,.858,.783),cut(mass,.812,.017));
  float ribbon=cut(value+.034*drag,.906,.009);
  locks=mix(locks,vec3(1.,.962,.785),ribbon);
  float edge=cut(stroke,.056,.025)*(1.-smoothstep(2.2,4.,dist));
  locks=mix(locks,vec3(.258,.147,.247),edge*.73);
  ALBEDO=locks+.046*drag+.022*bristle;
 }else if(paint_mode>0 && !study){
  // Group strands by the painted light mass, preserving the original parting.
  float v=.48*value+.34*soft+.18*broad+.025*bristle;
  float key=dot(normalize(NORMAL),normalize(mat3(VIEW_MATRIX)*vec3(-.52,.78,.46)));
  float foldShade=1.-cut(key+.115*bristle,.03,.175);
  vec3 lock=mix(vec3(.315,.235,.34),vec3(.60,.48,.61),cut(v,.435,.045));
  lock=mix(lock,vec3(.827,.726,.77),cut(v,.625,.038));
  lock=mix(lock,vec3(.962,.874,.829),cut(v,.787,.044));
  lock=mix(lock,lock*vec3(.76,.74,.91),foldShade*.52);
  lock=mix(lock,vec3(1.,.965,.836),shine*.91);
  lock=mix(lock,vec3(.263,.172,.259),line*.68);
  ALBEDO=lock+.022*bristle+.008*grain;
 }
 if(study) ALBEDO=vec3(.24,.23,.28)+vec3(.62,.61,.58)*dot(ALBEDO,vec3(.3,.6,.1));
}
