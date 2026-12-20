extends "res://astral_robe.gd"

# Each column is skinned at its waist anchor only. The shader reconstructs
# sixteen links in world units, so tuning the torso cannot scale the hem.
const LINKS=16
func skirt(outer:bool):
	# Unsewn side vents: the front can clear a raised knee without pulling
	# the woven motif on the train forward.
	var slit:=.39 if outer else 0.
	var split:=1.22 if outer else 1.39
	panel(outer,0.,split,TAU-split,80)
	panel(outer,.25,slit,1.95,36)
	panel(outer,.25,TAU-1.95,TAU-slit,36)

	if not outer:
		panel(false,.4375,.67,2.53,44)
		panel(false,.4375,TAU-2.53,TAU-.67,44)

func panel(outer:bool,section:float,lo:float,hi:float,n:int):
	var start:=pos.size()
	var slit:=.39 if outer else 0.
	for j in LINKS+1:
		for i in n+1:
			var a:=lerpf(lo,hi,float(i)/n)
			var u:=(a-slit)/(TAU-2.*slit)
			var r:=(3. if outer else -5.)-(4. if section>.1 else 0.)
			var p:=Vector3((127.+r)*sin(a)*sx,1006.*sy,(100.+r)*cos(a)*sz-8.)
			point(p,u,float(j)/LINKS,1 if outer else 0,a,1,smoothstep(870.,1040.,1006.))
			pattern[-1].x+=section
	stitch(start,n,false)
	for k in range(start,pos.size()):
		var a:=pattern[k].y
		normal[k]=Vector3(sin(a),.22,cos(a)).normalized()

# Take the actual cuff ring before the turned seam. Both ribbons and the
# drops use the same forearm binding, including the fitted wrist offsets.
func bell(side:float):
	var start:=pos.size()
	super.bell(side)
	var bone:=rig.find_bone("Forearm.L" if side>0 else "Forearm.R")
	assert(bone>=0)
	var cuff:=start+15*49
	for layer in 2:
		var first:=pos.size()
		for j in 9:
			var b:=TAU*j/8.
			for i in 49:
				var a:float=TAU*i/48.
				var out:=Vector3(sin(a),0.,cos(a))
				var w:=1.+.27*sin(a*3.)+.14*cos(5.*a)
				var radius:=w*(14. if layer==0 else 5.)
				var lift:=19.+13.*sin(a*2.+side) if layer==0 else 23.-25.*sin(a*2.+side)
				var p:=pos[cuff+i]*1000.+out*(24.+layer*14.+radius*cos(b))+Vector3.UP*(lift+radius*sin(b))
				point(p,i/48.,j/8.,9+layer,a*side,bone,0.)
		stitch(first,48)
	for i in [3,11,19,27,37,42]:
		var first:=pos.size()
		var a:float=TAU*i/48.
		var p:=pos[cuff+i]*1000.+Vector3(47.*sin(a),23.+39.*sin(3.*a),47.*cos(a))
		for j in 5:
			var b:=PI*j/4.
			for k in 7:
				var phi:=TAU*k/6.
				var offset:=Vector3(7.*sin(b)*sin(phi),10.*cos(b),7.*sin(b)*cos(phi))
				point(p+offset,k/6.,j/4.,11,a*side,bone,0.)
		stitch(first,6)
