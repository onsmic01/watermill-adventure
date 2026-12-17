shader_type canvas_item;
uniform sampler2D lawn : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D trails : filter_linear, repeat_disable;
uniform sampler2D banks : filter_linear, repeat_disable;
uniform sampler2D village : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
varying vec2 world;
void vertex(){world=VERTEX;}

float hash21(vec2 p){
	vec3 p3=fract(p.xyx*vec3(.1031,.11369,.13787));
	p3+=dot(p3,p3.yzx+19.19);
	return fract((p3.x+p3.y)*p3.z);
}
float patch(vec2 p){
	vec2 a=floor(p);
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash21(a),hash21(a+vec2(1,0)),f.x),mix(hash21(a+vec2(0,1)),hash21(a+1.),f.x),f.y);
}
// The same continuous canvas covers the village, both meadows and the northern wood.
vec3 field(vec2 p, vec2 uv, float edge) {
	float light = patch(p/160.0)*.64 + patch(p/62.0)*.36;
	float shade = 1.0-smoothstep(-500.0,135.0,p.y);
	float v = textureLod(lawn,p/534.0,1.2).r;
	float fleck = textureLod(lawn,p.yx/313.0,1.85).r;
	float sun = .035*sin(p.x*.009+p.y*.011+sin(p.y*.013+clock*.18)+clock*.17);
	float pasture = smoothstep(0.15,0.91,v*.66+fleck*.21+(light-.5)*.38+sun+.108);
	vec3 grass = mix(vec3(.235,.40,.106),vec3(.857,.839,.238),pasture);
	grass += vec3(.095,.064,.034)*smoothstep(.76,.89,v);
	// Paired sunlit blades break up the patches of grass beside the paths.
	vec2 cell=p/vec2(13.,11.);
	vec2 blade=fract(cell)-.5;
	float seed=hash21(floor(cell));
	blade.x+=(seed-.5)*.36;
	blade.y+=(fract(seed*11.)-.5)*.36;
	blade.x=abs(blade.x)-.107+blade.y*.24;
	float tip=1.-smoothstep(.085,.157,length(blade*vec2(1.15,.55)));
	grass+=vec3(.18,.127,.051)*tip*smoothstep(.35,.69,seed);
	grass *= vec3(1.)-shade*vec3(.25,.155,.035);
	grass *= 1.-.29*smoothstep(-27.,-2.,edge);
	float verge = texture(trails,uv).r + (v-.59)*.47 + (fleck-.54)*.25 + (light-.5)*.25;
	float grit = patch(p/vec2(4.5,3.0));
	float flecks = (grit-.5)*.122+(fleck-.56)*.17+(v-.54)*.10;
	vec3 path = vec3(1.,.795,.533) + vec3(.075,.078,.080)*(light-.65)+flecks+sun*.56;
	path -= vec3(.09,.12,.095)*smoothstep(.82,.94,grit);
	path *= 1.-shade*vec3(.11,.09,.065);
	vec3 verge_light=grass+vec3(.067,.038,.013);
	vec3 ground=mix(grass,verge_light,smoothstep(.12,.43,verge));
	// Soil under the two little vegetable beds east of the mill.
	vec2 bed=(p-vec2(1257.,470.))/vec2(135.,51.);
	float soil=length(max(abs(bed)-vec2(.71,.58),vec2(0.))*vec2(2.5,1.7))+(v-.5)*.27;
	ground=mix(ground,vec3(.66,.397,.204)+flecks*1.65+.033*sin(p.x*.166),1.-smoothstep(.57,.78,soil));
	return mix(ground,path,smoothstep(.51,.705,verge));
}

vec3 stream(vec2 p, float edge) {
	// Cobble colour is fixed to the riverbed. Only the caustics and foam move.
	vec2 q = p/vec2(15.,9.);
	float bed=patch(q+vec2(.48*patch(p/7.),0.));
	float hole=patch(p/vec2(86.,85.));
	float ripple=textureLod(lawn,(p-vec2(0.,clock*22.))/vec2(790.,324.),1.75).r;
	float wash=textureLod(lawn,(p+vec2(clock*5.,-clock*8.))/vec2(340.,114.),2.15).r;
	float waterlight=clamp(.46+(hole-.5)*.37+(bed-.5)*.3+(ripple-.54)*.49+(wash-.55)*.44,0.,1.);
	vec3 water=mix(vec3(.006,.26,.36),vec3(.03,.816,.721),waterlight);
	float pebbles=patch(q*vec2(1.5,1.36)+wash*.5);
	water+=smoothstep(.56,.89,pebbles)*vec3(.46,.255,.04)*waterlight;
	water+=smoothstep(.65,.88,ripple*.35+wash*.65)*vec3(.56,.34,.26);
	water*=.70+.30*smoothstep(0.,39.,edge);
	float foam=abs(edge-6.-ripple*5.-3.*sin(clock*1.7+p.y*.24));
	water=mix(water,vec3(.83,1.,.946),(1.-smoothstep(.5,2.4,foam))*smoothstep(.37,.63,wash));
	water*=.59+.41*smoothstep(4.,84.,abs(p.y-1468.));
	return water;
}

void fragment() {
	vec2 p=world;
	vec2 uv=(p+vec2(1080.,1152.))/vec2(3696.,3336.);
	vec2 bank=texture(banks,vec2(.5,uv.y)).rg;
	float edge=bank.y-abs(p.x-bank.x)+(patch(p/9.)-.5)*10.;
	vec3 colour;
	if(edge<0.) colour=field(p,uv,edge);
	else colour=stream(p,edge);
	// The village bridge and its shoreline use the original art one to one.
	vec2 local = p-vec2(5.,0.);
	vec2 region=abs(local-vec2(767.,527.));
	if(region.x<204. && region.y<155.){
		float fade=(1.-smoothstep(161.,192.,region.x))*(1.-smoothstep(105.,153.,region.y));
		vec3 old=textureLod(village,local/vec2(1536.,1024.),0.).rgb;
		float waterEdge=1.-smoothstep(87.,111.,region.x);
		fade*=mix(1.,1.-smoothstep(104.,134.,region.y),waterEdge);
		colour=mix(colour,old,fade);
	}
	COLOR=vec4(colour,1.);
}
