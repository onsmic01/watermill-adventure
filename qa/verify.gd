extends SceneTree
func _initialize():call_deferred("run")
func run():
 var f=load("res://field.tscn").instantiate()
 root.add_child(f)
 current_scene=f
 f.set_process(false)
 var l=f.lab
 f._process(.016)
 print("TEST scene ",f.p," shops ",f.street.shops.size()," hall ",f.hall.name," lab ",l.brush.choices.size())
 var z=f.zoom
 for k in 2:
  if f.hero.index!=k:l.swap()
  assert(f.hero.model.is_visible_in_tree())
  print("TEST hero ",k," scale ",f.hero.model.scale," ",f.hero.player.current_animation)
  for id in ["Run","StandJump","Roll","Wand","GreatSlash"]:
   assert(f.hero.player.has_animation(id),id)
  l.equip(3)
  l.attack_selected(false,Vector2.RIGHT)
  for j in 110:f._process(.02)
  l.equip(0)
  var pt=f.p
  for j in 12:f.p=f.travel(f.p,Vector2.DOWN,.016,true)
  print("TEST run ",f.p.distance_to(pt))
  assert(f.p.distance_to(pt)>.1)
  l.flip()
  l.brush.play_spell(1)
  for j in 16:l.tick(.05)
  print("TEST magic ",l.brush.active," ",l.moves[l.selected].id)
  assert(l.brush.active)
  l.flip()
  assert(f.zoom==z)
  l.equip(0)
 for shop in f.street.shops:
  var r=shop.room
  f.relocate(r.world(0.,r.run+.23))
  for j in 120:
   f.p=f.travel(f.p,-r.axes.y,.016,false)
   if r.inside:break
  print("TEST door ",shop.name," ",r.inside," ",r.local_point(f.p))
  assert(r.inside)
  if r.inside:
   for j in 8:f._process(.04)
   for j in 120:
    f.p=f.travel(f.p,r.axes.y,.016,false)
    if not r.inside:break
   assert(not r.inside)
  print('TEST exited ',shop.name)
 assert(f.zoom==z)
 f.relocate(f.Guild.world(Vector2(0,8.1)))
 f._process(.02)
 print("TEST guild ",f.p," ",f.hero.position," ",f.hall.ink.get_shader_parameter("exterior")!=null)
 print("PASS")
 quit()
