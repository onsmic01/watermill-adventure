uniform sampler2D meadow:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D clouds:filter_linear_mipmap,repeat_enable;
uniform sampler2D relief:filter_linear,repeat_disable;
vec2 terrain_uv(vec2 p){
 return ((p+96.)*4.+.5)/vec2(1153.,769.);
}
vec4 meadow_at(vec2 p){
 vec4 old=textureLod(meadow,p/192.+.5,0.);
 if(p.x<=70.)return old;
 // Sample grass pigment independently of the old path mask.
 vec2 q=vec2(91.-(p.x-70.)*.66,42.+p.y*.51);
 vec4 grass=textureLod(meadow,q/192.+.5,0.);
 float x=p.x;
 float z=-26.85-4.2*smoothstep(75.,101.,x)+21.5*smoothstep(96.,147.,x)
         -4.7*smoothstep(144.,176.,x)+.65*sin(.205*(x-71.));
 float edge=textureLod(clouds,p*.16,0.).r-.5;
 float width=1.63+.19*sin(x*.117)+.32*smoothstep(103.,121.,x)*(1.-smoothstep(124.,141.,x));
 float road=1.-smoothstep(width-.36,width+.43,abs(p.y-z)+.72*edge+.09*sin(x*5.9+p.y));
 return mix(old,vec4(mix(grass.rgb,vec3(.79,.72,.62),road),road),smoothstep(70.,76.,x));
}
