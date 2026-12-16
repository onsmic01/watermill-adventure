shader_type canvas_item;
render_mode unshaded;
uniform sampler2D lighting : filter_linear, repeat_disable;
uniform sampler2D shade_map : filter_nearest, repeat_disable;
uniform vec2 solar;
uniform vec2 origin;
uniform vec2 units;
uniform vec2 map_size;
uniform bool extend_west=false;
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

// PixelLight 的 4x4 Bayer 分级，锚在地图像素上。许可见 jiangnan-LICENSE.txt。
float light_steps(vec2 px, float value){
	const float bayer[16] = float[](
		 0.,  8.,  2., 10.,
		12.,  4., 14.,  6.,
		 3., 11.,  1.,  9.,
		15.,  7., 13.,  5.);
	ivec2 cell=ivec2(px)%4;
	float s=clamp(value,0.,1.)*7.;
	float threshold=(bayer[cell.y*4+cell.x]+.5)/16.;
	return (floor(s)+step(threshold,fract(s)))/7.;
}

// 将 Robert-K 的云层投影和光束衰减换算到固定俯角下的世界坐标。
vec3 daylight(vec3 base, vec2 p, vec2 pixel, float amount, float water, float glint){
	vec2 grid=floor(p*.5)*2.;
	float tilt=solar.x;
	float elevation=solar.y;
	vec2 dir=vec2(tilt*1.18,.35+.65*elevation);
	vec2 wind=phase*vec2(.032,.009);
	vec2 uv=(grid+dir*112.)*vec2(.0021,.0034)+wind;
	float cover=cloud(uv)*.73+cloud(uv*2.8)*.27;
	float clear=1.-smoothstep(.36,.74,cover);

	// 树冠随太阳高度移动。树干附近保留接触阴影，树影边缘透光。
	vec2 cast=vec2(tilt*185.,22.+(1.-elevation)*48.);
	vec2 leaf=(grid-cast)*vec2(.059,.105);
	float gaps=cloud(leaf+vec2(.23*sin(phase*1.6+leaf.y),0.))*.68+cloud(leaf*2.8)*.32;
	float canopy=texture(shade_map,(grid-floor(cast))*pixel).r;
	float shade=smoothstep(.36,.57,canopy*.68+gaps*.52);
	vec3 fixed_mask=texture(shade_map,grid*pixel).rgb;
	float eaves=texture(shade_map,(grid-floor(vec2(tilt*43.,elevation*16.)))*pixel).g;
	float post=texture(shade_map,(grid-floor(vec2(tilt*42.,9.)))*pixel).b;
	shade=max(shade,max(fixed_mask.r*.67,max(post,max(fixed_mask.g,eaves)*.86)));

	// 顺光向采样，宽束和窄束共享云层空隙，避免镜头移动造成漂移。
	float axis=grid.x-grid.y*dir.x/dir.y;
	float bands=cloud(vec2(axis*.006+phase*.024,3.4));
	float fine=cloud(vec2(axis*.032+phase*.063,1.2));
	float beam=smoothstep(.48,.84,bands)*(.18+.82*smoothstep(.26,.76,fine));
	float rays=beam*(.24+.76*clear)*(1.-shade*.8);
	float lit=light_steps(p,(.23+.77*clear)*(1.-shade)+.38*rays);
	vec3 warm=mix(vec3(1.,.61,.28),vec3(1.,.89,.64),elevation);
	vec3 light=base*mix(vec3(.64,.76,.91),vec3(1.)+warm*vec3(.49,.40,.26),lit);
	light+=warm*(lit*.027+rays*.21)*(1.-base*.75);
	// 亮部保留白墙与浅色花瓣的层次。
	vec3 gain=max(light-base,vec3(0.));
	light-=gain*smoothstep(vec3(.44),vec3(.96),base)*.94;
	light+=water*glint*warm*lit*lit*.29;
	return mix(base,light,amount*smoothstep(0.,.38,elevation));
}

void fragment(){
	vec2 p=floor(origin+UV*units/TEXTURE_PIXEL_SIZE);
	float alpha=1.;
	vec2 sample_uv=UV;
	if(extend_west && p.x<0.){
		float x=-p.x;
		float irregular=cloud(p/23.)*22.+hash(floor(p/3.))*5.;
		// 岸线随西侧距离收拢，街面向西铺入草地，石岸和树冠各自收边。
		float k=smoothstep(0.,420.,x);
		float y=p.y+max(0.,p.y-1450.)*.13*k;
		float reach=65.+irregular+cloud(p/73.)*44.;
		reach+=350.*smoothstep(1340.,1395.,y)*(1.-smoothstep(1440.,1500.,y));
		reach+=270.*smoothstep(1440.,1505.,y)*(1.-smoothstep(1760.,1825.,y));
		reach+=105.*smoothstep(1500.,1540.,y)*(1.-smoothstep(1750.,1800.,y));
		if(y<1330.) reach+=56.*cloud(p/65.);
		alpha=1.-smoothstep(reach*.42,reach+1.,x);
		float u=x;
		if(y<1360.) u=abs(mod(x+23.,46.)-23.);
		else if(y<1450.) u=mix(x,154.+abs(mod(x,260.)-130.),smoothstep(2.,30.,x));
		sample_uv=vec2(u,y-origin.y)*TEXTURE_PIXEL_SIZE;
	}
	vec3 base=texture(TEXTURE,sample_uv).rgb;
	vec2 city_uv=(origin+sample_uv*units/TEXTURE_PIXEL_SIZE)/map_size;
	vec3 lamps=texture(lighting,city_uv).rgb;
	float sun=sky.z, rain=sky.x, fog=sky.y;
	float drift=cloud(floor(p/3.)*vec2(.009,.030)+vec2(phase*.087,0.));
	float soft=1.-.56*rain-.34*fog;
	float side=morning ? 1.-city_uv.x : city_uv.x;
	vec3 amber=morning ? vec3(1.,.64,.49) : vec3(1.,.47,.16);
	vec3 day=base;
	day*=mix(vec3(1.),vec3(.68,.80,.90),rain);

	day*=mix(vec3(1.),vec3(1.16,.94,.78),gold*soft);
	vec3 moon=base*vec3(.23,.37,.57)+vec3(.012,.028,.065);
	vec3 col=mix(day,moon,night);
	col+=amber*gold*soft*(.21+.79*side)*(.045+.44*base.r)*(1.-city_uv.y*.60);

	// Keep every tile, mooring post and reflected silhouette fixed on the pixel grid.
	float water=step(1565.,p.y)*step(p.y,1758.);
	water*=1.-step(600.,p.x)*step(p.x,1060.);
	water*=1.-step(2000.,p.x)*step(p.x,2410.)*step(p.y,1631.);
	water*=1.-step(4480.,p.x)*step(p.x,4920.)*step(p.y,1620.);
	water*=1.-step(1659.,p.y)*max(step(abs(p.x-1672.),285.),step(abs(p.x-3344.),170.));
	water*=1.-step(5650.,p.x)*step(p.x,6030.);
	water*=1.-step(6500.,p.x)*step(p.x,6870.)*step(p.y,1640.);
	water*=1.-step(7850.,p.x)*step(p.x,8280.)*step(p.y,1640.);
	vec2 q=floor(p/vec2(4.,2.));
	float wave=sin(q.y*8.3+q.x*.32+phase*1.73+sin(q.x*.21-phase*.76));
	float glint=step(.81,wave)*step(.48,hash(floor(q/vec2(6.,1.))));
	if(sun>0. && solar.y>0.){
		col=daylight(col,p,1./map_size,sun*(1.-night),water,glint);
	}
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
	COLOR=vec4(col,alpha*COLOR.a);
}
