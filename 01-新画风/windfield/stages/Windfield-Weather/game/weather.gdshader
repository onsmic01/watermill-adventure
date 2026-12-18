shader_type canvas_item;
render_mode unshaded;
uniform sampler2D world:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D wind:filter_linear,repeat_enable;
uniform vec4 sky; // overcast, mist, rain, storm
uniform float daylight;
uniform float flash;
uniform float seconds;
uniform vec2 focus;
uniform vec2 extent;

vec3 random3(vec2 cell){
 vec3 p=fract(cell.xyx*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yxz+33.33);
 return fract((p.xxy+p.yzz)*p.zyx);
}
float streaks(vec2 coord,float speed,float scale,float slant,float density){
 vec2 p=coord*scale;
 p.x+=slant*p.y;
 p.y-=seconds*speed;
 p/=vec2(26.,91.);
 p.y+=fract(floor(p.x)*.618)*15.;
 vec3 n=random3(floor(p));
 vec2 d=fract(p)-.5-(n.xy-.5)*vec2(.88,.53);
 float w=1.-smoothstep(.001,.043,abs(d.x));
 float tail=1.-smoothstep(.0,(.07+.13*sky.z)*(.6+.4*n.x),abs(d.y));
 return w*tail*smoothstep(n.z-.06,n.z+.06,density);
}
void fragment(){
 vec3 c=texture(world,SCREEN_UV).rgb;
 vec2 at=focus+(UV-.5)*extent;
 float clouds=sky.x;
 float drops=sky.z;
 vec3 cool=mix(c,vec3(dot(c,vec3(.26,.63,.11))),.20)*vec3(.61,.69,.81);
 c=mix(c,cool,clouds*(.48+.52*daylight));
 vec2 breeze=vec2(-seconds*.43,seconds*.12);
 float f=texture(wind,(at+breeze)*.032).r;
 float g=texture(wind,(at+1.54*breeze)*vec2(.065,.138)).g;
 float veil=.68+.33*(1.-UV.y)+.57*(f-.5)+.25*(g-.5);
 float clear=1.-smoothstep(.02,.33,length((UV-.5)*vec2(1.6,1.)));
 float mist=clamp(sky.y*(veil-.34*clear),0.,.95);
 vec3 haze=mix(vec3(.32,.40,.47),vec3(.83,.87,.87),daylight);
 c=mix(c,haze,mist);
 if(drops>.001){
  vec2 pixel=vec2(UV.x*extent.x/extent.y*1.494,UV.y)*720.;
  float tilt=.095+sky.w*.27+.043*sin(seconds*.68);
  float rain=streaks(pixel,881.,1.5,tilt,drops*.86)*.32;
  rain+=streaks(pixel+242.,987.,1.,tilt+.025,drops*.69)*.44;
  rain+=streaks(pixel-172.,1020.,.71,tilt+.046,drops*.27)*.50;
  c=mix(c,vec3(.83,.91,1.),rain*smoothstep(0.,.25,drops)*(.72+.28*daylight));
 }
 c+=flash*vec3(.34,.39,.5)*(.86-.45*UV.y+.28*f);
 COLOR=vec4(c,1.);
}
