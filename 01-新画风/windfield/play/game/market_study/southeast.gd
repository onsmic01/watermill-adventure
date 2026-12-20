extends "res://market_study/shop.gd"
# Local +x runs along the storefront toward NE. Local +z points SE.
const TURN=PI/4.
const DATA=[[],[994,953,184],[694,1179,176],[776,1069,173]]
const LAMP=[Vector4.ZERO,Vector4(847,721,1055,665),Vector4(531,951,756,889),Vector4(621,842,811,802)]
func door_spec(i:int): return DATA[i]
func lamp_spec(i:int): return LAMP[i]
func region_for(_i:int): return Rect2i(0,0,1254,1254)
func texture_for(i:int)->Texture2D:
	if not textures.has(i):
		var img=Image.load_from_file(ProjectSettings.globalize_path("res://market_study/%d_se.png"%i))
		img.fix_alpha_edges()
		img.generate_mipmaps()
		textures[i]=ImageTexture.create_from_image(img)
	return textures[i]

func footprint_delta(p:Vector2)->Vector2:
	return (p-anchor).rotated(TURN)

func street_point(x:float,z:float)->Vector2:
	return anchor+Vector2(x,z).rotated(-TURN)

func build(i:int,land):
	super.build(i,land)
	ink.set_shader_parameter("southeast",true)
	for child in shell.get_children():
		if child is MeshInstance3D and child.mesh is QuadMesh: continue
		child.transform=Transform3D(Basis(Vector3.UP,TURN),Vector3.ZERO)*child.transform
	outline.install(self)
	arrival=street_point(-9. if i==1 else 0.,2.)
	var center=street_point(yard.x,yard.y)
	bounds=Vector4(center.x,center.y,yard.z,yard.w)

func part(x:float,z:float,w:float,d:float,h:float,base:=0.,cylinder:=false,wall:=true):
	solid(origin.x+x/unit,origin.y+z*S/unit,w/unit,d*S/unit,h,base,cylinder,wall)

func stair(x:float,width:float,start:float,end:float,rise:float,count:int):
	steps(origin.x+x/unit,width/unit,origin.y+start*S/unit,origin.y+end*S/unit,rise,count)

func armory():
	yard=Vector4(-4.4,-6.1,10.8,6.1)
	part(.62,-7.35,11.4,11.4,9.4,0.,true)
	part(-9.1,-6.91,10.65,10.65,2.27,4.1,true)
	part(-9.1,-7.82,8.6,7.2,4.1)
	for x in [-13.35,-5.28]: part(x,-5.05,1.86,7.42,4.1)
	for ring in [[.62,-7.35,5.3,9.4],[-9.1,-6.91,4.9,6.37]]:
		for j in 12:
			var angle=TAU*j/12.
			part(ring[0]+cos(angle)*ring[2],ring[1]+sin(angle)*ring[2],.96,.86,.78,ring[3])
	for x in [-2.45,2.55]: part(x,-1.15,.82,1.99,1.32)

func pharmacy():
	yard=Vector4(1.5,-5.6,8.,5.7)
	part(1.4,-6.03,14.6,8.38,10.9)
	part(5.9,-3.16,6.51,6.51,5.72,0.,true)
	part(-4.1,-1.15,2.68,1.67,1.45)
	part(1.08,-6.06,9.4,5.,1.43,10.9)

func storehouse():
	yard=Vector4(-.46,-5.9,9.12,6.55)
	part(-3.24,-8.06,10.25,7.,10.6)
	part(3.54,-7.5,6.52,6.86,8.1)
	part(5.14,-3.16,6.05,5.75,5.16)
	part(-.08,-3.32,4.56,3.2,5.3)
	part(-8.53,-2.08,.56,4.98,1.31)
	part(-3.21,-1.6,1.52,2.98,1.25)
	part(-6.43,-4.22,4.44,1.86,1.7)
	part(-6.43,-2.05,4.62,3.0,1.04,0.,false,false)
	part(-8.3,-3.9,1.98,1.96,1.7,3.87)
	stair(-6.15,2.6,1.65,-.55,1.04,6)

func elevation(q:Vector2)->float:
	var local=(q-origin)*Vector2(unit,unit/S)
	if room:
		var at=room.local_point(anchor+local.rotated(-TURN))
		if room.inside or room.on_steps(at): return room.height(at)
	if kind==3:
		var px=origin+local.rotated(-TURN)*Vector2(1.,S)/unit
		var ramp=px-Vector2(560,1170)
		var t=(ramp.y+.326*ramp.x)/(-70.-.326*103.)
		if absf(ramp.x+103.*t)<62. and t>=0. and t<=1.: return t*1.04
		if px.x<558. and px.x>280. and px.y+.326*(px.x-457.)<1101. and px.y>950.: return 1.04
		if local.x< -2.2: return 0.
	for i in ramps.size():
		var r=ramps[i]
		if absf(q.x-r.x)<=r.y*.5 and q.y>=r.w-.02 and q.y<=r.z:
			return rises[i]*clampf((r.z-q.y)/(r.z-r.w),0.,1.)
	return 0.

func allowed(p:Vector2,old:float)->bool:
	if room and room.on_steps(room.local_point(p)):
		return absf(room.height(room.local_point(p))-old)<.32
	if outline.contains(p-anchor): return false
	return absf(elevation(plan(p))-old)<.32

func behind_front(p:Vector2)->bool:
	var q=footprint_delta(p)
	if kind==1 and q.x> -12.5 and q.x< -6.1 and q.y>=-4.25: return false
	if kind==3 and q.x< -2. and q.y> -3.5: return false
	return q.y< -1.82

