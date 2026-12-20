extends Node3D
# The painted animation is rendered once into a transparent texture. A deformed
# surface carries it from the wand to the contact plane. Solids share world depth.
const SIZE=Vector2i(1408,960)
var canvas=SubViewport.new()
var surface=MeshInstance3D.new()
var ink=ShaderMaterial.new()
var solids=ImmediateMesh.new()
var pieces=MeshInstance3D.new()
var light=OmniLight3D.new()
var mat=StandardMaterial3D.new()
var origin:=Vector3.ZERO
var target:=Vector3.ZERO
var ground:=Vector3.ZERO
var center:=Vector2.ZERO
var basis_view:=Basis.IDENTITY
var unit:=1.
var length_scale:=1.
var core_mesh=MeshInstance3D.new()
var core_mat=ShaderMaterial.new()
var start_time:=-1.
var impact_at:=Vector3.ZERO
var palette:=Color.WHITE
var stage
var terrain
var last_burn:=false

func setup(s):
	stage=s
	canvas.size=SIZE
	canvas.transparent_bg=true
	canvas.disable_3d=true
	canvas.gui_disable_input=true
	canvas.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(canvas)
	canvas.add_child(stage)
	var plane=QuadMesh.new()
	plane.size=Vector2.ONE
	plane.subdivide_width=31
	plane.subdivide_depth=15
	surface.mesh=plane
	ink.shader=preload("res://brush/wash.gdshader")
	ink.set_shader_parameter("wash",canvas.get_texture())
	surface.material_override=ink
	surface.extra_cull_margin=14.
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority=1
	pieces.mesh=solids
	pieces.material_override=mat
	for node in [pieces,surface]:
		add_child(node)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ball=SphereMesh.new()
	ball.radial_segments=24
	ball.rings=12
	core_mesh.mesh=ball
	core_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core_mat.shader=preload("res://brush/heart.gdshader")
	core_mesh.material_override=core_mat
	add_child(core_mesh)
	add_child(light)
	light.shadow_enabled=false
	clear()

func clear():
	hide()
	canvas.render_target_update_mode=SubViewport.UPDATE_DISABLED
	solids.clear_surfaces()
	light.hide()
	start_time=-1.
	core_mesh.hide()
	last_burn=false

func world_at(p:Vector2)->Vector3:
	var v=p-stage.tip_start
	var path=stage.aim-stage.tip_start
	var t=clampf(v.dot(path)/maxf(1.,path.length_squared()),0.,1.)
	return origin+(basis_view.x*v.x-basis_view.y*v.y)*unit+basis_view.z*(target-origin).dot(basis_view.z)*t

func paper(p:Vector3)->Vector2:
	var delta=p-origin
	return stage.tip_start+Vector2(delta.dot(basis_view.x),-delta.dot(basis_view.y))/unit

func place():
	var dims=Vector2(SIZE)
	var path=stage.aim-stage.tip_start
	center=(stage.aim+stage.tip_start)*.5-Vector2(0,70)
	stage.position=dims*.5-center
	var delta=center-stage.tip_start
	surface.position=origin+(basis_view.x*delta.x-basis_view.y*delta.y)*unit
	surface.basis=basis_view.scaled_local(Vector3(dims.x*unit,dims.y*unit,1.))
	ink.set_shader_parameter("axis",dims*path/maxf(1.,path.length_squared()))
	ink.set_shader_parameter("offset",delta/dims)
	ink.set_shader_parameter("depth",(target-origin).dot(basis_view.z))
	light.omni_range=length_scale*2.1
	light.light_color=palette
	show()

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color):
	solids.surface_set_color(col)
	solids.surface_add_vertex(a)
	solids.surface_add_vertex(b)
	solids.surface_add_vertex(c)

func shard(p:Vector3,v:Vector3,w:float,col:Color):
	if w<.0004 or v.length_squared()<.000001:return
	var n=v.normalized()
	var x=n.cross(Vector3.UP if absf(n.y)<.92 else Vector3.RIGHT).normalized()*w
	var z=n.cross(x)
	var m=p+v*.26
	for i in 4:
		var a=m+[x,z,-x,-z][i]
		var b=m+[z,-x,-z,x][i]
		tri(p,a,b,col.darkened(.32))
		tri(a,b,p+v,col.lightened(.48) if i==0 else (col if i%2 else col.darkened(.18)))

func band(pos:Vector3,r:float,width:float,angle:float,col:Color,tilt:float):
	var a=Vector3.RIGHT
	var b=Vector3(0.,sin(tilt),cos(tilt))
	var last=Vector3.ZERO
	for j in 49:
		var t=j/48.
		var q=angle+TAU*t*.88
		var vec=(cos(q)*a+sin(q)*b)
		if j:
			var a0=pos+last*r
			var b0=pos+vec*r
			var d=width*(.18+sin(PI*t))
			tri(a0,b0,b0+vec*d,col)
			tri(a0,b0+vec*d,a0+last*d,col)
		last=vec

func glow(p:Vector3,power:float):
	light.visible=power>.01
	light.position=p
	light.light_energy=power

func fire_core(p:Vector3,r:float,t:float):
	core_mesh.position=p
	core_mesh.scale=Vector3.ONE*r*2.
	core_mat.set_shader_parameter("phase",t*12.)
	core_mesh.show()

# Tapered brush ribbons curl around the projectile and peel away at impact.
func flame(p:Vector3,axis:Vector3,side:Vector3,up:Vector3,r:float,t:float,burst:float):
	for j in 9:
		var prev=p
		var prev_edge=p
		var start=j*2.4+t*(3.+j%3)
		var size=r*(1.+.22*cos(j*5.))
		for i in 17:
			var u=i/16.
			var theta=start+u*(2.2+sin(j*4.))
			var radial=side*cos(theta)+up*sin(theta)
			var reach=size*(.52+u*.95)
			var pos=p-axis*size*(u*4.1-.41)+radial*reach
			if burst>=0.:
				reach=size*(.18+burst*1.66)*(.46+u)
				pos=p+radial*reach+axis*size*(.05+sin(u*PI*.77)*2.7*(1.-burst)+u*.44)
			var w=size*(.2+.13*sin(j*7.))*sin(u*PI)
			if burst>=0.:w*=2.25
			var edge=pos+(radial+axis*.39)*w
			var col=Color("fff8be").lerp(Color("ffb429"),u)
			col=col.lerp(Color("e95019"),u*u)
			col.a=(1.-u*.54)*(1.-maxf(0.,burst))
			if i>0:
				tri(prev,prev_edge,pos,col)
				tri(pos,prev_edge,edge,col)
			prev=pos
			prev_edge=edge

func fly(p:Vector3,v:Vector3,t:float,id:int):
	var dir=v.normalized()
	var side=dir.cross(Vector3.UP)
	if side.length_squared()<.001:side=Vector3.RIGHT
	side=side.normalized()
	var up=side.cross(dir).normalized()
	var r=length_scale*(.19 if id==18 else .12)
	if id in [1,18]:
		r=length_scale*(.235 if id==18 else .168)
		fire_core(p,r,t)
		flame(p,dir,side,up,r,t,-1.)
	var cold=id in [0,8]
	var core=palette.lightened(.67)
	shard(p-dir*r*1.4,dir*r*(3.25 if cold else 2.25),r*.79,core)
	for j in 9:
		var a=t*8.+j*2.4
		var radial=side*cos(a)+up*sin(a)
		var u=fposmod(t*2.+j*.618,1.)
		var q=p-dir*r*(.35+4.*u)+radial*r*(.68+u)
		shard(q,dir*r*(.55+u),r*(.13-.09*u),palette.lightened(u*.58))
	glow(p,.78)

func impact(t:float,id:int):
	if t<0.:return
	var a=clampf(t/.72,0.,1.)
	var r=length_scale*(1.34 if id in [12,17,18,20,23,24,26] else .91)
	var p=impact_at
	if a<1.:
		var fade=1.-a*a
		if id in [1,18]:
			var burn=clampf(t/.46,0.,1.)
			if burn<1.:
				var radius=.32*r
				flame(p,Vector3.UP,Vector3.RIGHT,Vector3.BACK,radius,t,burn)
				if burn<.27:
					fire_core(p+Vector3.UP*radius*.94,radius*(.58+.26*sin(burn*13.))*(1.-smoothstep(.14,.27,burn)),t)
		band(p+Vector3.UP*.048*length_scale,r*(1.-pow(1.-a,3.)),.047*length_scale,t*3.,Color(palette.lightened(.32),fade),.035)
		for j in 18:
			var dir=Vector3(cos(j*2.4),0,sin(j*2.4))
			var h=.46+.32*sin(j*3.22)
			var q=p+r*(dir*(.06+a*(.55+.5*h))+Vector3.UP*(.05+4.*a*(1.-a)*h))
			shard(q,(dir*.14+Vector3.UP*(.18-.36*a))*r,.024*r*fade,palette.lightened(h*.74))
		glow(p+Vector3.UP*.4*r,1.55*fade)
	if id in [3,11,17,20] and t<1.42:
		var rise=smoothstep(0.,.19,t)*(1.-smoothstep(.84,1.42,t))
		for j in 9:
			var vec=Vector3(cos(j*2.4),0,sin(j*2.4))
			var base=p+vec*r*(.14+.063*j)
			if id==11:base=p+Vector3.RIGHT*r*(j-4)*.24
			shard(base,(vec*.28+Vector3.UP*(.64+.31*cos(j*5.)))*r*rise,.105*r*rise,palette)
	if id in [12,13,21,23,26] and t<4.:
		var h=sin(minf(1.,t*2.)*PI/2.)
		for j in 3:
			band(p+Vector3.UP*r*(.13+.28*j),r*(.76-.13*j)*h,.033*r,t*(1.5+j)+j,Color(palette,.6),.12*sin(t+j))

func render_frame():
	canvas.render_target_update_mode=SubViewport.UPDATE_ONCE
	var id:int=stage.skill
	var t:float=stage.clock
	var c:Color=stage.tone(id)
	palette=c
	core_mesh.hide()
	light.hide()
	solids.clear_surfaces()
	solids.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	# Keep a tiny casting glint at the actual tip during channeling.
	var pos:Vector3=world_at(stage.tip)
	if stage.holding>=0:
		band(pos,length_scale*.19,.019*length_scale,t*5.,c,.94)
		glow(pos,.58)
	for o in stage.effects:
		match o.k:
			"shot":
				var p=world_at(o.p.lerp(o.q,clampf(o.age/o.life,0.,1.)))
				fly(p,world_at(o.q)-world_at(o.p),t,id)
			"blade","moth":
				var p=world_at(o.pos)
				var v=(world_at(o.pos+o.dir*35.)-p).normalized()
				p+=basis_view.z*length_scale*.34*sin(o.n*2.4+t*3.)
				shard(p-v*length_scale*.16,v*length_scale*.24,.026*length_scale,c.lightened(.5))
			"fall":
				fly(world_at(o.p+Vector2(194,-370)*(1.-pow(o.age/o.life,2.))),Vector3(-.5,-1.,.25),t,id)
			"burst","shards":
				if start_time<0.:start_time=t
			"spell":
				if id==18 and t<.59:fly(origin.lerp(target,t/.59),target-origin,t,id)
				if id==27 and t<1.07:fly(world_at(stage.dragon(o,t,0)),target-origin,t,id)
	var delay:float={2:.04,3:.08,5:.77,7:.58,9:.35,10:.28,11:.05,12:.1,13:.1,14:.15,15:.8,16:.24,17:.54,18:.59,19:.76,20:.36,21:1.,22:.54,23:.32,24:.42,25:.87,26:.24,27:1.07,28:.51,29:1.03,30:.12}.get(id,999.)
	if t>=delay and start_time<0.:start_time=delay
	if start_time>=0.:
		impact(t-start_time,id)
		if not last_burn and id in [1,18] and terrain.has_method("scorch_at") and absf(target.y-ground.y)<.32*length_scale:
			terrain.scorch_at(Vector2(ground.x,ground.z),1.22*length_scale)
			last_burn=true
	if id in [2,10,16,19]:
		var u=t-(.76 if id==19 else 0.)
		if u>=0. and u<(.72 if id==19 else .32):
			var old=ground
			for j in range(1,12):
				var q=ground+Vector3(.14*sin(j*17+floor(t*20)),j*.265,.15*cos(j*7+t*16))*length_scale
				if id==10:q=ground.lerp(origin,j/11.)+Vector3.UP*length_scale*(.13*sin(j*7)+.1)
				shard(old,q-old,.022*length_scale,c.lightened(.66))
				old=q
	# Guard empty frames between sequential spell stages.
	tri(pos,pos,pos,Color.TRANSPARENT)
	solids.surface_end()
