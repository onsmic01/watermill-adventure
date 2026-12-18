shader_type canvas_item;
render_mode unshaded;
uniform sampler2D paper_edge:source_color,filter_linear_mipmap,repeat_disable;
uniform float opening=0.;
float h(vec2 p){return fract(sin(dot(p,vec2(37.21,71.17)))*14123.564);}
float fiber(vec2 p){
 vec2 u=fract(p);u=u*u*(3.-2.*u);vec2 i=floor(p);
 return mix(mix(h(i),h(i+vec2(1,0)),u.x),mix(h(i+vec2(0,1)),h(i+vec2(1)),u.x),u.y);
}
void fragment(){
 vec2 p=UV;
 vec2 d=min(p,1.-p);
 vec2 q=p*vec2(1.78,1.);
 float tear=.043*fiber(q*11.)+.026*fiber(q*38.)+.013*fiber(q*122.)+.006*fiber(q*440.);
 float e=min(d.x,d.y);
 float gap=e-tear+.009;
 float wear=1.-smoothstep(.0,.20,e);
 float rag=smoothstep(.0,.003,gap);
 float fade=smoothstep(0.,.20,e+(tear-.043)*.92*wear);
 float alpha=mix(fade,pow(fade,.40),.63)*rag;
 float lip=opening*.55-abs(p.x-.5)+(tear-.043)*.29*(1.-opening);
 float roll=1.-smoothstep(.0,.036,lip);
 float curl=(1.-smoothstep(.86,1.,opening))*(1.-smoothstep(.027,.030,lip));
 vec2 bent=p;
 bent.x=mix(p.x, .5+sign(p.x-.5)*(.42+.039*cos(110.*lip)),curl);
 vec4 chart=texture(TEXTURE,bent);
 vec4 fiber_tex=texture(paper_edge,bent);
 float border=1.-smoothstep(.067,.171,e+(tear-.042)*1.28);
 vec3 sand=mix(vec3(.86,.69,.4),fiber_tex.rgb,.62);
 vec4 paper=vec4(mix(chart.rgb,sand,border),mix(1.,fiber_tex.a,border));
 paper.rgb=mix(paper.rgb,vec3(.84,.66,.4)+vec3(.11,.083,.058)*sin(211.*lip)+.15*(paper.rgb-.5),.84*curl);
 paper.rgb*=1.-.29*(1.-smoothstep(.003,.016,gap))-.12*roll;
 paper.rgb+=vec3(.12,.077,.028)*exp(-pow(abs(lip-.015)*170.,2.));
 COLOR=vec4(paper.rgb,paper.a*alpha*smoothstep(.0,.006,lip)*smoothstep(.0,.16,opening));
}


