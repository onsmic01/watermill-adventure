shader_type spatial;
uniform float object_fade=0.;
render_mode depth_prepass_alpha,ambient_light_disabled,specular_disabled,cull_disabled,fog_disabled;
#include "res://building_light.gdshaderinc"
#include "res://guild_finish.gdshaderinc"
uniform sampler2D painting:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D room:source_color,filter_linear_mipmap,repeat_disable;
uniform vec3 visitor;
uniform float behind;
uniform float reveal;
uniform vec4 motion;
varying vec2 p;
varying float down;
void vertex(){
 p=UV*vec2(1350.,1320.)-vec2(0.,66.);
 vec2 pt=(p-vec2(704.,1100.))/34.;
 down=5.03+pt.y;
 VERTEX.xy=vec2(pt.x-2.28,-down)*building_unit;
}
// Evaluate each of six rigid spars in its own rotating frame. The attached
// selvedge stays at y=0 while two travelling folds lift the free linen edge.
vec4 rotor(vec2 v,float aa){
 v.y/=.845;
 float sector=1.04719755;
 float index=floor((atan(v.y,v.x)-motion.x+.21)/sector);
 float angle=motion.x+sector*index;
 index=mod(index,6.);
 vec2 axis=vec2(cos(angle),sin(angle));
 vec2 q=vec2(dot(v,axis),dot(v,vec2(-axis.y,axis.x)));
 float x=q.x,y=q.y;
 float t=clamp((x-108.)/305.,0.,1.);
 float wave=10.*t-3.65*motion.y+2.*index;
 float bend=sin(wave)+.38*sin(wave*1.82+index);
 float width=(22.+80.*sin(2.35*t))*(.98+.11*motion.z*bend);
 float s=y/width;
 float hem=413.-s*27.+9.*sin(s*5.+wave)*motion.z;
 float d=max(max(108.+s*38.-x,x-hem),max(-y,y-width));
 float a=1.-smoothstep(-aa,aa,d);
 float phase=wave+2.6*s+.6*sin(7.*s-4.*t);
 float fold=.5+.23*cos(phase)+.13*sin(phase*1.91)+.09*sin(15.*s+2.*t);
 // Broad linen facets, bound edge and two faces of a wooden spar.
 float plane=.32*step(.29,fold)+.38*step(.48,fold)+.30*step(.71,fold);
 vec3 fabric=mix(vec3(.65,.59,.48),vec3(.965,.94,.84),plane);
 float seam=min(abs(y-width+5.),abs(hem-x-5.));
 fabric*=.80+.20*smoothstep(0.,2.,seam);
 fabric*=.85+.15*step(13.,y);
 float r=8.-.008*x;
 float rod=1.-smoothstep(-aa,aa,max(abs(y)-r,x-426.));
 float band=1.-smoothstep(3.,5.,abs(mod(x,47.)-23.5));
 vec3 oak=mix(vec3(.56,.425,.30),vec3(.72,.60,.41),band);
 oak*=mix(.74,1.14,step(y,0.));
 vec4 result=vec4(mix(fabric,oak,rod),max(a,rod));
 // Faceted twelve-sided hub, iron inset and six rotating pins.
 if(length(v)<47.){
  float phi=atan(v.y,v.x)-motion.x;
  float facet=floor(phi*2./sector+.5)*sector*.5;
  float radius=length(v)*cos(phi-facet);
  if(radius<44.){
   float shade=.9-.18*sin(facet+motion.x+.58);
   vec3 hub=vec3(.35,.245,.16);
   if(radius<40.) hub=vec3(.69,.54,.36)*shade;
   if(radius<33.) hub=vec3(.21,.28,.32);
   if(radius<21.) hub=vec3(.63,.48,.31)*shade;
   if(radius<15.) hub=vec3(.42,.32,.23);
   if(radius<10.) hub=vec3(.78,.66,.46);
   if(length(q-vec2(27.,0.))<3.) hub=vec3(.8,.71,.53);
   result=vec4(hub,1.);
  }
 }
 return result;
}
float pool_light(vec2 delta){
 vec2 q=delta/vec2(196.,223.);
 return exp(-dot(q,q));
}
vec3 lantern(vec3 c,vec3 src,vec2 delta,float radius,float night){
 float r=length(delta)/radius;
 float core=(1.-smoothstep(.72,1.1,r))*smoothstep(.31,.69,src.g)*smoothstep(.24,.64,src.r);
 float flicker=.94+.04*sin(motion.w*5.+p.x*.01)+.02*sin(motion.w*9.);
 c=mix(c,mix(vec3(.18,.22,.24),vec3(1.,.87,.46),night),core);
 return c+(1.-c)*vec3(1.,.52,.13)*night*flicker*(.69*exp(-r*r*.15)+.21*exp(-r*r*.018));
}
void fragment(){
 ALPHA=1.-object_fade;
 vec3 gap=VERTEX-(VIEW_MATRIX*vec4(visitor,1.)).xyz;
 float pick=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005838))));
 float aa=max(.7,fwidth(p.x)*.7);
 float night=guild_night();
 // Register both thresholds to the existing stair and collision coordinates.
 vec2 tile=vec2(p.x*1.012+1.,p.y*1.021-.16*max(p.y-1100.,0.));
 vec4 a=texture(painting,tile/1254.);
 vec2 rp=(p-vec2(704.,1100.))/vec2(.81,.72)+vec2(768.,975.);
 vec4 b=texture(room,rp/vec2(1536.,1024.));
 bool cut=pick<reveal;
 bool stair=(p.y>1100. && abs(p.x-704.)<140.+(p.y-1100.)*.36) ||
   (tile.x<235. && tile.y>max(1050.-tile.x,943.+(tile.x-110.)*.46)
      && tile.y<1090.+.76*max(0.,235.-tile.x) && tile.y<1130.);
 float z=max(.12+down*1.11061,1.1);
 vec3 col;
 float interior_mix=float(cut && !stair);
 vec3 view_point=VERTEX;
 if(cut && !stair){
  if(b.a<.55 || rp.y>1024. || rp.y<0. || rp.x<0. || rp.x>1536.) discard;
  z=down*1.11061+2.91;
  vec2 u=vec2(min(rp.x,1536.-rp.x),rp.y);

  vec3 paint=interior_finish(b.rgb,rp*vec2(.81,.72)*building_unit/34.)*relief_shade(room,rp/vec2(1536.,1024.),vec2(.0009,.0017));
  view_point.z+=z*building_unit;
  col=building_light(paint,(INV_VIEW_MATRIX*vec4(view_point,1.)).xyz,1.);
  // Warm pools fall towards the floor, away from the glass.
  float spill=pool_light(u-vec2(126.,718.))+
    pool_light(u-vec2(322.,556.))+pool_light(u-vec2(519.,456.));
  col+=night*paint*vec3(.24,.14,.04)*(.47+spill);
  col+=night*vec3(.075,.042,.014)*spill;
  if(rp.y<340. && b.b>b.r) col*=1.-.66*night;
  col=lantern(col,b.rgb,u-vec2(60.,510.),18.,night);
  col=lantern(col,b.rgb,u-vec2(256.,348.),18.,night);
  col=lantern(col,b.rgb,u-vec2(453.,248.),18.,night);
  float contact=1.-smoothstep(.05,1.2,length((gap.xy+vec2(0.,1.07))*vec2(1.,1.85)));
  col*=1.-.52*contact;
 }else{
  if(p.y<0. || tile.x>1254. || tile.y>1254.) a.a=0.;
  vec2 v=p-vec2(624.,375.);
  float blade=0.;
  if(!cut && length(v)<450.){
   vec4 fan=rotor(v,aa);
   blade=fan.a;
   vec4 shade=rotor(v-vec2(-solar_state.z*21.,13.+solar_state.w*4.),aa+6.);
   a.rgb=mix(a.rgb*(1.-.16*shade.a*solar_state.x*(1.-climate.x)),fan.rgb,fan.a);
   a.a=max(a.a,fan.a);
  }

  if(a.a<.42) discard;
  vec3 matte=guild_finish(a.rgb,tile*building_unit/34.)*relief_shade(painting,tile/1254.,vec2(.001,.0018));
  vec2 lamp=tile-(tile.x<700.?vec2(603.,1088.):vec2(828.,1088.));
  if(tile.x<300.) lamp=tile-(tile.x<175.?vec2(124.,924.):vec2(217.,968.));
    // Infer receiver depth for the three stepped roofs and tower. Keep
  // occlusion against the player on the original depth plane.
  float h=mix(0.,6.,smoothstep(0.,210.,1120.-p.y));
  h+=5.*(1.-smoothstep(480.,850.,p.y));
  h+=12.*(1.-smoothstep(160.,600.,p.y))*(1.-smoothstep(120.,190.,abs(p.x-620.)));
    // All six blades rotate in front of the cap, clear of its shadow proxy.
  float receiver=down*1.11061+1.494*h;
  view_point.z+=building_unit*mix(receiver,(6.5-.66913*down)/.743145,blade);
  col=lantern(building_light(matte,(INV_VIEW_MATRIX*vec4(view_point,1.)).xyz,0.),a.rgb,lamp,14.,night);
  float pane=smoothstep(.024,.095,a.b-a.r)*smoothstep(.025,.12,a.b);
  bool lower=(abs(p.x-309.)<15. && abs(p.y-992.)<30.) ||
    (abs(p.x-475.)<17. && abs(p.y-1036.)<30.) ||
    (abs(p.x-904.)<13. && abs(p.y-1027.)<29.) ||
    (abs(p.x-1004.)<10. && abs(p.y-982.)<24.) ||
    (abs(p.x-1067.)<10. && abs(p.y-943.)<23.) ||
    (abs(p.x-1113.)<9. && abs(p.y-900.)<22.) ||
    (abs(p.x-1168.)<8. && abs(p.y-802.)<22.);
  if(lower || (p.y>444. && p.y<553. && abs(abs(p.x-620.)-70.)<14.))
   col=mix(col,vec3(1.,.52,.13),night*pane*.77);
 }
 vec4 clip=PROJECTION_MATRIX*vec4(VERTEX.xy,VERTEX.z+building_unit*z,1.);
 DEPTH=clip.z/clip.w*.5+.5;
 LIGHT_VERTEX=view_point;
 float facing=clamp((p.x-622.)/495.,-.95,.95);
 float slope=mix(.2,1.35,step(.018,a.b-a.r));
 vec3 n=normalize(vec3(facing,slope,.83));
 NORMAL=mat3(VIEW_MATRIX)*normalize(mix(n,vec3(0.,1.,0.),interior_mix));
 ALBEDO=col*(1.-interior_mix*.82)*(1.-night)*.57;
 EMISSION=col*building_fill(interior_mix);
}
