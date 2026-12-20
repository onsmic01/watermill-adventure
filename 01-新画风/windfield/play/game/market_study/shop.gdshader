shader_type spatial;
uniform float object_fade=0.;
render_mode depth_prepass_alpha,ambient_light_disabled,specular_disabled,cull_disabled,fog_disabled;
#include "res://building_light.gdshaderinc"
#include "res://masonry.gdshaderinc"
uniform vec4 flight;
uniform vec4 courses[3];
uniform int course_count;
uniform float pitch;
uniform vec2 arch;
uniform float opening;
uniform vec3 door_view;
uniform sampler2D interior:source_color,filter_linear_mipmap,repeat_disable;
uniform float reveal;
uniform sampler2D painting:source_color,filter_linear_mipmap,repeat_disable;
uniform vec4 sheet;
uniform vec4 lamps;
uniform vec3 door;
uniform vec3 actor;
uniform float floor_height;
uniform int kind;
uniform bool southwest=false;
uniform bool southeast=false;
uniform float breeze;

float pane(vec2 p,vec2 center,vec2 radius){
 vec2 d=abs(p-center)-radius;
 return 1.-smoothstep(-1.,2.,max(d.x,d.y));
}
float shop_windows(vec2 p){
 if(southwest) return pane(p,vec2(649.,719.),vec2(19.,36.))
    +pane(p,vec2(871.,799.),vec2(15.,36.))+pane(p,vec2(1228.,711.),vec2(21.,52.));
 if(!southeast) return 0.;
 if(kind==1) return pane(p,vec2(759.,719.),vec2(31.,69.))+pane(p,vec2(1127.,615.),vec2(21.,64.));
 if(kind==2) return pane(p,vec2(545.,661.),vec2(34.,46.))+pane(p,vec2(700.,607.),vec2(30.,47.));
 return pane(p,vec2(473.,491.),vec2(29.,44.))+pane(p,vec2(552.,469.),vec2(28.,46.))
   +pane(p,vec2(808.,539.),vec2(26.,30.));
}

#include "res://guild_finish.gdshaderinc"
vec4 porch(vec2 p,vec3 paint){
 vec2 d=p-flight.xy;
 float h=d.y-pitch*d.x;
 float end=flight.w-flight.y-pitch*(flight.z-flight.x);
 float x=d.x-(flight.z-flight.x)*clamp(h/end,0.,1.);
 float mask=0.;
 if(h>=0. && h<=end){
  for(int i=0;i<3;i++){
   vec4 level=courses[i];
   if(i>=course_count || h<level.x || h>level.z) continue;
   float t=clamp((h-level.x)/(level.y-level.x),0.,1.);
   float face=clamp((h-level.y)/(level.z-level.y),0.,1.);
   float side=level.w-abs(x);
   float lip=smoothstep(level.y-1.5,level.y,h)*(1.-smoothstep(level.y,level.y+1.,h));
   float shade=(1.-.19*smoothstep(0.,1.4,h-level.y)-.12*face)
      *mix(.76,1.,smoothstep(0.,8.,h-level.x))*mix(.76,1.,smoothstep(0.,9.,side));
   float start=i==0?116.:(i==1?157.:199.);
   float texel=213.+x*door.z*48.*length(vec2(1.,pitch/.66913));
   vec3 brick=dressed_step(texel,start+33.*t-face*10.,lip,shade);
   paint=mix(paint,brick,smoothstep(-1.,2.,side));
   mask=1.-smoothstep(level.w+25.,level.w+31.,abs(x));
  }
 }
 return vec4(paint,mask);
}

void fragment(){
 ALPHA=1.-object_fade;
 vec2 p=sheet.xy+UV*sheet.zw;
 vec2 sample_p=p;
 if(kind==1 && !southeast){
  float wave=smoothstep(418.,566.,p.y)*(1.-smoothstep(570.,600.,p.y))*(1.-smoothstep(79.,100.,abs(p.x-1016.)));
  sample_p.x+=breeze*wave*3.6*sin(p.y*.045-clock*2.);
 }
 if(kind==0 && !southwest && p.y<165.){
  sample_p.x+=breeze*(1.-smoothstep(106.,165.,p.y))*sin(clock*1.6+p.x*.035)*1.4;
 }
 if(southwest && p.y<285.){
  sample_p.x+=breeze*(1.-smoothstep(129.,285.,p.y))*sin(clock*1.6+p.x*.022)*1.65;
 }
 vec4 a=texture(painting,(sample_p-sheet.xy)/sheet.zw);
 if(a.a<.54) discard;
 a.rgb=guild_finish(a.rgb,sample_p*door.z)*relief_shade(painting,UV,vec2(1.2,2.25)/sheet.zw);
 if(course_count>0){
  vec2 d=p-flight.xy;
  float up=pitch*d.x-d.y;
  if(opening>0. && up>0. && up<arch.y){
   float cap=max(0.,(up-arch.y+arch.x)/arch.x);
   float width=arch.x*sqrt(max(0.,1.-cap*cap));
   if(abs(d.x)<width){
    float shift=(d.x<0.?-1.:1.)*width*opening*.94;
    vec2 tap=p-vec2(shift,shift*pitch);
    vec4 hall=texture(interior,door_view.xy+d*door_view.z);
    vec3 shade=mix(vec3(.135,.093,.068),interior_finish(hall.rgb,d*door.z)*.65,hall.a)+vec3(.11,.068,.035)*exp(-up*.024);
    a.rgb=abs(d.x)<abs(shift)?shade:guild_finish(texture(painting,(tap-sheet.xy)/sheet.zw).rgb,tap*door.z);
   }
  }
  vec4 step_paint=porch(p,a.rgb);
  a.rgb=step_paint.rgb;
  ALPHA*=mix(1.-reveal,1.,step_paint.a);
  if(ALPHA<.005) discard;
 }
 vec2 gap=(p-actor.xy)*door.z;
 float down=(p.y-door.y)*door.z;
 float base=down*1.11061;
 // The deck and gallery must stay behind the visitor. Ground-level depth
 // under the boots keeps the sprite clear of the terrain without clipping legs.
 float near_actor=actor.z*(1.-smoothstep(.85,1.85,length((gap+vec2(0.,1.17))*vec2(1.,.53))));
 // The raised walk plane has its own depth, or grass behind the deck
 // will win the depth test wherever the player masks the facade.
 float foot_plane=base+max(.065,floor_height*1.494-.24);
 float depth=mix(max(base+.12,min(-down*.58,2.6)),foot_plane,near_actor);
 vec4 clip=PROJECTION_MATRIX*vec4(VERTEX.xy,VERTEX.z+depth,1.);
 DEPTH=clip.z/clip.w*.5+.5;
 float height=clamp(-down*.92,.0,10.);
 if(kind==0) height=min(height,southwest?8.8:5.55);
 if(!southeast && kind==1 && p.x<737. && p.y>584.) height=min(height,2.3);
 vec3 receiver=VERTEX+vec3(0.,0.,base+height*1.494);
 LIGHT_VERTEX=receiver;
 vec3 n=vec3(.2,.13,.97);
 if(southeast){
  n=vec3(p.x<402.?-.71:.71,.13,.71);
  if(kind==1){
   float mid=p.x<679.?380.:823.;
   n=vec3(clamp((p.x-mid)/342.,-.98,.98),.13,.82);
  }else if(a.b-a.r>.018 && p.y<710.) n=vec3(p.x<421.?-.76:.1,.82,.58);
  else if(kind==2 && p.x>781. && p.y>710.) n=vec3((p.x-957.)/172.,.13,.86);
 }
 if(southwest){
  n=vec3(p.x>906.?.71:-.71,.13,.71);
  if(p.y<391.+.397*(p.x-212.) && p.y<1068.-.67*(p.x-210.)) n=vec3(0.,1.,0.);
 }
 NORMAL=mat3(VIEW_MATRIX)*normalize(n);
 vec3 color=building_light(a.rgb*vec3(.95,.97,1.),(INV_VIEW_MATRIX*vec4(receiver,1.)).xyz,0.);
 float night=guild_night();
 vec2 lamp=(p-(p.x<(lamps.x+lamps.z)*.5?lamps.xy:lamps.zw))*door.z;
 if(kind==0 && !southwest && p.x<268.) lamp=(p-(p.x<156.?vec2(100.,365.):vec2(213.,365.)))*door.z;
 if(southwest && p.x<435.) lamp=(p-vec2(257.,561.))*door.z;
 float glass=1.-smoothstep(.31,.48,length(lamp*vec2(1.,.77)));
 float amber=smoothstep(.54,.82,a.r)*smoothstep(.29,.62,a.g)*smoothstep(.10,.32,a.r-a.b);
 float core=smoothstep(.76,.94,a.r)*smoothstep(.68,.88,a.g);
 float luma=dot(a.rgb,vec3(.30,.58,.12));
 float spill=exp(-dot(lamp,lamp)*1.12);
 color=mix(color,vec3(dot(color,vec3(.3,.59,.11))),.43*spill*(1.-night));
 vec3 unlit=vec3(.28,.345,.355)*(.54+.65*luma);
 vec3 lit_glass=mix(vec3(1.,.53,.115),vec3(1.,.96,.69),smoothstep(.52,.91,luma));
 color=mix(color,mix(unlit,lit_glass,night),clamp(glass+shop_windows(p),0.,1.)*max(amber,core));
 vec2 steps=(p-door.xy)*door.z/vec2(2.75,1.38);
 float halo=.84*exp(-dot(lamp,lamp)*1.62)+.31*exp(-dot(steps,steps));
 color+=(1.-color)*vec3(.93,.49,.105)*halo*night;
 vec2 contact=gap*vec2(1.3,3.2);
 color*=1.-.43*actor.z*exp(-dot(contact,contact));
 ALBEDO=color*(1.-night)*.57;
 EMISSION=color*building_fill(0.);
}
