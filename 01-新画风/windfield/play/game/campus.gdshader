shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://study_skin.gdshaderinc"
#include "res://light.gdshaderinc"
uniform int paint_mode=0;
uniform bool luna;
uniform bool white_head=false;
uniform vec3 hip_l;
uniform vec3 hip_r;
uniform vec3 knee_l;
uniform vec3 knee_r;
uniform float body_size=1.65;
varying float part;
varying float angle;
varying vec3 norm;
varying vec2 ground;

void vertex(){
 part=UV2.x;
 angle=UV2.y;
 norm=normalize(mat3(MODEL_MATRIX)*NORMAL);
 if(white_head && abs(part-1.)<.2 && UV.y>1.374){
  vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  float taper=smoothstep(1.374,1.447,UV.y);
  world-=norm*body_size*.012*taper;
  VERTEX=(inverse(MODEL_MATRIX)*vec4(world,1.)).xyz;
 }
 ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 if(abs(part-3.)<.2){
  vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  vec3 root=(hip_l+hip_r)*.5;
  vec3 lateral=normalize(hip_l-hip_r);
  vec3 out_dir=normalize(p-root-vec3(0.,p.y-root.y,0.)+.001*lateral);
  // Follow the swept volume of each thigh and leave the waistband pinned.
  for(int i=0;i<2;i++){
   vec3 h=i==0?hip_l:hip_r;
   vec3 leg=(i==0?knee_l:knee_r)-h;
   float u=clamp(dot(p-h,leg)/max(.00001,dot(leg,leg)),0.,1.);
   vec3 delta=p-h-leg*u;
   float pad=mix(.113,.083,u)*body_size;
   p+=normalize(delta+out_dir*.058)*max(0.,pad-length(delta))*smoothstep(.02,.38,UV.y);
  }
  VERTEX=(inverse(MODEL_MATRIX)*vec4(p,1.)).xyz;
 }
}
float band(float d,float width){
 float aa=max(.0001,.56*fwidth(d));
 return 1.-smoothstep(width-aa,width+aa,abs(d));
}
float rib(float coord){
 return cos(coord*6.2831853)*(1.-smoothstep(.26,1.02,fwidth(coord)));
}
float hash(vec2 v){return fract(52.982*fract(dot(floor(v),vec2(.06711,.00584))));}
void fragment(){
 int id=int(part+.5);
 float x=UV.x,y=UV.y;
 float a=angle;
 vec3 n=normalize(norm);
 float key=dot(n,normalize(vec3(-.43,.81,.57)));
 float light=.60+.41*smoothstep(-.84,.91,key)+.08*abs(NORMAL.z);
 vec3 white=vec3(.99,.948,.876);
 vec3 navy=vec3(.207,.228,.329);
 vec3 denim=vec3(.272,.296,.402);
 vec3 khaki=vec3(.89,.824,.773);
 vec3 leather=vec3(.389,.304,.263);
 vec3 c=luna?vec3(.679,.711,.813):navy;
 vec3 skin=study_tone(NORMAL,luna);
 if(white_head && id==1){
  vec3 throat=mix(vec3(.85,.72,.78),vec3(.954,.826,.919),smoothstep(.0,.87,NORMAL.z));
  skin=mix(skin,throat,smoothstep(1.353,1.436,y));
 }
 float exposed=0.;
 float grain=0.;
 if(id==0){exposed=1.;}
 if(id==1 || id==2){
  float thread=a*(id==1?86.:34.)/TAU+.09*sin(y*45.+a*13.);
  c*=1.+.091*rib(thread)+.022*rib(thread*2.);
  grain=.044;
  if(id==2){
   float stripe=max(band(y-.005,.0045),band(y-.021,.004));
   c=mix(c,white,stripe);
   c*=1.-.14*band(y-.031,.002);
  }else{
   float front=step(0.,cos(a));
   if(luna){
    vec2 q=vec2(abs(x)-.064,1.296-y);
    float cut=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-.016;
    cut=mix(1.344-y,cut,front);
    cut=max(cut,1.347-y-.060*front);
    c=mix(c,white,band(cut,.007));
    c*=1.-.17*band(cut-.009,.0015);
    exposed=1.-smoothstep(-.006,-.004,cut);
    c*=1.-front*.10*band(x,.003);
   }else{
    exposed=smoothstep(1.361,1.365,y+.025*max(0.,cos(a)));
    float placket=front*step(1.231,y)*band(x,.016);
    c*=1.-.15*placket-.23*placket*band(abs(x)-.014,.0015);
    vec2 star=abs(vec2(x-.079,y-1.253));
    float shape=pow(star.x/.014,.55)+pow(star.y/.018,.55);
    c=mix(c,white,front*(1.-smoothstep(.94,1.08,shape)));
   }
  }
 }else if(id==3){
  c=denim;
  grain=.095;
  float d=abs(a);
  float seam=min(abs(d-.59),abs(d-PI));
  c*=1.-.23*band(seam,.023)-.14*band(y-.975,.005);
  float stitch=band(seam-.026,.005)*smoothstep(-.65,-.1,sin(y*314.));
  stitch=max(stitch,band(y-.965,.003)*smoothstep(-.6,0.,sin(a*157.)));
  c=mix(c,white,stitch*.67);
  float depth=smoothstep(.68,.98,y);
  c*=1.-.51*depth*band(d-.79,.073*depth);
  c+=vec3(.25,.215,.18)*band(abs(d-.79)-.076*depth,.005)*smoothstep(.675,.71,y);
  c*=1.-.21*band(y-.12-.084*smoothstep(.59,1.38,d),.004)*step(.6,d)*step(d,1.45);
  c*=1.+.04*rib(x*266.+y*60.);
 }else if(id==4){
  c=khaki;
  grain=.045;
  float crease=abs(abs(a)-PI*.5);
  c*=1.-.072*band(crease,.029)+.038*band(crease-.068,.033);
  c*=1.-.16*band(y-.111,.002)-.12*band(x,.001)*smoothstep(.81,.86,y);
  float pocket=band(abs(x)-.109-(.986-y)*.38,.0014)*smoothstep(.86,.87,y)*step(y,.985);
  float welt=band(y-.897-abs(x)*.08,.004)*band(abs(x)-.082,.041);
  c*=1.-.23*mix(welt,pocket,step(0.,sin(a)));
 }else if(id==5){
  c=leather*(1.-.32*band(abs(y-.5)-.39,.045));
  c+=vec3(.09)*band(abs(y-.5)-.31,.032);
 }else if(id==6 || id==9){
  c=mix(vec3(.61,.48,.413),white,smoothstep(-.45,.36,key));
  c+=vec3(.19)*smoothstep(.66,.94,key);
 }else if(id==7){c=navy;}
 else if(id==8){
  c=mix(vec3(.573,.618,.74),white,max(step(.908,y),step(.479,abs(x-.5))));
 }else if(id==10){c=white*(1.+.045*rib(x*28.));}
 else if(id==11){c=leather*(.77+.18*band(y-.081,.004));}
 else if(id==12){c=vec3(.212,.16,.151);}
 else if(id==13){c=navy*.65;}
 else if(id==14){c=luna?denim:khaki;}
 vec2 weave=vec2(a,y)*vec2(130.,830.);
 if(paint_mode>0){
  c+=grain*(hash(weave)-.5)*(1.-smoothstep(1.,5.,fwidth(y)*830.));
  if(paint_mode==2)light*=.94+.06*smoothstep(.03,.25,key);
 }
 light*=.95+.05*light_at(ground)-.066*tree_at(ground);
 ALBEDO=mix(c*light,skin,exposed);
}
