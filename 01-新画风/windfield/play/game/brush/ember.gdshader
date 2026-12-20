shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D turbulence : filter_linear, repeat_enable;
uniform vec3 direction;
uniform float age;
uniform float burst;
uniform float trail;
varying vec3 axis;
void vertex(){
 axis=mat3(VIEW_MATRIX)*direction;
}
// RG stores adjacent lattice slices. Hardware filtering handles the other axes.
float gas(vec3 p){
 vec3 i=floor(p), f=fract(p);
 f=f*f*(3.-2.*f);
 vec2 uv=i.xy+vec2(37.,17.)*i.z+f.xy;
 vec2 n=textureLod(turbulence,(uv+.5)/128.,0.).rg;
 return mix(n.r,n.g,f.z);
}
void fragment(){
 vec2 xy=UV*2.-1.;
 xy.y=-xy.y;
 bool blast=burst>=0.;
 float t=max(0.,burst);
 float life=1.-smoothstep(.56,1.22,t);
 float span=blast ? 1. : 1.85;
 vec3 ray=vec3(xy*span,0.);
 float expansion=.16+.58*(1.-exp(-7.*t));
 float heat=blast ? exp(-4.3*t) : 1.;
 float glow=0.;
 float soot=0.;
 float rad=blast ? expansion : .36;
 float d=length(ray.xy);
 vec3 lift=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
 if(blast || length(ray.xy+axis.xy*trail*.5)<.62+trail*.5){
  for(int i=0;i<13;i++){
   vec3 q=ray;
   q.z=(float(i)-6.)*.104;
   if(!blast) q.z-=axis.z*trail*.5;
   float back=blast ? 0. : clamp(-dot(axis,q),0.,trail);
   vec3 offset=q+axis*back;
   float tail=back/1.24;
   float r=rad*(1.-.84*tail);
   if(length(offset)>r*1.57)continue;
   vec3 flow=mat3(INV_VIEW_MATRIX)*(q+(blast ? -lift*t*.54 : axis*age*1.67))/rad;
   float n=.57*gas(flow*2.6)+.29*gas(flow*5.7+age)+.14*gas(flow*12.-age*2.);
   float density=max(0.,1.-length(offset)/r+(n-.5)*1.32);
   float hot=density*(1.-.85*tail);
   glow+=hot*hot*.53;
   soot+=density*.32;
  }
 }
 float energy=glow*heat*(blast ? 4.8 : 1.);
 float halo=exp(-d*d/(rad*rad*1.82))*heat;
 vec3 flame=mix(vec3(.74,.065,.006),vec3(1.,.48,.038),smoothstep(.012,.36,energy));
 flame=mix(flame,vec3(1.,.98,.76),smoothstep(.28,1.14,energy));
 float fire=1.-exp(-energy*6.);
 float smoke=blast ? min(.68,soot)*smoothstep(.09,.46,t)*life : 0.;
 float a=fire+smoke*(1.-fire);
 vec3 rgb=mix(vec3(.18,.155,.139),vec3(.42,.37,.34),clamp(xy.y+.52,0.,1.))*smoke*(1.-fire)+flame*fire;
 float veil=halo*(1.-a)*.41;
 ALBEDO=(rgb+vec3(1.,.36,.045)*veil)/max(.001,a+veil);
 ALPHA=clamp(a+veil,0.,1.)*life;
}
