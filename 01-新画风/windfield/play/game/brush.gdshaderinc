// Dabs anchored to material coordinates, independent of the camera.
float fleck(vec2 p){
 vec3 v=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
 v+=dot(v,v.yzx+19.19);
 return fract((v.x+v.y)*v.z);
}
float wash(vec2 uv){
 vec2 p=floor(uv), f=fract(uv);
 f=f*f*(3.-2.*f);
 return mix(mix(fleck(p),fleck(p+vec2(1.,0.)),f.x),
            mix(fleck(p+vec2(0.,1.)),fleck(p+1.),f.x),f.y)-.5;
}
float cut(float x,float e,float feather){
 float w=feather+min(fwidth(x)*.42,feather*3.);
 return smoothstep(e-w,e+w,x);
}
