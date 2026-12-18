shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D artwork:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D clouds:filter_linear_mipmap,repeat_enable;
uniform float clock;
uniform float opacity=1.;
void fragment(){
 vec4 art=texture(artwork,UV);
 vec2 pos=vec2((UV.x-.5)*31.906,-10.-(0.932-UV.y)*13.);
 float c=texture(clouds,pos*.017+vec2(.01-clock*.006,.025)).r;
 float l=smoothstep(.23,.82,c);
 vec3 col=mix(art.rgb,vec3(dot(art.rgb,vec3(.299,.587,.114))),.135);
 ALBEDO=col*mix(vec3(.69,.78,.87),vec3(.95,.985,.95),l)+vec3(.018,.034,.028);
 ALPHA=art.a*opacity;
}
