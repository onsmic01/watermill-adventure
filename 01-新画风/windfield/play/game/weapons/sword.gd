extends Node3D

func build(kit):
	name="Sword"
	var u:=Vector3.UP
	var x:=Vector3.RIGHT
	var z:=Vector3.BACK
	kit.rod(self,-u*.18,u*.12,.022,kit.DARK)
	for i in 5: kit.rod(self,-u*(.17-i*.055),-u*(.158-i*.055),.024,kit.GOLD)
	kit.gem(self,-u*.184,Vector3(.074,.08,.074),kit.GOLD)
	kit.rod(self,u*.112,u*.22,.064,kit.GOLD,.04)
	for k in [-1.,1.]:
		kit.rod(self,u*.12,u*.16+x*k*.16,.033,kit.GOLD,.016)
		kit.gem(self,z*.053*k+u*.14,Vector3(.05,.075,.035),kit.SEA)
	var blade=kit.rod(self,u*.19,u*.91,.054,"c8e6ee",.034)
	blade.scale.z=.37
	kit.rod(self,u*.905,u*1.06,.035,"effbff",.001).scale.z=.37
	for k in [-1.,1.]: kit.rod(self,u*.207+z*k*.02,u*.81+z*k*.014,.011,kit.BLUE,.001)
