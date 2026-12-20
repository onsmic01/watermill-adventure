shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D wash : filter_linear, repeat_disable;
uniform vec2 offset;
uniform vec2 axis;
uniform float depth;
void vertex(){
 // Give each strip of paint the depth of the path it describes.
 vec2 q=UV-vec2(.5)+offset;
 float along=clamp(dot(q,axis),0.,1.);
 VERTEX.z+=along*depth;
}
void fragment(){
 vec4 ink=texture(wash,UV);
 if(ink.a<.008)discard;
 ALBEDO=ink.rgb/max(.05,ink.a);
 ALPHA=ink.a;
}
