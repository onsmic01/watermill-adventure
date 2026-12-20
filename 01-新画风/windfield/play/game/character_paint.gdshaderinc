// The silhouette pass handles blur. Keep the atlas sharp at UV seams.
vec3 pigment_sample(vec2 uv){
 return texture(atlas,uv,-.35).rgb;
}
vec3 painted_finish(vec3 color,vec2 uv,float key,float facing){
 if(paint_mode==0)return color;
 float grain=wash(uv*vec2(80.,26.));
 float band=key+.16*grain;
 vec3 planes=mix(vec3(.62,.64,.80),vec3(1.),cut(band,.10,.053));
 planes=mix(planes,vec3(1.09,1.04,.94),cut(band,.62,.043));
 if(paint_mode==1)return color*mix(vec3(1.),planes,.38);
 float strokes=.09*grain+.048*wash(uv*vec2(173.,42.));
 vec3 result=color*mix(vec3(1.),planes+strokes,.56);
 float rim=(1.-smoothstep(.015,.34,abs(facing)))*(1.-.82*smoothstep(.19,.68,color.r));
 result=mix(result,vec3(.042,.033,.058),.17*rim);
 return result*.973+vec3(.009,.007,.010);
}
