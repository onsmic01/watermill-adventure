shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://hero_light.gdshaderinc"
#include "res://brush.gdshaderinc"
uniform float base_y;
uniform int paint_mode=0;
varying vec2 shadow_sample;
varying vec3 bounce_tint;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic;
uniform vec3 waist;
uniform float hem_lift;
uniform mat3 axes;
uniform vec4 reach;
uniform vec2 sway;
uniform float jump_drift;
uniform bool moving;
uniform vec3 legs[4];
#include "res://great_tail.gdshaderinc"
void vertex(){
 float fall=UV2.x;
 if(fall>0.){
  vec3 p=transpose(axes)*(VERTEX-waist);
  p.y+=hem_lift*fall;
  float side=smoothstep(-.06,.06,p.x);
  float lead=mix(reach.y,reach.x,side);
  float front=smoothstep(.018,.106,UV2.y);
  float tail=fall*fall;
  if(moving){
   // Open each lapel from the belt, leaving the original silver edge intact.
   int i=p.x>0.?0:2;
   vec3 knee=legs[i];
   vec3 ankle=legs[i+1];
   float facing=smoothstep(.086,.101,UV2.y);
   float root=smoothstep(.013,.186,fall);
   float lapel=smoothstep(.009,.042,abs(p.x));
   float contact=smoothstep(.065,.29,knee.z);
   float spread=max(contact,smoothstep(.15,.42,ankle.z));
   float cut=root*facing*spread*lapel;
   float offset=clamp(abs(knee.x)+.109-abs(p.x),.047,.151);
   // Move the joined yoke up over the root of the raised thigh.
   float yoke=smoothstep(.002,.083,fall)*(1.-smoothstep(.173,.36,fall));
   float lift=yoke*smoothstep(.065,.111,UV2.y)*max(contact,.44*smoothstep(.09,.26,legs[2-i].z));
   p.y+=lift*.043;
   p.z+=lift*.037;
   p.x+=sign(p.x)*cut*(offset+.012);
   p.z+=cut*(.005+.051*knee.z)*(1.-.56*fall);
   p.y+=cut*(.016+.068*fall);
   // Both ankles influence the continuous back panel, including its centre seam.
   float back=1.-smoothstep(-.086,.055,UV2.y);
   float hang=smoothstep(.0,.42,fall)*back;
   vec3 upright=transpose(axes)*vec3(0.,-1.,0.);
   p+=(upright+vec3(0.,1.,0.))*max(0.,-p.y)*hang*.86;
   float swing=0.;
   for(int j=1;j<4;j+=2){
    vec3 boot=axes*legs[j];
    float lift=smoothstep(.23,.69,-boot.z)*smoothstep(-.82,-.34,boot.y);
    swing=max(swing,lift*(1.-smoothstep(.09,.52,abs(p.x-legs[j].x))));
   }
   float turn=(.54*swing+.058*sway.y)*back*smoothstep(.0,.48,fall);
   float c=cos(turn),s=sin(turn);
   p.yz=mat2(vec2(c,s),vec2(-s,c))*p.yz;
   p.x+=tail*.022*sway.x;
  }else{
  float split=clamp(lead*1.9+reach.w,0.,1.);
  float opening=smoothstep(.009,.23,fall)*front*split;
  float width=fall*reach.w*.56+opening*(.109+.046*fall);
  p.x+=sign(p.x)*width+.041*sway.x*tail;
  p.z+=fall*(front*lead*.33-(1.-front)*(reach.z*.68+.14*sway.y));
  p.y+=.057*opening+tail*(.12*split+.041*sway.y+.11*reach.z);
  }
  if(jump_drift>0.){
   // Rotate the outer panels about the belt, keeping the rear seam quiet.
   float angle=jump_drift*sign(p.x)*smoothstep(.02,.17,abs(p.x))*smoothstep(.06,.83,fall);
   float ca=cos(angle),sa=sin(angle);
   p.xy=mat2(vec2(ca,sa),vec2(-sa,ca))*p.xy;
  }
  VERTEX=great_tail(waist+axes*p,waist,fall,front,.58);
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
 vec3 paint=pigment_sample(UV);
 vec3 normal=normalize(NORMAL);
 float key=dot(normal,normalize(mat3(VIEW_MATRIX)*vec3(-.6,1.,.45)));
 float soft=.83+.19*smoothstep(-.55,.75,key)+.035*max(normal.z,0.);
 float ambient=.93+.07*light_at(shadow_sample)-.064*tree_at(shadow_sample);
 vec3 tint=mix(vec3(.82,.84,.89),vec3(1.04,1.,.91),smoothstep(-.56,.72,key+.36*max(normal.z,0.)));
 vec3 color=paint*soft*ambient*tint;

 ALBEDO=time_light(painted_finish(color,UV,key,normal.z)*bounce_tint);
}
