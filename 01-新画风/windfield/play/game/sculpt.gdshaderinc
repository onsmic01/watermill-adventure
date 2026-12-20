// Offsets in the head's bind pose, in millimetres. UV2 is fixed to the skin.
uniform mat3 sculpt_axes;
uniform vec4 sculpt0;
uniform vec4 sculpt1;
uniform vec4 sculpt2;
uniform vec4 sculpt3;
uniform vec4 sculpt4;
uniform vec4 sculpt5;
uniform vec4 sculpt6;
uniform vec4 sculpt7;
uniform vec4 sculpt8;
uniform vec4 sculpt9;
uniform vec4 sculpt10;
uniform vec4 sculpt11;
float falloff(vec2 p, vec2 size){
 vec2 q=p/size;
 return exp(-dot(q,q));
}
vec3 sculpt_offset(vec2 rest,float depth){
 vec2 p=1000.*(rest-vec2(.15,.20));
 float x=abs(p.x), y=p.y;
 float front=smoothstep(.01,.53,depth);
 float lower=smoothstep(-107.,-76.,y);
 float side=smoothstep(0.,32.,x);
 vec3 d=vec3(0.);
 float edge=side*lower*(1.-smoothstep(48.,93.,y));
 d.x=edge*(8.*sculpt0.x+6.*sculpt0.z*smoothstep(15.,62.,y));
 d.y=clamp(y/80.,-1.,1.)*9.*sculpt0.y*lower*(1.-smoothstep(54.,105.,y));
 d.z=front*8.*sculpt0.w*smoothstep(19.,65.,y);
 d.x+=edge*(7.*sculpt1.x*falloff(vec2(0.,y+7.),vec2(1.,24.))+8.*sculpt1.z*falloff(vec2(0.,y+54.),vec2(1.,22.)));
 d.z+=9.*sculpt1.y*falloff(vec2(x-51.,y+22.),vec2(24.,21.))*front;
 d.y-=10.*sculpt1.w*falloff(vec2(x,y+82.),vec2(37.,21.))*lower;
 vec2 e=vec2(x-46.,y-17.);
 float eye=front*falloff(e,vec2(33.,22.));
 d.x+=eye*(.39*e.x*sculpt2.x+7.*sculpt2.z)*side;
 d.y+=eye*(.42*e.y*sculpt2.y+8.*sculpt2.w+.26*e.x*sculpt3.x);
 d.y+=front*(5.*sculpt3.y*falloff(e-vec2(21.,2.),vec2(12.,14.))+4.*sculpt3.z*falloff(e+vec2(21.,0.),vec2(12.,14.)));
 d.z+=7.*eye*sculpt3.w;
 vec2 b=e-vec2(0.,42.);
 float brow=front*falloff(b,vec2(34.,14.));
 d.y+=brow*(8.*sculpt4.x+.27*b.x*sculpt4.z+5.*sculpt4.w*exp(-.004*b.x*b.x)+.65*b.y*sculpt5.y);
 d.x+=brow*(6.*sculpt4.y+.33*b.x*sculpt5.x)*side;
 vec2 nose=vec2(x,y+21.);
 float tip=falloff(nose,vec2(12.,12.));
 float bridge=falloff(nose-vec2(0.,20.),vec2(13.,25.));
 d.x+=front*x*(.36*sculpt6.x*bridge+.43*sculpt6.z*tip+.34*sculpt7.y*falloff(nose-vec2(13.,-3.),vec2(7.,9.)));
 d.z+=front*(9.*sculpt6.y*bridge+9.*sculpt6.w*tip+5.*sculpt7.w*falloff(nose-vec2(0.,34.),vec2(13.,14.)));
 d.y+=front*(7.*sculpt7.x*tip+5.*sculpt7.z*falloff(nose,vec2(18.,20.)));
 vec2 mouth=vec2(x,y+51.);
 float lips=front*falloff(mouth,vec2(30.,16.));
 d.x+=.42*x*sculpt8.x*lips;
 d.y+=lips*(6.*sculpt8.y+.42*mouth.y*sculpt8.w)+6.*sculpt8.z*front*falloff(mouth-vec2(20.,3.),vec2(11.,10.));
 d.z+=6.*sculpt9.x*lips;
 float chin=lower*falloff(vec2(x,y+78.),vec2(31.,17.));
 d.x+=.40*x*sculpt9.y*chin;
 d.z+=front*8.*sculpt9.z*chin;
 d.x*=sign(p.x);
 return sculpt_axes*d*.001;
}
