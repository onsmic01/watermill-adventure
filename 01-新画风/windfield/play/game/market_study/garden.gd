extends Node3D
enum { BED, POTS, SEAT, STEPS, BUSH, VIOLET, GOLD, WELL }
const East=preload("res://market_study/east.gd")
const DIR="res://market_study/garden/"
var art=[]
var inks=[]
var solids:Array[Vector3]=[]
var flights:Array[Vector2]=[]

func cut(pic:Image):
	var img=pic.get_region(pic.get_used_rect())
	img.convert(Image.FORMAT_RGBA8)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	art.append(ImageTexture.create_from_image(img))

func install(land):
	shade.shader=preload("res://market_study/contact.gdshader")
	var page=Image.load_from_file(ProjectSettings.globalize_path(DIR+"props.png"))
	var half=page.get_size()/2
	for i in 4: cut(page.get_region(Rect2i(Vector2i(i%2,i/2)*half,half)))
	for file in ["07_红莓灌木","08_蓝紫花穗","09_金盏野花"]:
		cut(Image.load_from_file(ProjectSettings.globalize_path(DIR+file+".png")))
	cut(Image.load_from_file(ProjectSettings.globalize_path(DIR+"well.png")))
	var centre=East.world(East.CENTRE)
	place(land,WELL,centre,4.9)
	for angle in [-2.82,-2.46,-1.18,-.69,-.32,.22,.56,2.54,2.95]:
		var offset=Vector2.from_angle(angle)*(2.53+.19*sin(angle*7.))
		place(land,GOLD if angle<0. else VIOLET,centre+offset,.94+.22*cos(5.*angle))
	# Wall-side clusters, away from door sills and the delivery ramp.
	for point in [Vector2(219,-144),Vector2(226,-155),Vector2(238,-164),Vector2(243,-173),Vector2(260,-184),Vector2(283,-180),Vector2(295,-146),Vector2(307,-142)]:
		place(land,POTS,point,1.86)
	for point in [Vector2(221,-146),Vector2(239,-166),Vector2(264,-184),Vector2(284,-182),Vector2(309,-143),Vector2(287,-151)]:
		border(land,point)
	place(land,SEAT,rim(Vector2(-32,-20)),3.8)
	place(land,BED,rim(Vector2(-19,-33)),3.25)
	place(land,STEPS,Vector2(258,-168),5.)
	border(land,Vector2(261.4,-168.8))
	place(land,BED,Vector2(262.6,-171),2.95)
	# Stagger small groups inside the kerbs, leaving the stair landing bare.
	for clump in [Vector2(251,-166.6),Vector2(253.2,-166),Vector2(263,-167.3),
			Vector2(240.9,-165.8),Vector2(238.9,-162.5),Vector2(227,-141),
			Vector2(228.5,-142.5),Vector2(243,-152.2),Vector2(247.3,-154.8),
			Vector2(257,-156.7)]:
		var side=1. if clump.x<250. else -1.
		place(land,GOLD,clump,1.04)
		place(land,VIOLET,clump+Vector2(.73*side,-.35),1.18)
		if clump.x>250. or clump.x<228.:
			place(land,GOLD,clump+Vector2(-.55*side,-.44),.78)
	place(land,SEAT,Vector2(277,-167),4.)
	place(land,BED,Vector2(303,-137),3.1)
	# Keep the centre of the perimeter walk and the four axes open.
	for q in [Vector2(-37,-12),Vector2(12,-37),Vector2(37,11),Vector2(-13,37)]:
		place(land,BED,rim(q),3.1)
	for q in [Vector2(-26,-26),Vector2(37,-10),Vector2(12,37),Vector2(-37,12)]:
		place(land,SEAT,rim(q),3.65)
	for q in [Vector2(30,30),Vector2(-30,30)]:
		place(land,STEPS,rim(q),5.)
	for q in [Vector2(-42,-11),Vector2(-35,27),Vector2(-10,42),Vector2(25,35),Vector2(42,12),Vector2(42,-9),Vector2(13,-42),Vector2(-16,-46)]:
		border(land,rim(q))

func rim(q): return Vector2(260,-120)+q.rotated(.23)

func border(land,p):
	var side=1. if sin(p.x)>.0 else -1.
	place(land,BUSH,p,2.25)
	place(land,VIOLET,p+Vector2(side*1.23,.42),.98)
	place(land,GOLD,p+Vector2(-side*.83,.78),.78)

func place(land,kind:int,p:Vector2,w:float):
	var tex:Texture2D=art[kind]
	var panel=MeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2(w,w*tex.get_height()/tex.get_width()/.743145)
	quad.center_offset.y=quad.size.y*[.17,.34,.25,.16,.33,.4,.4,.332][kind]
	if kind==WELL: quad.center_offset.x=.1
	quad.subdivide_depth=24
	var ink=ShaderMaterial.new()
	ink.shader=preload("res://forest.gdshader")
	if kind in [WELL,STEPS,SEAT,BED,POTS]:
		preload("res://architecture.gd").bind(ink)
		ink.set_shader_parameter("built_prop",true)
	ink.set_shader_parameter("art",tex)
	ink.set_shader_parameter("windmap",preload("res://wind.png"))
	ink.set_shader_parameter("waystone",true)
	ink.set_shader_parameter("terrace",kind==STEPS)
	ink.set_shader_parameter("sprite_rect",Vector4(quad.center_offset.x,quad.center_offset.y,w,quad.size.y))
	inks.append([ink,kind>=BUSH and kind<WELL])
	panel.mesh=quad
	panel.material_override=ink
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.position=land.point(p)+Vector3.UP*.055
	add_child(panel)
	contact(land,p,w,[.86,.57,.52,.56,.54,.46,.46,.86][kind])
	match kind:
		WELL:
			panel.name="EastWell"
			base(land,p,1.9,1.78)
			for side in [-1.,1.]:
				base(land,p+Vector2(side*1.38,0.),.17,5.14,false)
				var roof=MeshInstance3D.new()
				var slab=BoxMesh.new()
				slab.size=Vector3(2.78,.22,3.53)
				roof.mesh=slab
				roof.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				roof.position=land.point(p)+Vector3(side*1.16,6.,0.)
				roof.rotation.z=-side*.58
				add_child(roof)
		STEPS:
			flights.append(p)
			for side in [-1,1]:
				for z in [-.65,.46]:
					base(land,p+Vector2(side*1.86,z),.62,1.04)
			base(land,p,1.14,.56,false)
		SEAT:
			for k in [-1,0,1]: base(land,p+Vector2(k*w*.3,k*.24),w*.176,.72)
		BED: base(land,p,w*.46,.86)
		POTS: base(land,p,w*.37,.68)
		_: base(land,p,w*.29,w*.31,false)

# Custom movement uses the same ground discs as the invisible physics bodies.
func base(land,p:Vector2,r:float,h:float,solid:=true):
	var pos=land.point(p)+Vector3.UP*h*.5
	if solid:
		solids.append(Vector3(p.x,p.y,r+.27))
		var body=StaticBody3D.new()
		var shape=CollisionShape3D.new()
		shape.shape=CylinderShape3D.new()
		shape.shape.radius=r
		shape.shape.height=h
		body.position=pos
		body.add_child(shape)
		add_child(body)
	var caster=MeshInstance3D.new()
	var proxy=CylinderMesh.new()
	proxy.radial_segments=10
	proxy.height=h
	proxy.top_radius=r*.92
	proxy.bottom_radius=r
	caster.mesh=proxy
	caster.position=pos
	caster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(caster)

func slide(p:Vector2)->Vector2:
	if not Rect2(196,-208,252,166).has_point(p): return p
	for b in solids:
		var center=Vector2(b.x,b.y)
		var d=p-center
		if d.length_squared()<b.z*b.z:
			p=center+(d.normalized() if d!=Vector2.ZERO else Vector2.DOWN)*b.z
	return p

func track(hero,p,clock,wind):
	for at in flights:
		var q=p-at
		if absf(q.x)<1.32:
			hero.position.y+=.82*smoothstep(-1.85,-.91,q.y)*(1.-smoothstep(-.24,1.48,q.y))
	for entry in inks:
		var ink:ShaderMaterial=entry[0]
		ink.set_shader_parameter("player",hero.position+Vector3.UP*1.47*hero.SIZE_FACTOR)
		if entry[1]:
			ink.set_shader_parameter("clock",clock)
			ink.set_shader_parameter("breeze",wind)

func contact(land,p,w,depth):
	var mesh=PlaneMesh.new()
	mesh.size=Vector2(w*1.32,w*depth*1.4)
	var stain=MeshInstance3D.new()
	stain.mesh=mesh
	stain.material_override=shade
	stain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stain.position=land.point(p)+Vector3.UP*.029
	add_child(stain)

var shade=ShaderMaterial.new()

