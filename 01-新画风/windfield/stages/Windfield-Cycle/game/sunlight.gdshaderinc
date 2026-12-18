// x daylight, y low sun, z east/west direction, w elevation
global uniform vec4 solar_state;
vec3 time_light(vec3 c){
 float l=dot(c,vec3(.27,.61,.12));
 vec3 moon=mix(c,vec3(l),.43)*vec3(.27,.40,.59)+vec3(.009,.019,.057);
 vec3 warm=c*vec3(1.16,.84,.65)+vec3(.065,.021,.012);
 return mix(moon,mix(c,warm,solar_state.y),solar_state.x);
}

