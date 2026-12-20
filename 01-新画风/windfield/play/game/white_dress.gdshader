shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://hero_light.gdshaderinc"
#include "res://brush.gdshaderinc"
uniform float base_y;
uniform bool head_only=false;
uniform int paint_mode=0;
varying vec2 shadow_sample;
varying vec3 bounce_tint;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic;
uniform vec3 sweep;
uniform float lateral;
uniform vec4 skirt;
uniform vec3 pelvis;
uniform float hem_offset;
uniform float taper;
uniform vec3 hair_offset[143];
uniform vec4 hair_segments[32];
uniform int hair_count=0;
uniform vec3 hair_push;
uniform vec4 hair_turn;
uniform float hair_combat=0.;
// Resolve individual wisps between the guides, including fast wrist turns.
float sleeve_clearance(vec3 p){
 float push=0.;
 for(int i=0;i<hair_count;i++){
  vec3 a=hair_segments[i*2].xyz;
  vec3 axis=hair_segments[i*2+1].xyz-a;
  float t=clamp(dot(p-a,axis)/max(dot(axis,axis),.000001),0.,1.);
  vec3 delta=p-a-t*axis;
  float r=hair_count>6?hair_segments[i*2].w-.009:(i%3==0?.078:(i%3==1?.081:.075));
  float d=length(delta);
  float h=dot(delta,hair_push);
  float step_out=sqrt(max(0.,r*r-d*d+h*h))-h;
  push=max(push,min(hair_count>6?.11:.085,step_out)*smoothstep(0.,.021,r-d));
 }
 return push;
}
vec3 hair_contact(vec2 uv){
 vec2 grid=clamp(uv,vec2(0.),vec2(1.))*vec2(12.,10.);
 ivec2 cell=min(ivec2(grid),ivec2(11,9));
 vec2 w=grid-vec2(cell);
 int i=cell.y*13+cell.x;
 return mix(mix(hair_offset[i],hair_offset[i+1],w.x),
            mix(hair_offset[i+13],hair_offset[i+14],w.x),w.y);
}
uniform vec3 forward;
uniform vec3 up;

uniform vec3 shins[6];
uniform float opening;
uniform float roll_tuck=0.;

// Wrap the gathered panels around the bent legs. All layers share the
// same bend, including the recessed lining and both edges of the pleat.
vec3 roll_panel(vec3 point,vec3 right,float depth){
 vec3 rest=point-pelvis;
 float x=dot(rest,right);
 float z=dot(rest,forward);
 float t=clamp((.88-depth)/.73,0.,1.);
 vec3 knees=.5*(shins[0]+shins[3])-pelvis;
 vec3 calves=.5*(shins[1]+shins[4])-pelvis;
 // Round the fold at the knees and turn the hem towards the ankles.
 vec3 hem=mix(knees,calves,.72);
 float bend=smoothstep(.30,.92,t);
 vec3 axis=normalize(mix(knees,calves-knees,.37+.27*bend)-up*.035);
 vec3 across=normalize(right-axis*dot(axis,right));
 vec3 front=cross(axis,across);
 vec3 center=2.*t*(1.-t)*knees*1.21+t*t*hem;
 float gather=smoothstep(.10,.98,t);
 vec3 split=mix(shins[0]-shins[3],shins[1]-shins[4],.72*bend);
 vec3 skew=split-across*dot(split,across);
 center+=.40*skew*clamp(x*4.5,-1.,1.)*smoothstep(.12,.58,t);
 float width=clamp(.30+.95*abs(dot(split,across)),.50,.72);
 return pelvis+center+across*x*mix(1.,width,gather)+front*z*(1.-.52*gather);
}

varying vec3 dress_uv;
#include "res://skirt.gdshaderinc"
varying float lining;

#include "res://great_tail.gdshaderinc"
void vertex(){


 lining=0.;
 dress_uv=vec3(0.);
 if(head_only && (COLOR.a>0. || (hair_combat>0. && COLOR.b>.04)) && dot(hair_push,hair_push)>.5){
  // Only free strands can rise. Face and roots have zero mask.
  float free_lock=smoothstep(.0,.75,COLOR.a);
  if(hair_combat>0.){
   free_lock=max(free_lock,hair_combat*smoothstep(.04,.23,COLOR.b));
   float angle=hair_turn.w*smoothstep(.0,.44,COLOR.b);
   float c=cos(angle),s=sin(angle);
   VERTEX.xz=hair_turn.xz+mat2(vec2(c,-s),vec2(s,c))*(VERTEX.xz-hair_turn.xz);
  }
  VERTEX+=free_lock*hair_contact(COLOR.gb);
  VERTEX+=free_lock*hair_push*sleeve_clearance(VERTEX);
 }
 if(!head_only){
 lining=dot(VERTEX-pelvis,up)+.565-max(0.,hem_offset-.0592)-sweep.z*.21-skirt.z*.55;
 lining-=.195*smoothstep(.31,.52,sweep.z);
 float f=smoothstep(-.078,.109,UV2.y);
 float amt=UV2.x>1.?0.:max(0.,UV2.x);
 bool panel=UV2.x>3.5 && UV2.x<11.5;
 float layer=UV2.x>9.5?10.:(UV2.x>7.5?8.:(UV2.x>5.5?6.:4.));
 if(panel)amt=clamp(UV2.x-layer,0.,1.);
 dress_uv=vec3(COLOR.g*.4,COLOR.b,UV2.y);
 if(layer>9.5)amt*=.9;
 // Separate hem motion from the leg clearance envelope. The waist stays pinned.
 vec3 right=cross(up,forward);
 vec3 base_panel=VERTEX;
 if(panel)VERTEX-=right*dot(VERTEX-pelvis,right)*smoothstep(.05,.95,amt)*taper;
 float side=clamp(dot(VERTEX-pelvis,right)*3.1,-1.,1.);
 float edge=amt*amt;
 float ripple=side*skirt.w*(.45+.55*edge);
 float flare=skirt.z*(.45+.55*abs(side));
 VERTEX+=right*edge*(skirt.x+side*skirt.z*.42)
         -forward*edge*skirt.y*(1.-.89*f)
         +up*(amt*hem_offset+edge*(flare+ripple));
 float extension=mix(-sweep.y,sweep.x,f);
 // The knee presses higher than the free hem. Spread the fold toward the waist.
 float knee=amt*(1.-amt);
 VERTEX+=right*side*lateral*min(1.,amt*2.7);
 VERTEX+=forward*knee*max(0.,extension)*.65;
 VERTEX+=amt*(forward*extension+up*(abs(extension)*.29+sweep.z*.21));
 if(panel)VERTEX=fit_panel(VERTEX,right,amt,COLOR.r*2.-1.,dress_uv,layer);
 if(panel && roll_tuck>0.){
  VERTEX=mix(VERTEX,roll_panel(base_panel,right,dress_uv.y),roll_tuck*smoothstep(.0,.16,amt));
 }
 if(panel)VERTEX=great_tail(VERTEX,pelvis,amt,f,.49);
 }
 // Project the animated silhouette onto the same shadow field as the terrain.
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec2 slope=terrain(MODEL_MATRIX[3].xz).gb;
 vec2 cast_dir=-hero_sun().xz/hero_sun().y;
 float gap=world.y-base_y-dot(slope,world.xz-MODEL_MATRIX[3].xz);
 shadow_sample=world.xz+cast_dir*clamp(gap/max(.55,1.+dot(slope,cast_dir)),0.,4.);
 bounce_tint=mix(vec3(1.),hillside(slope),.32-.17*smoothstep(0.,1.3,VERTEX.y));
 bounce_tint*=mix(.82,1.,smoothstep(0.,.48,VERTEX.y));
}
#include "res://character_paint.gdshaderinc"
void fragment(){
 // Keep the lower shin visible below the lining when the opposite leg kicks.
 if(UV2.x>11.5 && UV.y>.405 && lining>0.)discard;
 vec3 paint=pigment_sample(UV);
 if(UV2.x>2.5 && UV2.x<3.5)paint=mix(paint,vec3(.78,.715,.79),smoothstep(.112,.155,UV2.y));
 if(UV2.x>1.1 && UV2.x<1.5)paint=UV2.x>1.34?vec3(.93,.875,.94):vec3(.65,.60,.73);
 if(UV2.x>1.5 && UV2.x<2.5)paint=vec3(.99,.86,.85);
 if(UV2.x>3.5)paint=skirt_fabric(paint,UV,UV2.x,dress_uv);
 // Rowan youth head's continuous key and courier coat's cloud/tree response.
 vec3 normal=normalize(NORMAL);
 float key=dot(normal,normalize(mat3(VIEW_MATRIX)*vec3(-.6,1.,.45)));
 float soft=.83+.19*smoothstep(-.55,.75,key)+.035*max(normal.z,0.);
 float ambient=.93+.07*light_at(shadow_sample)-.064*tree_at(shadow_sample);
 vec3 tint=mix(vec3(.82,.84,.89),vec3(1.04,1.,.91),smoothstep(-.56,.72,key+.36*max(normal.z,0.)));
 vec3 color=paint*soft*ambient*tint;

 // The atlas contains painted highlights. Compress only the hair highlights
 // and soften the directional response without adding a specular lobe.
 float matte=UV2.x>3.5?0.:COLOR.r;
 vec3 diffuse=paint*mix(soft, .91, .62)*ambient*mix(tint,vec3(.96,.96,.99),.38);
 float peak=smoothstep(.48,1.,max(paint.r,max(paint.g,paint.b)));
 color=mix(color,diffuse*(1.-.14*peak),matte);
 ALBEDO=time_light(painted_finish(color,UV,key,normal.z)*bounce_tint);
}
