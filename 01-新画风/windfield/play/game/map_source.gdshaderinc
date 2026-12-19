uniform sampler2D meadow:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D clouds:filter_linear_mipmap,repeat_enable;
uniform sampler2D relief:filter_linear,repeat_disable;
vec2 terrain_uv(vec2 p){
 return ((p+vec2(96.,192.))*4.+.5)/vec2(1921.,1153.);
}
uniform sampler2D town_mask:filter_linear,repeat_disable;
vec2 town_uv(vec2 p){return (p-vec2(260.,-120.))/vec2(120.,96.)+.5;}
float segment(vec2 p,vec2 a,vec2 b){
 vec2 d=b-a;
 return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.));
}
float link_path(vec2 p){
 float d=segment(p,vec2(158.,-13.),vec2(172.,-21.));
 d=min(d,segment(p,vec2(172.,-21.),vec2(181.,-38.)));
 d=min(d,segment(p,vec2(181.,-38.),vec2(181.,-55.)));
 d=min(d,segment(p,vec2(181.,-55.),vec2(172.,-79.)));
 d=min(d,segment(p,vec2(172.,-79.),vec2(176.,-96.)));
 d=min(d,segment(p,vec2(176.,-96.),vec2(190.,-113.)));
 return min(d,segment(p,vec2(190.,-113.),vec2(209.,-118.)));
}
vec4 meadow_base(vec2 p){
 vec4 old=textureLod(meadow,p/192.+.5,0.);
 if(p.x<=70. && p.y>=-96.)return old;
 // Sample grass pigment independently of the old path mask.
 vec2 q=vec2(91.-(p.x-70.)*.66,42.+p.y*.51);
 vec4 grass=textureLod(meadow,q/192.+.5,0.);
  float outward=smoothstep(0.,12.,max(p.x-192.,-96.-p.y));
 vec2 patch=vec2(49.+19.*sin(p.x*.042+p.y*.011),-68.+13.*sin(p.y*.038-p.x*.016));
 vec3 fresh=textureLod(meadow,patch/192.+.5,0.).rgb;
 grass.rgb=mix(grass.rgb,fresh,outward);
 old=mix(old,vec4(fresh,0.),smoothstep(0.,12.,-96.-p.y));
 if(p.x<=70.)return old;
 float x=p.x;
 float z=-26.85-4.2*smoothstep(75.,101.,x)+21.5*smoothstep(96.,147.,x)
         -4.7*smoothstep(144.,176.,x)+.65*sin(.205*(x-71.));
 float edge=textureLod(clouds,p*.16,0.).r-.5;
 float width=1.63+.19*sin(x*.117)+.32*smoothstep(103.,121.,x)*(1.-smoothstep(124.,141.,x));
 float road=1.-smoothstep(width-.36,width+.43,abs(p.y-z)+.72*edge+.09*sin(x*5.9+p.y));
 road*=1.-smoothstep(165.,172.,p.x);
 if(p.x>153. && p.x<214.)road=max(road,1.-smoothstep(1.35,2.24,link_path(p)+edge*.68));
 return mix(old,vec4(mix(grass.rgb,vec3(.79,.72,.62),road),road),smoothstep(70.,76.,x));
}

// Same centreline as Foley.trail_z. Feather the western end into the meadow.
vec4 meadow_at(vec2 p){
 vec4 m=meadow_base(p);
 float x=p.x;
 if(x>3. && x<=176. && p.y>-115. && p.y< -92.){
  float z=-105.-5.*smoothstep(18.,45.,x)+9.*smoothstep(52.,89.,x)
          -1.5*smoothstep(90.,109.,x)+5.*smoothstep(112.,141.,x)
          -3.5*smoothstep(141.,157.,x)+5.*smoothstep(157.,176.,x);
  float edge=textureLod(clouds,p*.16,0.).r-.5;
  float width=.2+1.35*smoothstep(4.,20.,x)+.13*sin(.15*x)+.14*smoothstep(150.,176.,x);
  float paving_mask=1.-smoothstep(width-.38,width+.46,abs(p.y-z)+edge*.8+.08*sin(x*4.8+p.y));
  m.a=max(m.a,paving_mask*smoothstep(3.,16.,x+4.*edge));
 }
 return m;
}
