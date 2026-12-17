shader_type spatial;
render_mode unshaded;
uniform float floor_y;
uniform float head_y;
varying float height;

void vertex(){
 vec4 world=MODEL_MATRIX*vec4(VERTEX,1.);
 height=world.y-floor_y;
 // Orthographic camera: keep the torso in front of tall blades without
 // changing the silhouette. The shoes still intersect water and grass.
 vec4 view=VIEW_MATRIX*world;
 view.z+=2.5*smoothstep(.21,.84,height);
 POSITION=PROJECTION_MATRIX*view;
}

void fragment(){
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec3 key=normalize(vec3(-.56,.88,.36));
 float diffuse=smoothstep(-.83,.77,dot(n,key));
 float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 float occlusion=1.-.18*(1.-smoothstep(.03,.29,abs(height-head_y+.37)));
 float foot_light=.83+.17*smoothstep(0.,.7,height);
 float value=(.625+.375*diffuse+.089*rim)*occlusion*foot_light;
 ALBEDO=vec3(value);
}
