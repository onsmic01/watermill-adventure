shader_type canvas_item;
uniform sampler2D lawn : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D profile : filter_linear,repeat_disable;
uniform float span;
uniform float brook;
uniform vec2 country_origin;
uniform sampler2D side_paths : filter_linear, repeat_disable;
uniform vec4 lakes[7];
uniform sampler2D headwater : filter_linear, repeat_disable;
uniform vec4 valley;
uniform vec2 town_corner;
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
	float border=max(p.x-valley.z,valley.y-p.y);
	if(p.x< -24. && border< -180.) discard;
	float trail=texture(side_paths,(p-country_origin)/(vec2(textureSize(side_paths,0))*16.)).r;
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
	float wild=smoothstep(400.,980.,off+max(0.,-p.x));
	float frost=(1.-smoothstep(-5800.,-3530.,p.y+patch*490.))*wild*(1.-smoothstep(10980.,12100.,p.x));
	float autumn=(1.-smoothstep(-1400.,1300.,p.x))*wild;
	float wheat=smoothstep(-980.,690.,p.y)*(1.-smoothstep(12500.,16500.,p.x))*wild;
	float marsh=smoothstep(12100.,16300.,p.x)*wild;
	vec3 grass=mix(vec3(.19,.42,.23),vec3(.67,.79,.34),light);
	grass=mix(grass,mix(vec3(.47,.29,.125),vec3(.9,.69,.24),light),autumn);
	grass=mix(grass,mix(vec3(.33,.51,.54),vec3(.84,.93,.91),light),frost);
	grass=mix(grass,mix(vec3(.17,.39,.29),vec3(.57,.76,.45),light),marsh);
	float rows=step(.52,fract((p.y+13.*sin(p.x*.003))/19.));
	float chaff=hash(floor(p/vec2(5.,8.)));
	rows+=.42*(chaff-.5);
	grass=mix(grass,mix(vec3(.55,.48,.16),vec3(.97,.84,.36),.74*light+.22*rows),wheat*smoothstep(.24,.56,patch));
	ground=mix(ground,grass,wild);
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
	vec3 sand=mix(vec3(.77,.59,.33),vec3(.68,.74,.73),frost);
	sand=mix(sand,vec3(.95,.76,.51),1.-smoothstep(-25.,400.,border));
	sand=mix(sand,vec3(.98,.81,.56),1.-smoothstep(0.,250.,border));
	sand+=.19*(patch-.45)+.11*(grain-.5)+.05*step(.76,noise(p/7.));
	ground=mix(ground,sand,smoothstep(.09,.81,trail+(moss-.5)*.6+(grain-.5)*.19));
	ground=mix(ground,soil,track);
	if(abs(edge-width)<11. && grain>.76) ground*=vec3(.78,.88,.67);
	// 花甸由疏密相间的色块组成，花瓣会随微风轻摆。
	vec2 cell=floor(p/vec2(16.,14.));
	float seed=hash(cell);
	vec2 bud=mod(p,vec2(16.,14.))-vec2(8.,7.)+vec2(fract(37.*seed)*11.-5.,fract(seed*17.)*9.-4.);
	bud.x+=sin(clock*1.7+p.y*.03)*1.3;
	float bloom=.74*field+grove*.55+.08;
	bloom=mix(bloom,.09+.6*smoothstep(.38,.76,noise(p/235.)),wild);
	if(trail<.21 && edge>width+4. && seed<max(0.,bloom*(patch*1.9-.39))){
		vec3 flower=mix(vec3(1.,.92,.68),vec3(1.,.57,.31),step(.56,patch));
		flower=mix(flower,vec3(1.,.68,.81),grove);
		flower=mix(flower,mix(vec3(.74,.6,.99),vec3(.97,.94,.74),step(.15,seed)),wild);
		flower=mix(flower,vec3(1.,.76,.19),wheat);
		flower=mix(flower,vec3(.94,.97,1.),frost);
		if(length(bud-vec2(0.,3.))<3.) ground*=.66;
		if(length(bud)<2.9) ground=flower;
		if(length(bud)<1.3) ground=mix(vec3(.96,.65,.16),vec3(.85,.94,1.),frost);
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
	// 同一组椭圆和岸线函数供地图与落点校验使用。
	float shore=9999.;
	for(int i=0;i<7;i++){
		vec4 lake=lakes[i];
		vec2 delta=p-lake.xy;
		shore=min(shore,length(delta*vec2(lake.w/lake.z,1.))-lake.w);
	}
	shore+=23.*sin(p.x*.009)+15.*sin(p.y*.014);
	if(p.y<valley.y+180. && p.y> -3430.){
		vec2 section=texture(headwater,vec2(.5,(p.y-valley.y+2880.)/3072.)).rg;
		shore=min(shore,abs(p.x-section.x)-section.y);
	}
	if(shore<44.){
		float rim=shore+(patch-.5)*14.;
		float wave=noise(p/vec2(36.,9.)+vec2(clock*.31,clock*.61));
		vec3 lake=mix(vec3(.065,.29,.40),vec3(.21,.71,.65),smoothstep(-230.,0.,shore));
		lake+=.12*wave+.31*step(.84,wave)+.2*step(-4.,rim);
		if(p.x<0.){
			float waterlight=.25+.35*wave+.34*(moss-.5)+.28*(grain-.5);
			vec3 deep=mix(vec3(.006,.26,.36),vec3(.03,.816,.721),waterlight);
			deep+=.39*step(.87,wave);
			lake=mix(lake,deep,smoothstep(valley.y-380.,valley.y+48.,p.y));
		}
		vec3 grit=mix(vec3(.44,.39,.27),vec3(.85,.82,.6),moss+grain*.22);
		ground=mix(mix(lake,grit,smoothstep(-1.,2.,rim)),ground,smoothstep(9.,39.,rim));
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
	if(west>=0. && west<390. && inlet<147.){
		vec3 pool=mix(vec3(.13,.24,.21),vec3(.31,.41,.32),noise(p/vec2(46.,8.)+clock*.24));
		pool+=.19*step(.82,noise(p/vec2(21.,4.)-clock*.46));
		vec3 wall=slab*vec3(.61,.65,.60);
		ground=mix(mix(pool,wall,smoothstep(83.,92.,inlet)),ground,smoothstep(117.,147.,inlet));
	}
	if(west>=0. && west<530.) ground*=mix(vec3(.86,.91,.93),vec3(1.),smoothstep(0.,500.,west));
	// 西墙脚的旧砖逐渐没入苔草，避开西口的河湾、桥面和原驿道。
	if(west>=0. && west<440.){
		float wall_side=smoothstep(360.,525.,abs(bank_y-145.));
		float margin=west+(patch-.5)*98.+(worn-.5)*58.;
		float base=1.-smoothstep(44.,242.,margin);
		float moss_edge=1.-smoothstep(95.,420.,margin);
		vec3 turf=mix(ground,ground*vec3(.68,.82,.74),moss_edge);
		ground=mix(ground,mix(turf,blue,base*(.54+.37*patch)),wall_side);
	}
	// 五条巷道各自收窄。石缝先长草，再露出下面的郊野小径。
	vec2 south=p-town_corner;
	if(south.x> -300. && south.y> -5. && south.y<870.){
		float lane=abs(mod(south.x,1672.)-836.);
		float depth=south.y+(patch-.5)*74.;
		float taper=smoothstep(48.,720.,depth);
		float verge=lane-mix(158.,31.,taper)+(moss-.5)*41.;
		float paving=1.-smoothstep(-16.,24.,verge);
		float yard=1.-smoothstep(52.,164.,depth);
		float cracks=step(.58,worn)*smoothstep(152.,598.,depth);
		float wear=smoothstep(286.,813.,depth+128.*(worn-.5));
		vec3 cobble=mix(blue,sand,.24*taper+.42*cracks);
		ground=mix(ground,cobble,max(yard,paving*(1.-wear))*smoothstep(-300.,0.,south.x));
	}
	// 北林小径与河谷草地相接。
	float fork=smoothstep(-22.,96.,p.x+patch*22.)*(1.-smoothstep(34.+max(0.,p.x)*.45,127.+max(0.,p.x)*.86,edge));
	ground=mix(ground,soil,(1.-smoothstep(10.,155.,p.x))*(1.-smoothstep(25.,52.,edge)));
	float blend=max(fork,smoothstep(-180.,-8.,border));
	COLOR=vec4(ground*light_color,blend);
}
