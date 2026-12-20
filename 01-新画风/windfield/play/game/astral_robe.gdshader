shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://robe_motion.gdshaderinc"
void vertex(){
 wp=robe_position((MODEL_MATRIX*vec4(VERTEX,1.)).xyz,UV2,UV);
 VERTEX=(inverse(MODEL_MATRIX)*vec4(wp,1.)).xyz;
}
// Distance to a four-point star, nested compass circles and radial ticks.
float star(vec2 p){
 p=abs(p);
 return (max(p.x,p.y)+3.4*min(p.x,p.y)-1.)*.28;
}
float seal(vec2 p){
 float r=length(p);
 float phi=atan(p.y,p.x+.00001);
 float d=min(abs(r-.88)-.018,abs(r-.705)-.013);
 d=min(d,max(abs(r-.80)-.055,abs(sin(16.*phi))*.06-.012));
 d=min(d,abs(star(p))-.018);
 d=min(d,star(p*2.15));
 return min(d,max(abs(r-.55)-.05,abs(cos(4.*phi))*.1-.031));
}
float lozenge(vec2 p){
 return abs(abs(p.x)+abs(p.y)-1.)-.062;
}
void fragment(){
 int id=int(UV2.x+.5);
 float a=UV2.y;
 float u=UV.x;
 float v=UV.y;
 float edge=min(u,1.-u);
 float arc=abs(a-PI);
 float d=10.;
 float metal=0.;
 vec3 plum=vec3(.235,.084,.435);
 vec3 lilac=vec3(.56,.31,.82);
 vec3 ink=vec3(.093,.052,.198);
 vec3 velvet=mix(plum,lilac,.32+.21*cos(a*8.));
 vec3 fabric=velvet;
 if(id==0){
  fabric=mix(ink,plum,.50+.32*sin(a*14.));
  float x=min(u,1.-u);
  float y=v-.82;
  d=min(abs(x-.047)*1.55-.002,abs(v-.962)-.005);
  d=min(d,seal(vec2(x*20.,y*11.))*.065);
  d=min(d,max(abs(x)*1.3-.002,abs(v-.51)-.22));
  d=min(d,star(vec2(x*65.,(v-.255)*17.))*.035);
  metal=max(1.-step(.007,abs(v-.986)),1.-step(.003,abs(x-.056)));
 }else if(id==1){
  float x=edge*1.75;
  float y=1.-v;
  fabric=mix(ink,velvet,smoothstep(.025,.072,x)*smoothstep(.025,.105,y));
  float scallop=.143+.04*cos(TAU*u*10.);
  float tile=fract(u*10.+.5)-.5;
  d=min(abs(y-.044)-.004,abs(x-.034)-.003);
  d=min(d,abs(y-scallop)-.0026);
  d=min(d,star(vec2(tile*6.,(y-.112)*20.))*.047);
  d=min(d,lozenge(vec2(tile*4.7,(y-.109)*15.))*.042);
  float line=.093+.027*cos((v-.49)*7.);
  d=min(d,abs(x-line)-.003);
  d=min(d,abs(x-line-.022)-.0015);
  d=min(d,seal(vec2((x-.202)*10.,(v-.59)*6.8))*.106);
  d=min(d,star(vec2((x-.202)*31.,(v-.332)*11.))*.058);
  d=min(d,max(abs(x-.202)-.0025,abs(v-.415)-.062));
  float back=arc*.295;
  d=min(d,seal(vec2(back*7.2,(v-.52)*5.5))*.125);
  d=min(d,max(abs(back-.022)-.0024,abs(v-.5)-.32));
  metal=max(1.-step(.012,y),1.-step(.012,x));
 }else if(id==2){
  fabric=mix(ink,plum,.55+.33*cos(10.*a));
  d=min(abs(edge-.081)*.8-.003,abs(edge-.056)*.8-.002);
  d=min(d,star(vec2(edge*37.,(v-.555)*6.))*.062);
 }else if(id==3 || id==6){
  float q=fract(u*16.+.5)-.5;
  fabric=id==3?ink:mix(plum,lilac,.32+.18*cos(8.*a));
  metal=1.-step(.043,abs(v-.806));
  d=abs(v-.69)*.14-.002;
  if(id==6){
   d=min(d,star(vec2(q*5.,(v-.50)*6.))*.034);
   d=min(d,abs(v-.48-.16*cos(u*TAU*16.))*.075-.0014);
  }else d=min(d,lozenge(vec2(q*3.,(v-.55)*6.))*.024);
 }else if(id==4){
  fabric=mix(ink,lilac,.34+.21*sin(v*14.));
  metal=1.-step(.032,abs(v-.685));
  d=abs(v-.293)*.16-.002;
 }else if(id==5){
  fabric=ink;
  metal=1.-step(.089,abs(abs(v-.5)-.36));
  d=lozenge(vec2((fract(u*14.)-.5)*2.5,(v-.5)*4.))*.020;
 }else if(id==7){
  fabric=mix(plum,ink,.30+.31*cos(8.*a));
  float x=(fract(u*6.+.5)-.5);
  float y=1.-v;
  metal=1.-step(.014,min(abs(y-.025),abs(y-.511)));
  d=min(abs(y-.073)-.006,abs(y-.46)-.004)*.50;
  d=min(d,abs(y-.20-.045*cos(6.*a))*.38-.002);
  d=min(d,star(vec2(x*5.,(y-.163)*13.))*.052);
  d=min(d,lozenge(vec2(x*3.,(y-.164)*10.))*.039);
 }else{
  metal=step(.69,v);
  fabric=mix(vec3(.21,.07,.51),vec3(.42,.95,1.),1.-v);
  d=star(vec2(sin(a),cos(a))*v*2.4)*.025;
 }
 vec3 n=normalize(NORMAL);
 vec3 light=normalize(mat3(VIEW_MATRIX)*vec3(-.55,.89,.32));
 float lit=.73+.29*dot(n,light)+.11*abs(n.z);
 float rim=pow(1.-abs(n.z),3.);
 float shine=pow(max(0.,dot(n,normalize(light+vec3(0.,0.,1.)))),12.);
 vec3 paint=fabric*lit+vec3(.18,.116,.24)*(rim+.48*shine);
 paint=mix(paint,vec3(.93,.59,.15)*lit+vec3(.5,.44,.23)*shine,metal);
 paint*=.80+.20*light_at(wp.xz)-.14*tree_at(wp.xz);
 float pulse=.5+.5*cos(TIME*2.7+v*7.-a*2.);
 float aa=clamp(fwidth(d)*.58,.0006,.007);
 float core=1.-smoothstep(-aa,aa,d);
 float halo=exp(-max(d,0.)*68.)*(.43+.57*pulse);
 vec3 gold=mix(vec3(1.,.58,.07),vec3(1.,.99,.66),pulse);
 // Local falloff also works in Compatibility without a scene bloom pass.
 ALBEDO=mix(paint+vec3(.68,.305,.024)*halo,gold,core);
 EMISSION=vec3(1.,.54,.06)*(.22*halo+.16*core);
}
