shader_type spatial;
render_mode ambient_light_disabled,specular_disabled,cull_disabled;
#include "res://light.gdshaderinc"
#include "res://plots.gdshaderinc"
uniform sampler2D gravel:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving:filter_linear,repeat_disable;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D town_art:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying vec2 pos;
void vertex(){pos=VERTEX.xz; VERTEX.y=grade(pos,VERTEX.y).x;}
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
void fragment(){
 vec4 m=meadow_at(pos);
 vec3 pebbles=texture(gravel,pos/8.).rgb;
 float stones=smoothstep(.2,.95,(pos.x>70. || pos.y< -96.)?m.a:texture(paving,pos/192.+.5).r);
 vec3 surface=mix(m.rgb,pebbles,stones);
 vec4 bank=texture(relief,terrain_uv(pos));
 vec3 fleck=texture(grain,pos/6.).rgb;
 float grit=.48*fleck.r+.52*fleck.g;
 float dust=.15*(fleck.g-.5)+.091*(fleck.b-.5)+.075*(fleck.r-.5);
 surface+=dust*(1.-stones)*smoothstep(.05,.94,m.a);
 float wet=smoothstep(.02,.44,bank.a+.12*(grit-.5));
 vec3 sand=mix(vec3(.49,.44,.33),vec3(.82,.745,.55),wet);
 sand+=dust+.35*(pebbles-vec3(.72,.68,.59));
 surface=mix(sand,surface,max(stones,smoothstep(.31,1.26,bank.a+.52*(grit-.5))));
 surface=foundation(pos,surface,fleck);
 vec4 town=texture(town_art,town_uv(pos));
 float sun=light_at(pos);
 vec3 stone=mix(town.rgb,vec3(dot(town.rgb,vec3(.3,.59,.11))),.11);
 stone=mix(stone*vec3(.81,.87,.94)+vec3(.073,.094,.08),stone*1.035+vec3(.025,.027,.022),sun);
 stone*=lit(vec3(1.),pos,sun)/mix(mix(vec3(.75,.81,.94)*vec3(1.02,.972,.965),vec3(.235,.365,.326),.39),vec3(1.02,.972,.965),sun);
 ALBEDO=time_light(mix(lit(surface,pos,sun)*hillside(bank.gb),stone,town.a))+lamplight(pos);
 float paved=max(stones,town.a);
 float water=climate.y;
 if(water>0.){
  float flatness=1.-smoothstep(.045,.32,length(bank.gb));
  vec2 q=mat2(vec2(.8,.6),vec2(-.6,.8))*pos;
  q+=.60*(vec2(basin_noise(pos*.84),basin_noise(pos*.91+17.))-.5);
  float hollow=.47*basin_noise(q*vec2(.49,.68))+.30*basin_noise(q*1.52)
              +.16*basin_noise(pos*3.71)+.07*basin_noise(q*8.2)+.055*(grit-.5);
  float depth=hollow-.77+.27*sqrt(water);
  float catchment=flatness*mix(.35,1.,paved)*smoothstep(0.,.14,water);
  float damp=catchment*smoothstep(-.11,.035,depth);
  float pool=catchment*smoothstep(.01,.11,depth);
  vec3 sky=mix(vec3(.09,.15,.22),vec3(.57,.69,.77),solar_state.x);
  ALBEDO*=1.-.055*water-.22*damp;
  ALBEDO=mix(ALBEDO,sky,.26*pool);
  ALBEDO+=pool*climate.w*.23;
 }
 EMISSION=ALBEDO*indirect();
}




