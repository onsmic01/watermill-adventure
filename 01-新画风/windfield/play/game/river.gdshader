shader_type spatial;
render_mode ambient_light_disabled,specular_disabled,cull_disabled;
#include "res://light.gdshaderinc"
varying vec3 world;
varying vec2 body;
uniform bool has_water_layer=false;
uniform sampler2D painted_water:filter_nearest,repeat_disable;
uniform float current;
uniform vec4 rings[8];
uniform vec4 currents[8];
uniform vec2 velocity;
uniform sampler2D gravel:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;

void vertex(){
 world=VERTEX;
 body=UV2;
}

void fragment(){
 vec2 p=world.xz;
 bool painted=body.x>.5;
 bool lake=painted?body.y>.5:p.x>120.;
 vec4 layer=has_water_layer?textureLod(painted_water,terrain_uv(p),0.):vec4(0.);
 float t=current*(painted?.65:(lake?.32:1.));
 vec4 bed=texture(relief,terrain_uv(p));
 float depth=max(0.,world.y-bed.x);
 float sun=light_at(p);
 float rapid=smoothstep(.22,.82,abs(dFdy(world.y))/max(.00001,abs(dFdy(world.z))));
 if((lake || painted) && bed.a>0.) discard;
 if(abs(layer.r-body.x)>.5) discard;
 // Transport in river coordinates so foam turns with each bend.
 vec2 stream=UV-vec2(0.,t*1.14);
 if(painted && !lake) stream=p-layer.gb*t*1.14;
 float broad=texture(grain,stream*vec2(.064,.041)).r;
 float curl=texture(grain,stream*vec2(.15,.075)+broad*.016).r;
 vec2 refraction=vec2(broad-.5,curl-.5);
 vec3 ripple=texture(grain,vec2(p.x*.051,p.y*.245-t*.067)+refraction*.022).rgb;
 float broken=texture(grain,vec2(p.x*.083,p.y*.48+t*.084)).r;
 float shoal=1.-smoothstep(.055,.56,depth+.092*(curl-.5));
 float edge=-bed.a+.19*(curl-.5);
 vec3 deep=mix(vec3(.108,.345,.386),vec3(.219,.542,.583),sun);
 vec3 pale=mix(vec3(.312,.555,.498),vec3(.47,.733,.645),sun);
 vec3 color=mix(deep,pale,shoal);
 if(lake || painted) color=mix(color,mix(vec3(.085,.33,.36),vec3(.31,.74,.58),smoothstep(-9.,0.,bed.a))*(.78+.26*sun),painted?.42:.56);
 // The same paving remains visible under the ford, distorted by the current.
 vec3 floor_color=texture(gravel,(p+refraction*.078)/8.).rgb;
 float shallow=1.-smoothstep(.055,.29,depth);
 float road=texture(meadow,p/192.+.5).a;
 vec3 bottom=floor_color*vec3(.81,.99,.93)*(.76+.24*sun);
 color=mix(color,bottom,shallow*(.35+.34*road));
 color+=.088*(ripple.r-.5)+.034*(ripple.g-.5)+.094*(broad-.5)+.08*(curl-.5);
 float streak=texture(grain,stream*vec2(.39,.073)+refraction*.016).r;
 float foam=smoothstep(.58,.89,streak)*smoothstep(.36,.75,curl);
 float lip=1.-smoothstep(.005,.10,abs(edge-.105));
 float lace=1.-smoothstep(.015,.076,abs(edge-.39+.09*sin(3.*t+p.y)));
 float shore=(lip*.87+lace*.39)*smoothstep(.24,.68,ripple.g*.36+curl*.64);
 float spark=smoothstep(.726,.93,.72*ripple.r+.28*broken);
 float reflection=smoothstep(.55,.75,ripple.r)*smoothstep(.55,.85,broken);
 color=mix(color,vec3(.71,.858,.805),rapid*(.06+.16*streak+.2*curl));
 float crest=shore+foam*(.07+.78*rapid)+spark*(.41+.5*sun)+reflection*.28;
 if(!painted && !lake && p.y< -192.){
  float plunge=1.-smoothstep(.12,1.7+.55*curl,abs(p.y+324.1));
  crest+=plunge*(.31+.48*broken+.31*foam)+rapid*(.12+.22*streak);
 }
 vec2 r=p-feet;
 float wake=length(r*vec2(1.,.86));
 float motion=smoothstep(.1,4.9,length(velocity));
 vec2 dir=velocity/max(.001,length(velocity));
 vec2 side=vec2(-dir.y,dir.x);
 float behind=-dot(r,dir);
 float across=abs(dot(r,side));
 float froth=texture(grain,p*.63+refraction*.15-vec2(.0,t*.32)).r;
 float V=across-.22-.38*behind+.18*(curl-.5)+.055*sin(9.*behind-t*7.);
 float bow=(1.-smoothstep(.01,.16,abs(V)))*smoothstep(-.51,.09,behind)*(1.-smoothstep(.16,2.45,behind));
 float boil=(1.-smoothstep(.13,.55,across))*smoothstep(-.35,.05,behind)*(1.-smoothstep(.1,1.94,behind));
 crest+=motion*(bow*(.25+.8*froth)+boil*smoothstep(.46,.74,froth)*.74);
 float churn=0.;
 vec2 shift=vec2(0.);
 for(int i=0;i<8;i++){
  float age=current-rings[i].z;
  if(age>1.85)continue;
  vec2 a=currents[i].xy;
  vec2 drift=currents[i].zw;
  vec2 d=p-rings[i].xy-drift*age*(.48+.22*age);
  float reach=length(d);
  if(reach>2.8)continue;
  float along=dot(d,a);
  vec2 radial=d/max(.001,reach);
  float lobe=dot(radial,a);
  float fade=rings[i].w*(1.-smoothstep(.04,1.82,age));
  float radius=reach-.20*along+.12*(ripple.r-.5)+.076*(froth-.5)+.12*age*(curl-.5);
  float wave=radius-.15-age*(2.1-.52*age);
  float spray=smoothstep(.26,.69,.47*froth+.33*curl+.2*broken);
  float fan=smoothstep(-.64,.23,lobe+.5*spray);
  float lipwave=exp(-wave*wave*105.)*(.17+.83*fan)*spray;
  float hollow=exp(-pow(abs(wave+.135),2.)*68.)*(.26+.74*fan)*(.43+.57*spray);
  // Torn foam trails behind the foot, stretched along the channel.
  float tail=dot(d,a);
  float swash=abs(dot(d,vec2(-a.y,a.x))+.14*sin(6.*tail+age*5.)+.16*(curl-.5));
  float ribbon=(1.-smoothstep(.04,.36+age*.2,swash))*smoothstep(-1.25,-.35,tail)*(1.-smoothstep(-.1,.32,tail));
  float bubbles=smoothstep(.53,.73,texture(grain,(p-.59*age*drift)*.92+.08*refraction).g);
  crest+=ribbon*bubbles*fade*.76;
  churn+=ribbon*fade*.29;
  float eddy=(1.-smoothstep(.02,.53+age*.45,reach))*fade;
  float fizz=smoothstep(.39,.76,.68*froth+.32*broken);
  churn+=eddy*(.32+.79*fizz);
  crest+=fade*(lipwave*1.12+.44*hollow*spray*(1.-fan))+eddy*fizz*.68;
  color*=1.-fade*.18*hollow;
  shift+=radial*(lipwave-hollow*.62)*fade+.85*eddy*refraction;
 }
 color=mix(color,vec3(.41,.78,.77),min(.57,churn*.58));
 color+=.13*shift.x+.11*shift.y;
 color+=shallow*.56*(texture(gravel,(p+refraction*.078+.23*shift)/8.).rgb-floor_color);
 color*=1.-.23*(1.-smoothstep(.0,.84,wake));
 crest*=1.-climate.x*.43;
 color+=climate.z*.045*(ripple.g-.5);
 ALBEDO=time_light(mix(color,vec3(.92,.99,.95),clamp(crest,0.,1.)));
 EMISSION=ALBEDO*indirect();
}

