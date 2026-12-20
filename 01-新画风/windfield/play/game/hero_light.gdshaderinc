#include "res://light.gdshaderinc"
vec3 hero_sun(){return vec3(solar_state.z,max(.55,solar_state.w),-.42);}
vec3 sky_paint(vec3 paint,float sun,float cover){
 return mix(mix(paint*vec3(.75,.81,.94),vec3(.235,.365,.326),.39),paint,sun)*mix(vec3(1.),vec3(.48,.63,.69),cover);
}
float tree_at(vec2 p){
 vec2 axis=normalize(vec2(-solar_state.z,.42));
 float reach=mix(1.42,.32,smoothstep(.62,1.35,solar_state.w));
 vec2 drift=textureLod(clouds,p*.25,0.).rg-.5;
 float cover=grove_cover(p+drift*.63+vec2(1.35,.62)-axis*reach*2.1);
 return max(textureLod(placed_cover,cover_uv(p+drift*.52-axis*reach*2.7),0.).r,cover);
}
