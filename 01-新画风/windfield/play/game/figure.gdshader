shader_type spatial;
render_mode ambient_light_disabled,specular_disabled,cull_disabled;
#include "res://light.gdshaderinc"
uniform sampler2D fabric:source_color,filter_linear_mipmap_anisotropic,hint_default_white;
uniform vec4 pigment:source_color=vec4(1.);
uniform float wind;
varying vec3 daylight;
varying float height;
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec2 p=world.xz;
 height=VERTEX.y;
 float patch=textureLod(clouds,p*.077,0.).r;
 float wave=meadow_wave(p,patch,.5,wind);
 float ripple=sin(clock*5.2+world.y*7.+p.x*2.-p.y);
 float flutter=UV2.x*(.135*wave+.036*wind*ripple);
 world.xz+=wind_turn(vec2(flutter,-.25*flutter));
 world.y+=.18*abs(flutter);
 VERTEX=(inverse(MODEL_MATRIX)*vec4(world,1.)).xyz;
 vec2 drift=textureLod(clouds,p*.25,0.).rg-.5;
 float cover=textureLod(shade_map,(p+drift*.63+vec2(96.,192.))/vec2(480.,288.),0.).r;
 daylight=mix(vec3(.77,.84,.94),vec3(1.025,.995,.95),light_at(p));
 daylight*=mix(vec3(1.),vec3(.93,.94,.95),cover*smoothstep(-197.,-192.,p.y));
}
uniform bool portrait;
uniform bool textured;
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
 }else{
  // Blend embroidery into aged brass at distance.
  if(trim){
   vec3 brass=mix(vec3(.73,.59,.35),vec3(.51,.415,.29),far_mix);
   c=mix(c,brass,.22+.68*far_mix);
  }
  else c=mix(c,vec3(.39,.40,.42),.052+.085*far_mix);
 }
 float lum=dot(c,vec3(.30,.59,.11));
 vec3 paint=mix(c,vec3(lum),.105+.042*far_mix);
 float light=smoothstep(.20,.84,lum+wash*.08);
 vec3 ink=vec3(.048,.065,.086)*(1.-lum);
 vec3 tint=mix(vec3(.97,1.01,1.045),vec3(1.035,1.,.934),light);
 float grain=portrait?.49:1.;
 paint=(paint*tint+ink)*(1.+mark*grain);
 paint+=vec3(.078,.064,.043)*max(0.,stroke+.55*wash)*grain;
 ALBEDO=mix(vec3(1.53,1.32,1.11),vec3(1.),solar_state.x)*time_light(paint*daylight*mix(.86,1.,smoothstep(.0,.45,height)));
 EMISSION=ALBEDO*indirect();
}

