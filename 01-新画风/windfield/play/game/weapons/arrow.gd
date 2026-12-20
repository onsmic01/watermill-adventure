extends Node3D

func build(kit):
	name="Arrow"
	var u:=Vector3.UP
	var x:=Vector3.RIGHT
	kit.rod(self,Vector3.ZERO,u*.864,.009,kit.WOOD)
	kit.rod(self,u*.85,u*.955,.032,"d8e4ef",0.)
	for k in [-1.,1.]: kit.rod(self,u*.035+x*.019*k,u*.15,.013,"f4ce79",.004)
