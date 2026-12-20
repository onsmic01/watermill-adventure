shader_type spatial;
render_mode unshaded, cull_back;
uniform float phase;
varying vec3 seed;
void vertex(){
 seed=NORMAL;
 float n=sin(NORMAL.x*7.+phase)*cos(NORMAL.y*5.-phase)*sin(NORMAL.z*6.+phase);
 VERTEX*=1.+.128*n;
}
void fragment(){
 float facing=clamp(dot(normalize(NORMAL),VIEW),0.,1.);
 float swirl=sin(seed.x*8.+phase+sin(seed.z*6.))*cos(seed.y*7.-phase*.7);
 float k=facing+.095*swirl;
 vec3 ink=mix(vec3(1.,.127,.022),vec3(1.,.61,.06),smoothstep(.07,.49,k));
 ink=mix(ink,vec3(1.,.87,.33),smoothstep(.48,.52,k));
 ALBEDO=mix(ink,vec3(1.,.995,.81),smoothstep(.67,.8,k));
}
