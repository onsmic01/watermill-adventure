#include "res://map_source.gdshaderinc"
#include "res://plots.gdshaderinc"
uniform bool has_water_layer=false;
uniform sampler2D painted_water:filter_nearest,repeat_disable;
uniform sampler2D town_art:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D gravel:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D paving:filter_linear_mipmap,repeat_disable;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
vec3 atlas_land(vec2 p){
 vec4 m=meadow_at(p);
 // Chart-only river. Broad bends meet with zero slope at their extrema.
 float center=-13.-12.*smoothstep(-194.,-140.,p.y)
              +10.*smoothstep(-140.,-81.,p.y)
              -8.*smoothstep(-81.,-35.,p.y)
              +7.5*smoothstep(-35.,19.,p.y)+20.*smoothstep(19.,86.,p.y);
 float width=2.2+.5*smoothstep(-175.,-35.,p.y)+.8*smoothstep(24.,76.,p.y);
 float shore=abs(p.x-center)-width;
 vec4 topo=textureLod(relief,terrain_uv(p),0.);
 shore=mix(shore,topo.a,smoothstep(166.,192.,-p.y));
 if(has_water_layer && textureLod(painted_water,terrain_uv(p),0.).r>.5) shore=topo.a;
 vec3 fleck=texture(grain,p/6.).rgb;
 vec3 pebble=texture(gravel,p/8.).rgb;
 float road=smoothstep(.17,.84,(p.x>70. || p.y< -96.)?m.a:texture(paving,p/192.+.5).r);
 // Blend several samples of the meadow at atlas scale to soften stretched patches.
 vec2 drift=texture(grain,p/65.).rg-.5;
 vec2 patch=p+drift*10.;
 vec3 pigment=textureLod(meadow,(vec2(47.,-69.)+vec2(34.,18.)*sin(patch*vec2(.029,.054)))/192.+.5,0.).rgb;
 vec3 grass=mix(m.rgb,pigment,.28+.4*smoothstep(0.,22.,max(p.x-182.,-89.-p.y)));
 grass=mix(grass,mix(pigment,vec3(.49,.69,.41),.55),.72);
 grass=mix(grass,vec3(.49,.69,.41),.33)+.09*(fleck.r-.5)+.09*drift.y;
 vec3 land=mix(grass,pebble,road);
 float north=smoothstep(183.,217.,-p.y);
 land*=1.+north*clamp(.014*(topo.x-16.)+.24*topo.y+.31*topo.z,-.32,.33);
 land=mix(land,vec3(.71,.56,.38),north*(1.-road)*smoothstep(.82,1.6,length(topo.yz)));
 if(p.x>398.){
  float wall=smoothstep(.6,1.15,length(topo.yz));
  land=mix(land,vec3(.68,.72,.40)+.12*(fleck-.5),.58*cliff_shelf(p,topo.x));
  land=mix(land,vec3(.29,.36,.36)+.07*fleck.rgb,wall);
 }
 float grit=.48*fleck.r+.52*fleck.g;
 vec3 sand=mix(vec3(.56,.475,.355),vec3(.85,.77,.59),smoothstep(-.08,.68,shore+.1*(grit-.5)));
 land=mix(sand,land,max(road,smoothstep(.18,1.32,shore+.42*(grit-.5))));
 land=foundation(p,land,fleck);
 vec4 town=texture(town_art,town_uv(p));
 town.a*=old_east_end(p);
 land=mix(land,town.rgb,town.a);
 vec3 water=mix(vec3(.17,.52,.53),vec3(.44,.76,.71),smoothstep(-3.,.0,shore));
 water+=.056*(fleck.g-.5);
 land=mix(land,water,1.-smoothstep(-.26,.18,shore));
 return land;
}
