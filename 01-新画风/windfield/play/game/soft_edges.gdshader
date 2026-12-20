shader_type canvas_item;
render_mode unshaded;
uniform sampler2D actor : filter_linear, repeat_disable;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform float radius=1.5;
uniform float body_mix=.58;

uniform int paint_mode=0;
void fragment(){
	// Derivatives map one screen pixel to the cropped actor camera.
	vec2 dx=vec2(dFdx(UV.x),0.)*radius;
	vec2 dy=vec2(0.,dFdy(UV.y))*radius;
	vec4 center=texture(actor,UV);
	float coverage=(texture(actor,UV+dx).a+texture(actor,UV-dx).a+
		texture(actor,UV+dy).a+texture(actor,UV-dy).a+center.a*2.)/6.;
	float line_scale=smoothstep(.00045,.0021,abs(dx.x));
	float edge=smoothstep(.015,.32,min(coverage,1.-coverage));
	if(max(center.a,edge)<.001)discard;
	vec3 src=texture(scene,SCREEN_UV).rgb;
	// Suppress the interior pass where foreground scenery obscures the actor.
	float visible_body=center.a*(1.-smoothstep(.18,.52,length(src-center.rgb)));
	float amount=mix(body_mix*visible_body,.91,edge);
	// A tighter kernel within the silhouette preserves eyes and stitch work.
	float spread=radius*mix(.61,1.,edge);
	vec2 x=vec2(SCREEN_PIXEL_SIZE.x,0.)*spread;
	vec2 y=vec2(0.,SCREEN_PIXEL_SIZE.y)*spread;
	vec3 sides=texture(scene,SCREEN_UV+x).rgb+texture(scene,SCREEN_UV-x).rgb+
		texture(scene,SCREEN_UV+y).rgb+texture(scene,SCREEN_UV-y).rgb;
	vec3 corners=texture(scene,SCREEN_UV+x+y).rgb+texture(scene,SCREEN_UV-x-y).rgb+
		texture(scene,SCREEN_UV+x-y).rgb+texture(scene,SCREEN_UV-x+y).rgb;
	vec3 soft=(src*4.+sides*2.+corners)/16.;
	if(paint_mode>0){
		// Tint only the inside of a visible silhouette. Leave foreground grass alone.
		float border=smoothstep(.025,.31,1.-coverage)*visible_body;
		vec3 ink=mix(vec3(.082,.055,.099),src*vec3(.45,.33,.46),.6);
		vec3 paint=mix(src,soft,.68*amount);
		if(paint_mode==2){
			// A narrow brown line on the darker side of abrupt colour breaks.
			float delta=dot(sides*.25-src,vec3(.30,.58,.12));
			float seam=smoothstep(.055,.20,delta)*visible_body;
			float strength=max(.50*border*line_scale,.33*seam);
			vec3 chalk=mix(src,soft,.87*amount);
			COLOR=vec4(mix(chalk,vec3(.122,.071,.105)+.11*src,strength),1.);
		}else COLOR=vec4(mix(paint,ink,.78*border*line_scale),1.);
	}else COLOR=vec4(soft,amount);
}
