extends Node2D
# 世界坐标统一表示塔前的落脚点，地图、实景和落点校验共用。
const NAMES=["村桥西塔","北林塔","南原塔","花甸塔","桃谷塔","柳津西塔","戏台塔"]
enum Region { BLOCKED, VALLEY, ROAD, TOWN }
var points:=PackedVector2Array()
var free:=false
var scene:Node

func setup(s):
	scene=s
	var t=s.trip
	# 塔在聚落边缘、林间空地或路肩，地图标记和旅人落点取塔前一侧。
	points=PackedVector2Array([Vector2(24,491),Vector2(1160,-174),Vector2(322,1128),
		t.road.position+t.path.at(5650.)+Vector2(0,-164),
		t.road.position+t.path.at(9850.)+Vector2(0,170),
		t.town.position+Vector2(-490,1310),t.town.position+Vector2(4600,884)])
	for i in points.size():
		var gate:=Node2D.new()
		gate.position=points[i]-Vector2(61,35)
		gate.z_index=int(gate.position.y) if i<3 else 40
		gate.draw.connect(paint.bind(gate))
		add_child(gate)

func region(p:Vector2)->int:
	if not p.is_finite(): return Region.BLOCKED
	var t=scene.trip
	if p.x>=t.town.position.x:
		return Region.TOWN if t.path.traversable(p) else Region.BLOCKED
	var rel:Vector2=p-t.road.position
	var along:bool=rel.x>=0. and absf(rel.y-t.path.sample(rel.x).x)<=660.
	if scene.Ground.WORLD.has_point(p):
		if not scene.ground.allows(p): return Region.BLOCKED
		if not along or rel.x<160. or absf(rel.y-t.path.sample(rel.x).x)>rel.x*.52: return Region.VALLEY
	return Region.ROAD if along and t.path.traversable(p) else Region.BLOCKED

func reason(p:Vector2)->String:
	if not p.is_finite(): return "点击地图选落点" if free else "点击青色传送塔"
	if not free and not points.has(p): return "本世界仅可传到青色塔"
	if region(p)==Region.BLOCKED: return "此处不可站立，请另选落点"
	if scene.inside or scene.doorway.active or scene.beacons.active>=0: return "请先离开室内或结束试炼"
	if scene.battle.down>0. or scene.sprite.is_busy() or (not scene.trip.active and scene.battle.heat>0.): return "战斗或动作结束后可传送"
	return ""

func travel(p:Vector2):
	if not scene.atlas.visible or not reason(p).is_empty(): return
	var area:=region(p)
	var s=scene
	s.atlas.close()
	s.cancel_trip()
	s.trip.leave(s)
	s.has_pointer=false
	s.hover=-1
	s.marker_until=0.
	s.cam.offset=Vector2.ZERO
	s.walk=false
	s.sprinting=false
	s.stride=0.
	s.weather.splashes.clear()
	s.flourishes.clear()
	s.bird.reset()
	var index:=points.find(p)
	var message:String="已抵达  ·  "+NAMES[index] if index>=0 else "已传送至选定位置"
	if area==Region.VALLEY:
		s.hero.position=p
		s.cam.zoom=Vector2.ONE*s.zoom_level
		s.cam.position=p-Vector2(0,34)
		s.follow(0.)
		s.weather.update(s,0.)
		s.get_node("Village").tick(s.time,p,s.cam.position,1.)
		s.animate(false)
		s.battle.say(message)
		s.refresh()
	else:
		s.trip.restore(s,area==Region.TOWN,s.trip.path.local_point(p))
		s.trip.tell(message)
	s.tone(784)

# 铜檐、石座和青晶，和地图上的塔标使用同一组颜色。
func paint(c:Node2D):
	var ink:=Color("172c40")
	var stone:=Color("667188")
	var mint:=Color("56f9e5")
	var gold:=Color("efbb65")
	c.draw_set_transform(Vector2(0,-1),0.,Vector2(1,.32))
	c.draw_circle(Vector2.ZERO,46,Color("13233488"))
	c.draw_arc(Vector2.ZERO,42,0,TAU,32,mint,3.)
	c.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*3.)
	for y in [-3,-6,-9]:
		var w:int=13+(y/3)
		c.draw_rect(Rect2(-w,y,2*w,4),ink)
		c.draw_rect(Rect2(1-w,y,2*w-2,2),stone)
		c.draw_rect(Rect2(1-w,y,w,1),Color("c4cdc1"))
	c.draw_rect(Rect2(-6,-28,12,19),ink)
	c.draw_rect(Rect2(-5,-27,10,17),Color("37536a"))
	c.draw_rect(Rect2(-5,-27,2,17),stone)
	c.draw_rect(Rect2(-1,-24,2,13),mint)
	for y in [-27,-11]:
		c.draw_rect(Rect2(-7,y,14,3),ink)
		c.draw_rect(Rect2(-6,y,12,1),gold)
	for x in [-6,5]:
		c.draw_rect(Rect2(x,-38,2,11),ink)
		c.draw_rect(Rect2(x,-37,1,10),gold)
	for side in [-1,1]:
		for j in 3:
			c.draw_rect(Rect2(side*6-1,-14-j*4,3,3),ink)
			c.draw_rect(Rect2(side*6,-14-j*4,1,2),gold)
		c.draw_rect(Rect2(side*9-1,-38,3,5),ink)
		c.draw_rect(Rect2(side*9,-37,1,3),gold)
		c.draw_rect(Rect2(side*9-1,-33,3,2),gold)
		c.draw_rect(Rect2(side*9,-31,1,2),Color("e76e44"))
	for level in [-26,-39]:
		for i in 6:
			var width:=6+i
			c.draw_rect(Rect2(-width,level-5+i,width*2,2),ink)
			c.draw_rect(Rect2(1-width,level-5+i,width-1,1),Color("568c91"))
			c.draw_rect(Rect2(0,level-5+i,width-1,1),Color("31536b"))
		c.draw_rect(Rect2(-11,level,22,1),gold)
		for side in [-1,1]:
			c.draw_rect(Rect2(side*11-1,level-2,3,2),ink)
			c.draw_rect(Rect2(side*12,level-3,1,3),gold)
	for j in 7:
		var w:=2+j
		c.draw_rect(Rect2(-w,-45+j,w*2,2),ink)
		c.draw_rect(Rect2(-w+1,-45+j,w*2-2,1),Color("477079"))
	c.draw_rect(Rect2(-10,-39,20,1),gold)
	c.draw_rect(Rect2(-1,-51,2,7),gold)
	c.draw_rect(Rect2(-2,-49,4,2),gold)
	c.draw_rect(Rect2(-1,-52,2,2),mint)
	c.draw_circle(Vector2(0,-33),8,Color("3fffe544"))
	for j in range(-4,5):
		var w:=4-absi(j)
		c.draw_rect(Rect2(-w,-33+j,w*2+1,1),mint)
	c.draw_rect(Rect2(-1,-35,2,4),Color("effff2"))
