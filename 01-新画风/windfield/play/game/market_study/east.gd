extends RefCounted
# Metres in the painted plaza's rotated frame. The last six complete courses
# of the old east arm are centred 2.32 m south of its geometric axis.
const CENTRE=Vector2(72,-2)
# Cross-sections in screen north/south order: Z, left and right of the well.
# The southern points overlap the brick centreline beneath its upper kerb.
const GRAVEL=[
	Vector3(-28.,1.,10.),Vector3(-25.,-1.,11.5),Vector3(-17.,-3.8,10.3),
	Vector3(-11.,-8.4,10.9),Vector3(-6.,-10.6,12.9),Vector3(-2.,-14.8,13.8),
	Vector3(2.,-14.,14.5),Vector3(6.,-9.1,11.),Vector3(10.7,-3.,3.)]
const BEND=11.
const BED=3.45
const WIDTH=2.82
const END=158.
const PLAZA=Vector2(260,-120)
const ANGLE=.23
static func world(q:Vector2)->Vector2:
	return PLAZA+q.rotated(ANGLE)

static func point(x:float)->Vector2:
	# The first two arcs touch tangentially. Keep the original straight
	# courses before the bend and leave the entire well court to the north.
	var dx=sqrt(30.*30.-23.32*23.32)
	if x<72.-dx: return Vector2(x,2.32)
	if x<72.-dx*BEND/30.:
		var u=x-72.+dx
		return Vector2(x,21.32-sqrt(19.*19.-u*u))
	if x<=80.: return Vector2(x,-2.+sqrt(BEND*BEND-(x-72.)*(x-72.)))
	if x>=101.: return Vector2(x,-10.-.15*(x-101.)-5.*smoothstep(109.,154.,x))
	var y=sqrt(BEND*BEND-64.)
	var t=(x-80.)/21.
	return Vector2(x,bezier_interpolate(y-2.,y-2.-56./y,-8.95,-10.,t))

static func sample_path()->PackedVector4Array:
	var samples=PackedVector4Array()
	var run=42.
	var prev=point(42.)
	for x in range(42,int(END)+1):
		var p=point(x)
		run+=prev.distance_to(p)
		var slope=(point(x+.01).y-point(x-.01).y)*50.
		samples.append(Vector4(x,p.y,slope,run))
		prev=p
	return samples

static func road_distance(q:Vector2)->float:
	var x=clampf(q.x,42.,END)
	for i in 4:
		var slope=(point(x+.01).y-point(x-.01).y)*50.
		x=clampf(x+(q-point(x)).dot(Vector2(1.,slope))/(1.+slope*slope),42.,END)
	return q.distance_to(point(x))

static func on_gravel(delta:Vector2)->bool:
	if delta.y<GRAVEL[0].x: return false
	for i in range(1,GRAVEL.size()):
		var a=GRAVEL[i-1]
		var b=GRAVEL[i]
		if delta.y>b.x: continue
		var strip=a.lerp(b,inverse_lerp(a.x,b.x,delta.y))
		return delta.x>=strip.y and delta.x<=strip.z
	return false

static func paved(p:Vector2)->bool:
	var q=(p-PLAZA).rotated(-ANGLE)
	var delta=p-world(CENTRE)
	if on_gravel(delta): return delta.length()>BED-.34
	return road_distance(q)<WIDTH

static func draw_on(chart,tex:Texture2D):
	var scale=chart.SCALE*chart.magnification
	var path=PackedVector2Array()
	for x in range(42,int(END)+1): path.append(chart.xy(world(point(x))))
	var c=chart.xy(world(CENTRE))
	var gravel=PackedVector2Array()
	for row in GRAVEL: gravel.append(c+Vector2(row.y,row.x)*scale)
	for i in range(GRAVEL.size()-1,-1,-1):
		gravel.append(c+Vector2(GRAVEL[i].z,GRAVEL[i].x)*scale)
	chart.draw_colored_polygon(gravel,Color("b4b2a4"))
	for edge in [true,false]:
		var color=Color("958771") if edge else Color("d9c9aa")
		var inset=0. if edge else .37
		chart.draw_polyline(path,color,2.*(WIDTH-inset)*scale,true)
		chart.draw_circle(path[-1],(WIDTH-inset)*scale,color,true,-1.,true)
	chart.draw_circle(c,BED*scale,Color("839451"),true,-1.,true)
	var size=Vector2(tex.get_size())*scale*5.7/tex.get_width()
	chart.draw_texture_rect(tex,Rect2(c-size*Vector2(.48,.84),size),false)
