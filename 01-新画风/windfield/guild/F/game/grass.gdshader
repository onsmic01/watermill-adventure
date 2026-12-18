shader_type spatial;
render_mode ambient_light_disabled,specular_disabled,cull_disabled;
#include "res://light.gdshaderinc"
uniform float wind;
uniform bool high_grass=true;
uniform vec2 trail[8];
varying vec3 tint;
void vertex(){
 vec2 p=VERTEX.xz+MODEL_MATRIX[3].xz;
 vec4 m=textureLod(meadow,p/96.+.5,0.);
 float t=UV.y;
 float h=VERTEX.y*(1.-smoothstep(.09,.83,m.a+.24*(COLOR.b-.5)));
 float base=.49*sin(p.x*.22)*cos(p.y*.19)+.20*sin(.38*p.y+.14*p.x);
 base*=smoothstep(0.,4.,max(abs(p.x)-18.3,abs(p.y+15.6)-10.));
 float footprint=max(abs(p.x)-15.83,abs(p.y+17.42)-7.9);
 float entry=max(abs(p.x)-4.05,abs(p.y+8.)-2.14);
 footprint=min(footprint,length(vec2(abs(p.x)-12.05,p.y+15.04))-6.0);
 h*=smoothstep(-.18,.76,min(footprint,entry)+.5*(COLOR.b-.5));
 float sun=light_at(p);
 float patch=textureLod(clouds,p*.077,0.).r;
 float flow=textureLod(clouds,p*.055-vec2(clock*.128,clock*.023),0.).r;
 float gust=smoothstep(.32,.9,flow);
 float flutter=sin(dot(p,vec2(3.3,-2.1))-clock*5.+COLOR.g*1.5);
 float wave=(gust+.12*flutter+.16*sin(p.x*1.5+p.y*.86-clock*3.+patch*4.))*wind;
 vec2 d=p-feet;
 float bend=0.;
 vec2 away=vec2(0.);
 if(dot(d,d)<56.){
  for(int i=0;i<8;i++){
   vec2 r=p-trail[i];
   float force=(1.-smoothstep(.02,.62,dot(r,r)))*(1.-float(i)*.125);
   if(force>bend){bend=force;away=r;}
  }
 }
 // Broad islands with uneven margins. Keep the worn track clear.
 float swath=textureLod(clouds,p*vec2(.024,.039)+vec2(.387,.623),0.).r;
 float margin=textureLod(clouds,p*.18,0.).r;
 float tall=high_grass?smoothstep(.44,.74,swath*.74+.18*patch+.08*margin):0.;
 tall*=1.-smoothstep(.0,.26,m.a);
 h*=(.76+.36*patch)*(1.+tall*(.93+.53*COLOR.b));
 float tilt=(.06+.68*COLOR.g+.23*patch)*(1.-.55*tall);
 wave*=1.-.21*tall;
 VERTEX.x+=UV.x*(h>.01?1.:0.)+h*t*(tilt+.48*wave*t);
 VERTEX.z-=h*t*(.16+.12*wave);
 VERTEX.xz+=away*bend*h*t*2.25;
 VERTEX.y=base-.026+h*t*(1.-.17*wave*t-.64*bend);
 vec3 col=lit(m.rgb,p,sun)*mix(vec3(1.),vec3(.68,.76,.76)+vec3(.37,.24,.17)*t,tall);
 float contrast=mix(.27,.94,sun);
 float paint=(COLOR.r-.5)*.38+.24*t-.175+.045*wave+.12*(patch-.55);
 tint=col*(1.+contrast*paint-.24*bend)+vec3(.036,.039,.028)*t*sun;
}
void fragment(){ALBEDO=tint;}




void light(){
 DIFFUSE_LIGHT += ALBEDO * 1.11 * mix(vec3(.59,.7,.78),vec3(1.),ATTENUATION);
}



