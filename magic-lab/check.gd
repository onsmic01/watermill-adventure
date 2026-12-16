extends SceneTree
var a
var failures=0
func _initialize():call_deferred("run")
func check(ok,s):
	if !ok:
		failures+=1
		print("FAIL ",s)
func sim(seconds):
	for j in roundi(seconds*72):a.tick(1.0/72,Vector2.ZERO)
func run():
	a=load("res://main.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	for i in 7:
		a.demo(i)
		sim(4.8)
		print(a.COMBO[i]," ",a.reactions)
		check(a.reactions.has(i),a.COMBO[i])
	for i in 16:
		a.reset()
		if i==9:a.hero.x=332
		a.skill=i
		a.cast(i)
		sim(2.1)
		a.stop()
		sim(2.2)
		var n=0
		for e in a.enemies:
			if e.hp<400:n+=1
		print(a.NAMES[i]," affected ",n)
		check(n>0,a.NAMES[i])
		if i==15:check(a.fired==6,"meteors")
		if i==10:check(n==5,"chain")
		if i==14:check(a.hp>65,"leech")
		if i==8:check(n>=2,"piercing")
	a.reset()
	a.aim=a.hero
	a.poison=3
	a.burn=2
	a.cast(13)
	sim(1)
	check(a.poison==0 and a.burn==0 and a.hp>65,"cleanse")
	a.reset()
	a.aim=a.ally
	a.cast(13)
	sim(1)
	check(a.friend_hp>45,"ally")
	a.reset()
	a.cast(11)
	for i in 4:a.missile(-1,a.aim+Vector2(0,-110),a.aim)
	sim(0.5)
	check(a.wall_at(a.aim)==null,"wall break")
	a.reset()
	a.cast(12)
	a.cast(12)
	check(a.effects.size()==1,"cooldown")
	a.rapid=true
	a.infinite=true
	a.cast(12)
	check(a.effects.size()==2,"multi")
	a.reset()
	a.mode=2
	a.reset()
	sim(6.0)
	check(a.hp<65,"hostile")
	print("TEST_END failures=",failures)
	quit(1 if failures else 0)
