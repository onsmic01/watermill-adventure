shader_type spatial;
uniform bool study=false;
render_mode unshaded,cull_disabled;
#include "res://sculpt.gdshaderinc"
uniform sampler2D atlas:source_color,filter_linear_mipmap_anisotropic;

// UV2 is a landmark chart in millimetres. Leave the diffuse atlas intact at zero.
void vertex(){
 vec2 p=1000.*(UV2-vec2(.15,.20));
 vec2 eye=p-vec2(sign(p.x)*46.,17.);
 float r=length(eye*vec2(1.,.86));
 float grow=.27*sculpt5.z*(1.-smoothstep(9.,23.,r))
           +.36*sculpt5.w*(1.-smoothstep(3.,11.,r));
 vec3 offset=sculpt_offset(UV2,COLOR.r);
 offset+=sculpt_axes*vec3(eye*grow*COLOR.r*.001,0.);
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+offset*COLOR.g;
 VERTEX=(inverse(MODEL_MATRIX)*vec4(world,1.)).xyz;
}
#include "res://brush.gdshaderinc"
uniform int paint_mode=0;
void fragment(){
 vec3 skin=texture(atlas,UV).rgb;
 vec2 p=1000.*(UV2-vec2(.15,.20));
 vec2 eye=vec2(abs(p.x)-46.,p.y-17.);
 // Keep the tiny painted highlights soft at portrait scale.
 vec3 soft=textureLod(atlas,UV,3.0).rgb;
 skin=mix(skin,soft,.60*falloff(p+vec2(0.,20.),vec2(10.,9.))+.72*falloff(p-vec2(19.,-69.),vec2(10.,9.)));
 float pigment=1.-smoothstep(.27,.84,skin.g);
 float brow=falloff(eye-vec2(0.,42.),vec2(31.,9.))*pigment;
 float cheek=falloff(eye+vec2(1.,32.),vec2(23.,13.));
 float lip=falloff(p+vec2(0.,51.),vec2(22.,5.));
 float iris=1.-smoothstep(11.,16.,length(eye*vec2(1.,.83)));
 float light=iris*smoothstep(.68,.94,skin.b);
 float lash=falloff(eye-vec2(0.,15.),vec2(28.,7.))*pigment;
 vec3 c=mix(skin,sculpt11.y>0.?skin.bgr:skin.grb,abs(sculpt11.y)*iris);
 c*=1.-.57*brow*sculpt11.x-.64*lash*sculpt11.w;
 c+=light*sculpt11.z*.70;
 c*=1.-vec3(.014,.14,.045)*cheek*(.30+sculpt10.z);
 c*=1.-vec3(.04,.42,.27)*lip*sculpt9.w;
 c*=1.+.17*sculpt10.x+vec3(.06,.01,-.135)*sculpt10.y;
 c=mix(c,vec3(dot(c,vec3(.30,.59,.11))),-.58*sculpt10.w);
 ALBEDO=mix(skin,c*vec3(.995,.993,1.012),COLOR.r);
 if(paint_mode>0 && !study){
    float key=dot(normalize(NORMAL),normalize(mat3(VIEW_MATRIX)*vec3(-.48,.79,.56)));
    float shade=1.-smoothstep(-.21,.16,key);
    float fringe=smoothstep(26.,53.,p.y+7.*sin(p.x*.065));
    float warmth=clamp(max(.57*shade,.5*fringe)*COLOR.r,0.,1.);
    vec3 face=mix(ALBEDO,soft,.16*cheek);
    face=mix(face,vec3(1.,.844,.726),.18*smoothstep(.53,.80,skin.g)*COLOR.r);
    face*=mix(vec3(1.),vec3(.86,.706,.78),warmth);
    face*=1.-vec3(.01,.050,.037)*cheek;
    ALBEDO=clamp((face-.46)*1.085+.46,vec3(.035),vec3(1.));
 }
 if(paint_mode==2 && !study){
    // Landmark-space blush and short broken hatches stay with the cheeks.
    vec2 q=vec2(abs(p.x),p.y);
    float dab=wash(q*vec2(.089,.19));
    float hatch=cut(sin(q.x*1.24-q.y*.56+dab),.75,.08)*cheek;
    float val=dot(ALBEDO,vec3(.30,.56,.14));
    float flesh=smoothstep(.37,.68,skin.g)*COLOR.r;
    vec3 rose=mix(vec3(.845,.493,.432),vec3(1.,.774,.615),cut(val+.02*dab,.665,.038));
    rose=mix(rose,vec3(1.,.892,.749),cut(val+.016*dab,.822,.024));
    vec3 pigment_face=mix(ALBEDO,rose,.59*flesh);
    pigment_face-=vec3(.013,.104,.055)*cheek*(.58+hatch);
    pigment_face*=1.-.23*lash-.15*brow;
    ALBEDO=clamp(pigment_face+.018*dab*flesh,vec3(.03),vec3(1.));
 }
 if(study){
    float shade=smoothstep(-0.65,1.0,dot(normalize(NORMAL),normalize(vec3(-0.48,0.74,0.48))));
    ALBEDO=mix(vec3(.49,.48,.54),vec3(.82,.79,.79),shade)*(.58+.49*dot(ALBEDO,vec3(.3,.6,.1)));
 }
}
