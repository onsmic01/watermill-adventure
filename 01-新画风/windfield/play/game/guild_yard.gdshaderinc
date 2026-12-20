// Static terrain coordinates keep wet edges still under camera and wind motion.
float basin_hash(vec2 cell){
 vec3 p=fract(cell.xyx*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
float basin_noise(vec2 point){
 vec2 i=floor(point), f=fract(point);
 f=f*f*(3.-2.*f);
 return mix(mix(basin_hash(i),basin_hash(i+vec2(1,0)),f.x),
            mix(basin_hash(i+vec2(0,1)),basin_hash(i+1.),f.x),f.y);
}
uniform vec2 guild_origin;
uniform float guild_unit=1.;
uniform float mill_unit=1.;
vec2 yard_local(vec2 p){
 return mat2(vec2(.973666,-.227978),vec2(.227978,.973666))*(p-guild_origin)/guild_unit;
}
// Signed distance to a rounded yard with worn bays by the crates and noticeboard.
float yard_edge(vec2 q){
 vec2 d=abs(q-vec2(-.32,-1.35))-vec2(8.05,5.62);
 float edge=length(max(d,vec2(0.)))+min(max(d.x,d.y),0.)-3.65;
 edge=min(edge,length((q-vec2(5.48,5.41))*vec2(.69,1.))-3.04);
 edge=min(edge,length((q-vec2(-5.62,5.02))*vec2(.78,1.))-2.72);
 edge=min(edge,length((q-vec2(.2,6.1))*vec2(.72,1.))-3.47);
 return edge+1.95*(basin_noise(q*.41)-.5)+.79*(basin_noise(q*1.25)-.5)+.33*(basin_noise(q*4.)-.5);
}
uniform vec4 market_yard;
uniform vec4 shop_yards[4];
uniform vec4 shop_lanes[11];
uniform bool street_open=false;
uniform vec4 market_paths[15];
uniform float path_half_width;
uniform vec4 lawns[5];
uniform float lawn_radius[5];
bool in_shopping_row(vec2 p){
 return street_open && p.x>207. && p.x<275. && p.y> -187. && p.y< -129.;
}
// Signed distance, then longitudinal and transverse coordinates in metres.
vec3 lawn_at(vec2 p){
 vec3 best=vec3(100.);
 for(int i=0;i<5;i++){
  vec4 axis=lawns[i];
  vec2 dir=normalize(axis.zw-axis.xy);
  float d=segment(p,axis.xy,axis.zw)-lawn_radius[i];
  if(d<best.x) best=vec3(d,dot(p-axis.xy,dir),dot(p-axis.xy,vec2(-dir.y,dir.x)));
 }
 return best;
}
vec3 path_at(vec2 p){
 vec3 best=vec3(100.);
 for(int i=0;i<15;i++){
  vec4 axis=market_paths[i];
  vec2 dir=normalize(axis.zw-axis.xy);
  float d=segment(p,axis.xy,axis.zw)-path_half_width;
  if(d<best.x) best=vec3(d,dot(p,dir),dot(p-axis.xy,vec2(-dir.y,dir.x)));
 }
 return best;
}
float pad_edge(vec2 p,vec4 pad){
 vec2 v=abs(p-pad.xy)-pad.zw+1.2;
 return length(max(v,vec2(0.)))+min(max(v.x,v.y),0.)-2.7;
}
float market_edge(vec2 p){
 float edge=100.;
 if(street_open && p.x>186. && p.x<327. && p.y< -60. && p.y> -217.){
  // The tavern sits diagonally. Follow both wall axes around the apron.
  vec2 foot=p-shop_yards[0].xy;
  float across=(foot.y+foot.x)/1.5933;
  edge=pad_edge(vec2(across,foot.x-across),vec4(0.,0.,10.,5.65));
  for(int i=1;i<4;i++){
   vec2 v=p-shop_yards[i].xy;
   vec2 along=vec2(v.x-v.y,v.x+v.y)*.70710678;
   edge=min(edge,pad_edge(along,vec4(0.,0.,shop_yards[i].zw+2.)));
  }
  for(int j=0;j<11;j++){
   vec4 lane=shop_lanes[j];
   edge=min(edge,segment(p,lane.xy,lane.zw)-4.45);
  }
  // Follow the eight sides in the same local frame as the painted plaza.
  vec2 q=mat2(vec2(.973666395,-.227977524),vec2(.227977524,.973666395))*(p-vec2(260.,-120.));
  vec2 a=abs(q);
  float radius=max(max(a.x,a.y),.70710678*(a.x+a.y));
  edge=min(edge,max(31.-radius,radius-42.));
  edge=min(edge,segment(q,vec2(-1.55,-36.),vec2(-1.55,-65.))-8.4);
  edge=min(edge,yard_edge(yard_local(p))*guild_unit-2.);
  vec2 row=vec2(p.x-p.y-397.,p.x+p.y-72.)*.70710678;
  edge=min(edge,pad_edge(row,vec4(0.,1.,34.,11.)));
  edge=min(edge,segment(p,vec2(261.,-175.),vec2(265.,-156.))-7.8);
 }else if(market_yard.z>0. && distance(p,market_yard.xy)<35.){
  edge=pad_edge(p,market_yard);
 }else return edge;
 return edge+1.2*(basin_noise(p*.63)-.5)+.55*(basin_noise(p*2.)-.5);
}
uniform vec2 mill_site;
float mill_edge(vec2 p){
 vec2 q=mat2(vec2(.973666,-.227978),vec2(.227978,.973666))*(p-mill_site)/mill_unit;
 vec2 d=abs(q+vec2(3.6,2.7))-vec2(13.9,10.1);
 float edge=length(max(d,vec2(0.)))+min(max(d.x,d.y),0.)-5.;
 edge=max(edge,dot(q,vec2(.47,.88))-13.35);
 edge=min(edge,length((q-vec2(-17.6,7.))*vec2(.91,1.))-5.);
 edge=min(edge,length((q-vec2(.6,9.))*vec2(.72,1.))-7.35);
 return edge+1.5*(basin_noise(q*.6)-.5)+.48*(basin_noise(q*3.)-.5);
}
