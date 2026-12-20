shader_type spatial;
render_mode ambient_light_disabled,specular_disabled,cull_disabled;
#include "res://light.gdshaderinc"
#include "res://brush/heat.gdshaderinc"
#include "res://plots.gdshaderinc"
#include "res://bed.gdshaderinc"
#include "res://guild_yard.gdshaderinc"
uniform float wind;
uniform bool lab_cast=false;
uniform vec2 herbs[7];
uniform vec2 waystone_root;

uniform vec2 trail[8];
varying vec3 tint;
varying vec3 warmth;
void vertex(){
 vec2 p=VERTEX.xz+MODEL_MATRIX[3].xz;
 warmth=lamplight(p)+firelight(p);
 float charred=charring(p);
 vec4 m=meadow_at(p);
 vec3 urban=textureLod(town_mask,town_uv(p),0.).rgb;
 if(street_open) urban*=old_east_end(p);
 float t=UV.y;
 float h=VERTEX.y*(1.-smoothstep(.09,.83,m.a+.24*(COLOR.b-.5)));
 vec4 ground=textureLod(relief,terrain_uv(p),0.);
 bool lower=MODEL_MATRIX[3].y<-.5;
 float turf=lower?0.:cape_turf(p,ground.rgb);
 float root_h=h;
 float inset=lower?0.:undercut(p,ground.rgb);
 if(lower){
  h*=smoothstep(.0,.00035,notch(p));
  ground.rgb=foot_bed(p);
  m.rgb=apron_tint(p,m.rgb,ground.rgb);
 }else{
  h*=1.-smoothstep(0.,.012,inset);
 }
 float talus=lower?0.:smoothstep(17.,43.,ground.r);
 h*=1.-smoothstep(.60,1.03,length(ground.gb))*smoothstep(401.,423.,p.x)*(1.-smoothstep(595.,609.,p.x+5.*sin(p.y*.15)))*talus;
 h*=1.-smoothstep(.74,1.26,length(ground.gb))*smoothstep(192.,216.,-p.y)*(1.-smoothstep(412.,450.,p.x));
 if(p.x>405. && !lower){
  float cap=cliff_shelf(p,ground.r);
  float gap=textureLod(clouds,p*vec2(.14,.23),0.).r;
  float bare=rim_wear(p,ground.r)*talus;
  h*=mix(1.,.16+.73*smoothstep(.31,.68,gap),cap);
  h*=1.-smoothstep(.25,.8,bare+.42*(COLOR.g-.5));
  float foot=textureLod(relief,terrain_uv(p-vec2(0.,7.)),0.).r-ground.r;
  h*=1.-.68*smoothstep(1.,13.,foot);
 }
 h*=1.-smoothstep(.02,.99,urban.r+.18*urban.b*(COLOR.b-.5));
 h*=smoothstep(.27,1.22,ground.a+.22*(COLOR.g-.5));
 vec2 site=grade(p,ground.r);
 float base=lower?ground.r+1.:site.x;
 h*=smoothstep(.18,.67,site.y+.17*(COLOR.b-.5));
 float sun=light_at(p);
 m.rgb=meadow_pigment(m.rgb,m.a,sun);
 float patch=textureLod(clouds,p*.077,0.).r;
 float wave=meadow_wave(p,patch,COLOR.g,wind);
 vec2 d=p-feet;
 float bend=0.;
 vec2 away=vec2(0.);
 if(dot(d,d)<56.){
  vec2 left=p-shoe_l.xy;
  vec2 right=p-shoe_r.xy;
  float l=(1.-smoothstep(.015,.21,dot(left,left)))*shoe_l.z;
  float rgt=(1.-smoothstep(.015,.21,dot(right,right)))*shoe_r.z;
  bend=max(l,rgt);
  away=l>rgt?left:right;
  for(int i=0;i<8;i++){
   vec2 r=p-trail[i];
   float force=.85*(1.-smoothstep(.02,.62,dot(r,r)))*(1.-float(i)*.125);
   if(force>bend){bend=force;away=r;}
  }
 }
 // Broad islands with uneven margins. Keep the worn track clear.
 float swath=textureLod(clouds,p*vec2(.024,.039)+vec2(.387,.623),0.).r;
 float margin=textureLod(clouds,p*.18,0.).r;
 float tall=smoothstep(.44,.74,swath*.74+.18*patch+.08*margin);
 tall*=1.-smoothstep(.0,.6,urban.b);
 tall*=1.-smoothstep(.0,.26,m.a);
 h*=(.76+.36*patch)*(1.+tall*(.93+.53*COLOR.b));
 // Shorten individual blades at the base of the hand-placed herbs.
 if(COLOR.a>.95 && p.x>100.){
  vec2 base_gap=(p-waystone_root-vec2(0.,.42))/vec2(3.1,1.82);
  h*=mix(.12,1.,smoothstep(.58,1.45,dot(base_gap,base_gap)));
  float nearest=2.;
  for(int i=0;i<7;i++){
   vec2 delta=p-herbs[i];
   nearest=min(nearest,dot(delta,delta));
  }
  h*=mix(.35,1.,smoothstep(.08,1.64,nearest));
 }
 h*=1.-.94*textureLod(placed_cover,cover_uv(p),0.).g;
 if(bed_span>0. || p.x>430.){
  float bare=max(ravine_beds(p,ground.rgb),max(exposure_at(p),shelf_exposure(p,ground.r)));
  float tuft=smoothstep(.785,.87,margin*.68+.32*patch);
  h*=mix(1.,.42*tuft, smoothstep(.035,.42,bare+.09*(COLOR.b-.5)));
 }
 if(turf>0.){
  // Use the same vertex displacement as the supporting rock, including the vertical return.
  VERTEX.x-=inset;
  base-=inset*1.05*(1.-smoothstep(31.,61.,ground.r));
  vec2 q=vec2(p.x+.24*p.y,p.y-.39*p.x);
  float clump=textureLod(clouds,q*vec2(.37,.105),0.).r;
  float density=smoothstep(.08,.67,clump*.72+.28*COLOR.g);
  h=mix(h,root_h*(.28+.54*density),turf);
  tall*=1.-turf;
  wave*=1.-.54*turf;
  m.rgb=mix(m.rgb,cape_grass(p),turf);
 }
 if(!lower){
  float rock=max(clean_cap(p,ground.r),shelf_exposure(p,ground.r));
  h*=1.-smoothstep(.06,.39,rock)*(1.-smoothstep(.23,.78,turf));
 }
 if(guild_origin.x>0. && distance(p,guild_origin)<32.){
  float edge=yard_edge(yard_local(p));
  h*=smoothstep(-.72,.89,edge+.43*(COLOR.r-.5));
 }
 float yard_turf=0.;
 if(street_open || market_yard.z>0.){
  float grow=smoothstep(-.63,.81,market_edge(p));

  if(near_homes(p)){
   yard_turf=1.-smoothstep(-.5,.05,green_edge(p));
   float grass=.34*(1.-smoothstep(-.81,-.39,green_edge(p)))*smoothstep(-.06,.17,stepping_stone(p));
   grow*=max(grass,smoothstep(-1.95,3.35,homes_edge(p)));
  }
  if(in_east_lane(p)){
   vec4 lane=east_lane(p);
   grow*=mix(1.,smoothstep(.04,.44,lane.x),smoothstep(39.,41.,lane.y));
   if(green_edge(p)>.05) grow*=smoothstep(-.16,.78,well_gravel(p));
   if(lane.w<3.2) grow=.24*smoothstep(1.52,1.94,lane.w)*(1.-smoothstep(2.84,3.18,lane.w));
  }
  if(in_shopping_row(p)){
   float verge=path_at(p).x;
   float bed=lawn_at(p).x;
   float trim=smoothstep(1.9,3.2,length((p-vec2(258.,-168.))*vec2(.75,1.)));
   grow=mix(.29*trim*(1.-smoothstep(-.8,-.34,bed)),grow,smoothstep(.65,1.75,bed));
   grow*=smoothstep(.14,.48,verge);
  }
  h*=grow;
 }
 if(mill_site.x>0. && distance(p,mill_site)<51.) h*=smoothstep(-.63,.81,mill_edge(p));
 // Clear only the foreground for level views in the skill lab.
 if(lab_cast && p.y>6. && abs(p.x)<9.){
  h*=smoothstep(.025,.16,abs(INV_VIEW_MATRIX[2].y));
 }
 float tilt=(.06+.68*COLOR.g+.23*patch)*(1.-.55*tall);
 wave*=1.-.21*tall;
 VERTEX.x+=UV.x*(h>.01?1.:0.)+h*t*(tilt);
 VERTEX.z-=h*t*.16;
 VERTEX.xz+=wind_turn(vec2(.48*t,-.12))*h*t*wave;
 VERTEX.xz+=away*bend*h*t*2.25;
 h*=1.-.78*charred;
 VERTEX.y=base-.026+h*t*(1.-.17*wave*t-.64*bend);
 vec3 col=lit(m.rgb,p,sun)*mix(vec3(1.),vec3(.68,.76,.76)+vec3(.37,.24,.17)*t,tall);
 float contrast=mix(.27,.94,sun);
 float paint=(COLOR.r-.5)*.38+.24*t-.175+.045*wave+.12*(patch-.55);
 paint*=1.-.32*turf;
 tint=mix(hillside(ground.gb),vec3(.95,1.,.98),turf*.91)*col*(1.+contrast*paint-.24*bend)+mix(vec3(.062,.046,.012),vec3(.036,.039,.028),original_palette)*t*sun;
 if(p.x>405. && !lower){
  float overhang=textureLod(relief,terrain_uv(p-vec2(0.,12.)),0.).r-ground.r;
  tint*=mix(vec3(1.),vec3(.54,.64,.71),smoothstep(2.,29.,overhang));
 }
 if(yard_turf>0.) tint=mix(tint,common_turf(tint,sun),yard_turf);
 // Sparse flower geometry shares the grass's wind, lighting and trampling.
 if(COLOR.a<.95){
  vec2 offset=UV2*smoothstep(.04,.38,h)*(1.-.3*bend);
  VERTEX+=vec3(offset.x,offset.y*.74,-offset.y*.67);
  if(COLOR.a<.8){
   vec3 ivory=mix(vec3(.73,.80,.77),vec3(1.,.99,.925),smoothstep(.50,.70,COLOR.a));
   bool heart=COLOR.a<.3;
   if(heart) VERTEX+=vec3(0.,.009,.010);
   tint=(heart?vec3(.96,.71,.24):ivory)*(.81+.19*sun)*mix(vec3(1.),hillside(ground.gb),.3);
  }
 }
 tint*=mix(vec3(1.),vec3(.22,.145,.095),charred);
}
void fragment(){ALBEDO=time_light(tint)+warmth; EMISSION=ALBEDO*indirect();
}
