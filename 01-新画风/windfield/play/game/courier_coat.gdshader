shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://light.gdshaderinc"
uniform float base_y;
#include "res://drape.gdshaderinc"
uniform bool arcane=false;
uniform bool dawn=false;
uniform bool mage=false;
uniform float wind;
uniform float wake;
uniform float flow_time;
varying vec3 wp;
varying float panel;
varying float inside;

// Waist anchors are already skinned. Work in a local orthonormal frame
// and rotate equal-length links. Never add a displacement to a finished hem.
vec3 fall(vec3 waist,float layer,float a,float t){
 vec3 right=normalize(hip_l-hip_r);
 vec3 front=-back_dir;
 vec3 down=normalize(cross(front,right))*-1.;
 vec3 root=(hip_l+hip_r)*.5;
 vec3 p=(waist-root)/body_size;
 float c=cos(a), s=sin(a);
 bool apron=layer<.5;
 float rear=.5-.5*c;
 float fold=sin(a*11.)+.42*sin(a*19.);
 float len=.486+.147*rear+.009*fold;
 if(apron)len+=.049*smoothstep(.72,1.6,abs(atan(s,c)));
 if(!apron)len+=.121*pow(max(0.,-c),6.);
 if(arcane){
  float point=pow(abs(c),5.);
  len=(mage?.43+.30*rear:.29+.125*rear)+(apron?.126:.17)*point+.009*fold;
  if(dawn)len=(mage?.605:.406)+.112*rear+.064*cos(6.*a)+.064*point;
 }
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
 vec3 tangent=down;
 for(int i=0;i<16;i++){
  if(i>=count)break;
  float v=(float(i)+.5)/16.;
  float lower=smoothstep(.38,.72,v);
  float flare=.198+.043*layer+.034*fold+.035*v+.132*(1.-smoothstep(.09,.27,v));
  float lift=0.;
  if(apron){
   // Part the two front edges at the stride instead of pitching the whole apron up.
   float gravity=clamp(angle,-.35,.53);
   float walk=mix(stride*.80,gravity,lower)*(.62+.38*smoothstep(-.35,.77,c));
   float run=gravity-.115-.21*v+(.29+.42*pass)*(1.-smoothstep(.075,.27,v));
   lift=mix(walk,run,open);
   if(arcane){
    float bend=smoothstep(.04,.42,stride)*(1.-open);
    lift+=bend*(.14+.27*lower)*smoothstep(-.26,.68,c);
    flare+=.083*bend;
   }
   lift-=open*.24*smoothstep(.6,1.62,abs(atan(s,c)));
  }else{
   lift=mix(-trail,-.39*movement+angle*.54,lower*.68);
   lift*=.48+.52*smoothstep(-.43,.8,-c);
  }
  lift+=.066*wind*v*breeze-.045*wind*v;
  float theta=c*flare+lift;
  float side=s*(flare+.024+(apron?-.028:.054));
  if(!apron)side+=hand*.32*smoothstep(.45,1.,v)*pow(max(-c,0.),5.);
  if(apron){
   float release=mix(-.13,.81,pass)*smoothstep(.0,.125,v);
   side+=hand*edge*(.27*smoothstep(.37,.72,v)+open*(release*(1.-smoothstep(.04,.36,v))+.048));
   side-=hand*open*edge*.108*lower;
   side+=hand*.061*open*edge;
  }
  vec3 dir=normalize(down*cos(theta)+front*sin(theta)+right*side);
  vec3 target=p+link*dir;
  if(target.y<floor_h){
   float dy=clamp((floor_h-p.y)/link,-1.,1.);
   dir=vec3(0.,dy,0.)+normalize(vec3(dir.x+.00001,0.,dir.z))*sqrt(max(0.,1.-dy*dy));
  }
  p+=link*dir;
  tangent=dir;
 }
 // The two surfaces use the very same link chain. Maintain a perpendicular
 // gap even when the tail lifts nearly horizontal.
 if(arcane && apron){
  // Reserve space for both thighs when the knees flex in a guard or cast.
  for(int j=0;j<2;j++){
   vec3 axis=j==0?l:r;
   vec3 hip=((j==0?hip_l:hip_r)-root)/body_size;
   float f=clamp(dot(p-hip,axis)/max(.0001,dot(axis,axis)),0.,1.);
   vec3 delta=p-hip-axis*f;
   float gap=mix(.126,.113,f)-length(delta);
   if(gap>0.)p+=normalize(delta+front*.027)*gap*smoothstep(.01,.21,t);
   if(!mage){
    vec3 offset=p-hip;
    float along=clamp(dot(offset,down)/max(.06,dot(axis,down)),0.,1.);
    vec3 thigh=axis*along;
    float across=abs(dot(offset-thigh,right));
    float push=dot(thigh-offset,front)+.142;
    p+=front*max(0.,push)*(1.-smoothstep(.094,.205,across))*smoothstep(.02,.45,t)*smoothstep(-.14,.28,c);
   }
  }
  if(!mage){
   vec3 dir=normalize(right*s+front*c);
   float reach=max(dot(p,dir),.0);
   for(int j=0;j<2;j++){
    vec3 axis=j==0?l:r;
    vec3 hip=((j==0?hip_l:hip_r)-root)/body_size;
    vec3 q=hip+axis*clamp(dot(p-hip,down)/max(.05,dot(axis,down)),0.,1.);
    reach=max(reach,dot(q,dir)+.137);
   }
   p+=dir*max(.0,reach-dot(p,dir))*smoothstep(.0,.47,t)*smoothstep(.02,.28,stride);
  }
 }
 vec3 radial=right*s+front*c;
 vec3 outward=radial-tangent*dot(radial,tangent);
 p-=inside*.007*outward/max(.0001,length(outward));
 return root+body_size*p;
}
uniform vec3 chest_up;
uniform vec3 chest_left;
uniform vec3 collar;
uniform vec3 shoulder_l;
uniform vec3 shoulder_r;
uniform vec3 elbow_l;
uniform vec3 elbow_r;
uniform vec3 gather_l;
uniform vec3 gather_r;
uniform vec3 wrist_l;
uniform vec3 wrist_r;
uniform vec3 nock;
uniform vec3 shaft;
uniform float draw_weight=0.;
uniform float grip_weight=0.;
uniform vec3 palm_l;
uniform vec3 palm_r;

// Hinge each panel at the collar. Both faces and the lower facing use the
// same rotation, derived from the arm in the chest frame, never world pitch.
vec3 lift_cape(vec3 p,float a,float t,inout vec3 n){
 bool left=a>0.;
 vec3 shoulder=left?shoulder_l:shoulder_r;
 vec3 elbow=left?elbow_l:elbow_r;
 vec3 arm=normalize(elbow-shoulder);
 vec3 up=chest_up;
 vec3 lateral=left?chest_left:-chest_left;
 vec3 front=cross(chest_left,up);
 vec3 radial=chest_left*sin(a)+front*cos(a);
 float height=dot(arm,up);
 // Only lift the part above the sleeve's footprint. Keep the back corner
 // hanging when the arm reaches forward, and vice versa.
 vec3 delta=(p-shoulder)/body_size;
 vec3 reach=(elbow-shoulder)/body_size;
 reach-=up*dot(reach,up);
 vec3 planar=delta-up*dot(delta,up);
 float along=clamp(dot(planar,reach)/max(.0001,dot(reach,reach)),0.,1.);
 float dist=length(planar-reach*along);
 float contact=1.-smoothstep(.038,.198,dist);
 float raise=smoothstep(-.86,.025,height);
 float high=smoothstep(.04,.78,height);
 float free=smoothstep(0.,.46,t);
 float sector=smoothstep(.03,.65,abs(sin(a)));
 float angle=raise*(.69+.38*high)*sector*(.13+.87*contact)*smoothstep(.0,.72,t);
 vec3 hinge=collar+.068*body_size*radial;
 vec3 axis=normalize(cross(radial,up));
 float c=cos(angle),s=sin(angle);
 vec3 v=p-hinge;
 v=v*c+cross(axis,v)*s+axis*dot(axis,v)*(1.-c);
 n=n*c+cross(axis,n)*s+axis*dot(axis,n)*(1.-c);
 vec3 q=hinge+v;
 q+=up*body_size*raise*(.025+.027*high)*free*contact;
 // Slide the fabric over the top of the upper arm rather than allowing
 // the collision normal to flip when the elbow crosses shoulder height.
 vec3 outward=normalize(up-arm*clamp(height,0.,.91)-.065*high*lateral);
 vec3 rel=(q-shoulder)/body_size;
 vec3 diff=rel-arm*clamp(dot(rel,arm),0.,length(elbow-shoulder)/body_size);
 float depth=dot(diff,outward);
 float width=length(diff-outward*depth);
 // Rounded sleeve cross section, with extra clearance for the lining.
 float pad=sqrt(max(.0,.0121-width*width*.78));
 float wrap=smoothstep(.0,.24,t)*raise*(1.-smoothstep(.089,.132,width));
 q+=outward*body_size*wrap*clamp(pad-depth,0.,.205);
 // Keep the free edge off the bent forearm. Use the same outward side
 // throughout a bend so that the hem cannot snap through the elbow.
 vec3 fore=((left?wrist_l:wrist_r)-elbow)/body_size;
 vec3 offset=(q-elbow)/body_size;
 float u=clamp(dot(offset,fore)/max(.0001,dot(fore,fore)),0.,1.);
 vec3 gap=offset-u*fore;
 float d=length(gap);
 float cuff=mix(.095,.133,smoothstep(.05,.66,u));
 // When the wrist folds across the chest, gather the hem towards the
 // shoulder instead of pushing vertices through opposite sides of a cuff.
 vec3 retreat=normalize(shoulder-elbow+up*body_size*.065);
 float fold=smoothstep(-.35,.2,-dot(arm,normalize(fore)));
 float gather=fold*smoothstep(.0,.42,u);
 vec3 push=normalize(gap+outward*.023+up*.004);
 vec3 away=mix(push,retreat,gather);
 q+=body_size*away*max(0.,cuff+.028*gather-d)*smoothstep(.19,.75,t);
 // A two-handed grip can bring the other sleeve across the front seam.
 vec3 other=left?elbow_r:elbow_l;
 vec3 span=((left?wrist_r:wrist_l)-other)/body_size;
 vec3 across=(q-other)/body_size;
 float along_other=clamp(dot(across,span)/max(.0001,dot(span,span)),0.,1.);
 vec3 separation=across-span*along_other;
 float clearance=mix(.093,.14,smoothstep(.0,.55,along_other));
 float tuck=max(0.,clearance-length(separation))*smoothstep(.06,.6,t);
 q+=body_size*normalize(separation-front*.037+up*.012)*tuck;
 // Fold the free edge down towards the chest as the shaft passes over it.
 if(draw_weight>0.){
  vec3 rel_arrow=q-nock;
  float along_arrow=clamp(dot(rel_arrow,shaft)/max(dot(shaft,shaft),.0001),0.,.96);
  vec3 offset_arrow=(rel_arrow-shaft*along_arrow)/body_size;
  vec3 tuck_dir=normalize(-up-1.55*front);
  float depth_arrow=dot(offset_arrow,tuck_dir);
  float width_arrow=length(offset_arrow-depth_arrow*tuck_dir);
  float nearby=(1.-smoothstep(.055,.166,width_arrow))*smoothstep(-.19,-.035,depth_arrow);
  q+=body_size*tuck_dir*draw_weight*nearby*smoothstep(.07,.6,t)*clamp(.06-depth_arrow,0.,.044);
 }
 // Generate four parallel surfaces from the SAME displaced mid-surface.
 vec3 face=normalize(up*.85+radial*.8);
 face=face*c+cross(axis,face)*s;
 vec3 tangent=normalize(radial*.85-up*.8);
 tangent=tangent*c+cross(axis,tangent)*s;
 bool lining=panel>4.;
 float inset=lining?.014+.006*inside:.008*inside;
 return q+body_size*((lining?.019*t*t*t:0.)*tangent-inset*face);
}
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 inside=step(19.5,UV2.x);
 panel=UV2.x-20.*inside;
 if(panel<1.5){
  wp=fall(wp,panel,UV2.y,UV.y);
 }else if(abs(panel-3.)<.25 || abs(panel-6.)<.25){
  vec3 n=normalize(mat3(MODEL_MATRIX)*NORMAL);
  wp=lift_cape(wp,UV2.y,UV.y,n);
  NORMAL=normalize(inverse(mat3(MODEL_MATRIX))*n);
 }else if(abs(panel-7.)<.25){
  // Gather the sleeve above the wrist, translating the folded cuff as one piece.
  wp+=(panel>7.?gather_l:gather_r)*smoothstep(.52,.785,UV.y);
  vec3 wrist=panel>7.?wrist_l:wrist_r;
  vec3 elbow=panel>7.?elbow_l:elbow_r;
  vec3 axis=normalize(wrist-elbow);
  vec3 radial=wp-wrist;
  radial-=axis*dot(radial,axis);
  wp-=radial*.13*grip_weight*smoothstep(.5,.78,UV.y);
  if(grip_weight>0.){
   vec3 palm=panel>7.?palm_l:palm_r;
   vec3 to_hand=(palm-wp)/body_size;
   float overlap=max(0.,(mage?.064:.074)-length(to_hand));
   wp-=axis*overlap*body_size*grip_weight*smoothstep(.56,.80,UV.y);
  }
 }else if(abs(panel-9.)<.25){
  float t=UV.y;
  float flutter=sin(clock*4.7-t*4.+UV2.y*1.5);
  vec3 front=cross(chest_left,chest_up);
  vec3 arm=normalize(elbow_l-shoulder_l);
  float lift=smoothstep(-.85,-.22,dot(arm,chest_up));
  // Let both scarf ends fall in front of the rising left panel.
  float reach=clamp(dot(front,arm),0.,1.);
  vec3 knot=collar+body_size*(chest_left*.076+front*.146-chest_up*.043);
  vec3 rel=wp-knot;
  float turn=lift*(.78+.26*reach-.29*UV2.y);
  vec3 side=chest_left*cos(turn)+front*sin(turn);
  vec3 perp=front*cos(turn)-chest_left*sin(turn);
  float bend=lift*(.97+.24*reach-.12*UV2.y);
  vec3 along=side*cos(bend)-chest_up*sin(bend);
  vec3 vertical=side*sin(bend)+chest_up*cos(bend);
  wp=knot+along*dot(rel,chest_left)+vertical*dot(rel,chest_up)+perp*dot(rel,front);
  wp+=body_size*t*t*(body_up*(.025*flutter+.06*wake)+back_dir*(.14*wake+.045*wind))*(1.-.84*lift);
 }
 VERTEX=(inverse(MODEL_MATRIX)*vec4(wp,1.)).xyz;
}
#include "res://brush.gdshaderinc"
uniform sampler2D stitch_map:filter_linear_mipmap_anisotropic,repeat_disable;
uniform int paint_mode=0;
void fragment(){
 int id=int(panel+.5);
 float u=UV.x,t=UV.y,a=UV2.y;
 float x=min(u,1.-u);
 vec2 paper=UV*vec2(1.3,1.);
 float g=wash(paper*275.);
 float grain=wash(paper*vec2(88.,15.));
 float brush=wash(paper*vec2(24.,6.))+.45*grain;
 float line=0.;
 float yarn=0.;
 vec3 flax=vec3(.927,.831,.653);
 vec3 pine=vec3(.199,.304,.300);
 vec3 navy=vec3(.152,.218,.287);
 vec3 hide=vec3(.324,.203,.149);
 vec3 copper=vec3(.92,.638,.318);
 vec3 orange=vec3(.823,.368,.188);
 if(paint_mode>0){
  pine=vec3(.162,.415,.374);
  navy=vec3(.147,.225,.323);
  orange=vec3(.876,.36,.139);
  flax=vec3(.996,.847,.605);
  hide=vec3(.428,.209,.131);
  copper=vec3(.985,.705,.317);
 }
 if(paint_mode==2){
  pine=vec3(.134,.379,.349);
  navy=vec3(.156,.225,.281);
  orange=vec3(.845,.283,.128);
  flax=vec3(.966,.795,.537);
  hide=vec3(.414,.198,.117);
  copper=vec3(.999,.642,.225);
 }
 if(arcane){
  pine=mage?vec3(.275,.185,.46):vec3(.106,.195,.335);
  navy=mage?vec3(.143,.111,.273):vec3(.47,.575,.674);
  orange=mage?vec3(.637,.476,.819):vec3(.666,.103,.151);
  copper=vec3(1.,.724,.309);
  flax=vec3(1.,.921,.751);
  hide=vec3(.179,.114,.167);
  if(dawn){
   pine=vec3(.861,.84,.751);
   navy=mage?vec3(.102,.402,.415):vec3(.278,.37,.497);
   orange=mage?vec3(.179,.578,.549):vec3(.19,.247,.408);
   flax=vec3(.993,.859,.583);
   copper=vec3(.884,.523,.177);
  }
 }
 vec3 c=pine;
 float edge=1.;
 float fold=0.;
 if(id<2){
  float side=abs(atan(sin(a),cos(a)));
  float gate=id==0?side/1.68:(PI-side)/1.95;
  fold=.58*sin(a*11.+t*.48)+.28*sin(a*19.+.3*t)+brush*.25;
  if(id==0){
   c=mix(flax,pine,cut(gate,.078-.062*t,.004));
   line=1.-cut(abs(gate-(.08-.062*t)),.004,.0015);
  }
  // Wrap the two different embroidery panels towards the left and right seams.
  if((id==0 && a<PI)||(id==1 && a>PI)){
   vec2 q=vec2((gate-.01)/(id==0?.78:.70),(t-.09)/.919);
   float tile=id==0?0.:1.;
   float motif=texture(stitch_map,vec2((clamp(q.x,.001,.999)+tile)*.5,q.y)).r;
   yarn=motif*step(.0,q.x)*step(.0,q.y);
  }

  if(arcane){
   float v=abs(gate-.46);
   float hem=t+.16*v;
   c=mix(id==0?pine:navy,mage?navy:orange,step(.82,hem));
   if(!mage && id==1)c=pine;
   if(gate<.13)c=mage?flax:orange;
   float rim=min(abs(gate-.135),min(abs(hem-.816),abs(t-.948)));
   yarn=1.-cut(rim,.011,.005);
   vec2 q=vec2((gate-.46)*.68,t-.565);
   float kite=abs(q.x)+abs(q.y)*.57;
   float sigil=mage?abs(length(q)-.126):abs(kite-.121);
   float ray=min(abs(q.x)+.12*abs(q.y),abs(q.y)+.18*abs(q.x));
   if(dawn){
    sigil=abs(length(q)-.129);
    kite=abs(q.x)*.65+abs(q.y);
    c=mix(c,navy,1.-cut(length(q),.133,.003));
   }
   yarn=max(yarn,1.-cut(min(sigil,abs(kite-.084)),.006,.003));
   yarn=max(yarn,1.-cut(ray,.023,.004));
   if(kite<.044)c=mage?vec3(.19,.93,.98):orange;
   float bead=abs(fract(gate*9.)-.5)*.051+abs(t-.9);
   yarn=max(yarn,1.-cut(bead,.014,.004));
  }
  if(inside>.5){
   c=vec3(.787,.743,.586);
   yarn=0.;
   line=0.;
  }
  edge=min(t>.1?1.-t:1.,gate);
 }else if(id==2){
  c=pine;
  fold=.31*cos(a*8.);
 }else if(id==16){
  c=flax;
  edge=x;
  fold=.25*sin(u*PI);
  line=.58*(1.-cut(abs(x-.062),.012,.009));
 }else if(id==3 || id==6){
  c=id==3?navy:flax*.92;
  edge=min(x*3.,1.-t);
  fold=sin(a*7.)*.62+.27*cos(a*12.);
 }else if(id==7){
  c=t>.796?flax:pine;
  fold=.58*sin(a*8.+t*2.)+.33*cos(40.*t);
  line=1.-cut(abs(t-.799),.008,.003);
  edge=abs(t-.943);
 }else if(id==4 || id==9){
  c=orange;
  fold=id==4?.83*sin(19.*t+2.*sin(a)):.55*sin(u*6.+t*4.);
  edge=id==9?x:1.;
 }else if(id==15){
  c=navy;
  edge=abs(t-.5);
 }else if(id==5){
  c=hide;
  edge=min(abs(t-.19),abs(t-.76));
 }else if(id==12 || id==14){
  c=id==12?hide:vec3(.461,.303,.20);
  edge=min(x,min(t,1.-t));
 }else if(id==13){
  c=flax*(.94+.08*cos(15.*u));
  line=.5*(1.-cut(abs(sin(11.*t+u*7.)),.086,.06));
 }else{
  c=id==10?flax:copper;
 }
 if(arcane){
  if(id==3 || id==6){
   float scallop=t+.105*abs(sin(a*5.));
   if(id==6)c=mage?flax:orange;
   else if(!mage)c=mix(navy,vec3(.245,.31,.425),step(.56,scallop));
   yarn=1.-cut(min(abs(scallop-.78),abs(t-.94)),.021,.005);
   float jewel=abs(fract(a*3.18)-.5)*.37+abs(t-.56);
   yarn=max(yarn,1.-cut(abs(jewel-.115),.015,.007));
   if(jewel<.07)c=mage?vec3(.19,.85,.92):orange;
  }else if(id==7){
   if(!mage && t>.5)c=navy;
   if(t>.55)c=mage?navy:vec3(.36,.46,.58);
   if(!mage)c*=.81+.19*cos(a*6.);
   yarn=1.-cut(min(abs(t-.57),abs(t-.89)),.015,.005);
  }else if(id==17){
   c=mage?vec3(.08,.86,.97):vec3(.95,.106,.12);
  }else if(id==18){
   c=mix(navy,vec3(.21,.28,.42),step(.55,t));
   yarn=1.-cut(min(abs(t-.57),abs(t-.9)),.026,.006);
  }
 }
 if(inside>.002 && inside<.998){
  // Cross section of the folded binding, drawn only on sidewall triangles.
  c=id==9?orange*.73:mix(hide,flax,.38+.45*sin(PI*inside));
  yarn=0.;
  line=0.;
  edge=1.;
  fold=0.;
 }else if(inside>.5 && id>=2){
  c*=.78;
 }
 vec3 n=normalize(NORMAL);
 float key=dot(n,normalize(mat3(VIEW_MATRIX)*vec3(-.48,.93,.36)));
 float h=key+fold*.51+brush*.24;
 float shade=1.-cut(h,.045,.074);
 float light=cut(h,.62,.062);
 if(paint_mode==2){
  // Stagger tapered brush marks along each panel, fading subpixel detail.
  vec2 canvas=vec2(u+.046*t+.011*brush,t)*vec2(38.,9.);
  float stroke=wash(canvas)+.39*wash(canvas*vec2(2.7,1.4));
  float detail=1.-smoothstep(.26,.94,length(fwidth(canvas)));
  float plane=key+.32*fold+.13*brush+detail*.14*stroke;
  vec3 cool=c*vec3(.52,.61,.79)+vec3(.044,.022,.052);
  vec3 warm=c*vec3(1.10,1.07,.91)+vec3(.107,.078,.025);
  c=mix(cool,c,cut(plane,.105,.028));
  c=mix(c,warm,cut(plane,.65,.022));
  float scumble=cut(stroke+.25*fold,.324,.032);
  vec3 daub=vec3(.101,.076,.032)*scumble+vec3(.043,.056,.047)*stroke;
  c+=detail*daub+.062*brush;
  c=mix(c,c*vec3(.43,.38,.57),.77*(1.-cut(abs(n.z),.24,.044)));
  line=max(line,.76*(1.-cut(edge,.017,.003)));
 }else if(paint_mode>0){
  // Broad cool folds, warm light and broken strokes along the cloth grain.
  float plane=key+.36*fold+.124*brush;
  vec3 dark=c*vec3(.59,.625,.82)+vec3(.018,.01,.027);
  vec3 sunlit=c*vec3(1.12,1.065,.97)+vec3(.066,.048,.022);
  c=mix(dark,c,cut(plane,.09,.055));
  c=mix(c,sunlit,cut(plane,.63,.04));
  c*=.96+.075*h;
  c+=vec3(.046,.039,.026)*cut(brush+.26*fold,.39,.048);
  c*=1.-.26*(1.-cut(abs(n.z),.23,.072));
 }else{
 c*=.94+.14*h;
 c=mix(c,c*vec3(.63,.694,.812)+.024,.84*shade);
 c=mix(c,flax,.097*light);
 }
 float dashed=step(.0,sin((id<2?u*62.+t*52.:u*115.+t*29.)*TAU));
 float sewing=(1.-cut(abs(edge-.026),.003,.001))*(.3+.7*dashed);
 line=max(line,1.-cut(edge,.008,.002));
 c=mix(c,vec3(.088,.079,.089),line*.84);
 if(paint_mode!=2)c+=paint_mode>0?.013*g+.031*grain+.047*brush:.032*g+.048*grain+.042*brush;
 c=mix(c,mix(copper,flax,.64+.30*cos(a*15.)),max(yarn,sewing*.82));
 if(id==17)c+=vec3(.52,.68,.67)*(1.-smoothstep(.02,.28,length(UV-vec2(.41,.32))));
 ALBEDO=c*(.93+.07*light_at(wp.xz)-.064*tree_at(wp.xz));
}
