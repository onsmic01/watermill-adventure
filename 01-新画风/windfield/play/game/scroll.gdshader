shader_type canvas_item;
render_mode unshaded;
uniform float opening=0.;
void fragment(){
 float inset=.5*(1.-opening);
 if(abs(UV.x-.5)>.5*opening) discard;
 vec2 uv=UV;
 // Keep the side rails attached to the moving edge during the reveal.
 if(min(uv.x,1.-uv.x)-inset<.0234375) uv.x+=sign(uv.x-.5)*inset;
 COLOR=vec4(texture(TEXTURE,uv).rgb,1.);
}


