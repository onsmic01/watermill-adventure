// Same north-road stone courses for the guild and all four market doors.
uniform sampler2D paving:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
vec3 dressed_step(float x,float v,float lip,float shade){
 vec2 uv=(vec2(2714.,240.)+vec2(x,v))/vec2(5760.,4608.);
 vec3 brick=textureLod(paving,uv,0.).rgb;
 return brick*vec3(1.13,1.085,1.01)*shade+vec3(.12,.11,.085)*lip;
}