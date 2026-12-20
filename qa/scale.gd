extends SceneTree
func _initialize():
 var actor=preload("res://figure.gd")
 var field=preload("res://field.gd")
 assert(is_equal_approx(actor.CHARACTER_SCALE,1.98))
 assert(is_equal_approx(field.RUN_SPEED,7.3*field.RUN_RATE*1.2))
 assert(is_equal_approx(field.WALK_SPEED,4.65*field.WALK_RATE*1.2))
 print("PASS scale ", actor.CHARACTER_SCALE," walk ",field.WALK_SPEED," run ",field.RUN_SPEED)
 quit()
