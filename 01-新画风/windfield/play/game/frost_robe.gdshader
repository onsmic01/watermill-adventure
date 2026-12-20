shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://light.gdshaderinc"
uniform float base_y;
#include "res://drape.gdshaderinc"
uniform float wind;
uniform float wake;
uniform float flow_time;
varying vec3 wp;

// Waist anchors are already skinned. Work in a local orthonormal frame
// and rotate equal-length links. Never add a displacement to a finished hem.
vec3 fall(vec3 waist,float layer,float a,float t){
 vec3 right=normalize(hip_l-hip_r);
 vec3 front=-back_dir;
 vec3 down=normalize(cross(front,right))*-1.;
 vec3 root=(hip_l+hip_r)*.5;
 vec3 p=(waist-root)/body_size;
 float c=cos(a), s=sin(a);
 bool pleat=fract(layer)>.35;
 bool apron=fract(layer)>.1 && !pleat;
 layer=floor(layer);
 float rear=.5-.5*c;
 float fold=sin(a*14.)+.38*sin(a*23.);
 float len=mix(.804+.042*rear,.61+.16*rear,layer)+.008*fold;
 if(apron)len-=.076*(1.-smoothstep(-.38,.66,c))*layer;
 if(pleat)len=.704-.049*abs(c)+.008*fold;
 float link=len/16.;
 vec3 l=(knee_l-hip_l)/body_size;
 vec3 r=(knee_r-hip_r)/body_size;
 vec3 knee=dot(l-r,front)>0.?l:r;
 vec3 foot=((dot(ankle_l-ankle_r,front)<0.?ankle_l:ankle_r)-root)/body_size;
 float stride=clamp(atan(dot(knee,front),max(.015,dot(knee,down))),-.18,1.48);
 float kick=clamp(atan(dot(foot,back_dir),max(.065,dot(foot,down))),-.22,1.43);
 float hand=a<PI?1.:-1.;
 float local_step=dot(hand>0.?l:r,front);
 float pass=smoothstep(-.10,.28,local_step);
 float movement=wake;
 float open=smoothstep(.08,.76,wake);
 float edge=1.-smoothstep(.12,1.65,abs(atan(s,c)));

 float angle=atan(dot(front,vec3(0.,-1.,0.)),max(.05,-down.y));
 float trail=min(.76,max(.53*movement,kick*.69));
 float breeze=sin(a*5.+clock*3.2)+.54*cos(a*9.-clock*2.6);
 float floor_h=((flat_stage?base_y:terrain(waist.xz).r)+.027-root.y)/body_size;
 int count=int(t*16.+.5);
 for(int i=0;i<16;i++){
  if(i>=count)break;
  float v=(float(i)+.5)/16.;
  float lower=smoothstep(.38,.72,v);
  float flare=.104+.065*layer+.034*fold+.035*v+.132*(1.-smoothstep(.09,.27,v));
  float lift=0.;
  if(apron){
   // Part the two front edges at the stride instead of pitching the whole apron up.
   float gravity=clamp(angle,-.35,.53);
   float walk=mix(stride*.80,gravity,lower)*(.62+.38*smoothstep(-.35,.77,c));
   float run=gravity-.115-.21*v+(.29+.42*pass)*(1.-smoothstep(.075,.27,v));
   lift=mix(walk,run,open);
   lift-=open*layer*.025;
  }else if(pleat){
   lift=mix(mix(-.49*trail,.53*stride,smoothstep(-.81,.78,c)),.45*angle-.38-.14*v,open);
   flare+=.03;
  }else{
   lift=mix(-trail,-.39*movement+angle*.54,lower*.68);
   lift*=.48+.52*smoothstep(-.43,.8,-c);
  }
  lift+=.066*wind*v*breeze-.045*wind*v;
  float theta=c*flare+lift;
  float side=s*(flare+.024+(apron?-.028:.054));
  if(pleat){
   float spread=smoothstep(.06,.52,stride+trail);
   side=s*(.067+.062*spread+.024*fold+.158*(1.-smoothstep(.06,.24,v)));
   theta=mix(.058*c+lift,theta,spread);
  }
  if(apron){
   float release=mix(-.13,.81,pass)*smoothstep(.0,.125,v);
   side+=hand*edge*(.052*layer+open*(release*(1.-smoothstep(.04,.36,v))+.048));
   side-=hand*open*edge*.108*lower;
   side+=hand*layer*.065*open*edge;
  }
  vec3 dir=normalize(down*cos(theta)+front*sin(theta)+right*side);
  vec3 target=p+link*dir;
  if(target.y<floor_h){
   float dy=clamp((floor_h-p.y)/link,-1.,1.);
   dir=vec3(0.,dy,0.)+normalize(vec3(dir.x+.00001,0.,dir.z))*sqrt(max(0.,1.-dy*dy));
  }
  p+=link*dir;
 }
 return root+body_size*p;
}
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 if(UV2.x<1.5){
  wp=fall(wp,UV2.x,UV2.y,UV.y);
 }else if(UV2.x>8.5){
  float phase=UV2.y*3.-flow_time*4.2;
  float amp=UV2.x>10.5?.023:.007;
  wp+=body_size*amp*(body_up*sin(phase)+back_dir*.51*cos(phase));
 }
 VERTEX=(inverse(MODEL_MATRIX)*vec4(wp,1.)).xyz;
}
#include "res://brush.gdshaderinc"
float stripe(float v,float center,float width){
 return 1.-cut(abs(v-center),width,width*.18);
}
// Six tapered arms with short brush marks branching off the shaft.
float snow_mark(vec2 p){
 float theta=mod(atan(p.y,p.x+.0001)+PI/6.,PI/3.)-PI/6.;
 vec2 q=length(p)*vec2(cos(theta),abs(sin(theta)));
 float shaft=max(q.y-.12+.091*q.x,q.x-1.);
 float barb=max(abs(q.y-.85*(q.x-.48))-.068+.043*q.y,q.x-.83);
 float center=abs(q.x+.43*q.y-.34)-.048;
 return min(shaft,min(barb,center));
}
void fragment(){
 int id=int(UV2.x+.5);
 float a=UV2.y;
 float u=UV.x;
 float v=UV.y;
 vec2 page=UV*vec2(id==1?2.:1.,1.);
 float tooth=wash(page*246.);
 float drag=wash(page*vec2(112.,21.));
 float wet=wash(page*vec2(28.,9.));
 float flecks=wash(page*vec2(35.,87.));
 float dry=tooth*.003+drag*.005+wet*.008;
 float t=v+dry;
 float x=min(u,1.-u)+dry*.25;
 vec3 ink=vec3(.115,.207,.345);
 vec3 indigo=vec3(.137,.264,.475);
 vec3 den=vec3(.204,.411,.634);
 vec3 blue=vec3(.338,.66,.815);
 vec3 frost=vec3(.631,.855,.915);
 vec3 paper=vec3(.962,.986,.972);
 vec3 c=den;
 float line=0.;
 float seam=0.;
 if(id>=9){
  float phase=a*3.-flow_time*4.2;
  float arc=sin(phase+1.7*cos(a*2.+flow_time*1.3)+v*2.);
  float glint=cos(v*TAU-1.4+.63*arc);
  c=mix(vec3(.045,.51,.72),vec3(.18,.816,.91),cut(glint,-.29,.12));
  c=mix(c,vec3(.69,.982,.97),cut(glint+.25*arc,.59,.06));
  c=mix(c,vec3(1.),cut(glint+.48*arc,1.10,.04));
  if(id==11)c=mix(vec3(.19,.745,.88),vec3(.93,1.,1.),cut(.96-v+.18*arc,.59,.06));
  ALBEDO=c;
  EMISSION=c*(.09+.18*max(arc,0.));
 }else{
  vec3 n=normalize(NORMAL);
  vec3 light=normalize(mat3(VIEW_MATRIX)*vec3(-.58,.88,.41));
  float key=dot(n,light);
  float strokes=.52*wash(page*vec2(68.,5.))+.28*drag+.2*wet;
  float sweep=sin(6.*a+.63*v+.54*sin(a*3.))+.4*sin(13.*a-1.7*v)+strokes;
  float lit=cut(key+.27*sweep,.22,.064);
  float gleam=cut(.58*key+.46*sweep+.26*strokes,.74,.044);
  if(id==1){
   // One blue wash, broad broken folds and an icy hem.
   c=mix(indigo,den,lit);
   c=mix(c,blue,gleam*.43);
   float border=t+.023*sin(6.*a+.5)+.018*sin(13.*a)+.029*strokes;
   c=mix(c,mix(den,blue,.65+.27*lit),cut(border,.824,.009));
   c=mix(c,frost,cut(border,.958,.009));
   c=mix(c,paper,cut(t,.982,.006));
   float trim=1.-cut(x,.022+.006*strokes,.002);
   c=mix(c,mix(frost,paper,lit),trim);
   vec2 stamp=vec2((u-.5)*7.3,(v-.55)*4.81);
   stamp+=vec2(drag,wet)*.034+vec2(dry);
   float d=snow_mark(stamp);
   c=mix(c,vec3(.41,.857,.954),1.-cut(d,.026,.015));
   c=mix(c,vec3(.81,.977,1.),(1.-cut(d,-.028,.014))*(.72+.31*drag));
   line=.48*(1.-cut(x,.003,.001));
  }else if(id==0){
   c=mix(vec3(.633,.777,.87),paper,cut(.36*key+.43*sweep,-.23,.078));
   c=mix(c,frost,.47*(1.-smoothstep(.09,.81,t)));
   c=mix(c,paper,.76*cut(t,.913+.015*sweep,.01));
   line=.55*cut(t,.989,.005);
  }else if(id==2){
   c=mix(den,blue,.68*lit);
   c=mix(c,paper,1.-cut(x,.086,.005));
  }else if(id==3 || id==6 || id==4){
   c=mix(frost,paper,lit);
   if(id==3)c=mix(den,blue,lit);
   if(id==6)c=mix(c,blue,.48*cut(t+.033*sweep,.53,.01));
   c=mix(c,paper,cut(t,.738+.03*sweep,.01));
   line=.45*stripe(t,.834,.014);
  }else if(id==7){
   c=mix(den,blue,.71*lit+.18*gleam);
   c=mix(c,indigo,.6*cut(t,.61+.033*sweep,.02));
   c=mix(c,frost,cut(t+.025*sweep,.74,.01));
   c=mix(c,paper,cut(t,.855+.017*sweep,.013));
   line=.58*cut(t,.981,.004);
  }else if(id==5){
   c=mix(indigo,den,lit);
   c=mix(c,frost,stripe(t,.31,.034));
  }else{
   c=mix(blue,paper,step(.53,cos(a-1.6)));
   c=mix(c,frost,cut(t,.65,.008));
   line=cut(t,.90,.018);
  }
  c+=.069*strokes+.033*tooth+.044*flecks;
  c=mix(c,ink,max(line,.28*(1.-cut(abs(n.z),.123,.051))));
  ALBEDO=c*(.965+.035*light_at(wp.xz)-.061*tree_at(wp.xz));
 }
}
