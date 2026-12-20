// Replace the stretched skin texels on the shirt side of the seam.
vec3 underarm(vec3 base,vec2 seam){
 float shadow=seam.y;
 vec3 lining=mix(vec3(.91,.79,.70),vec3(.68,.51,.42),shadow);
 return mix(base,lining,1.-smoothstep(.04,.91,seam.x));
}
