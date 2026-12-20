extends Node3D

func build(kit):
	name="Wand"
	var u:=Vector3.UP
	var x:=Vector3.RIGHT
	kit.rod(self,-u*.17,u*.54,.024,kit.WOOD,.016)
	kit.rod(self,-u*.19,-u*.14,.026,kit.GOLD,.041)
	for i in 5:
		kit.rod(self,u*(.11+i*.043),u*(.121+i*.043),.024,kit.BLUE)
	kit.gem(self,-u*.196,Vector3(.043,.07,.043),kit.SEA)
	kit.rod(self,u*.4,u*.55,.022,kit.GOLD,.046)
	for k in [-1.,1.]:
		kit.rod(self,u*.51,u*.64+x*.093*k,.028,kit.GOLD,.018)
		kit.rod(self,u*.64+x*.093*k,u*.755+x*.057*k,.018,kit.PALE,.001)
		kit.rod(self,u*.54+x*.033*k,u*.65+x*.144*k,.019,kit.BLUE,.001)
	kit.gem(self,u*.645,Vector3(.107,.17,.107),kit.SEA)
