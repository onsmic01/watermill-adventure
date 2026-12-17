shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://light.gdshaderinc"
#include "res://plots.gdshaderinc"
uniform sampler2D gravel:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving:filter_linear,repeat_disable;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
varying vec2 pos;
void vertex(){pos=VERTEX.xz; VERTEX.y=grade(pos,VERTEX.y).x;}
void fragment(){
 vec4 m=meadow_at(pos);
 vec3 pebbles=texture(gravel,pos/8.).rgb;
 float stones=smoothstep(.2,.95,pos.x>70.?m.a:texture(paving,pos/192.+.5).r);
 vec3 surface=mix(m.rgb,pebbles,stones);
 vec4 bank=texture(relief,terrain_uv(pos));
 vec3 fleck=texture(grain,pos/6.).rgb;
 float grit=.48*fleck.r+.52*fleck.g;
 float dust=.15*(fleck.g-.5)+.091*(fleck.b-.5)+.075*(fleck.r-.5);
 surface+=dust*(1.-stones)*smoothstep(.05,.94,m.a);
 float wet=smoothstep(.02,.44,bank.a+.12*(grit-.5));
 vec3 sand=mix(vec3(.49,.44,.33),vec3(.82,.745,.55),wet);
 sand+=dust+.35*(pebbles-vec3(.72,.68,.59));
 surface=mix(sand,surface,max(stones,smoothstep(.31,1.26,bank.a+.52*(grit-.5))));
 surface=foundation(pos,surface,fleck);
 ALBEDO=lit(surface,pos,light_at(pos))*hillside(bank.gb);
}
