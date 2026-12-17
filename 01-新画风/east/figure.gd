extends Node3D

const Land=preload("res://land.gd")
const HIP=.84
const SHIN=.373
var white:=ShaderMaterial.new()
var head:MeshInstance3D
var torso:MeshInstance3D
var hips:MeshInstance3D
var neck:MeshInstance3D
var legs:Array[MeshInstance3D]=[]
var arms:Array[MeshInstance3D]=[]
var phase:=0.
var motion:=0.
var sprint:=0.
var breath:=0.
var oriented:=false

func part(mesh:Mesh)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.mesh=mesh
	piece.material_override=white
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece

func oval(radii:Vector3)->MeshInstance3D:
	var sphere:=SphereMesh.new()
	sphere.radius=1.
	sphere.height=2.
	sphere.radial_segments=32
	sphere.rings=18
	var m:=part(sphere)
	m.scale=radii
	return m

func limb(radius:float,length:float)->MeshInstance3D:
	var tube:=CapsuleMesh.new()
	tube.radius=radius
	tube.height=length+2.*radius
	tube.radial_segments=20
	tube.rings=8
	return part(tube)

func _ready():
	white.shader=preload("res://figure.gdshader")
	head=oval(Vector3(.372,.397,.366))
	torso=oval(Vector3(.292,.419,.222))
	hips=oval(Vector3(.266,.226,.205))
	neck=limb(.128,.15)
	for i in 2:
		legs.append(limb(.126,SHIN))
		legs.append(limb(.107,SHIN))
		legs.append(oval(Vector3(.119,.10,.192)))
		arms.append(limb(.099,.307))
		arms.append(limb(.087,.28))
		arms.append(oval(Vector3(.104,.132,.102)))

func segment(piece:MeshInstance3D,a:Vector3,b:Vector3):
	var axis:=b-a
	piece.position=(a+b)*.5
	piece.quaternion=Quaternion(Vector3.UP,axis.normalized())
	var capsule:=piece.mesh as CapsuleMesh
	piece.scale.y=(axis.length()+2.*capsule.radius)/capsule.height

# The model faces local +Z. Both feet sample the terrain independently.
func pose(at:Vector2,direction:Vector2,distance:float,running:bool,dt:float):
	position=Land.point(at)
	var yaw:=atan2(direction.x,direction.y)
	rotation.y=lerp_angle(rotation.y,yaw,1.-exp(-dt*22.)) if oriented and dt>0. else yaw
	oriented=true
	breath+=dt*2.6
	motion=move_toward(motion,1. if distance>.0001 else 0.,dt*9.)
	sprint=move_toward(sprint,1. if running else 0.,dt*6.)
	phase=fmod(phase+TAU*distance/lerpf(2.35,3.2,sprint),TAU)
	var bob:=sin(breath)*.012*(1.-motion)-cos(2.*phase)*motion*(.028+.024*sprint)
	var center:=Vector3(.031*motion*sin(phase),HIP+bob-.033*motion,0.)
	var tilt:=motion*(.048+.094*sprint)
	hips.position=center
	torso.position=center+Vector3(0,.299,tilt*.65)
	torso.rotation.x=tilt*1.4
	head.position=center+Vector3(0,.986,tilt+.021)
	segment(neck,center+Vector3(0,.51,tilt),head.position-Vector3.UP*.30)
	white.set_shader_parameter("floor_y",position.y)
	white.set_shader_parameter("head_y",head.position.y)
	for i in 2:
		var side:=float(2*i-1)
		var swing:=side*cos(phase)*motion
		var lift:=maxf(0.,-side*sin(phase))*motion
		var index:=3*i
		var hip:=center+Vector3(side*.136,0,0)
		var ankle:=Vector3(side*.151,.112,swing*(.28+.11*sprint))
		var sample_pos:=position+basis*ankle
		var ground:=Land.y_at(Vector2(sample_pos.x,sample_pos.z))
		ankle.y+=clampf(ground-position.y,-.27,.30)+lift*(.19+.125*sprint)
		# Two equal leg links, with a forward pole for the knee.
		var down:=ankle-hip
		var pole:=Vector3.BACK.slide(down.normalized()).normalized()
		var knee:=(hip+ankle)*.5+pole*sqrt(maxf(.0,SHIN*SHIN-.25*down.length_squared()))
		segment(legs[index],hip,knee)
		segment(legs[index+1],knee,ankle)
		legs[index+2].position=ankle+Vector3(0,-.009,.064)
		legs[index+2].rotation.x=lift*.46
		var shoulder:=center+Vector3(side*.269,.467,tilt*.83)
		var angle:=-swing*(.53+.36*sprint)-.17-motion*.14
		var elbow:=shoulder+Vector3(side*.097,-.302*cos(angle),.302*sin(angle))
		var flex:=angle+.32+motion*(.26+.78*sprint)
		var wrist:=elbow+Vector3(side*.012,-.28*cos(flex),.28*sin(flex))
		segment(arms[index],shoulder,elbow)
		segment(arms[index+1],elbow,wrist)
		arms[index+2].position=wrist
		arms[index+2].rotation.x=-flex
