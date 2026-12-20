shader_type spatial;
render_mode ambient_light_disabled,specular_disabled,cull_disabled;
#include "res://light.gdshaderinc"
#include "res://brush/heat.gdshaderinc"
#include "res://plots.gdshaderinc"
#include "res://bed.gdshaderinc"
uniform sampler2D gravel:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving:filter_linear,repeat_disable;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D town_art:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec2 shop_sills[4];
uniform vec4 landings[4];
#include "res://guild_yard.gdshaderinc"
varying vec2 pos;
varying float recess;
varying float lower;
void vertex(){
 pos=VERTEX.xz+MODEL_MATRIX[3].xz;
 vec3 bed=textureLod(relief,terrain_uv(pos),0.).rgb;
 VERTEX.y=grade(pos,bed.r).x;
 lower=MODEL_MATRIX[3].y<-.5?1.:0.;
 recess=lower>.5?0.:undercut(pos,bed);
 if(lower>.5) VERTEX.y=foot_bed(pos).r+1.;
 else VERTEX.y-=recess*1.05*(1.-smoothstep(31.,61.,bed.r));
 VERTEX.x-=recess;
}
// Flat triangular washes with a small directional bias on sun-facing planes.
float clay_planes(vec2 p){
 vec2 cell=floor(p);
 vec2 f=fract(p);
 float a=basin_hash(cell), b=basin_hash(cell+vec2(1.,0.));
 float c=basin_hash(cell+vec2(0.,1.)), d=basin_hash(cell+1.);
 float side=smoothstep(-.036,.036,f.x+f.y-1.);
 return mix((a+b+c)/3.,(b+c+d)/3.,side);
}

// A broken seam between two beds, with a lit lower lip.
float soil_seam(vec2 p, float scale, float aa){
 vec2 cell=vec2(p.x,p.y*scale);
 float step_id=floor(cell.y);
 float shift=basin_hash(vec2(step_id,9.));
 float y=fract(cell.y)-.27-.4*shift;
 float coverage=smoothstep(.29,.64,basin_noise(vec2(p.x*1.3+shift,step_id)));
 float w=max(.012,aa*scale);
 float crack=1.-smoothstep(.014,.04+w,abs(y));
 float lip=1.-smoothstep(.012,.045+w,abs(y+.064));
 return coverage*(.10*lip-.19*crack)*(1.-smoothstep(.05,.21,w));
}

// Broken angular flecks in the cut, painted into the surface.
float soil_chips(vec2 p,float aa){
 vec2 key=floor(p);
 float seed=basin_hash(key);
 vec2 q=fract(p)-.5;
 q.x+=.38*(seed-.5);
 q.y+=.46*(basin_hash(key+8.)-.5)+q.x*(seed-.45);
 float d=max(abs(q.y),max(abs(q.x+.39*q.y)*.63,abs(q.y-.43*q.x)*.85));
 float radius=.06+.115*seed;
 float coverage=(1.-smoothstep(radius-aa,radius+aa,d))*smoothstep(.47,.85,seed);
 return coverage*mix(-.20,.24,smoothstep(-.03,.035,q.y+.25*q.x));
}

vec3 exposed_soil(vec2 p,vec4 bank,vec3 fleck,float aa){
 // Anchor marks to elevation so the grain keeps its scale on steep faces.
 vec2 wall=vec2(p.x,.6*bank.r-.55*p.y);
 float bed=basin_noise(wall*vec2(.47,.75));
 float chips=basin_noise(wall*vec2(1.4,2.1));
 vec2 q=wall+vec2(.28*bed+.1*chips,.36*bed+.12*chips+.12*sin(wall.x*.84));
 float plane=clay_planes(q*vec2(.68,1.17)+q.yx*vec2(.32,-.18));
 float stroke=clay_planes(q*vec2(1.58,4.8)+vec2(0.,-.52*q.x));
 float value=.37*bed+.43*plane+.2*chips;
 float tone=.36*smoothstep(.25,.38,value)+.39*smoothstep(.42,.52,value)+.25*smoothstep(.57,.68,value);
 vec3 clay=mix(vec3(.405,.286,.21),vec3(.855,.645,.395),tone);
 clay+=vec3(.145,.113,.073)*(stroke-.5)+.024*(fleck.g-.5);
 clay*=1.+soil_seam(q,.81,aa)*.55;
 clay*=1.+soil_chips(wall*vec2(1.38,1.83),clamp(aa,.008,.19))*smoothstep(.36,.78,chips)*(1.-smoothstep(.06,.16,aa));
 // Dark humus under the turf and cooler damp clay beside the stream.
 vec2 uphill=normalize(bank.gb);
 float above=length(textureLod(relief,terrain_uv(p+.48*uphill),0.).gb);
 float turf=(1.-smoothstep(.6,1.28,above+.32*(chips-.5)));
 clay=mix(clay,vec3(.275,.254,.154)+.11*plane,turf*.78);
 return mix(clay*vec3(.64,.75,.85),clay,smoothstep(.5,5.,bank.a+bed));
}
// Broken columns: use height as the vertical texture axis, even at a near-vertical lip.
vec3 scarp(vec2 p,vec4 bank,vec3 fleck,float aa){
 float h=bank.r;
 vec2 wall=vec2(p.x-recess+.62*p.y,h);
 // Unequal polygonal blocks. Fracture planes change direction at each bed.
 float bend=basin_noise(wall*.54);
 vec2 uv=wall*vec2(.245,.185)+vec2(.13*bend-.061*h,.26*bend-.055*wall.x);
 vec2 cell=floor(uv),f=fract(uv);
 float closest=10.,next_d=10.;
 vec2 face=vec2(0.);
 float seed=0.;
 for(int j=-1;j<=1;j++){
  for(int i=-1;i<=1;i++){
   vec2 k=vec2(float(i),float(j));
   vec2 site=cell+k;
   vec2 shift=vec2(basin_hash(site),basin_hash(site+vec2(23.,17.)));
   vec2 v=k+.16+.68*shift-f;
   float d=dot(v,v);
   if(d<closest){
    next_d=closest;
    closest=d;
    face=v;
    seed=basin_hash(site+vec2(8.,44.));
   }else next_d=min(next_d,d);
  }
 }
 float edge=next_d-closest;
 float fine=clay_planes(wall*vec2(1.27,1.48)+vec2(.38*bend,.41*wall.x));
 float facet=clay_planes(wall*vec2(.67,.48)+vec2(.35*bend,.15*wall.x));
 float side=dot(normalize(bank.gb),vec2(.85,-.53));
 float light=.42*seed+.40*facet+.18*fine+.17*side-.17*face.x;
 vec3 rock=mix(vec3(.123,.184,.201),vec3(.53,.565,.505),smoothstep(.15,.97,light));
 float joint=(1.-smoothstep(.015,.12+.18*aa,edge))*smoothstep(.23,.65,bend);
 float flake=smoothstep(.23,.4,-face.y+face.x*.32)*smoothstep(.34,.64,fine);
 rock=mix(rock,vec3(.72,.68,.52),flake*.54);
 rock*=1.+1.25*soil_seam(wall+vec2(.7*bend,.56*bend),.45,aa)-.34*joint+.18*(fleck.r-.5);
 rock*=mix(.59,1.,smoothstep(18.,58.,h));
 rock*=mix(vec3(1.),vec3(.40,.53,.59),smoothstep(2.,23.,recess));
 rock+=vec3(.13,.10,.058)*smoothstep(74.,86.,h);
 return rock;
}
// Irregular fracture network with closed, worn sections between plates.
vec2 fractures(vec2 p,float wear,float aa){
 vec2 k=floor(p);
 vec2 f=fract(p);
 float first=10.,second=10.,tone=0.;
 for(int j=-1;j<=1;j++){
  for(int i=-1;i<=1;i++){
   vec2 off=vec2(float(i),float(j));
   vec2 key=k+off;
   float seed=basin_hash(key);
   vec2 delta=off+.1+.8*vec2(seed,basin_hash(key+23.))-f;
   float d=dot(delta,delta);
   second=min(second,max(first,d));
   if(d<first){first=d;tone=seed;}
  }
 }
 float gap=sqrt(second)-sqrt(first);
 float line=1.-smoothstep(.003,.028+aa*.45,gap);
 float bevel=1.-smoothstep(.022,.085+aa*.5,gap);
 return vec2((.062*bevel-.207*line)*smoothstep(.32,.7,wear),tone-.5);
}
// The north-road verge in town.png contains the same pale aggregate as
// the approach. Pick overlapping strips outside the bricks at 48 px/m.
vec3 guild_gravel(vec2 p,vec3 grain_color,float wetness,float footprint){
 vec2 v=mat2(vec2(.8,.6),vec2(-.6,.8))*p;
 float patch=basin_noise(p*.57);
 v+=.22*vec2(basin_noise(p*1.05),basin_noise(p*.87+3.));
 float moss=basin_noise(p*1.13+13.);
 vec3 base=mix(vec3(.565,.482,.359),vec3(.679,.607,.473),patch);
 base+=.103*(grain_color-.5)+vec3(-.057,.003,-.015)*smoothstep(.52,.81,moss);
 float lod=clamp(log2(max(1.,footprint*35.)),0.,2.);
 vec3 sum=vec3(0.);
 float weights=0.;
 // Adjacent tiles share a feathered overlap and independently offset
 // their source strips so no tile boundary or mirrored gravel row shows.
 vec2 grid=v/vec2(.78,2.34);
 vec2 key=floor(grid);
 for(int i=0;i<4;i++){
  vec2 cell=key+vec2(float(i%2),float(i/2));
  vec2 rel=grid-cell;
  vec2 fade=1.-smoothstep(vec2(.32),vec2(.68),abs(rel));
  float w=fade.x*fade.y;
  float seed=basin_hash(cell+11.);
  vec2 at=vec2(3159.+6.*seed,242.+232.*basin_hash(cell+7.));
  vec2 tap=at+rel*vec2(37.44,112.32);
  vec4 texel=textureLod(town_art,tap/vec2(5760.,4608.),lod);
  sum+=mix(base,texel.rgb,texel.a)*w;
  weights+=w;
 }
 vec3 aggregate=sum/max(weights,.001);
 float density=smoothstep(.29,.71,basin_noise(p*.93+12.)+.18*(patch-.5));
 float chip=smoothstep(.62,.79,aggregate.b);
 vec3 dust=mix(base,aggregate*vec3(.82,.86,.89),.36+.45*density);
 return mix(dust,aggregate,chip*(.24+.72*density))*(1.-.17*wetness);
}
// Keep the town's small rounded stones distinct from the larger cut bricks.
// Replace the two worn wheel tracks in gravel.png with a second stone run.
vec3 market_stones(vec2 p,float wetness){
 vec2 uv=mat2(vec2(.96,.28),vec2(-.28,.96))*p/13.6;
 uv+=.038*vec2(basin_noise(p*.33),basin_noise(p*.27+9.));
 float track=abs(fract(uv.x)-.5);
 float worn=1.-smoothstep(.054,.127,abs(track-.18));
 vec3 rock=mix(texture(gravel,uv).rgb,texture(gravel,uv+vec2(.18,.43)).rgb,worn);
 float value=dot(rock,vec3(.28,.57,.15));
 vec3 stone=mix(rock,vec3(value),.56)*vec3(.96,1.,1.035);
 stone=vec3(.58,.575,.54)+1.16*(stone-vec3(.76,.72,.66));
 return clamp(stone,vec3(.18),vec3(.88))*(.95+.10*basin_noise(p*.53))*(1.-.18*wetness);
}
vec3 court_light(vec3 earth,vec2 p,float sun){
 vec3 color=mix(earth*vec3(.81,.87,.94)+vec3(.073,.094,.08),earth*1.035+vec3(.025,.027,.022),sun);
 return color*lit(vec3(1.),p,sun)/mix(mix(vec3(.75,.81,.94)*vec3(1.02,.972,.965),vec3(.235,.365,.326),.39),vec3(1.02,.972,.965),sun);
}
uniform vec4 home_sills[20];
float sill_shade(vec2 p){
 float nearest=6.;
 for(int i=0;i<20;i++){
  vec4 sill=home_sills[i];
  vec2 q=p-sill.xy;
  if(abs(q.x)>sill.z+3. || abs(q.y)>5.) continue;
  float u=clamp(.5+.5*q.x/sill.z,0.,1.);
  if(sill.w==0.) q.y+=1.51*sin(PI*u);
  if(sill.w==1.) q.y+=max(0.,u-.46)*3.88;
  if(sill.w==4. || sill.w==6.) q.y+=.48;
  nearest=min(nearest,length(vec2(max(0.,abs(q.x)-sill.z+.3),q.y)));
 }
 return 1.-.23*(1.-smoothstep(.0,1.12,nearest))-.09*(1.-smoothstep(.3,3.45,nearest));
}
void fragment(){
 vec4 m=meadow_at(pos);
 float sun=light_at(pos);
 m.rgb=meadow_pigment(m.rgb,m.a,sun);
 vec3 pebbles=texture(gravel,pos/8.).rgb;
 float stones=smoothstep(.2,.95,(pos.x>70. || pos.y< -96.)?m.a:texture(paving,pos/192.+.5).r);
 vec3 surface=mix(m.rgb,pebbles,stones);
 vec4 bank=texture(relief,terrain_uv(pos));
 if(lower>.5){
  vec3 bed=foot_bed(pos);
  bank.rgb=bed;
  surface=apron_tint(pos,surface,bed);
 }
 vec3 fleck=texture(grain,pos/6.).rgb;
 float face=0.;
 float aa=max(fwidth(bank.r),length(fwidth(pos)));
 if(pos.y< -192. && pos.x<450.){
  face=smoothstep(.72,1.26,length(bank.gb)+.24*(fleck.r-.5))*smoothstep(192.,216.,-pos.y)*(1.-smoothstep(412.,450.,pos.x));
  if(face>0.) surface=mix(surface,exposed_soil(pos,bank,fleck,aa),face*(1.-stones));
 }
 float talus=smoothstep(17.,43.,bank.r+5.*(fleck.r-.5));
 float cliff=smoothstep(402.,434.,pos.x)*(1.-smoothstep(595.,609.,pos.x+5.*sin(pos.y*.15)));
 cliff*=smoothstep(.64,1.42,length(bank.gb))*mix(.08,1.,talus);
 if(pos.x>402. && lower<.5){
  float cap=cliff_shelf(pos,bank.r);
  float patch=basin_noise(pos*vec2(.42,.83))+.21*(fleck.r-.5);
  float wear=max(rim_wear(pos,bank.r)*talus,cap*(1.-smoothstep(.31,.69,patch)));
  float overhang=textureLod(relief,terrain_uv(pos-vec2(0.,12.)),0.).r-bank.r;
  float shadow=smoothstep(2.,27.,overhang);
  surface=mix(surface,vec3(.35,.39,.31)*(.64+.65*clay_planes(pos*.9)),shadow*.72);
  surface=mix(surface,vec3(.78,.68,.47)*(.81+.33*clay_planes(pos*1.8)),wear*.88);
  if(cliff>.0) surface=mix(surface,scarp(pos,bank,fleck,aa),cliff);
  face=max(face,cliff);
 }
 if(bed_span>0. || pos.x>430.){
  float bare=max(ravine_beds(pos,bank.rgb),max(exposure_at(pos),max(shelf_exposure(pos,bank.r),clean_cap(pos,bank.r))));
  if(bare>.0){
   vec2 q=vec2(pos.x-.27*pos.y,pos.y+.27*pos.x);
   float wash=basin_noise(q*vec2(.52,1.3));
   q+=.25*(wash-.5)+.038*(fleck.r-.5);
   float facet=clay_planes(q*vec2(.67,1.48));
   vec2 split=fractures(q*vec2(.34,.61),wash,aa);
   float cut=smoothstep(.09,.42,bank.b-.42*bank.g+.34*(facet-.5));
   vec3 slab=mix(vec3(.57,.588,.523),vec3(.27,.332,.34),cut);
   slab+=.30*(facet-.5)+.085*(wash-.5)+.07*(fleck.g-.5)+split.x+.117*split.y+.61*soil_chips(q*2.4,aa*2.4);
   if(pos.x>530. && pos.x<601. && bank.r>78.){
    // Small weathered breaks interrupt the larger joints on the upper shelf.
    float worn=basin_noise(q*.89+.4*wash);
    vec2 fine=fractures(q*vec2(.81,1.43)+worn*.24,worn,aa*2.);
    float dusting=clay_planes(q*vec2(2.4,3.8));
    slab+=.052*(dusting-.5)+.058*(worn-.5)+.36*fine.x*smoothstep(.34,.71,wash);
    slab+=vec3(.058,.041,.012)*smoothstep(.61,.76,dusting)*smoothstep(.45,.64,worn);
    slab=mix(slab,slab*vec3(1.16,1.025,.88),.78*smoothstep(530.,565.,pos.x));
   }
   float edge=bare+.27*(wash-.5)+.26*(fleck.r-.5);
   surface=mix(surface,pebbles*.84,smoothstep(.04,.46,edge)*(1.-cliff));
   surface=mix(surface,slab,smoothstep(.31,.69,edge)*(1.-cliff));
  }
 }
 float turf=lower>.5?0.:cape_turf(pos,bank.rgb);
 if(turf>0.) surface=mix(surface,cape_grass(pos),turf);
 float grit=.48*fleck.r+.52*fleck.g;
 float dust=.15*(fleck.g-.5)+.091*(fleck.b-.5)+.075*(fleck.r-.5);
 surface+=dust*(1.-stones)*smoothstep(.05,.94,m.a);
 float wet=smoothstep(.02,.44,bank.a+.12*(grit-.5));
 vec3 sand=mix(vec3(.49,.44,.33),vec3(.82,.745,.55),wet);
 sand+=dust+.35*(pebbles-vec3(.72,.68,.59));
 surface=mix(sand,surface,max(stones,smoothstep(.31,1.26,bank.a+.52*(grit-.5))));
 surface=foundation(pos,surface,fleck);
 vec4 town=texture(town_art,town_uv(pos));
 if(in_east_lane(pos)) town.a*=old_east_end(pos);
 vec3 lawn=vec3(100.);
 float courtyard=0.,yard_turf=0.,east_brick=0.;
 if(near_homes(pos)){
  float d=green_edge(pos);
  yard_turf=1.-smoothstep(.12,.5,d);
  surface*=1.-.17*(1.-smoothstep(.0,1.14,abs(d)));
  float edge=homes_edge(pos)+1.6*(grit-.5);
  float cover=(1.-smoothstep(-2.6,3.4,edge))*smoothstep(-.24,.18,d+.31*(grit-.5));
  // Keep the painted plaza courses in front of the gravel apron.
  cover*=1.-town.a;
  courtyard=cover;
  if(d<0.){
   float pad=stepping_stone(pos)+.12*(grit-.5);
   town=mix(town,vec4(vec3(.68,.635,.57)*(.94+.17*grit-.2*smoothstep(-.11,.04,pad)),1.),1.-smoothstep(-.05,.035,pad));
  }
 }
 if(in_east_lane(pos)){
  vec4 lane=east_lane(pos);
  float edge=lane.x;
  float gravel_edge=well_gravel(pos);
  if(gravel_edge<.8 && green_edge(pos)>.05){
   vec2 d=pos-well_origin;
   float angle=atan(d.y,d.x+.0001);
   courtyard=max(courtyard,1.-smoothstep(-.48,.54,gravel_edge+.4*(grit-.5)));
   if(lane.w<3.9) lawn=vec3(lane.w-3.45,angle*4.1072,0.);
  }
  if(edge<.25){
   float lod=clamp(log2(max(1.,aa*36.)),0.,4.);
   // Reflect the uninterrupted east courses without rotating their bond.
   float run=46.2-abs(mod(lane.y-46.2+7.9,15.8)-7.9);
   vec2 uv=vec2(run,2.32+lane.z*mix(1.,.89,smoothstep(44.,51.,lane.y)))/vec2(120.,96.)+.5;
   vec3 stones_rgb=textureLod(town_art,uv,lod).rgb;
   float course=lane.y*1.14;
   float joint=1.-smoothstep(.012,.048+aa*.32,abs(fract(course)-.5));
   float rim=smoothstep(-.44,-.37,edge);
   vec3 curb=vec3(.82,.765,.665)*(.94+.14*grit-.29*joint);
   stones_rgb=mix(stones_rgb,curb,rim);
   stones_rgb*=1.-.21*(1.-smoothstep(.016,.064,abs(edge+.42)));
   float fill=smoothstep(40.,41.,lane.y)*(1.-smoothstep(-.05,.06,edge));
   east_brick=fill;
   town=mix(town,vec4(stones_rgb,1.),fill);
  }
 }
 if(in_shopping_row(pos)){
  vec3 lane=path_at(pos);
  lawn=lawn_at(pos);
  if(lane.x<.55){
   // Sample the painted north approach at its native 48 px/m. Fold along
   // the road only, keeping the original bond, texel size and lighting.
   float along=-36.9-abs(mod(lane.y,12.)-6.);
   vec2 tap=vec2(clamp(lane.z,-1.65,1.65),along)/vec2(120.,96.)+.5;
   vec4 brick=textureLod(town_art,tap,clamp(log2(max(1.,aa*33.94)),0.,4.));
   float cover=1.-smoothstep(-.17,.28,lane.x+.34*(grit-.5));
   float original=textureLod(town_mask,town_uv(pos),0.).b;
   // The approach mask includes a loose gravel shoulder. Meet the first
   // intact brick course at both T-junctions, preserving the road centre.
   if(pos.x>263. && pos.y< -156.){
    float across=dot(pos-vec2(260.,-120.),vec2(.973666395,.227977524));
    original=smoothstep(-4.05,-3.74,across);
   }
   town=mix(town,vec4(brick.rgb,1.),cover*(1.-smoothstep(.19,.74,original)));
  }
  // The last course shares the sill axis, centre and brick joints of the
  // bottom riser, even where the street approaches at an oblique angle.
  for(int i=0;i<4;i++){
   vec4 sill=landings[i];
   vec2 d=pos-sill.xy;
   if(dot(d,d)>14.) continue;
   vec2 a=normalize(vec2(1.,sill.z));
   vec2 b=vec2(i==0?-.707107:.707107,.707107);
   float det=a.x*b.y-a.y*b.x;
   vec2 q=vec2(d.x*b.y-d.y*b.x,a.x*d.y-a.y*d.x)/det;
   float mask=(1.-smoothstep(sill.w,sill.w+.09,abs(q.x)))
    *smoothstep(-.32,-.06,q.y)*(1.-smoothstep(.77,1.21,q.y));
   if(mask>0.){
    vec2 uv=(vec2(2927.,479.)+48.*q)/vec2(5760.,4608.);
    vec3 tile=textureLod(town_art,uv,clamp(log2(max(1.,aa*48.)),0.,4.)).rgb;
    town=mix(town,vec4(tile,1.),mask);
   }
  }
  lawn.x=max(lawn.x,.24-lane.x);
 }

 vec3 stone=mix(town.rgb,vec3(dot(town.rgb,vec3(.3,.59,.11))),.11);
 stone=mix(stone*vec3(.81,.87,.94)+vec3(.073,.094,.08),stone*1.035+vec3(.025,.027,.022),sun);
 stone*=lit(vec3(1.),pos,sun)/mix(mix(vec3(.75,.81,.94)*vec3(1.02,.972,.965),vec3(.235,.365,.326),.39),vec3(1.02,.972,.965),sun);
 vec3 slope_light=mix(hillside(bank.gb),vec3(.88,.9,.92),face*.82);
 ALBEDO=time_light(mix(lit(surface,pos,sun)*slope_light,stone,town.a))+lamplight(pos);
 if(yard_turf>0.) ALBEDO=mix(ALBEDO,common_turf(ALBEDO,sun),yard_turf*(1.-town.a));
 if(east_brick>0.) ALBEDO*=1.-east_brick*.107*solar_state.x*smoothstep(299.,316.,pos.x);
 float paved=max(stones,max(town.a,courtyard));
 float water=climate.y;
 if(water>0.){
  float flatness=1.-smoothstep(.045,.32,length(bank.gb));
  vec2 q=mat2(vec2(.8,.6),vec2(-.6,.8))*pos;
  q+=.60*(vec2(basin_noise(pos*.84),basin_noise(pos*.91+17.))-.5);
  float hollow=.47*basin_noise(q*vec2(.49,.68))+.30*basin_noise(q*1.52)
              +.16*basin_noise(pos*3.71)+.07*basin_noise(q*8.2)+.055*(grit-.5);
  float depth=hollow-.77+.27*sqrt(water);
  float catchment=flatness*mix(.35,1.,paved)*smoothstep(0.,.14,water);
  float damp=catchment*smoothstep(-.11,.035,depth);
  float pool=catchment*smoothstep(.01,.11,depth);
  vec3 sky=mix(vec3(.09,.15,.22),vec3(.57,.69,.77),solar_state.x);
  ALBEDO*=1.-.055*water-.22*damp;
  ALBEDO=mix(ALBEDO,sky,.26*pool);
  ALBEDO+=pool*climate.w*.23;
 }
 if(guild_origin.x>0. && distance(pos,guild_origin)<60.){
  vec2 q=yard_local(pos);
  float edge=yard_edge(q);
  float court=1.-smoothstep(-.64,.48,edge+.29*(grit-.5));
  if(court>.001){
   vec3 earth=guild_gravel(pos,fleck,water,aa);
   earth*=1.-.11*(1.-smoothstep(3.,5.2,q.y))*(1.-smoothstep(9.,10.6,abs(q.x)));
   // Match the approach's lighting and retain its original brick mask.
   vec3 yard_color=court_light(earth,pos,sun);
   ALBEDO=mix(ALBEDO,time_light(yard_color)+lamplight(pos),court*(1.-town.a));
   vec2 door=vec2(abs(q.x)-1.92,q.y-5.55);
   vec2 board=vec2(abs(q.x-6.18)-1.76,q.y-4.95);
   float glow=exp(-dot(door,door)*.32)+.78*exp(-dot(board,board)*.57);
   ALBEDO+=vec3(.53,.277,.063)*glow*guild_night()*court;
  }
  // Short ambient contact at the foot of the flight, in guild-local metres.
  float toe=(1.-smoothstep(.0,.19,abs(q.y-6.97)))*(1.-smoothstep(2.19,2.47,abs(q.x+.32)));
  ALBEDO*=1.-.25*toe;
 }
 float lane_distance=market_edge(pos);
 if(lane_distance<1.){
  float edge=lane_distance;
  vec3 lane_color;
  if(street_open && pos.x<327.){
   lane_color=court_light(market_stones(pos,water),pos,sun);
  }else{
   vec3 earth=vec3(.61,.495,.325)*(.8+.39*basin_noise(pos*.62))+.13*(fleck-.5)+.68*soil_chips(pos*3.4,.05);
   lane_color=lit(earth*(.79+.21*smoothstep(-2.4,-.6,edge)),pos,sun);
  }
  ALBEDO=mix(ALBEDO,time_light(lane_color),(1.-town.a)*(1.-smoothstep(-.65,.89,edge)));
  if(street_open && pos.x<318.){
   float door_pool=0.;
   for(int i=0;i<4;i++){
    vec2 light_gap=pos-shop_sills[i];
    vec2 axis=vec2(i==0?-.7071:.7071,.7071);
    vec2 local=vec2(abs(dot(light_gap,vec2(axis.y,-axis.x)))-1.7,dot(light_gap,axis));
    door_pool+=exp(-dot(local,local)*.32);
   }
   ALBEDO+=vec3(.53,.277,.063)*door_pool*guild_night();
  }
 }
 if(courtyard>.001){
  // The visible guild forecourt is the market's grey aggregate over the base yard.
  vec3 court=court_light(market_stones(pos,water),pos,sun)*sill_shade(pos);
  float glint=smoothstep(.5,.94,dot(court,vec3(.27,.61,.12)));
  court*=1.-.14*glint*solar_state.x*smoothstep(310.,329.,pos.x);
  ALBEDO=mix(ALBEDO,time_light(court)+lamplight(pos),courtyard*(1.-town.a));
 }
 if(lawn.x<.45){
  // Dressed stone lip with recessed joints, low turf and contact shade.
  float seam=abs(fract((lawn.y+.65*lawn.z)*1.24)-.5);
  float joint=1.-smoothstep(.012,.055+aa*.24,seam);
  float d=lawn.x+.055*(fleck.r-.5);
  vec3 lip=mix(vec3(.43,.38,.30),vec3(.83,.79,.65),1.-smoothstep(-.13,-.035,d));
  lip*=1.-.26*joint+.19*(grit-.5);
  vec3 turf=m.rgb*vec3(1.13,1.09,.88)+.06*(fleck-.5);
  turf*=.75+.25*smoothstep(.34,.83,-d);
  vec3 bed_color=mix(lip,turf,1.-smoothstep(-.39,-.29,d));
  ALBEDO*=1.-.25*(1.-smoothstep(.0,.37,d));
  ALBEDO=mix(ALBEDO,time_light(lit(bed_color,pos,sun))+lamplight(pos),1.-smoothstep(-.04,.045,d));
 }
 if(mill_site.x>0. && distance(pos,mill_site)<51.){
  float yard=1.-smoothstep(-.57,.73,mill_edge(pos));
  vec3 earth=vec3(.57,.418,.274)*(.74+.45*basin_noise(pos*.57))+.13*(fleck-.5)+.62*soil_chips(pos*3.4,.05);
  ALBEDO=mix(ALBEDO,time_light(lit(earth,pos,sun)),yard);
 }
 ALBEDO=ALBEDO*mix(vec3(1.),vec3(.25,.19,.16),charring(pos))+firelight(pos);
 EMISSION=ALBEDO*indirect();
}
