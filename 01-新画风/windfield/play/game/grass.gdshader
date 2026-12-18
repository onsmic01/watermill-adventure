shader_type spatial;
render_mode ambient_light_disabled,specular_disabled,cull_disabled;
#include "res://light.gdshaderinc"
#include "res://plots.gdshaderinc"
uniform float wind;
uniform vec2 herbs[7];
uniform vec2 waystone_root;

uniform vec2 trail[8];
varying vec3 tint;
varying vec3 warmth;
void vertex(){
 vec2 p=VERTEX.xz+MODEL_MATRIX[3].xz;
 warmth=lamplight(p);
 vec4 m=meadow_at(p);
 vec3 urban=textureLod(town_mask,town_uv(p),0.).rgb;
 float t=UV.y;
 float h=VERTEX.y*(1.-smoothstep(.09,.83,m.a+.24*(COLOR.b-.5)));
 vec4 ground=textureLod(relief,terrain_uv(p),0.);
 h*=1.-smoothstep(.02,.99,urban.r+.18*urban.b*(COLOR.b-.5));
 h*=smoothstep(.27,1.22,ground.a+.22*(COLOR.g-.5));
 vec2 site=grade(p,ground.r);
 float base=site.x;
 h*=smoothstep(.18,.67,site.y+.17*(COLOR.b-.5));
 float sun=light_at(p);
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
 float tilt=(.06+.68*COLOR.g+.23*patch)*(1.-.55*tall);
 wave*=1.-.21*tall;
 VERTEX.x+=UV.x*(h>.01?1.:0.)+h*t*(tilt+.48*wave*t);
 VERTEX.z-=h*t*(.16+.12*wave);
 VERTEX.xz+=away*bend*h*t*2.25;
 VERTEX.y=base-.026+h*t*(1.-.17*wave*t-.64*bend);
 vec3 col=lit(m.rgb,p,sun)*mix(vec3(1.),vec3(.68,.76,.76)+vec3(.37,.24,.17)*t,tall);
 float contrast=mix(.27,.94,sun);
 float paint=(COLOR.r-.5)*.38+.24*t-.175+.045*wave+.12*(patch-.55);
 tint=hillside(ground.gb)*col*(1.+contrast*paint-.24*bend)+vec3(.036,.039,.028)*t*sun;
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
}
void fragment(){ALBEDO=time_light(tint)+warmth; EMISSION=ALBEDO*indirect();
}
