// Rig-space trailing folds. A negative phase denotes all other clips.
uniform float great_ripple=1.;
uniform float great_phase=-1.;
vec3 great_tail(vec3 point,vec3 origin,float free_edge,float front,float arc){
 if(great_phase<0. || free_edge<=0.)return point;
 vec3 d=point-origin;
 float t=smoothstep(.01,.98,free_edge);
 float side=clamp(d.x*3.,-1.,1.);
 float wave=sin(2.*great_phase-3.4*t+.9*side);
 float wind=arc+great_ripple*(.065*wave+.038*side*sin(great_phase-2.1*t));
 float angle=t*wind*(1.-.81*front);
 // Limit the lift at the back when a high boot already carries the cloth.
 float pitch=atan(max(.0,-d.z),max(.001,-d.y));
 angle*=1.-smoothstep(.58,1.26,pitch);
 angle=min(angle,max(0.,1.18-pitch)*.82);
 float c=cos(angle),s=sin(angle);
 d.yz=mat2(vec2(c,s),vec2(-s,c))*d.yz;
 d.x+=great_ripple*.028*t*t*sin(great_phase-3.*t)*(1.-front);
 return origin+d;
}
