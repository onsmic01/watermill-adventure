extends SceneTree
func _initialize():call_deferred("run")
func run():
	var a=load("res://main.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var errors=[]
	if a.icons.size()!=31:errors.append("icons")
	for id in a.ORDER:
		a.select(id)
		a.perform()
		var damaged=false
		for j in 432:
			a.tick(1.0/72,Vector2.ZERO)
			if a.enemies.any(func(e):return e.hp<400):damaged=true
			if id==29 and j==149 and !a.enemies.any(func(e):return a.has(e,"沉睡")):errors.append("sleep")
			if id==25 and j==1 and a.effects.filter(func(o):return o.k=="blade").size()!=12:errors.append("swords")
		if !damaged:errors.append(a.NAMES[id])
		if a.holding>=0:errors.append("holding "+str(id))
	a.open_book()
	for id in a.ORDER:
		a.pick=id
		a.flag(3)
	if a.skill!=-1 or !a.listing().is_empty():errors.append("empty")
	a.tab=3
	a.pick=27
	a.flag(3)
	a.pick=27
	a.equip(3)
	if a.skill!=27 or a.belt[3]!=27:errors.append("restore")
	a.belt=a.DEFAULT_BAR.duplicate()
	a.marks.fill(0)
	a.load_book()
	if a.belt[3]!=27 or a.marks[25]!=3:errors.append("save")
	a.belt=a.DEFAULT_BAR.duplicate()
	a.marks.fill(0)
	a.store_book()
	print("LIBRARY_TEST ",errors)
	quit(int(!errors.is_empty()))
