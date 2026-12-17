extends RefCounted
const WORLD=Rect2(-1080,-1152,3696,3336)
const ROOM=Rect2(142,269,996,327)
const BRIDGES=[Vector2(773,508),Vector2(973,1420)]
const CELL=12
const INVALID=Vector2i(-9999,-9999)
var grid:=AStarGrid2D.new()
var buckets:Dictionary={}
var inside:=false
var mine:=false

static func river(y:float)->float:
	if y<226: return 773.0-155.0*(1.0-cos((y-226)*0.004))
	if y>1580: return 973.0+103.0*(1.0-cos((y-1580)*0.005))
	return 773.0+200*smoothstep(690,1270,y)

static func bank(y:float)->float:
	return 112+5*sin(y*0.037)+9*sin(y*0.014)

static func bridge_y(dx:float)->float:
	return 29.0*pow(minf(1.0,absf(dx)/151),2)

func block(rect:Rect2):
	var a:Vector2i=Vector2i((rect.position/96).floor())
	var b:Vector2i=Vector2i((rect.end/96).floor())
	for x in range(a.x,b.x+1):
		for y in range(a.y,b.y+1):
			var key=Vector2i(x,y)
			if not buckets.has(key): buckets[key]=[]
			buckets[key].append(rect)

func allows(p:Vector2)->bool:
	if mine: return Rect2(90,179,1100,433).has_point(p) or Rect2(575,595,130,86).has_point(p)
	if inside:
		return ROOM.has_point(p) or Rect2(556,574,168,105).has_point(p)
	if not WORLD.grow(-20).has_point(p): return false
	var dx:=absf(p.x-river(p.y))
	if dx<156:
		for b in BRIDGES:
			if absf(p.y-b.y-bridge_y(p.x-b.x))<30: return true
		if dx<bank(p.y)+9: return false
	var key=Vector2i((p/96).floor())
	if buckets.has(key):
		for box in buckets[key]:
			if box.has_point(p): return false
	return true

func bake(room:=false):
	inside=room
	var area:=Rect2(0,0,1280,720) if inside else WORLD
	grid.region=Rect2i(Vector2i(area.position/CELL),Vector2i(area.size/CELL))
	grid.cell_size=Vector2.ONE*CELL
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(grid.region.position.x,grid.region.end.x):
		for y in range(grid.region.position.y,grid.region.end.y):
			var cell:=Vector2i(x,y)
			if not allows(Vector2(cell)*CELL): grid.set_point_solid(cell)

func nearest_cell(point:Vector2)->Vector2i:
	var center:=Vector2i((point/CELL).round())
	var best:=INVALID
	var distance:=INF
	for x in range(center.x-2,center.x+3):
		for y in range(center.y-2,center.y+3):
			var id:=Vector2i(x,y)
			if not grid.region.has_point(id) or grid.is_point_solid(id): continue
			var d:=point.distance_squared_to(Vector2(id)*CELL)
			if d<distance and clear_line(point,Vector2(id)*CELL):
				distance=d
				best=id
	return best

func clear_line(a:Vector2,b:Vector2)->bool:
	var n:=ceili(a.distance_to(b)/2)
	for i in range(1,n):
		if not allows(a.lerp(b,float(i)/n)): return false
	return true

func path(start:Vector2,goal:Vector2)->Array[Vector2]:
	var route:Array[Vector2]=[]
	if not allows(goal): return route
	if clear_line(start,goal):
		route.append(goal)
		return route
	var a:=nearest_cell(start)
	var b:=nearest_cell(goal)
	if a==INVALID or b==INVALID: return route
	var raw:=grid.get_point_path(a,b)
	if raw.is_empty(): return route
	raw.append(goal)
	var anchor:=start
	var i:=0
	while i<raw.size():
		var end:=i
		while end+8<raw.size() and clear_line(anchor,raw[end+8]): end+=8
		while end+1<raw.size() and clear_line(anchor,raw[end+1]): end+=1
		anchor=raw[end]
		route.append(anchor)
		i=end+1
	return route

func slide(p:Vector2,motion:Vector2)->Vector2:
	var steps:=maxi(1,ceili(motion.length()/2))
	var d:=motion/steps
	for i in steps:
		if allows(p+d): p+=d
		elif d.x!=0 and allows(p+Vector2(d.x,0)): p.x+=d.x
		elif d.y!=0 and allows(p+Vector2(0,d.y)): p.y+=d.y
		elif not inside and d.x!=0:
			for b in BRIDGES:
				if absf(p.x-b.x)<160 and absf(p.y-b.y)<65:
					var next:=p+d
					next.y=clampf(next.y,b.y+bridge_y(next.x-b.x)-29,b.y+bridge_y(next.x-b.x)+29)
					if allows(next): p=next
	return p
