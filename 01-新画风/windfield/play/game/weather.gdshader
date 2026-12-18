shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
#include "res://map_source.gdshaderinc"
#include "res://plots.gdshaderinc"
global uniform vec2 precipitation;
global uniform vec4 climate;
global uniform vec4 solar_state;
uniform vec2 focus;
uniform float spacing;
uniform float scale_factor;
uniform vec2 wind;
varying float mode;
varying float intensity;
varying float phase;
vec3 hash3(vec3 p){
 p=fract(p*vec3(.1031,.11369,.13787));
 p+=dot(p,p.yzx+19.19);
 return fract((p.xxy+p.yzz)*p.zyx);
}
void vertex(){
 // Snap emission cells in world space. The same particle becomes its impact.
 vec2 cell=floor(focus/spacing)+INSTANCE_CUSTOM.xy;
 vec3 seed=hash3(vec3(cell,12.));
 float tick=precipitation.y*(1.26+.5*seed.g)+seed.r;
 vec3 n=hash3(vec3(cell,floor(tick)));
 float t=fract(tick);
 vec2 p=(cell+n.xy)*spacing;
 vec4 ground=textureLod(relief,terrain_uv(p),0.);
 float y=grade(p,ground.x).x;
 float water=9.302-.019*(p.y+21.)-5.05*smoothstep(-13.,-6.,p.y)-4.12*smoothstep(1.,7.,p.y);
 bool river=ground.a<0. && water>y;
 if(river) y=water;
 float path=max(meadow_at(p).a,textureLod(town_mask,town_uv(p),0.).r);
 float wet=precipitation.x;
 intensity=smoothstep(n.z-.065,n.z+.065,wet*.78)*smoothstep(.0,.14,wet);
 float flight=max(0.,1.-t/.66);
 vec2 q=VERTEX.xy;
 vec3 point=vec3(p.x,y+.024,p.y);
 mode=0.;
 phase=t;
 if(t<.66){
  float h=flight*(6.7+seed.b*2.5)+(.5+q.y)*(.24+.43*wet)*scale_factor;
  point.y+=h;
  point.xz-=wind*h*(.84+.31*seed.g);
  point.x+=q.x*.037*scale_factor;
  intensity*=(.11+.18*seed.b)*smoothstep(.0,.09,t);
 }else{
  phase=(t-.66)/.34;
  if(river || path>.44){
   mode=1.;
   vec2 offset=q*(.05+phase*(river?.51:.27));
   point.xz+=offset;
   if(!river) point.y+=dot(ground.gb,offset);
   intensity*=river?.66:.44;
  }else{
   mode=2.;
   point.y+=.15+.1*seed.r+q.y*.12+.09*sin(phase*PI);
   point.x+=q.x*.13;
   intensity*=.48;
  }
 }
 VERTEX=point;
}
void fragment(){
 vec2 d=abs(UV*2.-1.);
 float a=(1.-smoothstep(.0,1.,d.x))*(1.-smoothstep(.15,1.,d.y));
 if(mode>.5) a=(1.-phase)*(1.-smoothstep(.03,.23,abs(length(d)-.76)));
 if(mode>1.5) a=(1.-phase)*(1.-smoothstep(.14,.37,length(vec2(d.x-.45,d.y))));
 // Keep falling streaks translucent and blue-grey even in a lightning flash.
 if(mode<.5){
  ALBEDO=mix(vec3(.34,.46,.56),vec3(.61,.73,.79),solar_state.x)+climate.w*.08;
 }else{
  ALBEDO=mix(vec3(.55,.68,.82),vec3(.89,.95,.99),solar_state.x)+climate.w*.32;
 }
 ALPHA=intensity*a;
}

