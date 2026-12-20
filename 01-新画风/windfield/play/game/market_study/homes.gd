extends Node3D
const DIR="res://market_study/garden/"
# Match the 163 px guild leaf at its painted scale to the west 106 px leaf.
const UNIT=(163.*.715*26.*preload("res://guild.gd").M/1144.)/(106.*17./433.)
const BOUNDS=Rect2(284,-165,150,110)
# One outline for the terrain, map and footsteps. The west apron tucks under the plaza.
const APRON=[
 Vector2(294,-137),Vector2(305,-144),Vector2(310,-154),Vector2(329,-157),
 Vector2(353,-155),Vector2(369,-158),Vector2(392,-155),Vector2(414,-156),
 Vector2(422,-147),Vector2(420,-128),Vector2(423,-114),Vector2(419,-96),
 Vector2(422,-79),Vector2(417,-65),Vector2(404,-63),Vector2(391,-66),
 Vector2(377,-62),Vector2(359,-65),Vector2(345,-62),Vector2(326,-66),
 Vector2(315,-63),Vector2(307,-70),Vector2(301,-85),Vector2(286,-94)]
const COMMON=[
 Vector2(333,-116),Vector2(334,-121),Vector2(338,-125),Vector2(344,-127),
 Vector2(352,-127.5),Vector2(361,-126),Vector2(366,-123),Vector2(365,-120),
 Vector2(362,-116),Vector2(363,-112),Vector2(360,-110),Vector2(353,-109),
 Vector2(347,-106),Vector2(341,-102),Vector2(338,-106),Vector2(336,-111)]
static func district(p:Vector2)->Vector2:
	var anchor=Vector2(325,-120 if p.y< -100 else -90)
	return anchor+(p-anchor)*UNIT
# Sprite, sill centre x/z, width (negative mirrors the block), depth.
const LAYOUT=[
	[4,323,-152,28,10],[5,353,-151,36,11],[2,387,-152,-36,10],[3,423,-153,39,10],
	[6,322,-135,24,10],[0,356,-136,49,10],[3,398,-135,-39,10],[4,429,-134,-28,10],
	[6,320,-121,-23,10],[1,395,-113,33,11],[2,426,-114,34,10],
	[4,321,-80,27,9],[3,353,-79,40,10],[5,389,-81,36,10],[2,424,-82,-38,10],
	[2,322,-62,30,10],[6,346,-63,-22,10],[4,370,-62,-30,10],[3,402,-63,38,10],[6,431,-62,24,9]]
const RUNS=[[0,1,2,3],[4,5,6,7],[9,10],[11,12,13,14],[15,16,17,18,19]]
const PARTS=[Rect2i(15,77,803,436),Rect2i(853,51,671,455),Rect2i(13,607,708,353),Rect2i(751,607,772,353),
	Rect2i(36,83,685,424),Rect2i(792,53,716,452),Rect2i(131,560,507,433),Rect2i(945,629,404,292)]
const S=.6691306
const C=.7431448
var room=preload("res://market_study/dwelling.gd").new()
var rows=[]
var art=[]
var fronts=[]
var walls:Array[Rect2]=[]

func install(land,garden):
	var pages=[]
	for file in ["terraces","corners"]:
		pages.append(Image.load_from_file(ProjectSettings.globalize_path(DIR+file+".png")))
	for i in PARTS.size():
		var image=pages[i/4].get_region(PARTS[i])
		image.fix_alpha_edges()
		image.generate_mipmaps()
		art.append(ImageTexture.create_from_image(image))
	for j in 2:
		land.mats[j].set_shader_parameter("apron_points",PackedVector2Array(APRON))
		land.mats[j].set_shader_parameter("common_points",PackedVector2Array(COMMON))
	for item in LAYOUT:
		var at=district(Vector2(item[1],item[2]))
		var row=[item[0],at.x,at.y,item[3]*UNIT,item[4]*UNIT]
		rows.append(row)
		build(land,row)
	# Ground contact follows the scaled sills, including the curved arcade.
	var sills=PackedVector4Array()
	for row in rows:
		sills.append(Vector4(row[1],row[2],absf(row[3])*.5,row[0]))
	land.mats[0].set_shader_parameter("home_sills",sills)
	add_child(room)
	room.install(self,land)
	build(land,[7,354,-124,6.4,.28])
	for p in [Vector2(342,-116), Vector2(353,-115)]:
		garden.place(land,garden.SEAT,p,4.2)
	for p in [Vector2(338,-119),Vector2(344,-124),Vector2(361,-121),Vector2(341,-108),Vector2(357,-112),Vector2(350,-122),Vector2(345,-111)]:
		garden.place(land,garden.GOLD,p,2.12)
		garden.place(land,garden.VIOLET,p+Vector2(1.12,-.5),1.54)
		garden.place(land,garden.GOLD,p+Vector2(-.7,.74),1.32)
	for p in [Vector2(334,-130),Vector2(377,-133),Vector2(381,-111),Vector2(414,-112),Vector2(333,-77),Vector2(373,-77),Vector2(361,-60),Vector2(426,-60)]:
		garden.place(land,garden.POTS,district(p),1.55)

func solid(pos:Vector3,rect:Rect2,h:float):
	walls.append(rect.grow(.34))
	var node=StaticBody3D.new()
	var shape=BoxShape3D.new()
	shape.size=Vector3(rect.size.x,h,rect.size.y)
	var hit=CollisionShape3D.new()
	hit.shape=shape
	node.add_child(hit)
	node.position=Vector3(rect.get_center().x,pos.y+h*.5,rect.get_center().y)
	add_child(node)
	var proxy=MeshInstance3D.new()
	var box=BoxMesh.new()
	box.size=shape.size
	proxy.mesh=box
	proxy.position=node.position
	proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(proxy)

func build(land,row):
	var id:int=row[0]
	var at=Vector2(row[1],row[2])
	var w=absf(row[3])
	var depth:float=row[4]
	var pos=land.point(at)
	var tex:Texture2D=art[id]
	var h=w*tex.get_height()/tex.get_width()
	# Keep narrow-fronted end houses at the same storey height as their neighbours.
	if id==6: h=minf(h,17.*UNIT)
	var quad=QuadMesh.new()
	quad.size=Vector2(w,h)
	var panel=MeshInstance3D.new()
	panel.mesh=quad
	panel.rotation_degrees.x=-42.
	panel.position=pos+panel.basis.y*(h*.5)+Vector3.UP*.055
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink=ShaderMaterial.new()
	ink.shader=preload("res://market_study/homes.gdshader")
	preload("res://architecture.gd").bind(ink)
	ink.set_shader_parameter("painting",tex)
	ink.set_shader_parameter("clouds",preload("res://wind.png"))
	ink.set_shader_parameter("height_m",h)
	ink.set_shader_parameter("width_m",w)
	ink.set_shader_parameter("seam_bias",.025*float(fronts.size()%5))
	ink.set_shader_parameter("reverse_art",row[3]<0)
	ink.set_shader_parameter("laundry",id==7)
	panel.material_override=ink
	add_child(panel)
	var cover=preload("res://object_cover.gd").new()
	cover.bind(tex.get_image())
	fronts.append([panel,cover,at,w,h,row[3]<0])
	if id==7:
		for dx in [-2.54,1.96]:
			solid(pos,Rect2(at+Vector2(dx-.12,-.22),Vector2(.24,.24)),h)
		return
	# Subdivide the arcade and rounded bay so their steps follow the painting.
	var count=8 if id in [0,1,4,6] else 1
	var span=w-.72*UNIT
	for k in count:
		var t=(k+.5)/count
		var u=1.-t if row[3]<0 else t
		var inset=0.
		if id==0: inset=1.95*sin(PI*t)
		if id==1: inset=maxf(0.,(u-.46)*5.)
		if id==4: inset=.18 if u<.32 else 1.1
		if id==6: inset=maxf(0.,(u-.18)*1.35)
		var rect=Rect2(at+Vector2(span*(float(k)/count-.5),-depth),Vector2(span/count,depth-inset*UNIT))
		solid(pos,rect,h*(.84 if id!=1 or k in [2,3] else .66))

var last_cut:=false
func track(hero,dt):
	var cut=room.visible
	var focus=room.position+Vector3.UP*room.RISE*room.shown_floor
	for entry in fronts:
		var panel=entry[0]
		var delta=hero.position+Vector3.UP*1.47*hero.SIZE_FACTOR-panel.position
		var size=Vector2(entry[3],entry[4])
		var local=Vector2(delta.x*(-1. if entry[5] else 1.),-delta.y*C+delta.z*S)+size*.5
		var units=size/Vector2(panel.material_override.get_shader_parameter("painting").get_size())
		var ink=panel.material_override
		if cut or last_cut:
			ink.set_shader_parameter("room_reveal",room.reveal)
			ink.set_shader_parameter("room_origin",focus)
			ink.set_shader_parameter("visitor",hero.position)
		var behind=not cut and hero.position.z<entry[2].y and entry[1].intersects(local/units,units)
		entry[1].update(ink,behind,dt)
	last_cut=cut

func slide(p:Vector2)->Vector2:
	if not BOUNDS.grow(1.).has_point(p): return p
	for box in walls:
		if not box.has_point(p): continue
		# Resolve against the outside of the joined walls, including stepped bays.
		var best=Vector2.INF
		for axis in 2:
			for sign_dir in [-1,1]:
				var q=p
				var hit=box
				while hit!=null:
					q[axis]=hit.position[axis]-.002 if sign_dir<0 else hit.end[axis]+.002
					hit=null
					for other in walls:
						if other.has_point(q):
							hit=other
							break
				if q.distance_squared_to(p)<best.distance_squared_to(p): best=q
		return best
	return p

func paved(p:Vector2)->bool:
	return BOUNDS.has_point(p) and Geometry2D.is_point_in_polygon(p,APRON) and not Geometry2D.is_point_in_polygon(p,COMMON)

func draw_on(chart):
	var s=chart.SCALE*chart.magnification
	for boundary in [APRON,COMMON]:
		var polygon=PackedVector2Array()
		for pt in boundary: polygon.append(chart.xy(pt))
		chart.draw_colored_polygon(polygon,Color("87a565" if boundary==COMMON else "b5b2a7"))
	for i in rows.size():
		var row=rows[i]
		var size=Vector2(fronts[i][3],fronts[i][4])*s
		var root=chart.xy(fronts[i][2])
		var rect=Rect2(root-size*Vector2(.5,1.),size)
		if row[3]<0: rect.size.x=-size.x
		chart.draw_texture_rect(art[row[0]],rect,false)
