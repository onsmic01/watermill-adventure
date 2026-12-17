uniform sampler2D meadow:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D clouds:filter_linear_mipmap,repeat_enable;
uniform float clock;
uniform vec2 feet;
float light_at(vec2 p){
 float c=textureLod(clouds,p*.017+vec2(.01-clock*.006,.025),0.).r;
 return smoothstep(.23,.82,c);
}
vec3 lit(vec3 color,vec2 p,float sun){
 color=mix(color,vec3(dot(color,vec3(.3,.59,.11))),.16)*vec3(1.02,.972,.965);
 vec2 delta=p-feet;
 float shade=1.-smoothstep(.1,1.,length((delta-vec2(.57,.27))*vec2(1.05,2.1)));
 float core=1.-smoothstep(.0,.57,length(delta*vec2(1.,1.6)));
 return mix(mix(color*vec3(.75,.81,.94),vec3(.235,.365,.326),.39),color*vec3(1.,1.,1.),sun)*(1.-.42*shade-.32*core);
}

uniform sampler2D relief:filter_linear,repeat_disable;
vec2 terrain_uv(vec2 p){
 return (p/96.+.5)*(384./385.)+.5/385.;
}
vec3 terrain(vec2 p){
 return textureLod(relief,terrain_uv(p),0.).rgb;
}
vec3 hillside(vec2 slope){
 vec3 normal=normalize(vec3(-slope.x,1.,-slope.y));
 float facing=dot(normal,normalize(vec3(-.68,1.,-.72)));
 float bank=smoothstep(.35,1.45,length(slope));
 vec3 ambient=mix(vec3(1.),vec3(.64,.79,.87),bank);
 return ambient*clamp(.68+.49*facing,.56,1.22);
}
