shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://light.gdshaderinc"
uniform sampler2D fabric:source_color,filter_linear_mipmap_anisotropic,hint_default_white;
uniform vec4 pigment:source_color=vec4(1.);
uniform float wind;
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
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face_mm=(world_to_head*vec4(world,1.)).xyz*1000.;
 vec2 p=world.xz;
 height=VERTEX.y;
 float patch=textureLod(clouds,p*.077,0.).r;
 float wave=meadow_wave(p,patch,.5,wind);
 float ripple=sin(clock*5.2+world.y*7.+p.x*2.-p.y);
 float flutter=UV2.x*(.135*wave+.036*wind*ripple);
 if(garment==4)flutter*=.53;
 if(garment!=3)world+=vec3(flutter,.18*abs(flutter),-.25*flutter);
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
 vec2 cast_dir=-sun_ray.xz/sun_ray.y;
 float gap=world.y-base_y-dot(slope,world.xz-MODEL_MATRIX[3].xz);
 shadow_sample=world.xz+cast_dir*clamp(gap/max(.55,1.+dot(slope,cast_dir)),0.,4.);
 bounce_tint=mix(vec3(1.),hillside(slope),.32-.17*smoothstep(.0,1.3,height));
}
uniform bool portrait;
uniform bool trim;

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
 float sun=light_at(shadow_sample);
 float cover=tree_at(shadow_sample);
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 float key=smoothstep(-.22,.70,dot(n,normalize(sun_ray))+.075*wash);
 float exposure=sun*(1.-cover);
 vec3 light_paint=sky_paint(paint,sun,cover);
 vec3 facing=mix(vec3(.77,.84,.93),vec3(1.12,1.065,.985),key);
 light_paint*=mix(vec3(1.),facing,exposure*(portrait?.74:1.));
 ALBEDO=light_paint*bounce_tint*mix(.82,1.,smoothstep(.0,.48,height));
}
