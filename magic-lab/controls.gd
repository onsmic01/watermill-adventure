extends SceneTree
var a
var errors=[]
func _initialize():call_deferred("run")
func check(v,desc):
	if !v:errors.append(desc)
func click(p,down=true):
	var e=InputEventMouseButton.new()
	e.button_index=1
	e.position=p
	e.pressed=down
	a._input(e)
func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	a._input(e)
func run():
	a=load("res://main.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	key(KEY_TAB)
	check(a.book and a.listing().size()==31,"book")
	click(a.library_rect(a.ORDER.find(8)).get_center())
	key(KEY_1)
	click(a.library_rect(a.ORDER.find(14)).get_center())
	key(KEY_7)
	check(a.belt[0]==8 and a.belt[6]==14,"equip")
	click(a.library_rect(a.ORDER.find(25)).get_center())
	click(Vector2(925,373))
	check(a.marks[25]==1,"favorite")
	click(Vector2(1060,374))
	check(a.marks[25]==2,"revise")
	click(Vector2(1150,375))
	check(25 not in a.listing(),"hide")
	click(Vector2(531,112))
	check(a.listing()==[25],"discarded")
	click(a.library_rect(0).get_center())
	click(Vector2(1150,375))
	check(a.marks[25]==0,"restore")
	key(KEY_ESCAPE)
	check(!a.book,"close")
	key(KEY_1)
	click(a.CENTER)
	check(a.holding==8,"charge")
	for j in 150:a.tick(1.0/72,Vector2.RIGHT)
	click(a.CENTER,false)
	check(a.effects[0].power==4 and a.hero.x>a.BASE.x,"release walk")
	key(KEY_SPACE)
	var old=a.clock
	key(KEY_PERIOD)
	check(is_equal_approx(a.clock-old,1.0/24) and a.paused,"step")
	click(a.button(2).get_center())
	check(a.help,"gallery")
	for i in 7:
		click(Vector2(600,187+72*i))
		for j in 330:a.tick(1.0/72,Vector2.ZERO)
		check(a.reactions.has(i),"combo "+str(i))
		key(KEY_H)
	key(KEY_ESCAPE)
	click(a.card(6).get_center())
	check(a.skill==14,"card")
	click(a.button(3).get_center())
	click(a.CENTER)
	a.hero=Vector2(95,270)
	a.locked.p=Vector2(1150,450)
	a.tick(0.02,Vector2.ZERO)
	check(a.holding==-1,"drain range")
	a.belt=a.DEFAULT_BAR.duplicate()
	a.marks.fill(0)
	a.store_book()
	print("INTERACTION_TEST ",errors)
	quit(0 if errors.is_empty() else 1)
