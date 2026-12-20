extends Node3D
signal footfall(depth:float,speed:float,entry:bool,at:Vector2)
const ANGLE=42.
const Roads=preload("res://north_roads.gd")
const Plots=preload("res://plots.gd")
const River=preload("res://river.gd")
var current:=0.
var last_step:=Vector2(100.,100.)
var rings:=PackedVector4Array()
const BASE_TOP=92.
var surface_top:=BASE_TOP # Initial ray origin, expanded by edits.
var floor_tiles:Array[MeshInstance3D]=[]
var grass_tiles:Array[MeshInstance3D]=[]
var near_grass:Array[ArrayMesh]=[]
var overview_grass:Array[ArrayMesh]=[]
var overview_mode:=false
var water:ShaderMaterial
var waterways
var mats:Array=[]
var rng:=RandomNumberGenerator.new()
var gust:=1.
var trail:=PackedVector2Array()
var elapsed:=0.
const CELL=.25
const SPAN=96.-River.EDGE
const GRID=int(SPAN/CELL)
const OFFSET=Vector2(96,-River.EDGE)
const VALLEY=Vector2(7,-320)
const PLATEAU=Vector2(244,-370)
const GORGE=Vector2(137,-351)
const OLD_EAST=351.
const EAST=OLD_EAST+448.
const EDGE_X=832
const EXTENT_X=EDGE_X+96
const CAPE=Vector2(566,-255)
const PLAIN=Vector2(607,-196)
const PASS=Vector2(619,-290)
const TOWN=preload("res://guild.gd").PLAZA
const WIDTH=int(EXTENT_X/CELL)
const JOIN=int((OLD_EAST+OFFSET.x)/CELL)
const LIMIT=Vector2(70,64)
var grove:=preload("res://grove.gd").new()

# Two crossing points soften the banks where the road climbs.
# Only attach a sampling surface once a drawing has changed terrain.
static var sculpt:Image
static var north_base:Image
var heights:Image
var relief:ImageTexture

func _exit_tree():
	if sculpt==heights: sculpt=null
	north_base=null

static func sample_height(img:Image,p:Vector2)->float:
	var uv:=(p+OFFSET)/CELL
	uv=uv.clamp(Vector2.ZERO,Vector2(WIDTH,GRID))
	var i:=mini(int(uv.x),WIDTH-1)
	var j:=mini(int(uv.y),GRID-1)
	return lerpf(lerpf(img.get_pixel(i,j).r,img.get_pixel(i+1,j).r,uv.x-i),
		lerpf(img.get_pixel(i,j+1).r,img.get_pixel(i+1,j+1).r,uv.x-i),uv.y-j)

static func y_at(p:Vector2)->float:
	return Plots.grade(p,sample_height(sculpt,p) if sculpt else base_height(p))

static func base_height(p:Vector2)->float:
	if north_base and (p.y<=-192. or p.x>351. or (p.x>282. and p.y< -24.) or (p.y< -136. and p.x>194. and p.x<317.)): return sample_height(north_base,p)
	return profile_height(p,River.section(p.y))

static func profile_height(p:Vector2,channel:Vector4)->float:
	if p.x>351.:
		var eastern:=cliff_country(p,rim_at(p.x))
		if p.x>=392.: return eastern
		return lerpf(profile_height(Vector2(351.,p.y),channel),eastern,smoothstep(351.,392.,p.x))
	if p.y<=-224.: return north_height(p,channel)
	var h:=upland(p)
	var bank:=p.x-channel.x-channel.y
	# Round off the two remaining ridge ends before they reach the east meadow.
	if p.x>32. and p.x<84. and p.y>-25. and p.y<38.:
		var fade:=smoothstep(32.,48.,p.x)*(1.-smoothstep(62.,84.,p.x))
		fade*=smoothstep(-25.,-17.,p.y)*(1.-smoothstep(27.,38.,p.y))
		var smoothed:=h
		for offset in [-8.,-6.,-4.,-2.,2.,4.,6.,8.]:
			smoothed+=upland(p+Vector2(0.,offset))
		h=lerpf(h,smoothed/9.,fade)
	if bank>0. and p.x<58. and p.y>-30. and p.y<27.:
		var blend:=smoothstep(.9,5.8,bank)*(1.-smoothstep(33.,58.,p.x))
		blend*=smoothstep(-30.,-19.,p.y)*(1.-smoothstep(18.,27.,p.y))
		h=lerpf(h,right_bank(p.x,p.y),blend)
	h=River.carve(p.x,h,channel)
	if p.y< -192.:
		var lake_front:=smoothstep(151.,188.,p.x)*(1.-smoothstep(260.,299.,p.x))
		return lerpf(h,north_height(p,channel),smoothstep(192.,224.-14.*lake_front,-p.y))
	return h

# South lip of the spur. A recessed cove separates the long slab from the bluff.
static func rim_at(x:float)->float:
	var u:=x-501.
	return -216.-.18*u-11.*exp(-pow((u+13.)/12.,2))+5.*exp(-pow((u-16.)/12.,2)) \
		-12.*smoothstep(24.,51.,u)+2.1*sin(.26*u)+.66*sin(.8*u)+.27*sin(1.84*u)

# Winding thalweg, a tributary joining from the northeast and a shallow
# blind basin. Vary the width independently of depth along the run.
static func downland(x:float,z:float)->float:
	var u:=x-546.
	var v:=z+235.
	var line:=v-11.-.35*u-12.*sin(.045*u-.54)-4.*sin(.092*u)
	var fork:=v-39.+.74*(u-61.)+10.*sin(.073*(u-61.))
	var w:=smoothstep(0.,54.,u)*(1.-smoothstep(172.,270.,u))
	var width:=25.+3.*sin(.071*u)
	var channel:=(11.8*exp(-pow(line/width,2))+3.*exp(-pow(line/8.,2)))*w
	var tributary:=12.5*exp(-pow(fork/22.,2))*smoothstep(53.,108.,u)*(1.-smoothstep(195.,264.,u))
	var h:=18.2+2.3*sin(.037*x+.022*z)*cos(.029*z)+1.42*sin(.048*z-.027*x)
	h+=.57*sin(.093*x+.056*z)*cos(.079*z)+.14*sin(.19*z-.1*x)
	h+=8.5*exp(-pow((line-48.)/28.,2))*smoothstep(5.,48.,u)*(1.-smoothstep(135.,203.,u))
	h+=11.*exp(-pow((u-125.)/43.,2)-pow((v-7.)/25.,2))
	h+=6.4*sin(.024*u+.019*v)*sin(.042*v-.008*u)*smoothstep(50.,123.,absf(v))
	h-=10.5*exp(-pow((u-173.)/37.,2)-pow((v-125.)/27.,2))
	h+=5.*smoothstep(310.,440.,-z)
	var gully:=v+31.-.58*(u-92.)+5.*sin(.096*u)
	var cut:=6.4*exp(-pow(gully/12.,2))*smoothstep(54.,92.,u)*(1.-smoothstep(131.,171.,u))
	return h-maxf(channel,tributary)-cut

static func cliff_country(p:Vector2,rim:float)->float:
	var x:=p.x
	var z:=p.y
	var low:=downland(x,z)
	if x>662. or z> -90.: return low
	var v:=z+255.
	# Keep a single, continuous tongue through the two recessed coves.
	# The nose broadens past the neck, then turns on unequal facets.
	var center:=v-3.6*sin((x-547.)*.077)
	var neck:=exp(-pow((x-541.)/12.,2))
	var span:=17.5-7.1*neck+.95*sin(.27*x)+.43*sin(.83*x)
	var nose:=maxf(x-594.+.66*absf(center-1.),.59*(x-584.)+.81*(center-10.))
	var tongue:=maxf(nose,absf(center)-span)
	var mainland:=maxf(z-rim,x-518.+.31*v+3.6*sin(.19*v))
	var d:=minf(mainland,tongue)
	var shelf:=smoothstep(340.,502.,x)
	var lengthwise:=smoothstep(453.,578.,x)
	var back:=smoothstep(-477.+41.*lengthwise,-314.+61.*lengthwise,z)
	var top:=87.2+1.12*sin(.089*x+.057*z)+.65*cos(.18*z-.07*x)
	top+=.15*sin(.41*x+.25*z)+.09*cos(.73*z-.27*x)
	var edge:=smoothstep(.34,.96,shelf*back)
	var cut:=d+.32*sin(.94*x+.66*z)+.16*sin(2.48*x-.87*z)
	# A fractured upper wall, recessed shelf, lower scarp and spreading talus.
	var fan:=maxf(z+218.+.23*(x-502.)+9.*sin(.053*x),1.59*(x-518.)+.16*v)
	var spur:=.5+.5*sin(.125*x-.061*z+sin(.17*z))
	var bench_weight:=.045+.097*spur
	var bench:=cut-11.-6.*spur-2.6*sin(.172*x+.08*z)-1.4*sin(.34*x-.16*z)
	var fall:=.46*smoothstep(-.7,6.2,cut)+.19*smoothstep(-1.,26.,d)
	fall+=bench_weight*smoothstep(-3.,6.,bench)+(.35-bench_weight)*smoothstep(-4.,64.,fan)
	# A more vertical face along the last slab, with a broken foot below.
	var block:=.75*smoothstep(-.55,4.8,cut)+.16*smoothstep(3.,11.,d)+.09*smoothstep(6.,25.,d)
	fall=lerpf(fall,block,smoothstep(509.,537.,x))
	var ramp:=1.-smoothstep(-46.,92.,maxf(z+214.+.1*(x-449.),x-519.))
	var h:=lerpf(low,top,shelf*back*lerpf(ramp,1.-fall,edge))
	# Run the back slope below the 42-degree view ray, leaving the far
	# shoulder visible without hiding walkers behind the projecting rock.
	var rear:=smoothstep(0.,9.,-center)
	var shoulder:=lerpf(low,top,shelf*back*(1.-smoothstep(466.,584.,x+.15*v)))
	var reach:=maxf(0.,x-573.)
	var taper:=minf(span-1.,18.-.057*reach*reach)
	var spine:=86.5-.799*maxf(0.,-center-taper)-maxf(0.,x-593.)*4.5
	# Fade into the traversable northern saddle before the cross-country trail.
	spine=lerpf(spine,low,smoothstep(80.,102.,-v))
	return lerpf(h,maxf(shoulder,minf(top,spine)),rear*smoothstep(450.,521.,x))

static func north_height(p:Vector2,s:Vector4)->float:
	var x:=p.x
	var n:=-p.y-192.
	var bank:=absf(x-s.x)-s.y
	if bank<0.: return River.carve(x,s.z,s)
	# The low floodplain widens on the inside of the bends.
	var wash:=.6+.15*sin(.28*x+.1*n)+.12*cos(.23*n-.13*x)
	var beach:=s.z+bank*.065+wash*smoothstep(0.,7.,bank)
	var roll:=1.6*sin(.061*x+.036*n)+1.15*cos(.074*n-.024*x)+.38*sin(.17*x-.09*n)
	var h:=15.+roll+6.4*smoothstep(93.,188.,n)
	if x<s.x:
		# A broken western ridge, lower where the first ford meets the meadow.
		var spine:=-42.+17.*sin(n*.041)+.18*n
		h+=(6.+7.*smoothstep(40.,110.,n))*exp(-pow((x-spine)/25.,2))
		h+=5.*exp(-pow((n-94.)/18.,2)-pow((x+19.)/26.,2))
	else:
		# An open saddle, a curving escarpment and a high eastern bowl.
		var line:=104.+.25*(x-145.)+17.*sin(.034*x)+4.*sin(.093*x)
		var shelf:=smoothstep(75.,129.,x)*(1.-smoothstep(196.,269.,x))
		var ramp:=5.+12.*exp(-pow((x-156.)/23.,2))+3.*sin(.077*x)
		h+=shelf*(9.*smoothstep(-ramp,ramp,n-line)-6.*smoothstep(22.,89.,n-line))
		h+=8.*exp(-pow((x-108.-.21*n)/30.,2)-pow((n-62.)/44.,2))
		h-=6.*exp(-pow((x-209.)/45.,2)-pow((n-60.)/33.,2))
		if n>100. and x>177.: h=high_cirque(x,n,h)
		if n>100. and x<228.: h=cut_valley(x,n,h)
		if River.LAKE.has_point(p):
			var d:=River.shore(p)
			if d<0.: return River.LAKE_LEVEL-River.lake_depth(p,d)
			# Sandy shallows in the south, steep bluffs on the far bank.
			var bluff:=smoothstep(68.,95.,n)*(1.-smoothstep(204.,251.,x))
			var margin:=River.LAKE_LEVEL+.13*d+smoothstep(.5,6.,d)*(.49+.2*roll)
			var mound:=3.3*smoothstep(1.,8.,d)*(1.-smoothstep(10.,17.,p.distance_to(River.ISLAND)))
			h=lerpf(margin+mound,h, smoothstep(1.,lerpf(14.,7.,bluff),d))
	var spill:=smoothstep(108.,130.,n)*(1.-smoothstep(136.,159.,n))
	h=lerpf(h,21.7+roll*.36,spill*(1.-smoothstep(9.,35.,bank)))
	var ledge:=7.6+1.3*sin(.44*n)+.48*cos(.94*n)+1.8*sin(.34*x)
	var apron:=lerpf(21.+6.*sin(.071*n),ledge,spill)
	# Preserve the shape of the existing unedited ridgeline.
	if h>36.: h=36.+6.*tanh((h-36.)/6.)
	return lerpf(beach,h,smoothstep(1.,apron,bank))

static func gorge_axis(n:float)->float:
	return 137.+.34*(n-159.)+14.*sin((n-159.)*.083)+3.*sin((n-159.)*.19)

static func cut_valley(x:float,n:float,h:float)->float:
	var side:=x-gorge_axis(n)
	var reach:=smoothstep(100.,136.,n)*(1.-smoothstep(217.,262.,n))
	var width:=6.5+3.1*sin(n*.092)+5.*smoothstep(192.,228.,n)
	# A narrow passage between a west-facing ramp and a broken scarp.
	var floor_y:=15.4+.045*(n-112.)+.31*sin(.15*n+.06*x)
	var span:=absf(side)-width
	var flank:=smoothstep(0.,12. if side>0. else 24.,span)
	var spur:=exp(-pow((span-14.)/16.,2))*(9.+3.1*cos(.12*n))
	var saddle:=smoothstep(5.,21.,absf(n-188.-side*.37))
	var crest:=h+spur*saddle
	return lerpf(h,lerpf(floor_y,crest,flank),reach)

static func high_cirque(x:float,n:float,h:float)->float:
	# A horseshoe ridge folds around a low meadow, with an opening to the southwest.
	var q:=Vector2(x-271.+.19*(n-180.),n-180.)
	var radius:=Vector2(.82*q.x,q.y).length()+3.*sin(.105*x+.076*n)+1.4*sin(.23*x-.132*n)
	var gap:=smoothstep(13.,38.,absf(q.x-.74*q.y))+smoothstep(-28.,0.,q.y)
	var rim:=smoothstep(32.,45.,radius)*(1.-smoothstep(49.,78.,radius))
	var peaks:=14.+3.6*sin(.059*x+.036*n)+2.1*cos(.117*n-.083*x)
	var inner:=17.+.032*q.y+.55*sin(x*.084)*cos(n*.097)
	var basin:=lerpf(inner,h,smoothstep(22.,65.,radius))
	var shoulder:=6.*smoothstep(300.,368.,x)*smoothstep(110.,189.,n)
	return lerpf(h,basin+rim*peaks*minf(1.,gap)+shoulder,smoothstep(100.,127.,n)*smoothstep(177.,205.,x))

# Scalloped turf edges above the ford. The path climbs the softer ends.
static func right_bank(x:float,z:float)->float:
	var trail:=exp(-pow((x+7.5)/4.3,2))
	var toe:=14.2+2.5*sin(.19*x+.6)-.068*x+.42*sin(.49*x)
	var lip:=9.9+2.35*sin(.22*x-.45)+.64*cos(.49*x+.8)
	var brow:=5.1+1.95*sin(.15*x-1.1)-.95*sin(.34*x-.6)
	brow+=3.25*exp(-pow((x-.5)/4.1,2))
	var width:=.85+.82*trail
	var low:=1.08*smoothstep(-width,width,toe-z)
	var mid:=1.94*smoothstep(-width-.32,width+.32,lip-z)
	var high:=1.54*smoothstep(-width-.11,width+.11,brow-z)
	var rise:=low+mid+high
	# Eastward the lowest bench dissolves into the meadow, then the upper edge.
	var skirt:=4.56*smoothstep(-9.,9.,8.+.17*(x-15.)-z)
	rise=lerpf(rise,skirt,smoothstep(10.,34.,x+z*.54))
	# A long diagonal shoulder above the bend, cut by a single short grass ledge.
	var line:=-11.2+.26*(x-6.)+2.1*sin(.145*x-.8)
	var ramp:=smoothstep(-8.1,8.1,line-z)
	var shelf:=smoothstep(-1.3,1.3,line+2.6+1.3*sin(.3*x)-z)
	var cut:=1.62*exp(-pow((x-3.)/10.,2))
	var top:=(5.22-cut)*ramp+cut*shelf
	var knoll:=1.48*exp(-pow((x-24.)/11.,2)-pow((z-16.)/9.,2))
	return rise+top+knoll+.13*sin(.28*x+.19*z)+.11*cos(.41*z-.14*x)


static func upland(p:Vector2)->float:
	var x:=p.x
	var z:=p.y
	if x>=95.: return eastern_height(x,z)
	var south:=8.0+3.1*sin(.18*x+1.6)+1.3*sin(.43*x+2.9)+.13*x+.35*sin(.91*x)
	var north:=-10.0+2.6*sin(.19*x-1.5)+1.0*sin(.51*x)-.12*x+.29*cos(.88*x)
	var apron:=2.3+4.7*exp(-pow((x-21.)/8.,2))+6.2*exp(-pow((x+7.5)/6.,2))
	var pass_width:=2.5+5.*exp(-pow((x+14.)/6.,2))+6.8*exp(-pow((x-10.5)/6.5,2))
	var h:=4.6*smoothstep(-apron,apron,south-z)
	h+=5.2*smoothstep(-pass_width,pass_width,north-z)
	h+=3.2*exp(-pow((x+18.)/9.,2)-pow((z+17.)/8.,2))
	h+=2.6*exp(-pow((x-19.)/8.,2)-pow((z-1.)/7.,2))
	h+=1.9*exp(-pow((x-8.)/9.,2)-pow((z-19.)/6.,2))
	# The first meadow stays in the centre. Beyond it are broader shoulders and hollows.
	h+=smoothstep(36.,58.,p.length())*(2.1*sin(.096*x+.08*z)*cos(.079*z)+1.3*sin(.17*x-.06*z))
	h+=4.4*exp(-pow((x-47.)/12.,2)-pow((z+49.)/9.,2))
	h+=3.4*exp(-pow((x+54.)/13.,2)-pow((z-41.)/10.,2))
	h+=.34*sin(x*.22)*cos(z*.19)+.14*sin(.38*z+.14*x)

	return lerpf(h,eastern_height(x,z),smoothstep(70.,95.,x))

# A broad south-facing apron below one receding northern shoulder.
static func eastern_height(x:float,z:float)->float:
	if x>192.:
		var d:=maxf(absf(x-260.)-54.,absf(z+120.)-45.)
		var uplands:=7.2+1.3*sin(.055*x+.077*z)+.78*sin(.12*x-.063*z)+.28*cos(.19*z)
		var base:=lerpf(7.8,uplands,smoothstep(0.,15.,d))
		if x>=206.: return base
		var blend:=smoothstep(192.,206.,x)
		return lerpf(eastern_height(192.,z),base,blend)
	var fan:=smoothstep(78.,155.,x)
	var grade:=10.2-5.9*fan-.036*(z+26.)
	var crest:=-48.+.23*(x-105.)+.003*(x-118.)*(x-118.)
	var shoulder:=7.7*exp(-pow((x-117.)/31.,2)-pow((z-crest)/(13. if z>crest else 27.),2))
	var spur:=5.6*exp(-pow((x-84.)/19.,2)-pow((z-12.)/32.,2))
	var hollow:=-2.3*exp(-pow((x-129.)/35.,2)-pow((z-21.)/24.,2))
	var rim:=4.8*exp(-pow((x-179.)/23.,2)-pow((z-49.)/42.,2))
	return grade+shoulder+spur+hollow+rim+.19*sin(.132*x+.067*z)*cos(.21*z)+.07*sin(.35*z-.18*x)

static func point(p:Vector2)->Vector3:
	return Vector3(p.x,y_at(p),p.y)

# Bake the mesh heights and gradients together so blades follow the same surface.
const Study=preload("res://rock_study.gd")
func relief_map(study_materials:Array=[])->Image:
	var img:=Image.create(WIDTH+1,GRID+1,false,Image.FORMAT_RGBAF)
	for j in GRID+1:
		var channel:=River.section(j*CELL-OFFSET.y)
		for i in JOIN+1:
			var p:=Vector2(i,j)*CELL-OFFSET
			img.set_pixel(i,j,Color(profile_height(p,channel),0,0))
	# Keep all pre-expansion samples in place; cache the rim per column.
	for i in range(JOIN+1,WIDTH+1):
		var x:=i*CELL-OFFSET.x
		var rim:=rim_at(x)
		var blend:=smoothstep(351.,392.,x)
		for j in GRID+1:
			var target:=cliff_country(Vector2(x,j*CELL-OFFSET.y),rim)
			img.set_pixel(i,j,Color(lerpf(img.get_pixel(JOIN,j).r,target,blend),0,0))
	# The camera looks north. Keep the foreground slope below the view ray,
	# preserving the far walls and easing the ramp at either end.
	var first:=int((82.+OFFSET.x)/CELL)
	for j in range(1,int((OFFSET.y-208.)/CELL)):
		for i in range(first,WIDTH+1):
			var h:=img.get_pixel(i,j).r
			var rise:=h-img.get_pixel(i,j-1).r
			if rise>.46*CELL:
				var capped:=.46*CELL+.19*CELL*tanh((rise-.46*CELL)/(.19*CELL))
				if i*CELL-OFFSET.x>494. and j*CELL-OFFSET.y< -244.:
					capped=minf(.81*CELL,rise)
				var blend:=smoothstep(82.,98.,i*CELL-OFFSET.x)*smoothstep(208.,220.,OFFSET.y-j*CELL)
				img.set_pixel(i,j,Color(h-(rise-capped)*blend,0,0))
	# Keep the unedited surface for actor height and the studio restore brush.
	if not study_materials.is_empty(): Study.bake(img,OFFSET,CELL,study_materials)
	preload("res://guild.gd").level(img,OFFSET,CELL)
	preload("res://market_study/street.gd").level(img,OFFSET,CELL)
	const Mill=preload("res://wind_hall.gd")
	if Mill.enabled() or "--market-shops" in OS.get_cmdline_user_args(): Mill.prepare(img,OFFSET,CELL)
	north_base=img.duplicate()
	north_base.convert(Image.FORMAT_RF)
	for j in GRID+1:
		var s:=River.section(j*CELL-OFFSET.y)
		for i in WIDTH+1:
			var dx:=(img.get_pixel(mini(i+1,WIDTH),j).r-img.get_pixel(maxi(i-1,0),j).r)/(2.*CELL)
			var dz:=(img.get_pixel(i,mini(j+1,GRID)).r-img.get_pixel(i,maxi(j-1,0)).r)/(2.*CELL)
			var p:=Vector2(i,j)*CELL-OFFSET
			var shore:=absf(p.x-s.x)-s.y
			if River.LAKE.has_point(p): shore=minf(shore,River.shore(p))
			img.set_pixel(i,j,Color(img.get_pixel(i,j).r,dx,dz,shore))
	return img

func install(mesh:Mesh,mat:Material)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=mesh
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func material(sh:Shader)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=sh
	m.set_shader_parameter("meadow",preload("res://ground.png"))
	m.set_shader_parameter("clouds",preload("res://wind.png"))
	m.set_shader_parameter("town_mask",preload("res://coverage.png"))
	mats.append(m)
	return m

# The lower surface shares the plain's elevations beyond the buttress.
# Keep it under the upper grid at its perimeter and do not modify travel data.
var ledge_bed:Image
func inside_recess(p:Vector2,height:float)->bool:
	if not ledge_bed or height>=79. or p.x<=520. or p.x>=615. or p.y<=-312. or p.y>=-211.: return false
	var cell:=ledge_bed.get_pixelv(Vector2i(((p-Vector2(512,-352))/CELL).round()))
	return cell.a-cell.r>.35

func cliff_apron(floor_mat:ShaderMaterial,blades:ShaderMaterial):
	var bed:=Image.create(513,641,false,Image.FORMAT_RGBAF)
	for j in 641:
		for i in 513:
			var p:=Vector2(512,-352)+Vector2(i,j)*CELL
			var delta:=p-Vector2(548,-247)
			var toe:=15.*exp(-pow(delta.x/24.,2)-pow(delta.y/22.,2))
			toe+=3.4*exp(-pow((delta.x-10.)/12.,2)-pow((delta.y-9.)/13.,2))
			var original:=y_at(p)
			# Return the lower grass to the walking surface before the east trail.
			var join:=smoothstep(599.,606.,p.x)
			var h:=lerpf(minf(downland(p.x,p.y)+toe,original),original,join)-.04
			bed.set_pixel(i,j,Color(h,0,0,original))
	for j in range(1,640):
		for i in range(1,512):
			var dx:=(bed.get_pixel(i+1,j).r-bed.get_pixel(i-1,j).r)*2.
			var dz:=(bed.get_pixel(i,j+1).r-bed.get_pixel(i,j-1).r)*2.
			bed.set_pixel(i,j,Color(bed.get_pixel(i,j).r,dx,dz,bed.get_pixel(i,j).a))
	ledge_bed=bed
	var texture:=ImageTexture.create_from_image(bed)
	for mat in [floor_mat,blades]: mat.set_shader_parameter("apron",texture)
	# The one metre model offset identifies the lower sheet in both shaders.
	for tile in floor_tiles:
		var p:=tile.position
		if p.x<512 or p.x>640 or p.z< -352 or p.z> -192: continue
		var below:=install(tile.mesh,floor_mat)
		below.position=p+Vector3.DOWN
		below.custom_aabb=tile.custom_aabb
	var count:=grass_tiles.size()
	for i in count:
		var p:=grass_tiles[i].position
		if p.x<512 or p.x>=640 or p.z< -352 or p.z>= -192: continue
		var below:=install(near_grass[i],blades)
		below.position=p+Vector3.DOWN
		below.custom_aabb=AABB(Vector3(-2,-15,-2),Vector3(12,78,12))
		near_grass.append(below.mesh)
		grass_tiles.append(below)

func _ready():
	rng.seed=651
	var floor_mat:=material(preload("res://ground.gdshader"))
	floor_mat.set_shader_parameter("town_art",preload("res://town.png"))
	floor_mat.set_shader_parameter("gravel",preload("res://gravel.png"))
	floor_mat.set_shader_parameter("paving",preload("res://paving.png"))
	var blades:=material(preload("res://grass.gdshader"))
	water=material(preload("res://river.gdshader"))
	water.set_shader_parameter("gravel",preload("res://gravel.png"))
	for surface in [floor_mat,water]:
		surface.set_shader_parameter("grain",preload("res://grain.png"))
	install(River.surface(),water)
	heights=relief_map([floor_mat,blades] if "--rock-study" in OS.get_cmdline_user_args() else [])
	relief=ImageTexture.create_from_image(heights)
	var road_mask:=Roads.bake()
	for mat in mats:
		mat.set_shader_parameter("relief",relief)
		mat.set_shader_parameter("north_roads",road_mask)
	var plane:=PlaneMesh.new()
	# Shared quarter-metre grid. Cull offscreen tiles before sampling relief.
	plane.size=Vector2(32,32)
	plane.subdivide_width=127
	plane.subdivide_depth=127
	for x in range(-96,EDGE_X,32):
		for z in range(int(River.EDGE)-96,96,32):
			var tile:=install(plane,floor_mat)
			floor_tiles.append(tile)
			tile.position=Vector3(x+16,0,z+16)
			tile.custom_aabb=AABB(Vector3(-16,-21,-16),Vector3(32,BASE_TOP+21.,32))
			if x>=512 and x<608 and z>=-320 and z< -210:
				tile.extra_cull_margin=36.

	var tiles: Array[ArrayMesh]=[]
	for i in 3: tiles.append(make_grass())
	for x in range(-12,24):
		for z in range(-12,12):
			var tile:=install(tiles[rng.randi_range(0,2)],blades)
			grass_tiles.append(tile)
			near_grass.append(tile.mesh)
			tile.position=Vector3(x*8,0,z*8)
			tile.custom_aabb=blade_bounds(heights,x,z)
	for x in range(-12,EDGE_X/8):
		for z in range(-24,12):
			if x<24 and z>=-12: continue
			if Vector2(x*8+4,z*8+4).distance_to(TOWN)<26.: continue
			var tile:=install(tiles[rng.randi_range(0,2) if x<48 else posmod(x+z,3)],blades)
			grass_tiles.append(tile)
			near_grass.append(tile.mesh)
			tile.position=Vector3(x*8,0,z*8)
			tile.custom_aabb=blade_bounds(heights,x,z)
	for i in 3: overview_grass.append(make_grass(590,2.85))
	for x in range(-12,EDGE_X/8):
		for z in range(int(River.EDGE/8)-12,-24):
			var tile:=install(tiles[posmod(x+z,3)],blades)
			grass_tiles.append(tile)
			near_grass.append(tile.mesh)
			tile.position=Vector3(x*8,0,z*8)
			tile.custom_aabb=blade_bounds(heights,x,maxi(z,int(River.EDGE/8)))
			if x>=64 and x<77 and z>=-40 and z<=-32: tile.extra_cull_margin=45.
	cliff_apron(floor_mat,blades)
	add_child(grove)
	grove.populate(self,mats,blades)
	var blooms:=install(preload("res://wildflowers.gd").new().build(grove.flower_patches),blades)
	blooms.custom_aabb=AABB(Vector3(-96,-6,-192),Vector3(480,32,288))
	grass_tiles.append(blooms)
	prepare_spray()
	rings.resize(8)
	rings.fill(Vector4(0,0,-10,0))
	trail.resize(8)
	trail.fill(Vector2.ZERO)

# A strip has a fixed root, a flexible middle and a pointed tip.
func blade_bounds(heights:Image,x:int,z:int)->AABB:
	# Bound actual terrain relief instead of all elevations across the whole map.
	var lo:=100.
	var hi:=-100.
	for j in range(0,33,4):
		for i in range(0,33,4):
			var y:=heights.get_pixel(384+x*32+i,int(OFFSET.y/CELL)+z*32+j).r
			lo=minf(lo,y)
			hi=maxf(hi,y)
	return AABB(Vector3(-2.,lo-1.5,-1.4),Vector3(12.,hi-lo+5.,10.8))

func set_overview(enabled:bool):
	if overview_mode==enabled: return
	overview_mode=enabled
	for i in near_grass.size():
		grass_tiles[i].mesh=overview_grass[i%3] if enabled else near_grass[i]

func make_grass(count:=8200,width_scale:=1.)->ArrayMesh:
	var verts:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	for i in count:
		var c:=Vector3(rng.randf()*8.,rng.randf_range(.24,.57),rng.randf()*8.)
		var w:=rng.randf_range(.03,.058)*width_scale
		var color:=Color(rng.randf(),rng.randf(),rng.randf())
		var k:=verts.size()
		for j in 5:
			verts.append(c)
			colors.append(color)
		uv.append_array([Vector2(-w,0),Vector2(w,0),Vector2(-w*.64,.55),Vector2(w*.64,.55),Vector2(0,1)])
		indices.append_array([k,k+1,k+2,k+1,k+3,k+2,k+2,k+3,k+4])
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=verts
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_COLOR]=colors
	arr[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return mesh

var previous_feet:=Vector2(100.,100.)
var previous_phase:=0.
var currents:=PackedVector4Array()
var drops:Array[MeshInstance3D]=[]
var speeds:Array[Vector3]=[]
var index:=0
var velocity:=Vector2.ZERO

func prepare_spray():
	currents.resize(8)
	var bead:=SphereMesh.new()
	bead.radius=.5
	bead.height=1.
	bead.radial_segments=6
	bead.rings=3
	var pearl:=StandardMaterial3D.new()
	pearl.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	pearl.albedo_color=Color("d9f9f3")
	for i in 48:
		var drop:=install(bead,pearl)
		drop.hide()
		drops.append(drop)
		speeds.append(Vector3.ZERO)

func depth_at(p:Vector2)->float:
	if waterways:
		var painted:Color=waterways.sample(p)
		if painted.r>.5:
			var k:=Vector2i(((p+OFFSET)/CELL).round())
			if heights.get_pixelv(k).a>0.: return 0.
			return maxf(0.,painted.a-y_at(p))
	return River.immersion(p)

func step_ripples(p:Vector2,dt:float,phase:float,yaw:float):
	var depth:=depth_at(p)
	var stride:=p-previous_feet
	var v:=stride/maxf(.0001,dt) if stride.length()<.6 else Vector2.ZERO
	var wet:=depth>.016
	velocity=velocity.lerp(v if wet else Vector2.ZERO,1.-exp(-dt*15.))
	var hit:=(previous_phase<PI)!=(phase<PI)
	var entry:=wet and depth_at(previous_feet)<=.016
	previous_feet=p
	previous_phase=phase
	if v.length()>.25 and (entry or hit):
		var side:=1. if phase<PI else -1.
		var forward:=Vector2(sin(yaw),cos(yaw))
		footfall.emit(depth,v.length(),entry,p+forward*.24+forward.orthogonal()*side*.145)
	for i in drops.size():
		var drop:=drops[i]
		if not drop.visible: continue
		speeds[i].y-=12.*dt
		drop.position+=speeds[i]*dt
		var surface:=River.LAKE_LEVEL if River.LAKE.has_point(Vector2(drop.position.x,drop.position.z)) else River.section(drop.position.z).z
		if waterways:
			var layer:Color=waterways.sample(Vector2(drop.position.x,drop.position.z))
			if layer.r>.5: surface=layer.a
		if drop.position.y<surface: drop.hide()
	if wet and v.length()>.25 and (entry or hit):
		var side:=1. if phase<PI else -1.
		var forward:=Vector2(sin(yaw),cos(yaw))
		var lateral:=forward.orthogonal()*side
		var foot:=p+forward*.24+lateral*.145
		if depth_at(foot)<.01: foot=p
		var force:=clampf(.26+.085*v.length()+depth*.73,.36,1.)
		var channel:=River.section(foot.y)
		var flow:=Vector2(River.section(foot.y+.5).x-River.section(foot.y-.5).x,1.).normalized()
		if River.LAKE.has_point(foot):
			channel.z=River.LAKE_LEVEL
			flow=Vector2.ZERO
		if waterways:
			var layer:Color=waterways.sample(foot)
			if layer.r>.5:
				channel.z=layer.a
				flow=Vector2.ZERO if waterways.items[roundi(layer.r)-1].lake else Vector2(layer.g,layer.b)
		for i in range(7,0,-1):
			rings[i]=rings[i-1]
			currents[i]=currents[i-1]
		rings[0]=Vector4(foot.x,foot.y,current,force)
		currents[0]=Vector4(forward.x,forward.y,flow.x,flow.y)
		for i in int(6.+force*10.):
			var drop:=drops[index]
			var kick:=(lateral if i%3!=0 else -lateral).rotated(rng.randf_range(-.96,.96))*rng.randf_range(.6,2.4)*force+forward*.44+flow*.45
			drop.position=Vector3(foot.x,channel.z+.035,foot.y)
			drop.scale=Vector3(.053,.093,.053)*rng.randf_range(.45,1.32)*force
			drop.rotation.z=-kick.x*.37
			speeds[index]=Vector3(kick.x,rng.randf_range(1.25,3.35)*force,kick.y)
			index=(index+1)%drops.size()
			drop.show()
	water.set_shader_parameter("rings",rings)
	water.set_shader_parameter("currents",currents)
	water.set_shader_parameter("velocity",velocity)

func update(p:Vector2,dt:float,time:float,phase:float,yaw:float):
	current+=dt
	grove.animate(p,time,gust,dt)
	step_ripples(p,dt,phase,yaw)
	water.set_shader_parameter("current",current)
	elapsed+=dt
	if elapsed>=.078:
		elapsed-=.078
		for i in range(7,0,-1): trail[i]=trail[i-1]
	trail[0]=p
	for mat in mats:
		mat.set_shader_parameter("clock",time)
		mat.set_shader_parameter("feet",p)
	mats[1].set_shader_parameter("trail",trail)
	mats[1].set_shader_parameter("wind",gust)
