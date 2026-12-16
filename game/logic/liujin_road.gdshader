shader_type canvas_item;
uniform sampler2D lawn : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D profile : filter_linear,repeat_disable;
uniform float span;
uniform float brook;
uniform float clock;
uniform float sun;
varying vec2 world;
varying vec3 light_color;
void vertex(){world=VERTEX;light_color=COLOR.rgb;}
float hash(vec2 p){
	vec3 h=fract(p.xyx*vec3(.1031,.11369,.13787));
	h+=dot(h,h.yzx+19.19);
	return fract((h.x+h.y)*h.z);
}
float noise(vec2 p){
	vec2 i=floor(p),f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
float zone(float d,float start,float end){
	return smoothstep(start-380.,start,d)*(1.-smoothstep(end,end+380.,d));
}
void fragment(){
	vec2 p=floor(world/2.)*2.;
	vec2 line=texture(profile,vec2((clamp(p.x/span,0.,1.)*4095.+.5)/4096.,.5)).rg;
	if(p.x< -24. && p.y> -540.) discard;
	float d=line.y;
	float field=zone(d,4970.,6450.);
	float rock=zone(d,3450.,4640.);
	float grove=zone(d,9050.,10640.);
	float east=smoothstep(11340.,14400.,d);
	float shade=zone(d,0.,3340.)+zone(d,7800.,8800.);
	float grain=hash(p);
	float moss=textureLod(lawn,p/510.,1.35).r;
	float patch=noise(p/123.)*.7+noise(p/47.)*.3;
	float light=clamp(.25+1.6*(moss-.49)+.76*(patch-.38),0.,1.);
	vec3 lo=mix(vec3(.22,.42,.19),vec3(.095,.29,.24),shade*.84+east*.83);
	vec3 hi=mix(vec3(.77,.82,.26),vec3(.48,.7,.33),east+shade*.68);
	vec3 ground=mix(lo,hi,light)+vec3(.08,.036,.0)*field;
	float off=abs(p.y-line.x);
	float edge=off+18.*(patch-.5)+12.*(moss-.54)+4.*grain;
	float approach=smoothstep(span-980.,span-90.,p.x);
	float width=48.+10.*sin(p.x*.007)+east*16.+rock*9.;
	float track=1.-smoothstep(width-12.,width+12.,edge);
	vec3 soil=mix(vec3(.86,.67,.4),vec3(.69,.64,.52),rock+east);
	soil+=.12*(patch-.45)+.094*(grain-.5)+.07*(noise(p/6.)-.5);
	// 旧石驿道的错缝条石，西段只在岩坡露出零散石块。
	// 西口逐段换成小青砖，沿石缝长出苔藓，雨后反光接上河街。
	vec2 tile=p/vec2(41.,21.);
	tile.x+=.5*mod(floor(tile.y),2.);
	float stone=hash(floor(tile));
	vec2 q=fract(tile);
	float seam=step(q.x,.06)+step(q.y,.105);
	vec3 slab=vec3(.55,.545,.49)+stone*.19+grain*.045-.14*min(1.,seam)+.085*step(.91,q.y);
	vec2 brick=p/vec2(27.,15.);
	brick.x+=.5*mod(floor(brick.y),2.);
	vec2 uv=fract(brick);
	float lip=min(uv.x*1.9,uv.y);
	float joints=1.-smoothstep(.03,.15,lip);
	float worn=hash(floor(brick));
	vec3 blue=vec3(.32,.32,.33)+.19*worn+.08*(grain-.5)+.11*(patch-.5);
	blue+=.13*step(.85,uv.y)-.13*joints;
	blue+=vec3(.27,.18,.065)*step(.75,noise(p/vec2(14.,48.)))*step(.56,grain);
	blue=mix(blue,vec3(.19,.29,.16),joints*smoothstep(.5,.74,patch));
	slab=mix(slab,blue,smoothstep(.1,.9,approach+.48*(patch-.5)));
	soil=mix(soil,slab,max(east,rock*step(.4,stone))*(1.-smoothstep(31.,58.,edge)));
	soil+=.065*smoothstep(.88,.96,noise(p/vec2(8.,5.)));
	// 路肩的小石子和不规则草簇。
	vec2 rock_cell=floor(p/vec2(23.,16.));
	float pebble=hash(rock_cell);
	vec2 pebble_uv=mod(p,vec2(23.,16.))-vec2(11.,8.)+vec2(fract(pebble*17.)*11.-5.,fract(pebble*31.)*8.-4.);
	float radius=length(pebble_uv*vec2(1.,1.6));
	if(pebble>.74 && (edge>width*.58 || pebble>.966) && radius<3.+pebble*2.) soil*=pebble_uv.y>0.?.77:1.13;
	ground=mix(ground,soil,track);
	if(abs(edge-width)<11. && grain>.76) ground*=vec3(.78,.88,.67);
	// 花甸由疏密相间的色块组成，花瓣会随微风轻摆。
	vec2 cell=floor(p/vec2(16.,14.));
	float seed=hash(cell);
	vec2 bud=mod(p,vec2(16.,14.))-vec2(8.,7.)+vec2(fract(37.*seed)*11.-5.,fract(seed*17.)*9.-4.);
	bud.x+=sin(clock*1.7+p.y*.03)*1.3;
	float bloom=.74*field+grove*.55+.08;
	if(edge>width+4. && seed<max(0.,bloom*(patch*1.9-.39))){
		vec3 flower=mix(vec3(1.,.92,.68),vec3(1.,.57,.31),step(.56,patch));
		flower=mix(flower,vec3(1.,.68,.81),grove);
		if(length(bud-vec2(0.,3.))<3.) ground*=.66;
		if(length(bud)<2.9) ground=flower;
		if(length(bud)<1.3) ground=vec3(.96,.65,.16);
	}
	// 溪水与两岸碎石，桥下收窄。
	float water=abs(p.x-brook+sin(p.y*.019)*19.+sin(p.y*.007)*36.)+moss*20.;
	if(water<143.){
		float flow=noise(p/vec2(24.,6.)-vec2(0.,clock*.94));
		vec3 river=mix(vec3(.08,.43,.49),vec3(.39,.79,.69),.32*flow+.64*smoothstep(23.,110.,water));
		river+=.31*step(.79,flow)+.12*step(102.,water);
		if(water>113.) river=vec3(.45,.44,.32)+moss*.32+step(.7,noise(p/11.))*.12;
		ground=mix(river,ground,smoothstep(128.,143.,water));
	}
	// 柳堤旁的长塘在驿道南侧渐窄，绿色浅滩点缀荷叶。
	float pond=zone(d,12700.,13900.);
	float bank=abs(p.y-line.x-276.-27.*sin(p.x*.012))+noise(p/38.)*19.;
	if(bank<pond*135.){
		float depth=pond*135.-bank;
		float sparkle=noise(p/vec2(30.,5.)+vec2(clock*.55,.0));
		ground=mix(vec3(.45,.67,.35),vec3(.12,.40,.39),smoothstep(0.,55.,depth));
		ground+=vec3(.16,.21,.17)*sparkle+.31*step(.86,sparkle);
		vec2 pad=mod(p,vec2(34.,20.))-vec2(17.,10.);
		float r=hash(floor(p/vec2(34.,20.)));
		pad+=vec2(fract(r*15.)*10.-5.,r*7.-3.);
		if(r>.57 && depth<54. && length(pad*vec2(1.,1.5))<10.) ground=vec3(.34,.55,.14)+.21*step(pad.y,-3.);
	}
	float clear=noise((p+vec2(clock*7.,0.))/vec2(226.,155.));
	float canopy=noise(p/vec2(66.,49.)+vec2(sin(clock*.8+p.y*.02)*.04,0.));
	float cool=shade*(1.-smoothstep(.31,.53,canopy*.43+clear*.57));
	ground*=.86+.22*clear+.05*patch;
	ground*=1.+sun*(vec3(.091,.061,.01)*smoothstep(.45,.8,clear)-vec3(.26,.18,.07)*cool);
	// 西口的石堤顺着横河收进柳林，与街边石板路齐平。
	float west=span-p.x;
	float bank_y=p.y-line.x;
	float inlet=abs(bank_y-224.)+max(west-40.,0.)*.31+noise(p/23.)*9.;
	if(west<390. && inlet<147.){
		vec3 pool=mix(vec3(.13,.24,.21),vec3(.31,.41,.32),noise(p/vec2(46.,8.)+clock*.24));
		pool+=.19*step(.82,noise(p/vec2(21.,4.)-clock*.46));
		vec3 wall=slab*vec3(.61,.65,.60);
		ground=mix(mix(pool,wall,smoothstep(83.,92.,inlet)),ground,smoothstep(117.,147.,inlet));
	}
	if(west<530.) ground*=mix(vec3(.86,.91,.93),vec3(1.),smoothstep(0.,500.,west));
	// 路肩先从北林小径长出，越过旧地图边界前完全覆盖旧草地。
	float border=max(p.x-948.,-788.-p.y);
	float fork=smoothstep(-22.,96.,p.x+patch*22.)*(1.-smoothstep(34.+max(0.,p.x)*.45,127.+max(0.,p.x)*.86,edge));
	ground=mix(ground,soil,(1.-smoothstep(10.,155.,p.x))*(1.-smoothstep(25.,52.,edge)));
	float blend=max(fork,smoothstep(-248.,-12.,border));
	COLOR=vec4(ground*light_color,blend);
}
