uniform int outfit=0;
uniform bool outfit_boot=false;

float piping(float d,float width){
 return 1.-smoothstep(width,width+.0035,abs(d));
}

vec3 tailored(vec2 p,float piece){
 if(outfit==6)return outfit_boot?vec3(.276,.166,.118):vec3(.126,.176,.196);
 if(outfit==5)return outfit_boot?vec3(.075,.148,.29):vec3(.115,.29,.48);
 if(outfit==4)return outfit_boot?vec3(.145,.075,.184):vec3(.123,.071,.235);
 bool woods=outfit==1;
 bool star=outfit==2;
 vec3 main_color=woods?vec3(.115,.43,.345):(star?vec3(.155,.21,.39):vec3(.72,.155,.16));
 vec3 linen=vec3(.985,.887,.69);
 vec3 gold=vec3(1.,.745,.32);
 vec3 dark=star?vec3(.085,.12,.24):vec3(.15,.135,.185);
 vec3 hide_color=woods?vec3(.34,.175,.115):(star?vec3(.14,.13,.26):vec3(.22,.105,.115));
 float y=p.y;
 float x=p.x;
 if(outfit_boot)return hide_color;
 if(piece>1.5){
  vec3 trousers=woods?vec3(.235,.242,.242):(star?dark:vec3(.225,.195,.265));
  float top=woods?.416:(star?.36:.395);
  vec3 leg=y<top?hide_color:trousers;
  if(y<top-.032)leg*=.84+.13*smoothstep(.24,top,y);
  if(!star && y<top)leg=mix(leg,linen,.22*piping(fract((y+.35*x)*24.)-.5,.07));
  return mix(leg,gold,piping(y-top,.004)+piping(y-top+.03,.002));
 }
 if(piece>.5){
  vec3 arm=woods?linen:(star?vec3(.75,.82,.93):main_color);
  if(x>(woods?.88:(star?.97:1.08)))arm=hide_color;
  if(x>1.13 && !star)arm=mix(arm,linen,.45*piping(fract(x*16.)-.5,.09));
  if(!woods && !star && x<.96){
   float band=abs(x-.56);
   arm=mix(arm,gold,.80*piping(band-.036,.009));
  }
  if(!woods && !star && x>.97 && x<1.068)arm=dark;
  return mix(arm,gold,max(piping(x-(woods?.9:(star?.94:1.05)),.014),piping(x-1.40,.014)));
 }
 vec3 coat=main_color;
 bool front=piece>0.;
 if(y>1.365)coat=dark;
 float ax=abs(x);
 if(woods){
  float strap=abs(x-.72*(y-1.153));
  coat=mix(coat,hide_color,piping(strap,.018));
  coat=mix(coat,linen,.68*piping(strap-.014,.001));
  float fold=y-1.254-.54*ax;
  if(fold>0.)coat=vec3(.85,.34,.105)*(.92+.08*cos(96.*fold));
  coat=mix(coat,gold,piping(fold-.008,.004));
  float pin=abs(x-.061)+abs(y-1.30);
  if(front && pin<.021)coat=pin<.012?dark:gold;
 }else if(star){
  coat=mix(coat,vec3(.28,.37,.61),piping(ax-.048,.041));
  coat=mix(coat,gold,max(piping(ax-.083,.002),piping(ax,.002)));
  if(ax+abs(mod(y,.05)-.025)<.009)coat=gold;
 }else if(front){
  float v=y-1.215-1.68*ax;
  if(v>0.)coat=linen;
  float lapel=min(abs(v),abs(y-1.215-1.68*x));
  if(lapel<.041)coat=dark;
  coat=mix(coat,gold,piping(lapel-.035,.004));
  if(y>1.35)coat=dark;
  // Gilt lozenges and frog closures at the side of the wrap.
  if(x<-.045 && y<1.19 && y>1.055){
   float dy=abs(mod(y-1.06,.043)-.0215);
   if(abs(x+.073)+dy<.012 || (abs(x+.073)<.022 && dy<.0025))coat=gold;
  }
 }else{
  float crest=ax+abs(y-1.245);
  if(crest<.047)coat=dark;
  coat=mix(coat,gold,max(piping(crest-.04,.002),piping(2.*ax+abs(y-1.245)-.022,.004)));
 }
 if(y<1.05){
  if(y>.988){
   coat=woods?hide_color:dark;
   if(!woods && !star)coat=mix(coat,main_color,piping(y-1.019-.09*x,.010));
   float buckle=max(ax*.76,abs(y-1.018));
   if(front && buckle<.024)coat=buckle<.016?hide_color:gold;
   if(front && ax+abs(y-1.018)<.010)coat=gold;
  }else coat=main_color*.81;
  coat=mix(coat,gold,max(piping(y-.99,.003),max(piping(y-1.048,.003),piping(y-.962,.004))));
 }
 return coat;
}
