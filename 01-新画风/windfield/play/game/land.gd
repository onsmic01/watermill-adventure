extends Node3D
signal footfall(depth:float,speed:float,entry:bool,at:Vector2)
const ANGLE=42.
const Plots=preload("res://plots.gd")
const River=preload("res://river.gd")
var current:=0.
var last_step:=Vector2(100.,100.)
var rings:=PackedVector4Array()
var grass_tiles:Array[MeshInstance3D]=[]
var near_grass:Array[ArrayMesh]=[]
var overview_grass:Array[ArrayMesh]=[]
var overview_mode:=false
var water:ShaderMaterial
var mats:Array=[]
var rng:=RandomNumberGenerator.new()
var gust:=1.
var trail:=PackedVector2Array()
var elapsed:=0.
const GRID=1152
const SPAN=288.
const CELL=SPAN/GRID
const EAST=351.
const TOWN=Vector2(260,-120)
const WIDTH=1920
const LIMIT=Vector2(70,64)
var grove:=preload("res://grove.gd").new()

# Two crossing points soften the banks where the road climbs.
static func y_at(p:Vector2)->float:
	return Plots.grade(p,base_height(p))

static func base_height(p:Vector2)->float:
	var channel:=River.section(p.y)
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
	return River.carve(p.x,h,channel)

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
func relief_map()->Image:
	var img:=Image.create(WIDTH+1,GRID+1,false,Image.FORMAT_RGBAF)
	for j in GRID+1:
		for i in WIDTH+1:
			var p:=Vector2(i,j)*CELL-Vector2(96,192)
			img.set_pixel(i,j,Color(base_height(p),0,0))
	for j in GRID+1:
		var s:=River.section(j*CELL-192.)
		for i in WIDTH+1:
			var dx:=(img.get_pixel(mini(i+1,WIDTH),j).r-img.get_pixel(maxi(i-1,0),j).r)/(2.*CELL)
			var dz:=(img.get_pixel(i,mini(j+1,GRID)).r-img.get_pixel(i,maxi(j-1,0)).r)/(2.*CELL)
			img.set_pixel(i,j,Color(img.get_pixel(i,j).r,dx,dz,absf(i*CELL-96.-s.x)-s.y))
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
	var heights:=relief_map()
	var relief:=ImageTexture.create_from_image(heights)
	for mat in mats: mat.set_shader_parameter("relief",relief)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(480.,SPAN)
	plane.subdivide_width=WIDTH-1
	plane.subdivide_depth=GRID-1
	var arrays:=plane.get_mesh_arrays()
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i].x+=144.
		verts[i].z-=48.
		verts[i].y=heights.get_pixel(roundi(verts[i].x/CELL)+384,roundi(verts[i].z/CELL)+768).r
		# Extend only the final off-map row, matching the clamped height texture.
		if verts[i].z == -192.: verts[i].z=-232.
	arrays[Mesh.ARRAY_VERTEX]=verts
	var soil:=ArrayMesh.new()
	soil.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	install(soil,floor_mat)

	var tiles: Array[ArrayMesh]=[]
	for i in 3: tiles.append(make_grass())
	for x in range(-12,24):
		for z in range(-12,12):
			var tile:=install(tiles[rng.randi_range(0,2)],blades)
			grass_tiles.append(tile)
			near_grass.append(tile.mesh)
			tile.position=Vector3(x*8,0,z*8)
			tile.custom_aabb=blade_bounds(heights,x,z)
	for x in range(-12,48):
		for z in range(-24,12):
			if x<24 and z>=-12: continue
			if Vector2(x*8+4,z*8+4).distance_to(TOWN)<26.: continue
			var tile:=install(tiles[rng.randi_range(0,2)],blades)
			grass_tiles.append(tile)
			near_grass.append(tile.mesh)
			tile.position=Vector3(x*8,0,z*8)
			tile.custom_aabb=blade_bounds(heights,x,z)
	for i in 3: overview_grass.append(make_grass(590,2.85))
	# Continue the meadow behind the northern crowns in the wide shot.
	for x in range(-6,29):
		for z in range(-29,-24):
			var tile:=install(tiles[posmod(x+z,3)],blades)
			grass_tiles.append(tile)
			near_grass.append(tile.mesh)
			tile.position=Vector3(x*8,0,z*8)
			tile.custom_aabb=blade_bounds(heights,x,-24)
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
			var y:=heights.get_pixel(384+x*32+i,768+z*32+j).r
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

func step_ripples(p:Vector2,dt:float,phase:float,yaw:float):
	var depth:=River.immersion(p)
	var stride:=p-previous_feet
	var v:=stride/maxf(.0001,dt) if stride.length()<.6 else Vector2.ZERO
	var wet:=depth>.016
	velocity=velocity.lerp(v if wet else Vector2.ZERO,1.-exp(-dt*15.))
	var hit:=(previous_phase<PI)!=(phase<PI)
	var entry:=wet and River.immersion(previous_feet)<=.016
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
		if drop.position.y<River.section(drop.position.z).z: drop.hide()
	if wet and v.length()>.25 and (entry or hit):
		var side:=1. if phase<PI else -1.
		var forward:=Vector2(sin(yaw),cos(yaw))
		var lateral:=forward.orthogonal()*side
		var foot:=p+forward*.24+lateral*.145
		if River.immersion(foot)<.01: foot=p
		var force:=clampf(.26+.085*v.length()+depth*.73,.36,1.)
		var channel:=River.section(foot.y)
		var flow:=Vector2(River.section(foot.y+.5).x-River.section(foot.y-.5).x,1.).normalized()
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
	grove.animate(p,time,gust)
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



