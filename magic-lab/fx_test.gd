extends SceneTree
var errors=0
func _initialize():call_deferred("run")
func verify(ok):
	if !ok:errors+=1
func run():
	var a=load("res://main.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	for count in [1,3,4,5,7]:
		a.reset()
		a.enemies.resize(count)
		for e in a.enemies:
			e.p=Vector2(350+e.id*120,410)
			a.status(e,"潮湿",4)
		a.aim=a.enemies[0].p
		a.cast(10)
		var times=[]
		var prev=0
		for i in 72:
			a.advance(1.0/72)
			var n=0
			for e in a.enemies:
				if e.hp<400:n+=1
			if n!=prev:
				verify(n==prev+1)
				times.append(i+1)
				prev=n
		verify(prev==mini(count,5) and times[0]==24 and times[-1]==24+4*(prev-1))
		print("CHAIN ",count," hit ticks ",times)
	a.reset()
	a.cast(9)
	a.advance(0.2)
	a.stop()
	verify(a.effects.any(func(o):return o.k=="tail"))
	for i in 30:a.advance(1.0/72)
	verify(!a.effects.any(func(o):return o.k=="tail"))
	a.reset()
	a.cast(10)
	for i in 22:a.advance(1.0/72)
	verify(a.effects[0].power==0 and !a.effects[0].struck)
	for i in 2:a.advance(1.0/72)
	verify(a.effects.all(func(o):return o.k!="arc" or o.power>0))
	verify(a.effects.any(func(o):return o.k=="arc" and o.power==1))
	a.reset()
	a.cast(9)
	for i in 40:a.advance(1.0/72)
	a.stop()
	verify(a.effects.any(func(o):return o.k=="smoke"))
	for i in 90:a.advance(1.0/72)
	verify(!a.effects.any(func(o):return o.k=="smoke"))
	print("FX_TEST failures=",errors)
	quit(1 if errors else 0)
