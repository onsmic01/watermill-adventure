global uniform vec4 solar_state;
global uniform vec2 art_wind;
// solar_state.z is monotone through daylight. Cloud shadows depend only
// on the game clock, never on gust speed, wind angle or animation time.
vec2 cloud_drift(){ return vec2(1.,.16)*solar_state.z*16.; }
global uniform vec3 art_tint;
vec2 wind_turn(vec2 v){
 return mat2(art_wind,vec2(-art_wind.y,art_wind.x))*v;
}
// cloud cover, retained wetness, gust strength, flash
global uniform vec4 climate;
float guild_night(){ return 1.-smoothstep(.16,.78,solar_state.x); }
vec3 time_light(vec3 c){
 float l=dot(c,vec3(.27,.61,.12));
 vec3 moon=mix(c,vec3(l),.26)*vec3(.52,.54,.63)+vec3(.037,.045,.061);
 vec3 warm=c*vec3(1.09,.94,.84)+vec3(.035,.012,.008);
 return art_tint*mix(moon,mix(c,warm,solar_state.y*(1.-climate.x)),solar_state.x);
}
vec3 indirect(){
 return mix(vec3(.87,.91,.98),vec3(.52,.55,.60),solar_state.x)
        -climate.x*vec3(.035,.018,.00);
}
// Preserve the painted surface colours while sampling Godot's actual shadow map.
void light(){
 float diffuse=.70+.30*max(dot(NORMAL,LIGHT),0.);
#ifdef PAINTED_FACADE
 // Simplified shadow hulls do not match the painted receiver. Retain
 // directional shading here and cast the hull onto the actual terrain.
 DIFFUSE_LIGHT+=LIGHT_COLOR*((.42+.26*diffuse)/PI);
#else
#ifdef PAINTED_PROP
 DIFFUSE_LIGHT+=mix(vec3(ATTENUATION),vec3(.76),float(waystone))*LIGHT_COLOR*(diffuse/PI);
#else
 DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*(diffuse/PI);
#endif
#endif
}
