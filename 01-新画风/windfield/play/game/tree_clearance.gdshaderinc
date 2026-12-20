// Test in orthographic view units, once for the whole instance. The
// player circle is independent of window aspect ratio and camera zoom.
const float guard_radius=1.90;
const float occluder_fade=.76;
float whole_fade(vec3 center,vec2 half_span,float in_front){
 vec2 outside=max(abs(center.xy)-half_span,vec2(0.));
 return occluder_fade*(1.-smoothstep(guard_radius-.18,guard_radius+.08,length(outside)))*smoothstep(.0,.35,in_front);
}
