#define PAINTED_FACADE
#include "res://light.gdshaderinc"
uniform float building_unit=1.;
// Compress the painted highlights before adding window and lantern light.
vec3 building_light(vec3 surface,vec3 world,float inside){
 float sun=mix(.5,light_at(world.xz),.63);
 vec3 tint=mix(vec3(.76,.83,.94),vec3(1.12,1.065,.98),sun);
 float value=dot(surface,vec3(.27,.61,.12));
 float matte=smoothstep(.35,.95,value)*(1.-inside);
 surface=mix(surface,vec3(value),.09*matte)*(1.-.16*matte);
 return time_light(surface)*mix(tint,vec3(1.),inside*.78);
}
vec3 building_fill(float inside){
 // Diffuse skylight remains when direct sun is blocked by clouds or a roof.
 vec3 fill=indirect()+vec3(.29,.27,.235)*solar_state.x;
 fill+=vec3(.08,.09,.11)*climate.x*solar_state.x;
 return mix(fill,vec3(.95),max(inside*.76,guild_night()));
}
