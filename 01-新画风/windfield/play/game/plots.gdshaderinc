// Keep the 1.05 m apron in sync with Plots.grade. Switching a site off
// recovers the original mesh, grass roots and ground without a rebake.
uniform vec4 sites[3];
uniform vec3 levels;
uniform int active_sites=0;
float plot_distance(vec2 p, vec4 site){
 vec2 a=abs(p-site.xy)-site.zw;
 return max(a.x,a.y);
}
vec2 grade(vec2 p,float base){
 if(active_sites!=0){
  for(int i=0;i<3;i++){
   if((active_sites & (1<<i))==0) continue;
   float d=plot_distance(p,sites[i]);
   if(d<1.05) return vec2(mix(levels[i],base,smoothstep(0.,1.05,d)),d);
  }
 }
 return vec2(base,2.);
}

vec3 foundation(vec2 p,vec3 surface,vec3 grain){
 if(active_sites==0) return surface;
 for(int i=0;i<3;i++){
  if((active_sites & (1<<i))==0) continue;
  vec4 site=sites[i];
  vec2 local=p-site.xy;
  float d=plot_distance(p,site);
  if(d>.55) continue;
  // Packed clay bounded by one course of dressed stone, flush with the site.
  float grit=dot(grain-.5,vec3(.064,.087,.041));
  vec3 apron=vec3(.66,.548,.398)+grit;
  vec3 clay=vec3(.765,.653,.495)+grit+.034*sin(p.y*21.+grain.x);
  vec2 edge=abs(local)-site.zw;
  float along=edge.x>edge.y?local.y:local.x;
  float unit=along*1.38+.014*grain.g;
  float block=fract(sin(floor(unit)*14.42+3.)*831.71);
  float joint=min(fract(unit),1.-fract(unit));
  float chip=d+.028*(grain.g-.5);
  float mortar=smoothstep(.008,.04,joint)*smoothstep(-.44,-.39,chip)*(1.-smoothstep(-.054,-.012,chip));
  vec3 rim=mix(vec3(.34,.30,.25),vec3(.65,.613,.528)+grit+.11*(block-.5),mortar);
  rim+=.13*mortar*(1.-smoothstep(.02,.073,abs(chip+.37)));
  vec3 top=mix(clay,rim,smoothstep(-.49,-.44,chip));
  top=mix(top,apron,smoothstep(-.017,.045,chip));
  surface=mix(top,surface,smoothstep(.07,.54,d+.27*(grain.r-.5)));
 }
 return surface;
}
