extends SceneTree
# 从路牌出发，只向相邻格扩展。与逐条道路采样互补，避免支路各自可走却互不相通。
const Path=preload("res://logic/liujin_path.gd")
const STEP=32
var path=Path.new()
var visited:Dictionary={}
var queue:Array[Vector2i]=[]
var failed:=false

func visit(cell:Vector2i):
	if visited.has(cell): return
	var valid:bool=path.traversable(Path.GATE+Vector2(cell*STEP))
	visited[cell]=valid
	if valid: queue.append(cell)

func reachable(p:Vector2,name:String):
	var cell:=Vector2i((p/STEP).round())
	if not visited.get(cell,false):
		print("FAIL unreachable ",name," at ",p)
		failed=true

func _initialize():
	visit(Vector2i.ZERO)
	var head:=0
	while head<queue.size():
		var at:=queue[head]
		head+=1
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			visit(at+d)
	for site in path.wild.PLACES:
		reachable(site[1],site[0])
	for home in path.wild.homes:
		reachable(home[1],"院前 "+str(home[0]))
	for p in path.wild.bridges:
		reachable(p,"溪桥")
	for i in 5:
		reachable(path.finish+Vector2(836+1672*i,1280),"南街%d"%i)
	reachable(path.finish+Vector2(155,0),"柳津西口")
	print("COUNTRY_REACH ",not failed," accessible=",queue.size()," checked=",visited.size())
	quit(1 if failed else 0)
