shader_type canvas_item;
render_mode unshaded;
uniform float opening=0.;
const vec2 PAGE=vec2(1280.,720.);
const float RADIUS=46.;
void fragment(){
 float inset=.5*(1.-opening);
 vec2 edge=min(UV,1.-UV)*PAGE;
 edge.x-=inset*PAGE.x;
 // Round the moving silhouette as well as the fully opened page.
 float radius=min(RADIUS,.5*opening*PAGE.x);
 float outside=length(max(vec2(radius)-edge,vec2(0.)))-radius;
 float aa=max(.65,.5*fwidth(outside));
 float silhouette=1.-smoothstep(-aa,aa,outside);
 if(edge.x<0. || silhouette<=0.) discard;
 // Match the inner curve of terrain_chart. Only the frame transmits the scene.
 float interior=74.-length(max(vec2(104.)-edge,vec2(0.)));
 vec2 uv=UV;
 if(edge.x<104. && interior<.5) uv.x+=sign(uv.x-.5)*inset;
 vec3 ink=texture(TEXTURE,uv).rgb;
 float gold=smoothstep(.52,.84,ink.r);
 float frame_alpha=mix(.69,.98,gold);
 COLOR=vec4(ink,silhouette*mix(frame_alpha,1.,smoothstep(-.5,.5,interior)));
}


