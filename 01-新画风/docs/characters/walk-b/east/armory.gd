extends Node3D
const GOLD="e5b756"
const PALE="ffe4a0"
const DARK="343447"
const BLUE="205568"
const WOOD="844633"
const SEA="57ecd6"
var actor
var mats={}
var sword:=Node3D.new()
var shield:=Node3D.new()
var wand:=Node3D.new()
var bow:=Node3D.new()
var arrow:=Node3D.new()
var orb:=Node3D.new()
var strings=[]
var axes={}
var gloves:MeshInstance3D
func close_hand(left:float,right:float):
	if gloves:
		gloves.set_blend_shape_value(0,left)
		gloves.set_blend_shape_value(1,right)
var rig:Skeleton3D

func material(col:String):
	if not mats.has(col):
		var m:=ShaderMaterial.new()
		m.shader=preload("res://figure.gdshader")
		m.set_shader_parameter("sun_ray",actor.SUN)
		m.set_shader_parameter("pigment",Color(col))
		m.set_shader_parameter("clouds",preload("res://wind.png"))
		m.set_shader_parameter("shade_map",actor.shade_map)
		m.set_shader_parameter("relief",actor.relief)
		m.set_shader_parameter("trim",col in [PALE,GOLD,SEA])
		actor.surfaces.append(m)
		mats[col]=m
	return mats[col]

func part(parent,mesh,col,at:Vector3):
	var p:=MeshInstance3D.new()
	p.mesh=mesh
	p.material_override=material(col)
	p.layers=3
	parent.add_child(p)
	p.position=at
	return p

func rod(parent,a:Vector3,b:Vector3,r:float,col:String,top:float=-1.):
	var mesh:=CylinderMesh.new()
	mesh.height=a.distance_to(b)
	mesh.top_radius=r if top<0. else top
	mesh.bottom_radius=r
	mesh.radial_segments=8
	mesh.rings=0
	var p=part(parent,mesh,col,(a+b)*.5)
	p.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return p

func gem(parent,at,size,col):
	var s:=SphereMesh.new()
	s.radial_segments=8
	s.rings=4
	var p=part(parent,s,col,at)
	p.scale=size
	return p

func mount(h,data):
	actor=h
	rig=h.rig
	release_from=Vector3(data.release.from[0],data.release.from[1],data.release.from[2])
	release_axis=Vector3(data.release.forward[0],data.release.forward[1],data.release.forward[2])
	gloves=h.model.find_child('QuestLinen',true,false)
	assert(gloves and gloves.get_blend_shape_count()==2)
	visibility_changed.connect(func():
		if not visible:close_hand(0.,0.))
	h.model.add_child(self)
	for side in ["L","R"]:
		axes[side]=[]
		for a in data.hand[side]: axes[side].append(Vector3(a[0],a[1],a[2]))
	for p in [sword,shield,wand,bow,arrow,orb]: add_child(p)
	var u:=Vector3.UP
	var x:=Vector3.RIGHT
	var z:=Vector3.BACK
	rod(sword,-u*.18,u*.12,.022,DARK)
	for i in 5: rod(sword,-u*(.17-i*.055),-u*(.158-i*.055),.024,GOLD)
	gem(sword,-u*.184,Vector3(.074,.08,.074),GOLD)
	rod(sword,u*.112,u*.22,.064,GOLD,.04)
	for k in [-1.,1.]:
		rod(sword,u*.12,u*.16+x*k*.16,.033,GOLD,.016)
		gem(sword,z*.053*k+u*.14,Vector3(.05,.075,.035),SEA)
	var blade=rod(sword,u*.19,u*.91,.054,"c8e6ee",.034)
	blade.scale.z=.37
	rod(sword,u*.905,u*1.06,.035,"effbff",.001).scale.z=.37
	for k in [-1.,1.]: rod(sword,u*.207+z*k*.02,u*.81+z*k*.014,.011,BLUE,.001)
	# Layered buckler with a domed boss.
	rod(shield,-z*.025,z*.022,.345,WOOD,.35)
	for k in [-1.,1.]:
		rod(shield,x*.11*k-u*.215-z*.029,x*.11*k+u*.215-z*.029,.014,DARK)
		for y in [-.18,.18]:gem(shield,x*.11*k+u*y-z*.033,Vector3.ONE*.03,GOLD)
	for k in 3:straps.append(rod(shield,Vector3.ZERO,u,.019,WOOD if k==1 else DARK))
	rod(shield,z*.02,z*.052,.361,GOLD,.348)
	rod(shield,z*.052,z*.08,.317,BLUE,.28)
	rod(shield,z*.079,z*.09,.22,GOLD,.213)
	rod(shield,z*.09,z*.101,.194,DARK,.185)
	for i in 8:
		var v:=x*cos(i*PI/4.)+u*sin(i*PI/4.)
		gem(shield,v*.33+z*.054,Vector3.ONE*.03,PALE)
		if i%2==0: rod(shield,z*.113,z*.105+v*.272,.061,PALE,.002)
	gem(shield,z*.1,Vector3(.23,.23,.14),GOLD)
	gem(shield,z*.134,Vector3(.16,.16,.12),SEA)
	rod(wand,-u*.17,u*.54,.024,WOOD,.016)
	rod(wand,-u*.19,-u*.14,.026,GOLD,.041)
	rod(wand,u*.4,u*.55,.022,GOLD,.046)
	for k in [-1.,1.]:
		rod(wand,u*.51,u*.64+x*.093*k,.028,GOLD,.018)
		rod(wand,u*.64+x*.093*k,u*.755+x*.057*k,.018,PALE,.001)
	gem(wand,u*.645,Vector3(.107,.17,.107),SEA)
	rod(bow,-u*.13,u*.13,.023,DARK)
	for k in [-1.,1.]:
		var prev:Vector3=u*k*.11
		for i in range(1,13):
			var t:=i/12.
			var next:Vector3=u*k*(.11+.65*t)-z*(.235*t*t-.046*sin(PI*2.*t))
			rod(bow,prev,next,.027-.014*t,GOLD if i in [1,2,9,12] else WOOD,.026-.014*t)
			prev=next
		strings.append(rod(bow,Vector3.ZERO,u,.0045,PALE))
	rod(arrow,Vector3.ZERO,u*.864,.009,WOOD)
	rod(arrow,u*.85,u*.955,.032,"d8e4ef",0.)
	for k in [-1.,1.]: rod(arrow,u*.035+x*.019*k,u*.15,.013,"f4ce79",.004)
	gem(orb,Vector3.ZERO,Vector3.ONE*.157,SEA)
	for i in 3:
		var ring:=TorusMesh.new()
		ring.inner_radius=.126
		ring.outer_radius=.138
		ring.rings=20
		ring.ring_segments=5
		part(orb,ring,PALE,Vector3.ZERO).rotation.x=i*PI/3.
	spell_mesh()
	hide()

func bone(key:String)->Transform3D:
	return global_transform.affine_inverse()*rig.global_transform*rig.get_bone_global_pose(rig.find_bone(key))

func update(m,t:float):
	var id:String=m.id
	var gear:String=m.gear
	visible=gear!=""
	if id in ["RunStopL","RunStopR"]:
		var grip:float=actor.RUN_GRIP*(1.-smoothstep(.06,.74,t))
		close_hand(grip,grip)
		return
	if id=="Run":
		close_hand(actor.RUN_GRIP,actor.RUN_GRIP)
		return
	close_hand(1. if gear in ['shield','bow'] else 0.,1. if gear in ['shield','sword','wand'] else (.66 if gear=='bow' else 0.))
	if not visible:return
	var r:=bone("Hand.R")
	var l:=bone("Hand.L")
	var right:Vector3=r.origin+r.basis*(axes.R[1]*(.069 if actor.index else .076)-axes.R[2]*(.04 if actor.index else .08)-axes.R[0]*(.023 if actor.index else .0))
	var left:Vector3=l.origin+l.basis*(axes.L[1]*(.069 if actor.index else .076)-axes.L[2]*(.04 if actor.index else .08)-axes.L[0]*(.023 if actor.index else .0))
	var blade:Vector3=(r.basis*(axes.R[0]+axes.R[1]*.37)).normalized()
	sword.visible=gear in ["shield","sword"]
	shield.visible=gear=="shield"
	wand.visible=gear=="wand"
	bow.visible=gear=="bow"
	arrow.visible=false
	orb.visible=gear in ["wand","magic"] and id!="Mage"
	if sword.visible or wand.visible:
		var item:=wand if wand.visible else sword
		item.position=right
		var edge:Vector3=(r.basis*axes.R[1]).slide(blade).normalized()
		item.basis=Basis(edge,blade,edge.cross(blade)).orthonormalized()
		if id in ["Draw","Sheathe"]:
			var amount:=smoothstep(.01,.35,t) if id=="Draw" else 1.-smoothstep(.54,.99,t)
			item.scale.y=maxf(.01,amount)
	if shield.visible:
		var elbow:=bone("Forearm.L").origin
		var center:=elbow.lerp(left,.63)
		var out:=center-bone("Chest").origin
		out.y*=.28
		out=out.normalized()
		if id in ["Bash","Hold","Raise","Low","Deflect"]: out=out.lerp(Vector3.BACK,.7).normalized()
		shield.position=center+out*.143
		shield.quaternion=Quaternion(Vector3.BACK,out)
		var grip:=shield.transform.affine_inverse()*left
		var across:=Vector3.UP
		var base:=Vector3(grip.x,grip.y,-.025)
		var anchors:=[base-across*.12,grip-across*.085,grip+across*.085,base+across*.12]
		for i in 3:
			var link:Vector3=anchors[i+1]-anchors[i]
			straps[i].position=anchors[i]+link*.5
			straps[i].quaternion=Quaternion(Vector3.UP,link.normalized())
			straps[i].scale.y=link.length()
	wisps.visible=orb.visible
	if orb.visible:cast(id,t,right+blade*.69 if wand.visible else left.lerp(right,.5)+Vector3.BACK*.135)
	if bow.visible:
		var progress:=t
		var release:=2.
		if id=="Shot":
			progress=t*74./31.
			release=(t*74.-53.)/21.
		elif id=="Loose": release=t
		var draw:=0. if id=="Archer" else 1.
		if id in ["Nock","Shot"]: draw=smoothstep(.52,.81,progress)
		if release<2.: draw*=1.-smoothstep(.015,.13,release)
		var line:Vector3=(left-right).normalized()
		var aim:=Vector3.BACK.lerp(line,draw*.94).normalized()
		var up:Vector3=(l.basis*axes.L[0]).normalized()
		if up.y<0: up=-up
		up=up.lerp(Vector3.UP,.65).normalized()
		var normal:=up.cross(aim).normalized()
		bow.transform=Transform3D(Basis(normal,aim.cross(normal),aim),left)
		var notch:=bow.transform.affine_inverse()*right
		var pull:=Vector3(0,0,-.235).lerp(notch,draw)
		for i in 2:
			var start:=Vector3(0.,-.76 if i==0 else .76,-.235)
			var span:=pull-start
			strings[i].position=start+span*.5
			strings[i].quaternion=Quaternion(Vector3.UP,span.normalized())
			strings[i].scale.y=span.length()
		var flying:=release>=0. and release<.44
		arrow.visible=draw>.05 or flying
		if flying:
			var sec:=release*.7
			var side:=Vector3.UP.cross(release_axis).normalized()
			arrow.position=release_from+side*.026+Vector3.UP*.043+release_axis*sec*16.+Vector3.DOWN*4.9*sec*sec
			arrow.quaternion=Quaternion(Vector3.UP,(release_axis*16.+Vector3.DOWN*sec*9.8).normalized())
		elif arrow.visible:
			arrow.position=bow.transform*pull+normal*.026+bow.basis.y*.043
			arrow.quaternion=Quaternion(Vector3.UP,aim)
var release_from:=Vector3.ZERO
var release_axis:=Vector3.BACK
var wisps:=Node3D.new()
var cast_ring:=MeshInstance3D.new()
var stars=[]
var straps=[]

func spell_mesh():
	add_child(wisps)
	var light=StandardMaterial3D.new()
	light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color=Color("b4ffeb")
	light.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring:=TorusMesh.new()
	ring.inner_radius=.972
	ring.outer_radius=1.
	ring.rings=60
	ring.ring_segments=6
	cast_ring.mesh=ring
	cast_ring.material_override=light
	wisps.add_child(cast_ring)
	for i in 14:
		var star=MeshInstance3D.new()
		var diamond=SphereMesh.new()
		diamond.radial_segments=4
		diamond.rings=1
		star.mesh=diamond
		star.material_override=light
		wisps.add_child(star)
		stars.append(star)
	for strand in orb.get_children():
		strand.layers=1
		if strand.mesh is TorusMesh:strand.material_override=light

func cast(id:String,t:float,tip:Vector3):
	var impact:float={"Wand":.47,"Spark":.41,"Bolt":.51,"Surge":.66,"Nova":.48,"Storm":.37,"Channel":.52,"Barrier":.8,"Heal":.54}.get(id,.5)
	var floor_spell:=id in ["Nova","Heal"]
	var steady:=id in ["Channel","Barrier","Storm"]
	var u:=clampf((t-impact)/.31,0.,1.)
	var power:=smoothstep(.0,impact,t)*(1.-smoothstep(.04,1.,u))
	if steady:power=.86+.11*sin(TAU*t*3.)
	var center:=tip
	var radius:=.13+.25*power
	if floor_spell:
		center=Vector3(.0,.035,.22)
		radius=.29+1.1*power+u*.57
	elif not steady:
		radius+=u*.47
		wisps.position=tip
	orb.position=tip
	orb.scale=Vector3.ONE*(.06+power*(.74 if wand.visible else 1.27))
	orb.rotation=Vector3(t*7.,t*10.,t*3.)
	wisps.position=center
	cast_ring.visible=power>.15
	cast_ring.scale=Vector3.ONE*radius
	cast_ring.rotation.x=0. if floor_spell else PI*.5
	wisps.visible=power>.015
	for i in stars.size():
		var phase:=TAU*i/stars.size()+t*4.
		var h:=fposmod(i*.618+t*2.,1.)
		var dist:=radius*(.62+.58*h)
		var p=Vector3(cos(phase),sin(phase),0)*dist
		if floor_spell:p=Vector3(p.x,h*.76,p.y)
		else:p.z=(h-.5)*radius
		stars[i].position=p
		stars[i].scale=Vector3(.034,.089,.034)*power*sin(h*PI)
		stars[i].rotation.z=phase
