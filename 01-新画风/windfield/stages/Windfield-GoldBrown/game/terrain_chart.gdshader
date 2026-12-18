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
 // Chart-only river. Broad bends meet with zero slope at their extrema.
 float center=-13.-12.*smoothstep(-194.,-140.,p.y)
              +10.*smoothstep(-140.,-81.,p.y)
              -8.*smoothstep(-81.,-35.,p.y)
              +7.5*smoothstep(-35.,19.,p.y)+20.*smoothstep(19.,86.,p.y);
 float width=2.2+.5*smoothstep(-175.,-35.,p.y)+.8*smoothstep(24.,76.,p.y);
 float shore=abs(p.x-center)-width;
 vec3 fleck=texture(grain,p/6.).rgb;
 vec3 pebble=texture(gravel,p/8.).rgb;
 float road=smoothstep(.17,.84,p.x>70.?m.a:texture(paving,p/192.+.5).r);
 // Blend several samples of the meadow at atlas scale to soften stretched patches.
 vec2 drift=texture(grain,p/65.).rg-.5;
 vec2 patch=p+drift*10.;
 vec3 pigment=textureLod(meadow,(vec2(47.,-69.)+vec2(34.,18.)*sin(patch*vec2(.029,.054)))/192.+.5,0.).rgb;
 vec3 grass=mix(m.rgb,pigment,.28+.4*smoothstep(0.,22.,max(p.x-182.,-89.-p.y)));
 grass=mix(grass,mix(pigment,vec3(.49,.69,.41),.55),.72);
 grass=mix(grass,vec3(.49,.69,.41),.33)+.09*(fleck.r-.5)+.09*drift.y;
 vec3 land=mix(grass,pebble,road);
 float grit=.48*fleck.r+.52*fleck.g;
 vec3 sand=mix(vec3(.56,.475,.355),vec3(.85,.77,.59),smoothstep(-.08,.68,shore+.1*(grit-.5)));
 land=mix(sand,land,max(road,smoothstep(.18,1.32,shore+.42*(grit-.5))));
 land=foundation(p,land,fleck);
 vec4 town=texture(town_art,town_uv(p));
 land=mix(land,town.rgb,town.a);
 vec3 water=mix(vec3(.17,.52,.53),vec3(.44,.76,.71),smoothstep(-3.,.0,shore));
 water+=.056*(fleck.g-.5);
 land=mix(land,water,1.-smoothstep(-.26,.18,shore));
 // Only the 30 px surround and its curved corners receive the gilt finish.
 vec2 edge=min(UV,1.-UV)*vec2(1280.,720.);
 float cut=min(min(edge.x,edge.y)-30.,length(edge)-65.);
 float gild=1.-smoothstep(-.12,.78,UV.y);
 float crown=1.-abs(UV.x*2.-1.);
 vec3 frame=mix(vec3(.02,.012,.008),vec3(.51,.315,.128),gild*gild);
 frame+=vec3(.25,.19,.069)*crown*crown*gild*gild+.032*(fleck.r-.5)*gild;
 COLOR=vec4(mix(frame,land,smoothstep(-.45,.45,cut)),1.);
}



