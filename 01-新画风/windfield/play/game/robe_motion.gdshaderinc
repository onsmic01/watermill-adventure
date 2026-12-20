#include "res://light.gdshaderinc"
uniform float base_y;
#include "res://drape.gdshaderinc"
uniform float wind;
varying vec3 wp;

vec3 robe_position(vec3 p,vec2 pattern,vec2 tex){

 if(pattern.x<1.5){
  float a=pattern.y;
  float t=tex.y;
  vec3 radial=normalize(hip_l-hip_r)*sin(a)-back_dir*cos(a);
  // Lift the front gore as the leading thigh swings up. Follow the
  // trailing shin with the train, before local capsule clearance.
  vec3 front=-back_dir;
  vec3 root=(hip_l+hip_r)*.5;
  vec3 kl=(knee_l-root)/body_size;
  vec3 kr=(knee_r-root)/body_size;
  vec3 lead=dot(kl-kr,front)>0.?kl:kr;
  float reach=max(0.,dot(lead,front)-.09);
  float lift=clamp(dot(lead,body_up)+.335,0.,.43);
  float panel=smoothstep(-.08,.78,cos(a));
  float knee=smoothstep(.01,.51,t)*(1.-.46*smoothstep(.57,1.,t));
  p+=body_size*panel*knee*(front*reach*.98+body_up*lift*.75);
  vec3 heel=(dot(ankle_l-ankle_r,back_dir)>0.?ankle_l:ankle_r)-root;
  float trail=dot(heel,back_dir)/body_size;
  float kick=smoothstep(.12,.40,trail);
  float rear=smoothstep(-.05,.86,-cos(a));
  float raised=clamp(.72+dot(heel,body_up)/body_size,0.,.6);
  p+=body_size*rear*kick*smoothstep(.06,.79,t)*raised*.52*body_up;
  float behind=dot(p-root,back_dir)/body_size;
  float train=trail+.132+.114*t;
  float bend=smoothstep(.03,.69-.59*raised,t);
  p+=back_dir*body_size*rear*kick*bend*max(0.,train-behind);
  float free=smoothstep(.0,.24,t);
  float wave=sin(a*5.+clock*3.5-t*4.)+.5*sin(a*11.-clock*2.1);
  p+=body_size*t*t*(radial*wave*.012+back_dir*(.021+.044*wind));
  vec3 q=p;
  float gap=pattern.x>.5?.128:.096;
  for(int i=0;i<2;i++){
   q=separate(q,hip_l,knee_l,gap,radial);
   q=separate(q,hip_r,knee_r,gap,radial);
   q=separate(q,knee_l,ankle_l,gap-.01,radial);
   q=separate(q,knee_r,ankle_r,gap-.01,radial);
  }
  p=mix(p,q,free);
  float floor_y=flat_stage?base_y:terrain(p.xz).r;
  p.y=max(p.y,floor_y+.032);
 }
 return p;
}
