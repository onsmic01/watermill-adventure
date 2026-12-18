// Diameters as fractions of the orthographic viewport, centred on the actor.
float tree_clearance(vec3 delta, vec2 projection, bool leaves){
 if(delta.z<=0.) return 0.;
 vec2 offset=delta.xy;
 if(!leaves) offset.y-=clamp(offset.y,-.96,1.46);
 vec2 screen=offset*projection*.5;
 float diameter=leaves ? .70 : .05;
 float fade=1.-smoothstep(.54,1.,length(screen)*2./diameter);
 if(leaves) fade*=mix(1.,.80,smoothstep(.06,.16,length(screen)));
 float overview=1.-smoothstep(.05,.07,abs(projection.y));
 float near_actor=1.-smoothstep(.72,1.6,length(delta.xy*vec2(1.,.65)));
 return mix(fade,near_actor,overview)*smoothstep(.0,.32,delta.z);
}

// Foreground monuments and buildings. Taper from a 10% wide foot to a
// rounded cap above the head. Camera depth rejects surfaces behind the hero.
float structure_clearance(vec3 delta, vec2 projection){
 if(delta.z<=0.) return 0.;
 float foot=-.96;
 float head=1.46;
 float height=clamp((delta.y-foot)/(head-foot),0.,1.);
 float radius=mix(.050,.0275,height);
 vec2 screen=vec2(delta.x,delta.y-clamp(delta.y,foot,head))*projection*.5;
 float fade=1.-smoothstep(.70,1.,length(screen)/radius);
 float overview=1.-smoothstep(.05,.07,abs(projection.y));
 float nearby=1.-smoothstep(.72,1.6,length(delta.xy*vec2(1.,.65)));
 return mix(fade,nearby,overview)*smoothstep(.0,.32,delta.z);
}
