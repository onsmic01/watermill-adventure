extends Node3D

signal hit(event:Dictionary)
const Land=preload("res://land.gd")
const WINDOWS={
	"Cut":Vector2(.16,.78),"Sweep":Vector2(.14,.82),"Rush":Vector2(.18,.81),
	"Reverse":Vector2(.16,.8),"Chop":Vector2(.22,.8),"Combo":Vector2(.12,.88),
	"Pierce":Vector2(.2,.76),"Bash":Vector2(.18,.72),
	"GreatSlash":Vector2(.22,.76),"GreatStep":Vector2(.18,.79),"GreatSweep":Vector2(.16,.82)
}
var fireball=preload("res://brush/fireball.gd").new()

func _ready():
	add_child(fireball)
	fireball.setup(self)

var previous:=""
var phase:=-1.
var base:=Vector3.ZERO
var tip:=Vector3.ZERO
var struck:={}
var arrows:Array[Dictionary]=[]
var dummy
var counter:Label3D
var paint:StandardMaterial3D
var back_paint:StandardMaterial3D
var hits:=0
var flash:=0.

func reset_swing():
	previous=""
	phase=-1.
	struck.clear()

func contact(target,id:String,point:Vector3,direction:Vector3):
	var event:={"target":target,"action":id,"point":point,"direction":direction.normalized(),"source":get_parent().hero}
	target.receive_hit(event)
	hit.emit(event)

func sample(kit,id:String,t:float):
	if id=="Wand" and not get_parent().lab.visible:
		if previous!=id or t<phase:phase=-1.
		if phase<.4 and t>=.4:
			var world=get_parent()
			var cam:Camera3D=world.camera
			var mouse:Vector2=world.lab.bow_cursor
			var start:Vector3=kit.wand.to_global(Vector3.UP*.645)
			var dest=aim_point(cam,mouse)
			if not dest.is_finite():
				var ray=cam.project_ray_normal(mouse)
				var eye=cam.project_ray_origin(mouse)
				dest=start+world.hero.global_basis.z.normalized()*12.
				if ray.y<-.05:
					var h=world.hero.global_position.y
					for i in 4:
						dest=eye+ray*((h-eye.y)/ray.y)
						h=Land.y_at(Vector2(dest.x,dest.z))
					dest.y=h+.035
			fireball.launch(start,start+(dest-start).limit_length(22.),world.hero.CHARACTER_SCALE/1.65,false)
		previous=id
		phase=t
		return
	if not WINDOWS.has(id):
		reset_swing()
		return
	var heavy:=id.begins_with("Great")
	var bash:=id=="Bash"
	var item:Node3D=kit.shield if bash else (kit.great if heavy else kit.sword)
	if not item.is_visible_in_tree():
		reset_swing()
		return
	var a:=item.to_global(Vector3.BACK*.05 if bash else Vector3.UP*(.14 if heavy else .19))
	var b:=a if bash else item.to_global(Vector3.UP*(1.46 if heavy else 1.06))
	var width:=(.35 if bash else (.09 if heavy else .054))*item.global_basis.y.length()
	if id!=previous or t<phase:
		reset_swing()
		base=a
		tip=b
		phase=t
	previous=id
	var window:Vector2=WINDOWS[id]
	if t>=window.x and phase<=window.y:
		var start:=clampf((window.x-phase)/maxf(.00001,t-phase),0.,1.)
		var end:=clampf((window.y-phase)/maxf(.00001,t-phase),0.,1.)
		var steps:=maxi(1,ceili(maxf(base.distance_to(a),tip.distance_to(b))*(end-start)/.06))
		for target in get_tree().get_nodes_in_group("combat_targets"):
			if struck.has(target) or target.is_queued_for_deletion():continue
			var up:Vector3=Vector3.UP*target.half_height
			var p:Vector3=target.global_position
			for i in steps+1:
				var u:=lerpf(start,end,float(i)/steps)
				var points:=Geometry3D.get_closest_points_between_segments(base.lerp(a,u),tip.lerp(b,u),p-up,p+up)
				if points[0].distance_to(points[1])<=target.radius+width:
					struck[target]=true
					contact(target,id,points[0],b-tip)
					break
	phase=t
	base=a
	tip=b

# Use cursor depth only at release. A moving target can dodge the arrow.
func aim_point(camera:Camera3D,cursor:Vector2)->Vector3:
	var origin:=camera.project_ray_origin(cursor)
	var ray:=camera.project_ray_normal(cursor)
	var best:=2.
	var result:=Vector3.INF
	for target in get_tree().get_nodes_in_group("combat_targets"):
		if target.is_queued_for_deletion():continue
		var point:Vector3=target.global_position
		var at:=entry(origin,origin+ray*camera.far,point,target.half_height,target.radius)
		if at<best:
			best=at
			result=origin+ray*ray.dot(point-origin)
	return result

func fire(kit,aim:=Vector3.INF):
	var node:Node3D=kit.arrow.duplicate()
	add_child(node)
	node.show()
	kit.arrow.hide()
	var v:Vector3=kit.launch_velocity
	var size:float=kit.global_basis.y.length()
	var start:Vector3=kit.launch_origin
	if aim.is_finite():
		var speed:=v.length()
		var delta:=aim-start
		var travel:=maxf(0.,delta.length()-.955*size)/speed
		v=(delta+Vector3.UP*4.9*travel*travel).normalized()*speed
	arrows.append({"node":node,"v":v,"size":size,"from":start,"tip":start+v.normalized()*.955*size,"age":0.})
	node.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,v.normalized())).scaled(Vector3.ONE*size),start)

# Earliest entry into a vertical capsule, including a start inside the volume.
func entry(a:Vector3,b:Vector3,p:Vector3,h:float,r:float)->float:
	var up:=Vector3.UP*h
	var near:=Geometry3D.get_closest_points_between_segments(a,b,p-up,p+up)
	if near[0].distance_squared_to(near[1])>r*r:return 2.
	var lo:=0.
	var hi:=a.distance_to(near[0])/maxf(.000001,a.distance_to(b))
	for i in 12:
		var mid:=(lo+hi)*.5
		var d:=a.lerp(b,mid)-p
		d.y-=clampf(d.y,-h,h)
		if d.length_squared()<=r*r:hi=mid
		else:lo=mid
	return hi

func step(dt:float):
	if not get_parent().lab.visible:fireball.advance(dt)
	if is_instance_valid(dummy) and flash>0.:
		flash=maxf(0.,flash-dt)
		if flash==0.:
			paint.albedo_color=Color("b53328")
			back_paint.albedo_color=paint.albedo_color
	for shot in arrows.duplicate():
		var a:Vector3=shot.from
		var b:Vector3=shot.tip+shot.v*dt+Vector3.DOWN*4.9*dt*dt
		shot.age+=dt
		shot.v+=Vector3.DOWN*9.8*dt
		var limit:=2.
		var victim=null
		var steps:=maxi(1,ceili(a.distance_to(b)/.08))
		for i in steps+1:
			var u:=float(i)/steps
			var p:=a.lerp(b,u)
			if p.y<=Land.y_at(Vector2(p.x,p.z)):
				limit=u
				break
		for tree in get_parent().land.grove.trees:
			if absf(tree.x-a.x)>absf(b.x-a.x)+tree.z*.05:continue
			var trunk:=Land.point(Vector2(tree.x,tree.y))+Vector3.UP*2.
			limit=minf(limit,entry(a,b,trunk,2.,tree.z*.05))
		for target in get_tree().get_nodes_in_group("combat_targets"):
			if target.is_queued_for_deletion():continue
			var at:=entry(a,b,target.global_position,target.half_height,target.radius+.015)
			if at<limit:
				limit=at
				victim=target
		if limit<=1. or shot.age>=5.:
			shot.node.queue_free()
			arrows.erase(shot)
			if victim:contact(victim,"Shot",a.lerp(b,limit),shot.v)
			continue
		shot.from=b
		shot.tip=b
		var axis:Vector3=shot.v.normalized()
		shot.node.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,axis)).scaled(Vector3.ONE*shot.size),b-axis*.955*shot.size)

func clear_stage():
	fireball.clear()
	reset_swing()
	for shot in arrows:shot.node.queue_free()
	arrows.clear()
	if is_instance_valid(dummy):dummy.queue_free()
	dummy=null

func toggle_target(hero,distance:float):
	if is_instance_valid(dummy):
		dummy.queue_free()
		dummy=null
		return
	dummy=preload("res://combat_target.gd").new()
	add_child(dummy)
	var pos:Vector3=hero.global_position+hero.global_basis.z.normalized()*distance
	dummy.global_position=Land.point(Vector2(pos.x,pos.z))+Vector3.UP*1.29
	dummy.rotation.y=hero.rotation.y
	hits=0
	flash=0.
	dummy.hit_received.connect(on_target)
	cylinder(.16,1.72,Vector3(0,-.42,0),"835337",false)
	cylinder(.42,.22,Vector3(0,-1.18,0),"533827",false)
	cylinder(.47,.25,Vector3(0,.76,0),"533827",true)
	for y in [-.92,-.29]:
		cylinder(.175,.08,Vector3(0,y,0),"d59a53",false)
	for i in 5:
		paint=cylinder(.442-.087*i,.02,Vector3(0,.76,-.135-.018*i),"b53328" if i%2==0 else "fff2cc",true)
		back_paint=cylinder(.442-.087*i,.02,Vector3(0,.76,.135+.018*i),"b53328" if i%2==0 else "fff2cc",true)
	counter=Label3D.new()
	dummy.add_child(counter)
	counter.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	counter.position.y=1.61
	counter.font_size=54
	counter.pixel_size=.006
	counter.text="× 0"

func on_target(_event):
	hits+=1
	counter.text="× %d"%hits
	flash=.18
	paint.albedo_color=Color.YELLOW
	back_paint.albedo_color=paint.albedo_color

func cylinder(radius:float,height:float,pos:Vector3,color:String,face:bool):
	var mesh:=CylinderMesh.new()
	mesh.top_radius=radius
	mesh.bottom_radius=radius
	mesh.height=height
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	dummy.add_child(part)
	part.position=pos
	if face:part.rotation.x=PI*.5
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(color)
	part.material_override=mat
	return mat
