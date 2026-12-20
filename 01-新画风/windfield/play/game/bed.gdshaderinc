uniform vec2 bed_center;
uniform float bed_span=0.;
uniform sampler2D bed_mask:filter_linear,repeat_disable;
// Back slope behind the spur, excluding the exposed vertical south wall.
float cape_turf(vec2 p,vec3 bed){
 if(p.x<490. || p.x>606. || p.y> -254. || p.y< -336.) return 0.;
 float edge=textureLod(clouds,p*.095,0.).r-.5;
 float z=-p.y-3.4*sin((547.-p.x)*.077)+4.*edge;
 return smoothstep(490.,530.,p.x)*(1.-smoothstep(591.,606.,p.x))
       *smoothstep(258.,271.,z)*(1.-smoothstep(306.,336.,z))
       *(1.-smoothstep(1.1,3.3,length(bed.yz)));
}
vec3 cape_grass(vec2 p){
 // Sample across the fall line so the shallow view does not compress
 // bright and dark patches into horizontal stripes.
 vec2 q=vec2(p.x+.24*p.y,p.y-.39*p.x);
 float patch=textureLod(clouds,q*vec2(.043,.014),0.).r;
 float fine=textureLod(clouds,q*vec2(.21,.083),0.).r;
 return mix(vec3(.305,.478,.324),vec3(.465,.603,.352),.74*patch+.26*fine);
}
float clean_cap(vec2 p,float altitude){
 if(p.x<479. || p.x>604. || altitude<72.) return 0.;
 float edge=textureLod(clouds,p*.078,0.).r-.5;
 float west=smoothstep(480.,522.,p.x+12.*edge);
 return west*smoothstep(73.,82.,altitude)*smoothstep(-286.,-265.,p.y+6.*edge);
}
float shelf_exposure(vec2 p,float altitude){
 if(p.x<430. || p.x>601. || altitude<63.) return 0.;
 vec2 q=p-vec2(551.,-254.);
 float patches=textureLod(clouds,p*vec2(.075,.125),0.).r;
 float d=length(vec2(q.x*.014,(q.y+q.x*.08)*.043));
 return smoothstep(63.,82.,altitude)*(1.-smoothstep(.61,1.39,d+.43*(patches-.5)));
}
// The upper sheet folds back into the hillside. A second grid covers the
// lower meadow so that opening the notch does not stretch its grass or soil.
uniform sampler2D apron:filter_linear,repeat_disable;
vec3 foot_bed(vec2 p){
 vec4 base=textureLod(apron,((p-vec2(512.,-352.))*4.+.5)/vec2(textureSize(apron,0)),0.);
 base.r+=textureLod(relief,terrain_uv(p),0.).r-base.a;
 return base.rgb;
}
float notch(vec2 p){
 if(p.x<=520. || p.x>=615. || p.y<=-312. || p.y>=-211.) return 0.;
 return smoothstep(520.,594.,p.x)*(1.-smoothstep(597.,615.,p.x))
       *smoothstep(-312.,-274.,p.y)*(1.-smoothstep(-236.,-211.,p.y));
}
float undercut(vec2 p,vec3 bank){
 float weight=notch(p);
 if(weight==0.) return 0.;
 float seam=1.45*sin(p.y*.62)+.67*sin(p.y*1.84)+1.25*sin(p.x*.56);
 float roof=1.-smoothstep(58.+seam,76.+seam,bank.x);
 return weight*roof*(29.+1.8*sin(.28*bank.x+.13*p.y)+seam);
}
float foot_shade(vec2 p){
 vec2 q=(p-vec2(554.,-243.))/vec2(47.,29.);
 return smoothstep(.15,1.12,length(q)+.065*sin(.42*p.x+.29*p.y));
}
vec3 apron_tint(vec2 p,vec3 original,vec3 bed){
 vec3 hue=mix(vec3(.29,.49,.365),vec3(.62,.69,.40),smoothstep(3.,27.,bed.r));
 float shadow=1.-foot_shade(p);
 vec3 grass=mix(original,hue,smoothstep(.01,.52,notch(p)));
 return grass*mix(vec3(1.),vec3(.28,.36,.42),shadow);
}
// Separate ledges with different axes and dimensions. No path centreline.
float ledge(vec2 p,vec2 center,vec2 size,float tilt){
 vec2 d=p-center;
 vec2 q=vec2(d.x+tilt*d.y,d.y-tilt*d.x)/size;
 return max(max(abs(q.x),abs(q.y)),.69*abs(q.x)+.71*abs(q.y));
}
float ravine_beds(vec2 p,vec3 bank){
 if(p.x<593. || p.x>795. || p.y< -341. || p.y> -94.) return 0.;
 float d=ledge(p,vec2(616.,-209.),vec2(6.8,4.4),-.22);
 d=min(d,ledge(p,vec2(625.,-207.),vec2(2.1,1.6),.49));
 d=min(d,ledge(p,vec2(645.,-181.),vec2(4.8,2.9),.36));
 d=min(d,ledge(p,vec2(666.,-210.),vec2(9.2,4.6),.64));
 d=min(d,ledge(p,vec2(672.,-203.),vec2(3.3,2.1),.18));
 d=min(d,ledge(p,vec2(692.,-175.),vec2(5.2,3.1),-.6));
 d=min(d,ledge(p,vec2(714.,-193.),vec2(7.4,4.7),.35));
 d=min(d,ledge(p,vec2(754.,-132.),vec2(8.4,4.4),.24));
 d=min(d,ledge(p,vec2(631.,-256.),vec2(4.6,2.4),.6));
 d=min(d,ledge(p,vec2(657.,-237.),vec2(5.,3.2),-.42));
 d=min(d,ledge(p,vec2(682.,-265.),vec2(8.7,5.1),-.22));
 d=min(d,ledge(p,vec2(691.,-268.),vec2(2.6,2.),.35));
 d=min(d,ledge(p,vec2(722.,-290.),vec2(5.8,3.2),-.5));
 d=min(d,ledge(p,vec2(739.,-278.),vec2(3.8,2.6),-.2));
 d=min(d,ledge(p,vec2(608.,-208.),vec2(2.4,1.5),.36));
 d=min(d,ledge(p,vec2(654.,-239.),vec2(2.4,1.8),-.4));
 d=min(d,ledge(p,vec2(678.,-198.),vec2(2.4,1.4),.61));
 if(d>1.6) return 0.;
 float strata=textureLod(clouds,p*vec2(.14,.21),0.).r;
 float chip=textureLod(clouds,p*.37,0.).r;
 float shape=d+.63*(strata-.5)+.31*(chip-.5);
 return (1.-smoothstep(.58,1.14,shape))*smoothstep(.045,.27,length(bank.yz));
}
float exposure_at(vec2 p){
 if(bed_span<=0.) return 0.;
 return textureLod(bed_mask,(p-bed_center)/bed_span+.5,0.).r;
}
