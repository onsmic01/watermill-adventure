shader_type canvas_item;
render_mode unshaded;
#include "res://map_source.gdshaderinc"
uniform vec2 center;
uniform float radius;
uniform vec2 west_limit;
uniform float east_limit;
void fragment(){
 vec2 uv=2.*UV-1.;
 float r=length(uv);
 if(r>1.) discard;
 vec2 p=center+uv*radius;
 vec4 ground=texture(relief,terrain_uv(p));
 float hill=clamp(.44+ground.r*.024+dot(ground.gb,vec2(.15,.18)),.0,1.);
 float brush=texture(clouds,p*.045).r;
 vec3 col=mix(vec3(.13,.32,.25),vec3(.70,.79,.45),hill);
 col+=.085*(brush-.5);
 float path=max(meadow_at(p).a,texture(town_mask,town_uv(p)).r);
 col=mix(col,vec3(.27,.27,.16),smoothstep(.01,.16,path)*.58);
 col=mix(col,vec3(.98,.86,.63),smoothstep(.14,.73,path));
 float bank=ground.a;
 col=mix(col,vec3(.82,.87,.67),1.-smoothstep(.02,.55,abs(bank)));
 vec3 river=mix(vec3(.12,.48,.54),vec3(.42,.78,.76),smoothstep(-2.,.1,bank));
 col=mix(col,river,1.-smoothstep(-.25,.1,bank));
 col=mix(col,vec3(1.,.93,.71),path*.62*(1.-smoothstep(-.2,.0,bank)));
 float edge=min(min(p.x+west_limit.x,east_limit-p.x),min(west_limit.y-p.y,p.y+162.));
 col=mix(vec3(.12,.23,.20)+col*.25,col,smoothstep(-.24,.24,edge));
 col*=1.-.26*smoothstep(.67,1.,r);
 COLOR=vec4(col,1.-smoothstep(.988,1.,r));
}

