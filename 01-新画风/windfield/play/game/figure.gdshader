shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://hero_light.gdshaderinc"
uniform sampler2D fabric:source_color,filter_linear_mipmap_anisotropic,hint_default_white;
uniform vec4 pigment:source_color=vec4(1.);
uniform float wind;
uniform int luna_part=0;
uniform bool hd_face=false;
uniform sampler2D relief_map:hint_normal,filter_linear_mipmap_anisotropic;
uniform float base_y;
uniform vec3 hair_follow;
uniform vec3 hair_tip;
uniform bool textured;
uniform vec3 nape;
uniform mat4 world_to_head;
varying vec3 face_mm;
varying float lock_shade;
#include "res://drape.gdshaderinc"
varying vec2 shadow_sample;
varying vec3 bounce_tint;
varying float height;
varying vec3 collar;
#include "res://sculpt.gdshaderinc"
#include "res://underarm.gdshaderinc"
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face_mm=(world_to_head*vec4(world,1.)).xyz*1000.;
 if(luna_part==1)world+=sculpt_offset(UV2,COLOR.r);
 collar=world-nape;
 vec2 p=world.xz;
 height=VERTEX.y;
 float patch=textureLod(clouds,p*.077,0.).r;
 float wave=meadow_wave(p,patch,.5,wind);
 float ripple=sin(clock*5.2+world.y*7.+p.x*2.-p.y);
 float flutter=UV2.x*(.135*wave+.036*wind*ripple);
 if(garment==4)flutter*=.53;
 if(luna_part==2){
  float loose=UV2.x;
  world+=loose*(.56*mix(hair_follow,hair_tip,loose)+vec3(.034*wave,.004*ripple,-.009*wave));
 }else if(luna_part==0 && garment!=3)world+=vec3(flutter,.18*abs(flutter),-.25*flutter);
 lock_shade=0.;
 if(garment==3){
  float t=UV2.x;
  float layer=UV2.y;
  // MoonSilk UV2.y combines strand phase and cross-section shading.
  float strand=textured?.5:(layer-.165*(1.+cos(TAU*UV.y)))/.67;
  float travel=textured?t:UV.x;
  float delay=smoothstep(.18,1.,travel);
  vec3 follow=mix(hair_follow,hair_tip,delay*(.72+.28*strand));
  float phase=clock*3.1-2.5*travel+1.8*(strand-.5);
  float breeze=sin(phase)+.38*sin(phase*1.57+.8);
  float lift=.009*breeze*wind+.14*abs(follow.x);
  vec3 flow=vec3(.092*wave+.013*breeze*wind,lift,-.023*wave+.009*cos(phase)*wind);
  world+=t*(.46+.54*travel)*(follow+flow);
  float depth=dot(world-nape,back_dir);
  float gap=(.143+.032*layer)*body_size;
  world+=back_dir*clamp(gap-depth,0.,.145)*smoothstep(.03,.52,t);
  float floor_y=flat_stage?base_y:terrain(world.xz).r;
  world.y=max(world.y,floor_y+.014*t);
  lock_shade=t*(layer-.56);
 }else if(garment!=0)world=drape(world,UV2.x,UV2.y);
 VERTEX=(inverse(MODEL_MATRIX)*vec4(world,1.)).xyz;
 // Intersect the sun ray with the local tangent of the bank.
 vec2 slope=terrain(MODEL_MATRIX[3].xz).gb;
 vec2 cast_dir=-hero_sun().xz/hero_sun().y;
 float gap=world.y-base_y-dot(slope,world.xz-MODEL_MATRIX[3].xz);
 shadow_sample=world.xz+cast_dir*clamp(gap/max(.55,1.+dot(slope,cast_dir)),0.,4.);
 bounce_tint=mix(vec3(1.),hillside(slope),.32-.17*smoothstep(.0,1.3,height));
}
uniform bool portrait;
uniform bool trim;
uniform bool base_cloth;
#include "res://outfit.gdshaderinc"
uniform bool custom_atlas;

// Grain follows the mesh UVs. Suppress strokes smaller than a pixel.
float hash21(vec2 p){
 vec3 r=fract(p.xyx*vec3(.1031,.1030,.0973));
 r+=dot(r,r.yzx+33.33);
 return fract((r.x+r.y)*r.z);
}
float daub(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 float a=mix(hash21(i),hash21(i+vec2(1,0)),f.x);
 float b=mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x);
 float atten=1.-smoothstep(.45,1.35,length(fwidth(p)));
 return (mix(a,b,f.y)-.5)*atten;
}
// Eye centres in the two 2048px Cel travel atlases. The UV islands rotate independently.
vec3 clarify_eyes(vec3 base,vec2 uv,float distance_fade){
 vec2 px=uv*2048.;
 bool luna=garment==3;
 bool first=px.x<1024.;
 vec2 centre=luna?(first?vec2(379.,510.):vec2(1680.,1843.)):
                 (first?vec2(378.,1970.):vec2(1982.,155.));
 vec2 d=px-centre;
 float footprint=max(length(dFdx(px)),length(dFdy(px)));
 float mask=(1.-smoothstep(16.,26.,length(d)))*(1.-distance_fade);
 vec3 detail=texture(fabric,uv,-.68).rgb*pigment.rgb;
 vec3 soft=texture(fabric,uv,1.25).rgb*pigment.rgb;
 vec3 color=detail+clamp((detail-soft)*.48,vec3(-.085),vec3(.075));
 float v=dot(detail,vec3(.30,.59,.11));
 float dark=1.-smoothstep(.33,.72,v);
 color*=1.-.32*dark;
 color=mix(color,vec3(1.,.975,.94),.39*smoothstep(.65,.88,v));
 // Keep the original warm iris, with a small dark centre and a soft catchlight.
 float aa=clamp(footprint*.48,.6,4.);
 float core=1.-smoothstep(4.-aa,6.+aa,length(d));
 color=mix(color,vec3(.13,.07,.085),core*(luna?.62:.46));
 vec2 glint=luna?(first?vec2(381.,508.):vec2(1676.,1841.)):
                (first?vec2(375.,1966.):vec2(1978.,148.));
 float shine=1.-smoothstep(1.8-aa,2.8+aa,length(px-glint));
 color=mix(color,vec3(1.,.993,.95),shine*(1.-smoothstep(3.,10.,footprint)));
 return mix(base,clamp(color,vec3(.035),vec3(1.)),mask);
}
// Draw across the split facial UV islands in head-local millimetres.
vec3 mouth_line(vec3 base, vec3 p){
 bool luna=garment==3;
 float u=(p.x+(luna?3.5:0.))/(luna?20.:24.);
 float curve=luna?3.1+1.1*u*u+.85*u:19.4+3.6*u*u+.85*u;
 float dy=p.y-curve;
 float aa=max(.45,.58*fwidth(dy));
 float face=smoothstep(84.,94.,p.z)*(1.-smoothstep(116.,129.,p.z));
 float ends=1.-smoothstep(.84,1.06,abs(u));
 float width=(luna?.91:1.02)+.34*smoothstep(.58,.92,abs(u));
 float line=1.-smoothstep(width-aa,width+aa,abs(dy));
 float lip=(1.-smoothstep(.3,2.8,abs(dy+1.4)))*(1.-smoothstep(.24,.86,abs(u)));
 vec3 ink=luna?vec3(.46,.18,.17):vec3(.33,.14,.105);
 vec3 tint=mix(base,vec3(.9,.48,.4),lip*(luna?.24:.11));
 return mix(base,mix(tint,ink,line*.81),face*ends*(1.-smoothstep(4.,10.,aa)));
}
// Bind-space detail remains aligned across UV islands during head turns.
vec3 luna_face(vec3 skin,vec2 uv,vec2 rest,float facing_z,vec2 region){
 vec2 p=1000.*(rest-vec2(.15,.20));
 float side=sign(p.x);
 float front=region.x*smoothstep(.02,.44,facing_z);
 vec2 eye=p-vec2(side*46.,18.);
 float pixels=clamp(length(fwidth(p)),.65,5.);
 float mask=1.-smoothstep(19.,27.,length(eye*vec2(.79,1.)));
 vec3 fine=texture(fabric,uv,-.8).rgb;
 vec3 soft=texture(fabric,uv,1.5).rgb;
 vec3 iris=fine+clamp((fine-soft)*.35,vec3(-.05),vec3(.08));
 // Shape amber irises inside the original lash line.
 vec2 q=(eye+vec2(-1.4*side,1.4))/vec2(15.7,19.);
 float r=length(q)/(1.+.32*sculpt5.z);
 float ring=1.-smoothstep(.89,1.05,r);
 float glow=pow(clamp(.51-.57*q.y,0.,1.),1.8);
 vec3 amber=mix(vec3(.11,.057,.05),vec3(.90,.55,.208),glow);
 amber*=1.+.07*sin(atan(q.y,q.x)*23.)-.52*smoothstep(.69,.96,r);
 amber=mix(amber,sculpt11.y>0.?amber.bgr:amber.grb,abs(sculpt11.y)*.92);
 float lower=1.-smoothstep(.06,.22,length(q-vec2(.24,-.61)));
 amber+=vec3(.30,.20,.07)*lower;
 iris=mix(iris,amber,ring*.81);
 float pupil=1.-smoothstep(5.,7.+pixels,length((eye+vec2(0.,2.))*vec2(1.,.83))/(1.+.52*sculpt5.w));
 iris=mix(iris,vec3(.045,.019,.022),.70*pupil);
 float spark=1.-smoothstep(1.4,2.75+pixels*.35,length(eye-vec2(-5.,5.)));
 iris=mix(iris,vec3(1.,.99,.94),min(1.,spark*.92*(1.+sculpt11.z)));
 skin=mix(skin,iris,mask*front);
 if(hd_face){
  // Use one continuous rest-space iris across the overlapping eyelid UV islands.
  vec2 lid=vec2(eye.x*side,eye.y-.105*eye.x*side);
  float d=length(lid/vec2(23.6,17.7));
  float upper=smoothstep(-6.,10.,lid.y);
  float aa=.034;
  vec3 white=mix(vec3(.98,.91,.83),vec3(.60,.45,.43),.55*smoothstep(1.,17.,lid.y)+.24*smoothstep(.7,1.,d));
  vec3 gold=mix(amber,vec3(.054,.021,.024),smoothstep(.78,1.,r));
  gold=mix(gold,vec3(.030,.012,.016),1.-smoothstep(6.,7.6,length((eye+vec2(-side,0.))*vec2(1.,.83))/(1.+.52*sculpt5.w)));
  float shine=1.-smoothstep(1.8,3.,length(eye-vec2(-5.,5.)));
  shine+=.8*(1.-smoothstep(.65,1.45,length(eye-vec2(4.,-7.))));
  gold=mix(gold,vec3(1.,.995,.97),min(1.,shine*(1.+sculpt11.z)));
  vec3 globe=mix(white,gold,1.-smoothstep(.945,1.015,r));
  float edge=.995-.074*upper;
  vec3 lash=vec3(.049,.018,.019)*(1.-.52*sculpt11.w);
  globe=mix(globe,lash,(.51+.49*upper)*smoothstep(edge-aa,edge+aa,d));
  float zone=1.-smoothstep(1.01+.10*upper,1.09+.11*upper,d);
  vec3 lid_skin=mix(vec3(.94,.736,.619),vec3(.61,.353,.273),upper*.63*exp(-pow(abs(d-1.22)*8.,2.)));
  vec3 surround=mix(lid_skin,globe,zone);
  float wing=1.-smoothstep(.7,1.55,abs(lid.y-6.-.64*(lid.x-22.)));
  surround=mix(surround,lash,wing*smoothstep(19.,23.,lid.x)*(1.-smoothstep(24.,30.,lid.x)));
  skin=mix(skin,surround,(1.-smoothstep(1.32,1.59,d))*smoothstep(.01,.32,region.x));
 }
 float blush=exp(-dot((eye+vec2(-8.*side,34.))/vec2(21.,10.),(eye+vec2(-8.*side,34.))/vec2(21.,10.)));
 skin*=1.-vec3(.008,.083,.054)*blush*front*(1.+sculpt10.z);
 float brow=front*falloff(vec2(abs(p.x)-46.,p.y-59.),vec2(33.,8.));
 skin*=1.-.45*brow*sculpt11.x;
 skin*=1.-.43*mask*front*sculpt11.w*(1.-smoothstep(0.,.7,skin.g));
 float u=(p.x+1.)/23.;
 float lip=abs(p.y+51.5-3.8*u*u)/(1.+.55*sculpt8.w);
 float ends=1.-smoothstep(.78,1.04,abs(u));
 float mouth=(1.-smoothstep(.5,.95+pixels*.54,lip))*ends;
 skin=mix(skin,vec3(.38,.133,.11),mouth*front*.74);
 float tint=front*falloff(vec2(p.x,p.y+52.),vec2(20.,4.));
 skin*=1.-vec3(.03,.36,.25)*tint*sculpt9.w;
 skin=mix(vec3(.96,.788,.69),skin,region.y);
 skin*=1.+.14*sculpt10.x+vec3(.045,.0,-.11)*sculpt10.y;
 skin=mix(skin,vec3(dot(skin,vec3(.3,.59,.11))),-.5*sculpt10.w);
 skin*=.94+.06*smoothstep(-114.,-74.,p.y);
 return skin;
}
uniform bool arcane=false;
uniform bool dawn=false;
uniform bool mage=false;
uniform int paint_mode=0;
void fragment(){
 // Orthographic size 10 is close; 17 is normal gameplay.
 float far_mix=smoothstep(10.,20.,2./abs(PROJECTION_MATRIX[1][1]));
 vec2 paper=UV*(textured?3.2:1.);
 vec2 axis=vec2(paper.x+.37*paper.y,paper.y-.37*paper.x);
 float wash=daub(axis*vec2(8.,4.));
 float stroke=daub(axis*vec2(25.,8.)+wash*.58);
 float dry=daub(axis*vec2(54.,13.)+stroke*.74);
 float mark=(.16*wash+.21*stroke+.13*dry)*(1.-.5*far_mix);
 vec3 c=texture(fabric,UV).rgb*pigment.rgb;
 if(textured){
  // Wider filtered color for cloth. Keep brow, mouth and eyes legible.
  vec3 block=texture(fabric,UV,portrait?.40:.96).rgb*pigment.rgb;
  c=mix(c,block,portrait?.16+.14*far_mix:.30+.60*far_mix);
  if(portrait)c=mouth_line(clarify_eyes(c,UV,far_mix),face_mm);
 }else{
  // Blend embroidery into aged brass at distance.
  if(trim){
   vec3 brass=mix(vec3(.73,.59,.35),vec3(.51,.415,.29),far_mix);
   c=mix(c,brass,.22+.68*far_mix);
  }
  else c=mix(c,vec3(.39,.40,.42),.052+.085*far_mix);
 }
 float lum=dot(c,vec3(.30,.59,.11));
 vec3 paint=mix(c,vec3(lum),.105+.042*far_mix)*(1.+.31*lock_shade);
 float light=smoothstep(.20,.84,lum+wash*.08);
 vec3 ink=vec3(.048,.065,.086)*(1.-lum);
 vec3 tint=mix(vec3(.97,1.01,1.045),vec3(1.035,1.,.934),light);
 float grain=portrait?.49:1.;
 paint=(paint*tint+ink)*(1.+mark*grain);
 paint+=vec3(.078,.064,.043)*max(0.,stroke+.55*wash)*grain;
 if(garment==3){
  // Keep the pale curls legible in direct light and soften the inner lengths.
  float inner=smoothstep(.04,.42,-dot((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz,back_dir));
  vec3 shade=mix(vec3(.97,.96,.94),vec3(.86,.88,.94),inner);
  // The face shares the textured surface. Restrict tint to loose hair.
  paint*=mix(vec3(1.),shade,smoothstep(.0,.24,UV2.x));
  if(!textured)paint*=.91+.06*smoothstep(.05,.9,UV.x);
 }

 if(outfit!=0){
  paint=tailored(UV,UV2.y)*(1.+.24*mark);
 }else if(base_cloth){
  // Rest-space hems stay attached as the cloth bends and twists.
  float y=UV.y;
  float edge=min(abs(y-.953),abs(y-1.35));
  float seam=1.-smoothstep(.001,.004+fwidth(y),edge);
  vec3 cloth=mix(vec3(.90,.89,.87),vec3(1.,.99,.97),smoothstep(.951,.956,y));
  paint=cloth*(1.+.13*mark-.18*seam);
 }
 if(custom_atlas)paint=texture(fabric,UV,-.45).rgb*pigment.rgb*(1.+.055*mark);
 if(luna_part>0){
  vec2 xy=texture(relief_map,UV).rg*2.-1.;
  float strength=luna_part==1?.19:.47;
  NORMAL=normalize(NORMAL+strength*(xy.x*TANGENT+xy.y*BINORMAL));
  if(luna_part==1)paint=luna_face(paint,UV,UV2,NORMAL.z,COLOR.rg);
 }
 float sun=light_at(shadow_sample);
 float cover=tree_at(shadow_sample);
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 float key=smoothstep(-.22,.70,dot(n,normalize(hero_sun()))+.075*wash);
 float exposure=sun*(1.-cover);
 vec3 light_paint=sky_paint(paint,sun,cover);
 vec3 facing=mix(vec3(.77,.84,.93),vec3(1.12,1.065,.985),key);
 light_paint*=mix(vec3(1.),facing,exposure*(portrait?.74:1.));

 if(base_cloth){
  light_paint=mix(light_paint,paint,.42);
  light_paint*=.79+.21*max(0.,NORMAL.z);
 }
 if(custom_atlas)light_paint=mix(light_paint,paint,.50);
 if(luna_part==2){
  light_paint=underarm(light_paint,COLOR.rg);
  float rim=pow(1.-clamp(NORMAL.z,0.,1.),3.);
  float shine=pow(max(0.,dot(n,normalize(hero_sun()+INV_VIEW_MATRIX[2].xyz))),14.);
  light_paint*=.92+.12*key;
  light_paint+=UV2.y*(.051*rim+.049*shine)*vec3(1.,.91,.81);
 }
 // Use one diffuse transition across the neck and collar skin.
 if(luna_part!=0){
  float along=dot(collar,body_up);
  float radius=length(collar-along*body_up);
  float seam=(1.-smoothstep(.053,.115,radius))*(1.-smoothstep(.028,.087,abs(along+.049)));
  float skin=smoothstep(.095,.22,paint.r-paint.b);
  vec3 throat=mix(vec3(.99,.848,.76),vec3(.85,.666,.568),smoothstep(-.083,.036,along));
  light_paint=mix(light_paint,throat,.80*seam*skin);
 }
 if(paint_mode>0){
  float value=dot(normalize(NORMAL),normalize(mat3(VIEW_MATRIX)*vec3(-.48,.79,.42)))+.07*wash;
  vec3 dye=paint;
  if(outfit==6)dye=outfit_boot?vec3(.43,.235,.142):vec3(.189,.225,.278);
  vec3 deep=dye*vec3(.62,.64,.80)+vec3(.021,.012,.022);
  vec3 lit=dye*vec3(1.08,1.02,.945)+vec3(.062,.047,.021);
  vec3 planes=mix(deep,dye,smoothstep(.036,.16,value));
  planes=mix(planes,lit,smoothstep(.58,.69,value));
  light_paint=mix(light_paint,planes,custom_atlas?.38:.87);
  if(paint_mode==2){
   // The tunic and trousers share a surface. UV.y is bind-space height.
   if(outfit==6){
    dye=outfit_boot?vec3(.364,.18,.113):mix(vec3(.57,.267,.145),vec3(.114,.176,.201),smoothstep(.89,.97,UV.y));
   }
   if(arcane && outfit==6){
    dye=outfit_boot?vec3(.235,.162,.195):(mage?vec3(.164,.126,.248):vec3(.118,.179,.266));
    if(!outfit_boot && UV.y<.48){
     dye=mage?vec3(.267,.172,.238):vec3(.258,.318,.391);
     dye=mix(dye,vec3(.946,.682,.295),max(piping(UV.y-.454,.009),piping(UV.y-.412,.004)));
    }
   }
   vec3 shadow=dye*vec3(.55,.57,.72)+vec3(.041,.022,.052);
   vec3 warm=dye*vec3(1.09,1.04,.94)+vec3(.098,.068,.024);
   float band=value+.18*wash;
   vec3 gouache=mix(shadow,dye,smoothstep(.07,.14,band));
   gouache=mix(gouache,warm,smoothstep(.58,.658,band));
   gouache+=.078*wash+.067*stroke+.033*dry;
   light_paint=mix(light_paint,gouache,custom_atlas?.49:.95);
  }
 }
 ALBEDO=light_paint*bounce_tint*mix(.82,1.,smoothstep(.0,.48,height));
}
