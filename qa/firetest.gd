extends SceneTree
func _initialize():call_deferred("run")
func run():
 var f=load("res://field.tscn").instantiate()
 root.add_child(f)
 current_scene=f
 f.set_process(false)
 var l=f.lab
 f._process(.016)
 var c=l.combat
 var orb=c.fireball
 var z=f.zoom
 for k in 2:
  if f.hero.index!=k:l.swap()
  l.equip(2)
  c.toggle_target(f.hero,4.)
  l.bow_cursor=f.camera.unproject_position(c.dummy.global_position)
  l.attack_selected(false,Vector2(f.hero.global_basis.z.x,f.hero.global_basis.z.z))
  var seen=false
  for j in 160:
   f._process(.02)
   if orb.visible and not seen:
    seen=true
    print("TEST launched ",k," ",orb.source," ",orb.goal," dummy ",c.dummy.global_position)
  print("TEST hit ",c.hits," ",seen," ",orb.visible)
  assert(seen and c.hits==1 and not orb.visible)
  c.toggle_target(f.hero,4.)
  l.flip()
  l.brush.play_spell(1)
  for j in 16:l.tick(.05)
  print("TEST lab ",orb.visible," ",orb.burst)
  assert(l.brush.active and orb.visible)
  for j in 50:l.tick(.05)
  assert(not orb.visible)
  l.brush.play_spell(0)
  for j in 16:l.tick(.05)
  assert(l.brush.volume.visible)
  l.flip()
  assert(f.zoom==z)
 var p=f.hero.global_position
 orb.launch(p+Vector3.UP*2.,p,1.5,false)
 for j in 20:c.step(.02)
 print("TEST mark ",orb.remaining)
 assert(orb.remaining>0.)
 for j in 100:c.step(.1)
 assert(orb.remaining==0.)
 print("PASS")
 quit()
