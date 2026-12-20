uniform vec4 ember_light;
uniform vec4 ember_mark;
vec3 firelight(vec2 p){
 if(ember_light.w<=0.)return vec3(0.);
 vec2 delta=p-ember_light.xy;
 float u=dot(delta,delta)+ember_light.z*ember_light.z*.32;
 return vec3(1.,.29,.046)*ember_light.w*max(0.,1./(.52+u)-.08);
}
float charring(vec2 p){
 if(ember_mark.w<=0.)return 0.;
 vec2 q=(p-ember_mark.xy)/max(.01,ember_mark.z);
 if(dot(q,q)>1.44)return 0.;
 float ragged=.085*sin(14.*q.x+sin(21.*q.y))+.06*sin(19.*q.y+q.x*8.);
 return ember_mark.w*(1.-smoothstep(.38,1.,length(q)+ragged));
}
