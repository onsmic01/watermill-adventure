shader_type spatial;
render_mode ambient_light_disabled,specular_disabled,cull_disabled;
uniform sampler2D clouds:filter_linear_mipmap,repeat_enable;
uniform float clock;
uniform float occupied=1.;
varying vec3 pos;
void vertex(){pos=VERTEX;}
float hash(vec2 p){return fract(sin(dot(p,vec2(23.71,51.213)))*4191.24);}
void fragment(){
 float t=UV2.x;
 vec2 p=pos.xz;
 vec2 v=UV;
 vec2 size=vec2(1.37,.84);
 vec3 stone=vec3(.78,.733,.65);
 if(t>.5 && t<1.5){
  size=vec2(1.07,.31);
  v.y+=.137;
  stone=vec3(.60,.515,.408)*mix(.69,1.,smoothstep(.0,.57,pos.y));
  if(UV.y<.164){stone=vec3(.818,.727,.59);size=vec2(1.22,.32);v.y=UV.y;}
 }else if(t>1.5 && t<2.5){
  size=vec2(1.22,1.);stone=vec3(.85,.785,.663);
 }else if(t>3.5){
  v.y=0.35;
  size=vec2(1.44,.69);stone=vec3(.816,.757,.656);
 }
 vec2 base=v/size;
 float rough=texture(clouds,p*.55).r-.5;
 base+=.018*(texture(clouds,v*.38).rg-.5);
 base.x+=.5*mod(floor(base.y),2.);
 vec2 st=fract(base);
 vec2 id=floor(base);
 vec2 dist=min(st,1.-st)*size;
 float edge=min(dist.x,dist.y);
 float wear=texture(clouds,v*.091).r-.5;
 float grout=smoothstep(.003,.032,edge+rough*.021);
 float grain=hash(floor(v*65.));
 float bevel=(1.-smoothstep(.025,.062,edge))*(st.x<.05||st.y<.075? .13:-.1);
 vec3 col=stone*(.933+.127*hash(id)+.24*wear+.135*rough+.079*(grain-.5)+bevel);
 col=mix(vec3(.48,.435,.385),col,grout);
 float ao=min(max(abs(p.x)-12.6,abs(p.y+17.5)-5.25),max(abs(p.x)-3.5,abs(p.y+15.75)-5.275));
 ao=min(ao,min(length(p-vec2(-12.16,-14.7))-3.1,length(p-vec2(12.12,-15.))-3.5));
 float sun=smoothstep(.23,.82,texture(clouds,p*.017+vec2(.01-clock*.006,.025)).r);
 ALBEDO=col*mix(vec3(.69,.77,.85),vec3(1.,.98,.95),sun)*mix(1.,mix(.82,1.,smoothstep(-.12,.74,ao)),occupied);
}
void light(){DIFFUSE_LIGHT+=ALBEDO*mix(vec3(.63,.72,.8),vec3(1.),ATTENUATION);}

