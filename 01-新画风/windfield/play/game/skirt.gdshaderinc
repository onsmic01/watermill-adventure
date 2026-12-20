vec3 fit_panel(vec3 p,vec3 right,float amt,float side,vec3 rest,float layer){
 float front=smoothstep(.086,.123,rest.z);
 float drop=1.-smoothstep(.15,.68,rest.y);
 float fold=opening*front*drop;
 float inset=layer>7.?1.:0.;
 float spread=mix(1.-smoothstep(0.,.31,rest.x),1.,inset);
 p+=right*side*.126*fold*spread; if(layer>7. && layer<9.)p-=forward*(.018+.019*smoothstep(.26,.45,rest.y));
 p+=up*.036*fold*spread-forward*.033*fold*spread;
 // Ease the bottom edge away from the inner layer and roll the binding.
 vec3 ray=p-pelvis;
 vec3 radial=normalize(ray-up*dot(ray,up)+forward*.0001);
 p+=radial*.008*(1.-smoothstep(.155,.21,rest.y))*(1.-inset);
 // Lift a broad arc toward the leading ankle, keeping adjacent layers
 // in order. The arc clears the toes before the foot reaches the hem.
 if(layer>9.5)return p-up*.018-forward*.033;
 float rise=0.;
 float clear_toe=0.;
 for(int i=0;i<6;i+=3){
  vec3 ankle=shins[i+1]-pelvis;
  vec3 toe=shins[i+2]-pelvis;
  vec3 reach=ankle-up*dot(ankle,up);
  float ext=length(reach);
  float action=smoothstep(.315,.569,ext)*smoothstep(-.12,.21,dot(up,vec3(0.,1.,0.)))*smoothstep(-.50,-.21,dot(ankle,up));
  float arc=smoothstep(.29,.78,dot(radial,reach/max(ext,.0001)));
  clear_toe=max(clear_toe,arc*action*smoothstep(.36,.53,dot(ankle,forward)));
  float level=max(dot(ankle,up)+.122,dot(toe,up)+.099);
  rise=max(rise,arc*action*clamp(level+.42,0.,.54));
 }
 float y=dot(ray,up);
 p+=up*rise*smoothstep(.06,.91,amt)*clamp((-y+.09)/.51,0.,1.);
 p-=forward*clear_toe*.19*amt*amt;
 return p;
}
vec3 skirt_fabric(vec3 base,vec2 uv,float layer,vec3 rest){
 float depth=rest.y;
 if(layer>9.5){
  base=vec3(.515,.477,.61)*(.95+.05*cos(uv.x*TAU*16.)*uv.y)*(.85+.15*uv.y);
  if(layer>11.5){
   // Pale fitted stockings with soft knee shading and a darker upper band.
   base=mix(vec3(.974,.855,.831),vec3(.78,.715,.79),smoothstep(.16,.29,uv.y));
   base*=1.-.044*exp(-pow(abs(uv.y-.532)/.035,2.));
   base=mix(base,vec3(.50,.46,.61),smoothstep(.639,.658,uv.y));
  }
 }else if(layer>7.5){
  float pleat=.5+.5*cos(uv.x*37.699+.35*sin(uv.y*5.));
  base=mix(vec3(.55,.515,.67),vec3(.84,.795,.885),pleat);
  base*=.84+.16*smoothstep(0.,.22,min(uv.x,1.-uv.x));
 }else if(layer>5.5){
  base=mix(vec3(.83,.775,.86),vec3(.39,.34,.50),uv.x);
 }else{
  float seam=(1.-smoothstep(.002,.006,rest.x))*smoothstep(.125,.152,rest.z)*(1.-smoothstep(.5,.70,depth));
  float edge=1.-smoothstep(.149,.163,depth);
  float border=1.-smoothstep(.001,.004,abs(depth-.169));
  base*=1.-.17*seam-.24*edge;
  base=mix(base,vec3(.83,.738,.64),.55*border);
  float thread=wash(uv*vec2(1100.,520.));
  base*=1.+.054*thread+.034*wash(uv*vec2(125.,390.));
 }
 return base;
}
