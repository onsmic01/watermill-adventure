// World-space constraints for the skinned cloth, shared by both render passes.
uniform int garment=0;
uniform vec3 hip_l;
uniform vec3 hip_r;
uniform vec3 knee_l;
uniform vec3 knee_r;
uniform vec3 ankle_l;
uniform vec3 ankle_r;
uniform vec3 body_up;
uniform vec3 back_dir;
uniform bool flat_stage=false;
uniform float body_size=1.65;
uniform vec3 hem_drag;
vec3 separate(vec3 p,vec3 a,vec3 b,float radius,vec3 out_dir){
 vec3 axis=b-a;
 vec3 v=p-a-axis*clamp(dot(p-a,axis)/max(.00001,dot(axis,axis)),0.,1.);
 float r=radius*body_size;
 float dist=length(v);
 if(dist>=r)return p;
 vec3 dir=normalize(v+out_dir*max(.0001,r*.32-dist*.25));
 return p+dir*(r-dist);
}
vec3 drape(vec3 p,float free_edge,float panel){
 vec3 root=(hip_l+hip_r)*.5;
 vec3 rel=p-root;
 float drop=-dot(rel,body_up)/body_size;
 bool cape=garment==1 || garment==5;
 bool skirt=garment==4;
 float hem=smoothstep(.015,.46,free_edge);
 float w=cape?smoothstep(.002,.26,free_edge):smoothstep(-.058,.084,drop);
 if(skirt)w=max(w,hem);
 if(w<.001)return p;
 vec3 radial=rel-body_up*dot(rel,body_up);
 vec3 dir=cape?back_dir:normalize(radial+vec3(.0001));
 vec3 q=p;
 if(skirt){
  // Use the panel's rest direction even when a raised knee rotates the cloth.
  float a=(panel-.5)*TAU;
  vec3 side=normalize(hip_l-hip_r);
  vec3 outside=side*sin(a)-back_dir*cos(a);
  dir=outside;
  float rear=smoothstep(.02,.9,-cos(a));
  float flare=(.067+.007*sin(a*6.+.4))*(1.-.85*rear);
  q+=body_size*hem*(outside*flare+body_up*.007);
  q+=hem*(1.-rear)*(hem_drag*.32+back_dir*.012);
  // The side panels hang between the moving thigh and the pelvis.
  float raised=dot(q-root,body_up)/body_size;
  q-=body_up*body_size*hem*min(.055,.32*max(0.,raised+.14));
 }
 if(cape){
  // Keep the lining outside the belt, even when the torso twists.
  float behind=dot(rel,back_dir)/body_size;
  if(garment==5)q+=back_dir*body_size*.073*smoothstep(.22,1.,free_edge);
  q+=back_dir*body_size*clamp(.187-behind,0.,.095)*(1.-smoothstep(.12,.35,drop));
 }
 float thigh=cape?.143:.112;
 if(skirt)thigh+=.023*hem;
 for(int i=0;i<2;i++){
  q=separate(q,hip_l,knee_l,thigh,dir);
  q=separate(q,hip_r,knee_r,thigh,dir);
  q=separate(q,knee_l,ankle_l,.091,dir);
  q=separate(q,knee_r,ankle_r,.091,dir);
 }
 q=mix(p,q,w);
 float floor_y=flat_stage?base_y:terrain(q.xz).r;
 q.y=max(q.y,floor_y+.012+(cape?.001:.007));
 return q;
}
