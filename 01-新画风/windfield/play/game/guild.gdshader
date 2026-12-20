shader_type spatial;
uniform float object_fade=0.;
render_mode depth_prepass_alpha,ambient_light_disabled,specular_disabled, cull_disabled, fog_disabled;
#include "res://building_light.gdshaderinc"
#include "res://guild_finish.gdshaderinc"
uniform sampler2D exterior:source_color,filter_linear,repeat_disable;
uniform sampler2D interior:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D outer_depth:filter_nearest,repeat_disable;
uniform sampler2D inner_depth:filter_nearest,repeat_disable;
uniform float reveal;
uniform float opening;
uniform vec3 visitor;
uniform float behind;
uniform float wind_force;
float oval(vec2 p,vec2 center,vec2 size){
 vec2 v=(p-center)/size;
 return 1.-smoothstep(.74,1.,dot(v,v));
}
float pane(vec2 p,vec2 center,vec2 span){
 vec2 v=abs(p-center)-span;
 return 1.-smoothstep(-1.,2.,max(v.x,v.y));
}
// All coordinates are relative to the source artwork, independent of zoom.
vec2 wind_offset(vec2 p){
 float t=clock;
 float force=wind_force*(1.+.22*climate.z)*(.84+.16*sin(t*1.81));
 vec2 offset=vec2(0.);
 if(p.x>304. && p.x<565. && p.y<169.){
  float free_end=smoothstep(304.,534.,p.x);
  float phase=(p.x-305.)*.036-t*4.65;
  float wave=sin(phase)+.30*sin(phase*1.87+t*.72);
  offset=free_end*vec2(5.*cos(phase)+2.7*wave,13.*wave+4.*sin(t*2.1));
  offset*=1.-smoothstep(145.,168.,p.y);
 }
 if(p.y>756. && p.y<1110.){
  float left=oval(p,vec2(76.,885.),vec2(36.,118.));
  float right=oval(p,vec2(1054.,990.),vec2(40.,94.));
  float ivy=left+right;
  float ripple=sin(t*3.7-p.y*.081)+.43*sin(t*5.1+p.x*.12);
  offset+=ivy*vec2(3.1*ripple,1.63*cos(p.y*.066-t*3.));
  vec2 local=p.x<562.?p-vec2(283.,785.):p-vec2(875.,859.);
  float hanging=(1.-smoothstep(31.,45.,abs(local.x)))*smoothstep(0.,148.,local.y)*(1.-smoothstep(143.,160.,local.y));
  offset+=hanging*vec2(4.5*sin(t*2.65-local.y*.022+p.x*.009),2.1*ripple);
 }
 return offset*force*vec2(art_wind.x-.32*art_wind.y,.85+.15*art_wind.x);
}
float lantern(vec2 p,vec2 center,float radius){
 vec2 d=(p-center)/radius;
 return exp(-dot(d,d));
}
void fragment(){
 ALPHA=1.-object_fade;
 vec2 px=(UV-.5)*1144./vec2(.77,.715)+vec2(565.,1055.)+vec2(49.,-269.)/vec2(.77,.715);
 vec2 delta=wind_offset(px);
 vec4 a=texture(exterior,UV-delta*vec2(.77,.715)/1144.);
 vec4 room=texture(interior,UV);
 bool aperture=false;
 // Project the arched doorway onto its front plane. Shorten both leaves
 // towards the jambs as the visitor reaches the top step.
 if(opening>0. && reveal<1.){
  float x=((UV.x-.5)*26.+.227978*4.83)/.973666;
  float y=5.+((.5-UV.y)*26.+.66913*(.227978*x+.973666*4.83))/.743145;
  float span=sqrt(max(0.,1.47*1.47-pow(max(y-2.97,0.),2.)));
  if(y>.92 && abs(x)<span){
   float shift=sign(x)*span*opening*.91;
   vec2 uv=UV-vec2(.973666,.15254)*shift/26.;
   vec3 door=texture(exterior,uv).rgb;
   // Keep the old interior jambs outside the wider painted arch.
   vec2 floor_uv=UV-vec2(.973666,.15254)*x*.36/26.;
   vec3 hall=interior_finish(texture(interior,floor_uv).rgb,floor_uv*26.*building_unit)*.78+vec3(.062,.036,.022);
   aperture=abs(x)<abs(shift);
   a.rgb=aperture?hall:door;
  }
 }
 vec4 b=room;
 if(reveal>0.){
  float inner_z=(.5-dot(texture(inner_depth,UV).rg,vec2(256.,1.))/257.)*44.;
  b.rgb=guild_surface_at(b.rgb,UV*26.*building_unit,.156,1.,0.)*relief_shade(interior,UV,vec2(.0009,.0016))*recess_tone(inner_depth,UV,inner_z,26.);
 }
 float pick=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005838))));
 vec4 paint=mix(a,b,reveal);
 vec2 dz=(aperture || pick<reveal)?texture(inner_depth,UV).rg:texture(outer_depth,UV).rg;
 float d=dot(dz,vec2(256.,1.))/257.;
 vec3 gap=VERTEX-(VIEW_MATRIX*vec4(visitor,1.)).xyz;

 if(paint.a<.38) discard;
 // Decorative overhangs and the flag extend beyond the original depth mesh.
 if(d>.99){
  // Lift uncovered sprite pixels just above the courtyard depth plane.
  float base=((UV.y-.5)*26.*.743145-5.)/.66913+.12;
  d=.5-max(base,UV.y<.65?-2.:base)/44.;
 }
 // The original depth atlas has a higher riser beneath the painted treads.
 // Keep it behind the boots, never behind the terrain.
 if(reveal<.01 && behind<.5 && UV.y>.731 && UV.y<.82 && abs(UV.x-.445)<.067){
  float sole=1.-smoothstep(.48,.92,length(gap.xy+vec2(0.,1.06)));
  float floor_d=.5-(((UV.y-.5)*26.*.743145-5.)/.66913+.12)/44.;
  d=mix(d,max(d,min(floor_d,.5+(gap.z+1.47)/(44.*building_unit))),sole);
 }
 vec4 clip=PROJECTION_MATRIX*vec4(VERTEX.xy,VERTEX.z+(0.5-d)*44.*building_unit,1.);
 DEPTH=clip.z/clip.w*.5+.5;
 vec3 rgb=paint.rgb;
 float contact=1.-smoothstep(.05,1.04,length((gap.xy+vec2(0.,1.06))*vec2(1.,1.9)));
 LIGHT_VERTEX=vec3(VERTEX.xy,VERTEX.z+(0.5-d)*44.*building_unit);
 vec3 surface=(INV_VIEW_MATRIX*vec4(LIGHT_VERTEX,1.)).xyz;
 float roof=step(.018,a.b-a.r)*step(300.,px.y)*step(px.y,820.);
 vec3 n=normalize(vec3(.20,.13,.97));
 if(roof>.5) n=normalize(vec3(px.x>400. && px.x<735.?sign(px.x-558.)*.76:.1,.82,.58));
 NORMAL=mat3(VIEW_MATRIX)*normalize(mix(n,vec3(0.,1.,0.),reveal));
 vec3 lit_color=building_light(rgb,surface,reveal);
 if(px.y>360. && reveal<1. && !aperture){
  float night=guild_night();
  float glass=pane(px,vec2(452.,951.),vec2(20.,21.))+pane(px,vec2(664.,976.),vec2(19.,21.))
    +pane(px,vec2(779.,1076.),vec2(15.,15.))+pane(px,vec2(999.,1095.),vec2(15.,15.));
  float windows=pane(px,vec2(172.,866.),vec2(46.,44.))+pane(px,vec2(391.,889.),vec2(36.,42.))
    +pane(px,vec2(774.,943.),vec2(38.,43.))+pane(px,vec2(982.,958.),vec2(36.,38.))
    +pane(px,vec2(287.,691.),vec2(43.,30.))+pane(px,vec2(864.,759.),vec2(46.,33.))
    +pane(px,vec2(1090.,890.),vec2(9.,52.))+pane(px,vec2(1129.,790.),vec2(10.,48.))
    +pane(px,vec2(1168.,702.),vec2(9.,43.))
    +pane(px,vec2(215.,393.),vec2(7.,20.))+pane(px,vec2(352.,398.),vec2(7.,19.));
  float amber=smoothstep(.54,.82,a.r)*smoothstep(.29,.62,a.g)*smoothstep(.10,.32,a.r-a.b);
  // The painting also has nearly white hot spots in the lantern glass.
  float core=smoothstep(.76,.94,a.r)*smoothstep(.68,.88,a.g);
  float light_mask=clamp(glass+windows,0.,1.)*max(amber,core);
  float luma=dot(a.rgb,vec3(.30,.58,.12));
  vec3 unlit=vec3(.28,.345,.355)*(.54+.65*luma);
  vec2 bounce=vec2(abs(px.x-558.)-108.,px.y-978.);
  float spill=exp(-dot(bounce,bounce)/2300.);
  lit_color=mix(lit_color,vec3(dot(lit_color,vec3(.3,.59,.11))),.43*spill*(1.-night)*(1.-reveal));
  vec3 lamp=mix(vec3(1.,.53,.115),vec3(1.,.96,.69),smoothstep(.52,.91,luma));
  lit_color=mix(lit_color,mix(unlit,lamp,night),light_mask*(1.-reveal));
  float halo=lantern(px,vec2(452.,951.),61.)+lantern(px,vec2(664.,976.),61.)
    +lantern(px,vec2(779.,1076.),41.)+lantern(px,vec2(999.,1095.),41.);
  vec2 step_light=(px-vec2(535.,1072.))/vec2(144.,73.);
  halo+=.31*exp(-dot(step_light,step_light));
  lit_color+=(1.-lit_color)*vec3(.93,.49,.105)*halo*night*(1.-reveal);
 }
 vec3 color=lit_color*(1.-.38*contact);
 float direct=(1.-reveal*.82)*(1.-guild_night());
 ALBEDO=color*direct*.57;
 EMISSION=color*building_fill(reveal);
}
