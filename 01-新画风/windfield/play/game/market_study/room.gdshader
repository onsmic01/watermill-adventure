shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D art:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D depth_map:filter_nearest,repeat_disable;
uniform vec2 feet;
uniform float span;
void fragment(){
 vec2 uv=(UV-.5)*(100./span)+.5;
 vec4 tile=texture(art,uv);
 vec2 packed_z=texture(depth_map,uv).rg;
 float z=(.5-dot(packed_z,vec2(256.,1.))/257.)*44.;
 vec2 gap=(uv-.5)*span-feet;
 float contact=exp(-dot(gap*vec2(1.38,2.8),gap*vec2(1.38,2.8)));
 vec3 bg=mix(vec3(.105,.13,.147),vec3(.038,.052,.068),smoothstep(.2,.84,length(uv-.5)));
 float mask=smoothstep(.36,.64,tile.a);
 ALBEDO=mix(bg,tile.rgb*(1.-.37*contact),mask);
 vec4 clip=PROJECTION_MATRIX*vec4(VERTEX.xy,VERTEX.z+mix(-18.,z,step(.5,mask)),1.);
 DEPTH=clip.z/clip.w*.5+.5;
}
