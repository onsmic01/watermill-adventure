extends Node3D
# Door centre x positions measured on the source sheets. Some blocks are mirrored.
const DOORS=[[84,159,389,602,674,739],[1119,1377],[98,269,537,645],
	[844,957,1119,1310,1440],[404,620],[882,1019,1153,1289,1423],[346,520]]
const SILL=.17
const RISE=3.3
const BLOCKS=[
	[Rect2(-3.4,-3.4,2.,.91),Rect2(-3.01,-1.18,2.03,1.6),Rect2(-2.75,.68,1.5,.59),
	Rect2(-3.06,2.25,.72,.7),Rect2(.23,-3.2,.66,.72)],
	[Rect2(-3.32,-3.16,2.4,3.32),Rect2(-3.22,1.82,1.92,1.05),Rect2(-.76,-3.21,.66,.72)]]
var doors:Array[Vector2]=[]
var household:=-1
var upper:=false
var stairs:=false
var exit_point:Vector2
var center:Vector2
var panels=[]
var solids=[]
var bases:Array[float]=[]
var reveal:=0.
var shown_floor:=0

func install(homes,land):
	hide()
	for row in homes.rows:
		var r=homes.PARTS[row[0]]
		for px in DOORS[row[0]]:
			var x=row[1]+((px-r.position.x)/float(r.size.x)-.5)*row[3]
			var z=row[2]-3.
			for box in homes.walls:
				if box.has_point(Vector2(x,row[2]-3.)): z=maxf(z,box.end.y)
			doors.append(Vector2(x,z))
			bases.append(land.point(doors[-1]).y+SILL)
	for floor_id in 2:
		var panel=MeshInstance3D.new()
		panel.mesh=QuadMesh.new()
		panel.mesh.size=Vector2.ONE*10.
		panel.rotation_degrees.x=-42.
		panel.position=panel.basis.y*1.5+Vector3.UP*RISE*floor_id
		panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ink=ShaderMaterial.new()
		ink.shader=preload("res://market_study/room.gdshader")
		preload("res://architecture.gd").bind(ink)
		ink.set_shader_parameter("clouds",preload("res://wind.png"))
		ink.set_shader_parameter("unit",1.)
		ink.set_shader_parameter("bedroom",floor_id==1)
		ink.set_shader_parameter("reveal",1.)
		panel.material_override=ink
		add_child(panel)
		panels.append(panel)
		var body=StaticBody3D.new()
		body.position.y=RISE*floor_id
		add_child(body)
		solids.append(body)
		for block in BLOCKS[floor_id]: collider(body,block,0.,1.1)
		for side in [-1,1]:
			collider(body,Rect2(side*3.5-.08,-3.5,.16,7.),0.,2.9)
			collider(body,Rect2(2.25*side-1.38,3.4,2.76,.15),0.,1.)
		collider(body,Rect2(-3.5,-3.6,7.,.15),0.,3.)
		collider(body,Rect2(-3.5,-3.5,5.,7.),-.15,.15)
		collider(body,Rect2(1.5,-3.5,2.,1.7),-.15,.15)
		collider(body,Rect2(1.5,1.95,2.,1.55),-.15,.15)
		collider(body,Rect2(1.41,-1.8,.12,3.75),0.,1. if floor_id else RISE)
		if floor_id: collider(body,Rect2(1.5,1.92,2.,.08),0.,1.)
		else:
			for i in 15: collider(body,Rect2(1.5,1.7-i*.25,2.,.25),0.,(i+1)*.22)

func collider(body,r:Rect2,y:float,h:float):
	var node=CollisionShape3D.new()
	node.shape=BoxShape3D.new()
	node.shape.size=Vector3(r.size.x,h,r.size.y)
	node.position=Vector3(r.get_center().x,y+h*.5,r.get_center().y)
	body.add_child(node)

func load_floor(i:int):
	var ink=panels[i].material_override
	if ink.get_shader_parameter("art")!=null: return
	for suffix in ["","_z"]:
		var file="res://market_study/garden/home"+str(i)+suffix+".png"
		var img=Image.load_from_file(ProjectSettings.globalize_path(file))
		if suffix=="":
			img.fix_alpha_edges()
			img.generate_mipmaps()
		ink.set_shader_parameter("art" if suffix=="" else "depth_map",ImageTexture.create_from_image(img))

func nearest(p:Vector2)->int:
	var best=-1
	var score=INF
	for i in doors.size():
		var d=p-doors[i]
		if d.y<-.035 or d.y>1.48 or absf(d.x)>.92: continue
		if d.length_squared()<score:
			best=i
			score=d.length_squared()
	return best

# Only cross from the street side while moving into the doorway.
func crossing(p:Vector2,step:Vector2)->int:
	if step.y>=-.0001 or -step.y<absf(step.x)*.75: return -1
	var i=nearest(p)
	if i<0: return -1
	var q=p-doors[i]
	if q.y+step.y>.04: return -1
	var at=q.x+step.x*clampf(-q.y/step.y,0.,1.)
	return i if absf(at)<.64 else -1

func enter(i:int,p:Vector2,stride:=Vector2.UP*.06)->Vector2:
	household=i
	upper=false
	stairs=false
	exit_point=p
	center=doors[i]-Vector2(0,3.5)
	position=Vector3(center.x,bases[i],center.y)
	shown_floor=0
	show()
	var at=p+stride-doors[i]
	return doors[i]+Vector2(clampf(at.x,-.64,.64),minf(at.y,-.005))

func leave()->Vector2:
	household=-1
	upper=false
	stairs=false
	return exit_point

func free_at(q:Vector2)->bool:
	if not upper and q.y>3.1: return absf(q.x)<.7 and q.y<=3.5
	if absf(q.x)>3.12 or absf(q.y)>3.11: return false
	for r in BLOCKS[int(upper)]:
		if r.grow(.34).has_point(q): return false
	# The staircase opens only onto the south landing below and the north one above.
	if q.x>1.11 and q.y> -2.12 and q.y<2.27: return false
	return true

func walk(p:Vector2,delta:Vector2)->Vector2:
	var q=p-center
	var count=maxi(1,ceili(delta.length()/.045))
	var step=delta/count
	for j in count:
		if stairs:
			q.x=clampf(q.x+step.x,1.91,2.99)
			q.y+=step.y*.76
			if q.y<=-1.8:
				upper=true
				stairs=false
				q.y=-2.15
			elif q.y>=1.95:
				upper=false
				stairs=false
				q.y=2.3
			continue
		if free_at(q+Vector2(step.x,0)): q.x+=step.x
		var z=q.y+step.y
		if not upper and absf(q.x)<.72 and z>3.5: return leave()
		var climbing=not upper and q.y>=2.27 and z<2.27
		var descending=upper and q.y<=-2.12 and z> -2.12
		if q.x>=1.78 and (climbing or descending):
			stairs=true
			upper=false
			q.x=clampf(q.x,1.91,2.99)
			q.y=1.94 if climbing else -1.79
		elif free_at(Vector2(q.x,z)): q.y=z
	return center+q

func elevation(p:Vector2)->float:
	if upper: return RISE
	if not stairs: return 0.
	var course=clampf((1.95-(p.y-center.y))/.25,0.,15.)
	return .22*(floorf(course)+smoothstep(.0,.58,fposmod(course,1.)))

func track(hero,p:Vector2,dt:=.016):
	var active=household>=0
	reveal=move_toward(reveal,float(active),dt*5.)
	visible=active or reveal>0.
	if not visible: return
	if active:
		shown_floor=int(upper)
		hero.position.y=position.y+elevation(p)
	load_floor(shown_floor)
	for i in 2:
		var panel=panels[i]
		panel.visible=i==shown_floor
		if panel.visible:
			panel.material_override.set_shader_parameter("visitor",hero.position)
			panel.material_override.set_shader_parameter("reveal",reveal)
