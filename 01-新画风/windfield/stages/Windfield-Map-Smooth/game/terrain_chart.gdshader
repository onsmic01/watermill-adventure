shader_type canvas_item;
render_mode unshaded;
#include "res://map_source.gdshaderinc"
#include "res://plots.gdshaderinc"
uniform sampler2D town_art:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D gravel:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D paving:filter_linear_mipmap,repeat_disable;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform vec2 origin;
uniform float map_scale;
void fragment(){
 vec2 p=(UV*vec2(1280.,720.)-origin)/map_scale;
 vec4 m=meadow_at(p);
 vec4 bank=texture(relief,terrain_uv(p));
 // Generalize the southern bends on the chart only, keeping the ford in place.
 float south=smoothstep(-47.,-26.,p.y);
 float center=-23.+7.5*smoothstep(-35.,19.,p.y)+20.*smoothstep(19.,86.,p.y);
 float width=2.7+.8*smoothstep(24.,76.,p.y);
 bank.a=mix(bank.a,abs(p.x-center)-width,south);
 vec3 fleck=texture(grain,p/6.).rgb;
 vec3 pebble=texture(gravel,p/8.).rgb;
 float road=smoothstep(.17,.84,p.x>70.?m.a:texture(paving,p/192.+.5).r);
 // Blend several samples of the meadow at atlas scale to soften stretched patches.
 vec2 drift=texture(grain,p/65.).rg-.5;
 vec2 patch=p+drift*10.;
 vec3 pigment=textureLod(meadow,(vec2(47.,-69.)+vec2(34.,18.)*sin(patch*vec2(.029,.054)))/192.+.5,0.).rgb;
 vec3 grass=mix(m.rgb,pigment,.28+.4*smoothstep(0.,22.,max(p.x-182.,-89.-p.y)));
 float west=(1.-smoothstep(10.,90.,p.x))*smoothstep(-45.,12.,p.y);
 grass=mix(grass,mix(pigment,vec3(.49,.69,.41),.55),.72*west);
 grass=mix(grass,vec3(.49,.69,.41),.33)+.09*(fleck.r-.5)+.09*drift.y;
 vec3 land=mix(grass,pebble,road);
 float grit=.48*fleck.r+.52*fleck.g;
 vec3 sand=mix(vec3(.56,.475,.355),vec3(.85,.77,.59),smoothstep(-.08,.68,bank.a+.1*(grit-.5)));
 land=mix(sand,land,max(road,smoothstep(.18,1.32,bank.a+.42*(grit-.5))));
 land=foundation(p,land,fleck);
 vec4 town=texture(town_art,town_uv(p));
 land=mix(land,town.rgb,town.a);
 vec3 water=mix(vec3(.17,.52,.53),vec3(.44,.76,.71),smoothstep(-3.,.0,bank.a));
 water+=.056*(fleck.g-.5);
 land=mix(land,water,1.-smoothstep(-.26,.18,bank.a));
 COLOR=vec4(land,1.);
}


