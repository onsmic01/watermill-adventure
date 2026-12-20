shader_type canvas_item;
render_mode unshaded;

uniform sampler2D paving:source_color,filter_linear_mipmap_anisotropic,repeat_disable;

// Coordinates in the 1254 px guild painting, measured from the left porch.
// The projected cross-street pitch is sin(42 deg) * tan(.23) * .77/.715.
vec3 stair_course(vec3 original,vec2 p){
 float h=p.y-.105*(p.x-170.);
 if(h<90. || h>224.) return original;
 // Top, nosing and bottom in the painting, then top and bottom in town.png.
 vec3 level=vec3(90.,116.,130.);
 vec2 row=vec2(74.,114.);
 vec4 sides=vec4(126.,113.,286.,277.);
 if(h>=189.){
  level=vec3(189.,206.,224.);
  row=vec2(198.,237.);
  sides=vec4(89.,80.,267.,259.);
 }else if(h>=159.){
  level=vec3(159.,174.,189.);
  row=vec2(154.,194.);
  sides=vec4(101.,91.,274.,266.);
 }else if(h>=130.){
  level=vec3(130.,145.,159.);
  row=vec2(239.,277.);
  sides=vec4(113.,101.,277.,274.);
 }
 float t=clamp((h-level.x)/(level.y-level.x),0.,1.);
 float face=clamp((h-level.y)/(level.z-level.y),0.,1.);
 float left=mix(sides.x,sides.y,t);
 float right=mix(sides.z,sides.w,t);
 float edge=min(p.x-left,right-p.x);
 float mask=smoothstep(-1.,1.,edge)*smoothstep(0.,1.5,p.y-.098*(p.x-152.)-89.);
 // Match the road's 48 texels per game unit and stagger from its original atlas.
 float x=214.7+1.42*(p.x-170.+.32*(level.y-206.)+5.*(t-1.));
 // Keep edge courses inside the paved strip, with no verge on the steps.
 if(h<130.) x=mix(122.,351.,clamp((p.x-left)/(right-left),0.,1.));
 else if(h<159.) x+=20.;
 else if(h<189.) x+=6.;
 else x-=10.;
 float v=mix(row.x+2.,row.y-6.,t)-face*11.;
 vec2 uv=(vec2(2714.,240.)+vec2(x,v))/vec2(5760.,4608.);
 vec3 brick=textureLod(paving,uv,0.).rgb;
 float lip=smoothstep(level.y-1.4,level.y,h)*(1.-smoothstep(level.y,level.y+1.,h));
 float shade=mix(1.,.82,smoothstep(level.y,level.y+1.4,h))-.105*face;
 shade*=mix(.78,1.,smoothstep(0.,8.,h-level.x));
 shade*=mix(.69,1.,smoothstep(0.,18.,p.x-left));
 shade*=mix(.86,1.,smoothstep(0.,7.,right-p.x));
 vec3 top=brick*vec3(1.13,1.085,1.01)*shade+vec3(.12,.11,.085)*lip;
 return mix(original,top,mask);
}
void fragment(){
 vec2 p=UV*1254.-vec2(350.,960.);
 float taper=smoothstep(80.,118.,p.y)*(1.-smoothstep(131.,161.,abs(p.x-172.)));
 p.y-=.064*(p.x-170.)*taper;
 vec4 paint=texture(TEXTURE,(p+vec2(350.,960.))/1254.);
 vec3 finish=paint.rgb*vec3(.95,.97,1.);
 if(p.y>80. && p.x>36. && p.x<322.) finish=stair_course(finish,p);
 COLOR=vec4(finish,paint.a);
}
