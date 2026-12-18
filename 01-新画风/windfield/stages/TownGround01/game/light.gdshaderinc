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



uniform sampler2D coverage:filter_linear,repeat_disable;
uniform sampler2D paving:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
vec2 town_uv(vec2 p){return (p-vec2(0.,11.))/vec2(48.,32.)+.5;}
