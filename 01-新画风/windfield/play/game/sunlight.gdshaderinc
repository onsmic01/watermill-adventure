global uniform vec4 solar_state;
// cloud cover, retained wetness, gust strength, flash
global uniform vec4 climate;
vec3 time_light(vec3 c){
 float l=dot(c,vec3(.27,.61,.12));
 vec3 moon=mix(c,vec3(l),.26)*vec3(.52,.54,.63)+vec3(.037,.045,.061);
 vec3 warm=c*vec3(1.09,.94,.84)+vec3(.035,.012,.008);
 return mix(moon,mix(c,warm,solar_state.y*(1.-climate.x)),solar_state.x);
}
vec3 indirect(){
 return mix(vec3(.87,.91,.98),vec3(.52,.55,.60),solar_state.x)
        -climate.x*vec3(.035,.018,.00);
}
// Preserve the painted surface colours while sampling Godot's actual shadow map.
void light(){
 float diffuse=.70+.30*max(dot(NORMAL,LIGHT),0.);
 DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*(diffuse/PI);
}

