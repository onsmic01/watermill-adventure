shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://light.gdshaderinc"
varying vec3 world;
uniform float current;
uniform vec4 rings[4];
uniform sampler2D gravel:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;

void vertex(){
 world=VERTEX;
}

void fragment(){
 vec2 p=world.xz;
 float t=current;
 vec4 bed=texture(relief,terrain_uv(p));
 float depth=max(0.,world.y-bed.x);
 float sun=light_at(p);
 float rapid=smoothstep(.22,.82,abs(dFdy(world.y))/max(.00001,abs(dFdy(world.z))));
 // Transport in river coordinates so foam turns with each bend.
 vec2 stream=UV-vec2(0.,t*1.14);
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
 // The same paving remains visible under the ford, distorted by the current.
 vec3 floor_color=texture(gravel,(p+refraction*.078)/8.).rgb;
 float shallow=1.-smoothstep(.055,.29,depth);
 float road=texture(meadow,p/96.+.5).a;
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
 vec2 r=p-feet;
 float wake=length(r*vec2(1.,.86));
 for(int i=0;i<4;i++){
  float age=t-rings[i].z;
  if(age>1.25) continue;
  vec2 offset=p-rings[i].xy-vec2(0.,age*.33);
  float radius=length(offset*vec2(1.,.89))+.047*(ripple.r-.5);
  float crest_distance=abs(radius-(.13+age*.94));
  crest+=(1.-smoothstep(.01,.065,crest_distance))*(1.-smoothstep(.17,1.25,age))*.85;
 }
 color*=1.-.23*(1.-smoothstep(.0,.84,wake));
 ALBEDO=mix(color,vec3(.92,.99,.95),clamp(crest,0.,1.));
}
