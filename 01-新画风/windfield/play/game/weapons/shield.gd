extends Node3D

func build(kit):
	name="Shield"
	scale=Vector3.ONE*.86
	var u:=Vector3.UP
	var x:=Vector3.RIGHT
	var z:=Vector3.BACK
	# Layered buckler with a domed boss.
	kit.rod(self,-z*.025,z*.022,.345,kit.WOOD,.35)
	for k in [-1.,1.]:
		kit.rod(self,x*.11*k-u*.215-z*.029,x*.11*k+u*.215-z*.029,.014,kit.DARK)
		for y in [-.18,.18]:kit.gem(self,x*.11*k+u*y-z*.033,Vector3.ONE*.03,kit.GOLD)
	for k in 3:kit.straps.append(kit.rod(self,Vector3.ZERO,u,.019,kit.WOOD if k==1 else kit.DARK))
	kit.rod(self,z*.02,z*.052,.361,kit.GOLD,.348)
	kit.rod(self,z*.052,z*.08,.317,kit.BLUE,.28)
	kit.rod(self,z*.079,z*.09,.22,kit.GOLD,.213)
	kit.rod(self,z*.09,z*.101,.194,kit.DARK,.185)
	for i in 8:
		var v:=x*cos(i*PI/4.)+u*sin(i*PI/4.)
		kit.gem(self,v*.33+z*.054,Vector3.ONE*.03,kit.PALE)
		if i%2==0: kit.rod(self,z*.113,z*.105+v*.272,.061,kit.PALE,.002)
	kit.gem(self,z*.1,Vector3(.23,.23,.14),kit.GOLD)
	kit.gem(self,z*.134,Vector3(.16,.16,.12),kit.SEA)
