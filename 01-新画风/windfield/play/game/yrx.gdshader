shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://sculpt.gdshaderinc"
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic;
uniform vec3 hair_follow;
uniform vec3 hair_tip;
uniform bool mantle=false;
uniform vec3 chest_forward;
uniform bool study=false;
#include "res://study_skin.gdshaderinc"
uniform bool skin_preview=false;
uniform int paint_mode=0;
uniform vec3 jaw_origin;
varying float profile;
varying vec3 jaw;
void vertex(){
 float loose=COLOR.g;
 vec3 movement=.35*loose*mix(hair_follow,hair_tip,loose);
 vec2 eye=1000.*(UV2-vec2(.15,.20))-vec2(sign(UV2.x-.15)*46.,17.);
 float r=length(eye*vec2(1.,.86));
 float grow=.27*sculpt5.z*(1.-smoothstep(9.,23.,r))+.36*sculpt5.w*(1.-smoothstep(3.,11.,r));
 movement+=(sculpt_offset(UV2,COLOR.r)+sculpt_axes*vec3(eye*grow*.001,0.))*COLOR.r;
 // Keep the strands resting on the shoulder when the head turns.
 if(mantle){
  float brooch=smoothstep(.15,.23,UV2.x)*smoothstep(.18,.52,loose);
  movement+=chest_forward*((.060+.027*brooch)*COLOR.a-.019*max(0.,loose-1.6*COLOR.a));
 }
 // Fade in only away from the frontal view. Measurements are in bind-space mm.
 profile=smoothstep(.32,.96,abs(dot(normalize(sculpt_axes[0]),INV_VIEW_MATRIX[2].xyz)));
 jaw=vec3(0.);
 if(COLOR.b>.1 && COLOR.b<.4){
  float emerge=smoothstep(.08,.89,profile);
  movement=sculpt_axes*vec3(0.,.042*UV.y*UV.y,-.061)*(1.-emerge);
 }else if(profile>0.){
  jaw=1000.*(inverse(sculpt_axes)*((MODEL_MATRIX*vec4(VERTEX,1.)).xyz-jaw_origin)-vec3(0.,1.426,0.));
  float under=(1.-smoothstep(.14,.30,loose))*(1.-smoothstep(0.,21.,jaw.y))*(1.-smoothstep(50.,73.,abs(jaw.x)));
  float rise=9.3*smoothstep(-4.,20.,jaw.z)*(1.-smoothstep(17.,58.,jaw.z))*smoothstep(-14.,-2.,jaw.y);
  if(COLOR.b>.5){
   // Ease the top of the throat forward into the underside of the chin.
   float bend=smoothstep(-2.,15.,jaw.y)*(1.-smoothstep(14.,30.,jaw.y));
   movement+=sculpt_axes[2]*(.008*bend*smoothstep(10.,29.,jaw.z)*smoothstep(.54,.99,profile));
   movement-=sculpt_axes[2]*((.005*profile+.008*smoothstep(.55,1.,profile))*smoothstep(.25,.65,UV2.y));
  }else{
   // Separate the fringe from the forehead and ease the lift into the roots.
   float turn=smoothstep(.0,.56,profile);
   float x=abs(jaw.x);
   float depth=jaw.z+.0051*x*x;
   float tips=smoothstep(101.,109.,jaw.y)*smoothstep(85.,94.,depth);
   tips*=max(smoothstep(6.,14.,x),smoothstep(92.,98.,jaw.z));
   float temples=smoothstep(51.,73.,x)*smoothstep(56.,83.,jaw.y)*smoothstep(12.,53.,jaw.z);
   float strands=max(tips,temples)*(1.-smoothstep(147.,223.,jaw.y))*(1.-smoothstep(93.,128.,x));
   float lift=6.2*strands*(.94+.06*exp(-pow(abs(jaw.y-133.)/27.,2.)));
   // Raise only the end of the nose, keeping the bridge and lips stationary.
   float tip=falloff(vec2(x,jaw.y-72.),vec2(12.,13.))*smoothstep(85.,100.,jaw.z);
   // Ease the bridge into the tip in profile, tapering off before the nostrils.
   float lateral=smoothstep(.48,.98,profile);
   float ridge=falloff(vec2(x,jaw.y-79.),vec2(12.,8.8))*smoothstep(81.,96.,jaw.z);
   float root=falloff(vec2(x,jaw.y-98.),vec2(9.,8.))*smoothstep(79.,90.,jaw.z);
   float blend=falloff(vec2(x,jaw.y-89.),vec2(10.,6.))*smoothstep(78.,91.,jaw.z);
   float rounding=2.85*ridge+.54*root-.8*blend;
   movement+=sculpt_axes*vec3(0.,(2.65-.48*lateral)*tip,lift+1.10*tip-lateral*rounding)*(.001*turn);
   // Taper the rear jaw across the head only. Exclude the chin, ear and hair.
   float width=abs(jaw.x);
   float angle=smoothstep(23.,49.,width)*(1.-smoothstep(65.,76.,width));
   angle*=smoothstep(-22.,12.,jaw.z)*(1.-smoothstep(29.,61.,jaw.z));
   angle*=smoothstep(3.,22.,jaw.y)*(1.-smoothstep(30.,66.,jaw.y));
   angle*=1.-smoothstep(.04,.16,loose);
   float inset=4.5*angle*smoothstep(.0,.5,profile);
   movement-=sculpt_axes[0]*(sign(jaw.x)*.001*inset);
   jaw.x-=sign(jaw.x)*inset;
   // Round the shallow notch just below the lower lip in oblique views.
   float oblique=4.*profile*(1.-profile);
   float fill=falloff(vec2(abs(jaw.x)-17.,jaw.y-20.),vec2(15.,13.5))*smoothstep(43.,59.,jaw.z);
   movement+=sculpt_axes*vec3(smoothstep(0.,9.,abs(jaw.x))*sign(jaw.x)*.00145,0.,.00074)*oblique*fill;
   // Follow the shallow sweep from the chin to the throat in profile.
   float side_view=smoothstep(.42,.99,profile);
   float lower=side_view*(1.-smoothstep(28.,54.,width))*(1.-smoothstep(.08,.23,loose));
   float chin=lower*smoothstep(22.,57.,jaw.z)*(1.-smoothstep(2.,24.,jaw.y));
   float sweep=lower*smoothstep(0.,18.,jaw.z)*(1.-smoothstep(22.,49.,jaw.z))*(1.-smoothstep(3.,25.,jaw.y));
   vec3 shape=vec3(0.,1.15*sweep-.65*chin-4.6*sweep*(1.-smoothstep(13.,36.,jaw.z)),3.65*chin);
   movement+=sculpt_axes*shape*.001;
   jaw+=shape;
   jaw.y+=profile*under*rise;
   movement+=sculpt_axes[1]*(.001*profile*under*rise);
   // Blend the center of the under-chin contour into the neck tangent.
   float fillet=lower*falloff(vec2(jaw.z-21.,jaw.y-7.),vec2(6.8,7.));
   movement-=sculpt_axes[1]*(.00215*fillet);
   jaw.y-=2.15*fillet;
  }
 }
 // Round only the small hollow between the part and the upper fringe.
 float crown_weight=smoothstep(.69,.81,profile)*(1.-smoothstep(.98,1.,profile));
 if(crown_weight>0. && dot(sculpt_axes[0],INV_VIEW_MATRIX[2].xyz)>0.){
  vec3 local=1000.*(inverse(sculpt_axes)*((MODEL_MATRIX*vec4(VERTEX,1.)).xyz+movement-jaw_origin)-vec3(0.,1.426,0.));
  vec3 view_dir=normalize(inverse(sculpt_axes)*INV_VIEW_MATRIX[2].xyz);
  float forward=dot(local,normalize(vec3(-sign(view_dir.x)*view_dir.z,0.,abs(view_dir.x))));
  float patch_weight=smoothstep(198.,236.,local.y)*(1.-smoothstep(104.,114.,forward))*(1.-smoothstep(281.,297.,local.y))*smoothstep(18.,47.,local.z);
  float angle_mix=smoothstep(.80,.91,abs(view_dir.x));
  float hollow=exp(-pow(abs(forward-69.)/19.,2.));
  float bump=exp(-pow(abs(forward-96.)/9.,2.));
  float offset=mix(6.2,9.,angle_mix)*hollow-bump*2.7;
  float q=forward-44.;
  float arc=280.2-.375*q-.0057*q*q-.000057*q*q*q;
  float extra=local.y+offset-arc;
  offset-=smoothstep(32.,46.,forward)*(1.-smoothstep(94.,112.,forward))*max(0.,extra+.6)*.91;
  movement+=sculpt_axes[1]*(.001*crown_weight*patch_weight*offset);
 }
 VERTEX+=inverse(mat3(MODEL_MATRIX))*movement;
 if(COLOR.b>.1 && COLOR.b<.4 && profile<.001)VERTEX=vec3(0.);
}
// Match the two sides of the painted lower cheek, including complexion controls.
vec3 complexion(vec3 base){
 base*=1.+.17*sculpt10.x+vec3(.06,.01,-.135)*sculpt10.y;
 return mix(base,vec3(dot(base,vec3(.30,.59,.11))),-.58*sculpt10.w);
}
void fragment(){
 vec3 skin=texture(atlas,UV,-.55).rgb;
 vec2 p=1000.*(UV2-vec2(.15,.20));
 vec2 eye=vec2(abs(p.x)-46.,p.y-17.);
 float pigment=1.-smoothstep(.27,.84,skin.g);
 float brow=falloff(eye-vec2(0.,42.),vec2(31.,9.))*pigment;
 float cheek=falloff(eye+vec2(1.,32.),vec2(23.,13.));
 float lip=falloff(p+vec2(0.,51.),vec2(22.,5.));
 float iris=1.-smoothstep(11.,16.,length(eye*vec2(1.,.83)));
 float light=iris*smoothstep(.68,.94,skin.b);
 float lash=falloff(eye-vec2(0.,15.),vec2(28.,7.))*pigment;
 vec3 c=mix(skin,sculpt11.y>0.?skin.bgr:skin.grb,abs(sculpt11.y)*iris);
 c*=1.-.57*brow*sculpt11.x-.64*lash*sculpt11.w;
 c+=light*sculpt11.z*.70;
 c*=1.-vec3(.014,.14,.045)*cheek*(.30+sculpt10.z);
 c*=1.-vec3(.04,.42,.27)*lip*sculpt9.w;
 c=complexion(c);
 c=mix(skin,c,COLOR.r);
 float hair=1.-smoothstep(.115,.34,c.g);
 c*=mix(vec3(1.),vec3(.80,.81,.86),hair);
 if(paint_mode>0&&!study){
  float shade=smoothstep(.12,.82,dot(normalize(NORMAL),normalize(vec3(-.4,.6,.7))));
  c*=mix(vec3(.92,.865,.91),vec3(1.045,1.02,1.),shade);
  if(paint_mode==2){
   c=mix(c,texture(atlas,UV,1.1).rgb,.15);
   c*=mix(vec3(.89,.84,.947),vec3(1.045,1.02,1.),smoothstep(.25,.38,shade));
   c+=hair*vec3(.049,.032,.029)*smoothstep(.71,.81,shade);
  }
 }
 if(skin_preview){
  float mask=smoothstep(.27,.63,skin.g)*COLOR.r*(1.-iris);
  c=mix(c,study_tone(NORMAL,true)*(.69+.39*c.g)+.26*(c-vec3(c.g))*vec3(.42,0.,1.),mask*.88);
 }else if(study)c=mix(c,vec3(dot(c,vec3(.3,.6,.1))),.7);
 float side_light=smoothstep(-1.,1.,-dot(normalize(sculpt_axes[0]),INV_VIEW_MATRIX[2].xyz));
 vec3 neck_base=complexion(mix(vec3(.798,.657,.689),vec3(.858,.712,.742),side_light));
 if(paint_mode>0&&!study)neck_base*=vec3(.98,.95,.96);
 vec3 throat=neck_base*(.824+.055*side_light-.086*profile);
 if(COLOR.b>.5){
  float h=UV2.y;
  float light=(1.-smoothstep(.34,.72,h))*(.74+.26*abs(NORMAL.z));
  c=mix(throat,neck_base,light);
  float shade_under_chin=smoothstep(.50,.67,h)*(1.-smoothstep(.67,.83,h));
  c*=1.-(1.-smoothstep(.05,.62,profile))*(.068*shade_under_chin+.087*(1.-abs(NORMAL.z)));
  if(skin_preview)c=study_tone(NORMAL,true)*(1.-.135*shade_under_chin);
  else if(study)c=mix(c,vec3(dot(c,vec3(.3,.6,.1))),.7);
 }
 if(profile>0. && !study){
  if(COLOR.b<.5){
   float oblique=4.*profile*(1.-profile);
   float arc=max(0.,54.+3.65*smoothstep(.48,1.,profile)-jaw.z);
   float along=max(0.,34.+.784*abs(jaw.x)-.621*jaw.z);
   float height=jaw.y-mix(.0073*arc*arc+.199*arc,.0049*along*along+.199*along,oblique);
   float band=(1.-smoothstep(65.,73.,abs(jaw.x)))*smoothstep(0.,.59,profile)*(1.-smoothstep(.14,.30,COLOR.g))*smoothstep(-16.,-1.,jaw.z)*(1.-smoothstep(51.,67.,jaw.z))*smoothstep(.31,.49,c.r)*smoothstep(-12.,-1.,jaw.y);
   float edge=1.-smoothstep(-1.4,1.9,height);
   c=mix(c,vec3(.456,.335,.349),band*edge*.69);
   float join=oblique*(1.-smoothstep(60.,70.,abs(jaw.x)))*(1.-smoothstep(-3.5,-.2,height))*smoothstep(8.,19.,along)*(1.-smoothstep(81.,96.,along));
   c=mix(c,throat,join*smoothstep(.29,.49,skin.r)*(1.-smoothstep(.1,.25,COLOR.g)));
   c*=1.-.15*band*exp(-height*height/1.35)*(1.-.65*smoothstep(.5,.98,profile));
   // Blend the underside into the throat below the jaw rather than outlining the mesh seam.
   float underside=smoothstep(.47,.94,profile)*(1.-smoothstep(-6.,2.5,height));
   underside*=smoothstep(-40.,-14.,jaw.z)*(1.-smoothstep(20.,41.,jaw.z))*(1.-smoothstep(53.,69.,abs(jaw.x)));

   c=mix(c,throat,underside*smoothstep(.30,.49,skin.r)*(1.-smoothstep(.12,.27,COLOR.g)));
   c+=vec3(.070,.056,.055)*band*smoothstep(.2,5.,height)*(1.-smoothstep(6.,25.,height));
  }
 }
 if(COLOR.b>.1 && COLOR.b<.4){

  float seed=UV2.x;
  float t=UV.y;
  float fiber=sin(UV.x*11.+seed*109.+t*5.)*.013;
  float shine=exp(-pow(abs(t-.53-.09*seed)/.16,2.));
  float value=.127+.068*seed+.045*UV2.y+fiber+.082*shine+.056*t*t;
  c=vec3(value*1.12,value*.89,value*.94);
 }
 ALBEDO=c;
}
