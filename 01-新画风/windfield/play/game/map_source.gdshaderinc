uniform sampler2D north_roads:hint_default_black,filter_linear,repeat_disable;
uniform sampler2D meadow:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D clouds:filter_linear_mipmap,repeat_enable;
uniform sampler2D relief:filter_linear,repeat_disable;
vec2 terrain_uv(vec2 p){
 return ((p+vec2(96.,480.))*4.+.5)/vec2(textureSize(relief,0));
}
uniform sampler2D town_mask:filter_linear,repeat_disable;
// Fade the obsolete flared end of the east arm under the new through road.
float old_east_end(vec2 p){
 return 1.-smoothstep(41.,47.,dot(p-vec2(260.,-120.),vec2(.973666395,.227977524)));
}
// Inverse of Guild.ANGLE. Mirror a continuous run of original north paving
// so the art, coverage, atlas and rain all follow the same street.
vec2 town_uv(vec2 p){
 vec2 q=mat2(vec2(.973666395,-.227977524),vec2(.227977524,.973666395))*(p-vec2(260.,-120.));
 // Continue the west street's stone courses and verge across the old timber pad.
 if(q.x< -35.8 && q.y<0.) q.y=-q.y;
 if(q.y< -36. && abs(q.x)<9.){
  float north=-q.y;
  q.x+=1.55*smoothstep(36.,40.,north);
  // End on the mortar joint below the bottom tread, without a mirror at 60.
  if(north>=54. && north<=62.) q.y=-42.+(min(north,60.16)-54.)*1.026-max(north-60.16,0.);
  else if(north<54.) q.y=-36.-abs(mod(north-36.+6.,12.)-6.);
 }
 return q/vec2(120.,96.)+.5;
}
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
 d=min(d,segment(p,vec2(190.,-113.),vec2(203.,-131.)));
 return min(d,segment(p,vec2(203.,-131.),vec2(210.,-132.)));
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
// Warm exposed turf on the shelf and cooler, wind-swept grass below it.
float cliff_shelf(vec2 p,float h){
 return smoothstep(398.,465.,p.x)*smoothstep(61.,82.,h);
}
float rim_wear(vec2 p,float h){
 float fall=h-textureLod(relief,terrain_uv(p+vec2(0.,4.5)),0.).r;
  float right_drop=h-textureLod(relief,terrain_uv(p+vec2(5.,0.)),0.).r;
 return smoothstep(2.5,14.,max(right_drop,fall));
}
vec4 meadow_at(vec2 p){
 vec4 m=meadow_base(p);
 if(p.y< -105.){
  float path=textureLod(north_roads,(p+vec2(64.,448.))/vec2(416.,352.),0.).r;
  float edge=textureLod(clouds,p*.16,0.).r-.5;
  m.a=max(m.a,smoothstep(.27,.73,path+.35*edge+.048*sin(p.x*4.1+p.y*3.)));
 }
 if(p.y< -192.){
  float meadow_light=textureLod(clouds,p*.009,0.).r;
  float warmth=smoothstep(.38,.75,meadow_light+.12*sin(.062*p.x+.04*p.y));
  m.rgb*=mix(vec3(1.),mix(vec3(.88,.96,1.01),vec3(1.15,1.03,.83),warmth),smoothstep(192.,226.,-p.y));
 }
 if(p.x>351.){
  vec4 relief_at=textureLod(relief,terrain_uv(p),0.);
  float high=cliff_shelf(p,relief_at.r);
  float wind=textureLod(clouds,p*vec2(.017,.055)+vec2(.07,.13),0.).r;
  vec3 tint=mix(vec3(.73,.96,.9),vec3(1.11,1.04,.8),smoothstep(.18,.86,wind));
  m.rgb*=mix(vec3(1.),mix(tint,vec3(1.24,1.055,.74),high),smoothstep(351.,409.,p.x));
  if(p.x>510.){
   float rise=smoothstep(3.,30.,relief_at.r);
   vec3 sweep=mix(vec3(.28,.48,.40),vec3(.74,.77,.395),rise);
   float bank_light=clamp(.49*relief_at.g+.23*relief_at.b,-.34,.29);
   sweep*=1.+.07*(wind-.5)+bank_light;
   sweep=mix(sweep,vec3(.22,.365,.33),.42*(1.-smoothstep(4.,13.,relief_at.r)));
   m.rgb=mix(m.rgb,sweep,.82*smoothstep(510.,592.,p.x)*(1.-high));
  }
 }
 if(p.x>505. && p.x<606. && p.y< -260.){
  float back=smoothstep(505.,546.,p.x)*(1.-smoothstep(590.,606.,p.x));
  back*=smoothstep(260.,279.,-p.y)*(1.-smoothstep(317.,360.,-p.y));
  m.rgb=mix(m.rgb,vec3(.36,.52,.34),.77*back);
 }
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
