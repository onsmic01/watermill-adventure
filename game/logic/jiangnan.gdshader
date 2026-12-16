shader_type canvas_item;
render_mode unshaded;
uniform sampler2D lighting : filter_linear, repeat_disable;
uniform float phase;
uniform float night;
uniform float gold;
uniform vec3 sky;
uniform bool morning;

// Stepped value noise for the slow banks of mist and patches of sun.
float hash(vec2 cell){
	vec3 p = fract(cell.xyx * vec3(.1031,.1030,.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float cloud(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
		mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}

void fragment(){
	vec2 p=floor(UV/TEXTURE_PIXEL_SIZE);
	vec3 base=texture(TEXTURE,UV).rgb;
	vec3 lamps=texture(lighting,UV).rgb;
	float sun=sky.z, rain=sky.x, fog=sky.y;
	float drift=cloud(floor(p/3.)*vec2(.009,.030)+vec2(phase*.087,0.));
	float soft=1.-.56*rain-.34*fog;
	float side=morning ? 1.-UV.x : UV.x;
	vec3 amber=morning ? vec3(1.,.64,.49) : vec3(1.,.47,.16);
	vec3 day=base*(1.+sun*(.04+drift*.34)*vec3(1.2,.94,.53));
	day*=mix(vec3(1.),vec3(.68,.80,.90),rain);
	day+=sun*max(0.,drift-.36)*vec3(.118,.09,.035);
	day*=mix(vec3(1.),vec3(1.16,.94,.78),gold*soft);
	vec3 moon=base*vec3(.23,.37,.57)+vec3(.012,.028,.065);
	vec3 col=mix(day,moon,night);
	col+=amber*gold*soft*(.21+.79*side)*(.045+.44*base.r)*(1.-UV.y*.60);

	// Keep every tile, mooring post and reflected silhouette fixed on the pixel grid.
	float water=step(1565.,p.y)*step(p.y,1758.);
	water*=1.-step(600.,p.x)*step(p.x,1060.);
	water*=1.-step(2000.,p.x)*step(p.x,2410.)*step(p.y,1631.);
	water*=1.-step(4480.,p.x)*step(p.x,4920.)*step(p.y,1620.);
	water*=1.-step(1659.,p.y)*max(step(abs(p.x-1672.),285.),step(abs(p.x-3344.),170.));
	vec2 q=floor(p/vec2(4.,2.));
	float wave=sin(q.y*8.3+q.x*.32+phase*1.73+sin(q.x*.21-phase*.76));
	float glint=step(.81,wave)*step(.48,hash(floor(q/vec2(6.,1.))));
	col+=vec3(.74,.91,.94)*water*(glint*.083+wave*.026)*(1.-.44*night);
	// The original warm window pixels are emissive. Blue stone remains cool.
	float warm=smoothstep(.05,.35,base.r-base.b)*smoothstep(.003,.095,base.r-base.g);
	float fire=.97+.02*sin(phase*3.)+.01*sin(phase*7.7);
	float on=max(night,.31*gold+.13*rain);
	float core=warm*(lamps.r+lamps.g+.24*water);
	col=mix(col,base*vec3(1.42,1.04,.86),min(1.,on*core*1.9));
	col+=vec3(1.,.52,.17)*on*fire*(.20*lamps.r+.37*lamps.g);
	col+=vec3(1.,.58,.18)*on*lamps.b*(.03+.63*warm+.32*glint*water+.19*base.r);
	// Height-dependent haze leaves the foreground path and silhouettes legible.
	float high=1.-smoothstep(0.,1350.,p.y);
	float low=1.-smoothstep(0.,109.,abs(p.y-1598.+drift*54.));
	float mist=fog*(.085+.39*high+.21*low+.22*drift);
	mist+=rain*(.12*high+.045*drift);
	vec3 air=mix(vec3(.82,.86,.86),vec3(.22,.33,.46),night);
	col=mix(col,air,floor(mist*64.)/64.);
	COLOR=vec4(col,1.);
}
