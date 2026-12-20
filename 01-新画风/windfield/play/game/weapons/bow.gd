extends Node3D

func build(kit):
	name="Bow"
	var u:=Vector3.UP
	var z:=Vector3.BACK
	kit.rod(self,-u*.13,u*.13,.023,kit.DARK)
	for k in [-1.,1.]:
		kit.rod(self,u*k*.088,u*k*.12,.025,kit.GOLD,.033)
		kit.rod(self,u*k*.14,u*k*.29+z*.078,.026,kit.BLUE,.002)
		kit.gem(self,u*k*.18+z*.052,Vector3(.049,.071,.039),kit.SEA)
		var prev:Vector3=u*k*.11
		for i in range(1,13):
			var t:=i/12.
			var next:Vector3=u*k*(.11+.65*t)-z*(.235*t*t-.046*sin(PI*2.*t))
			kit.rod(self,prev,next,.027-.014*t,kit.GOLD if i in [1,2,9,12] else kit.WOOD,.026-.014*t)
			prev=next
		kit.strings.append(kit.rod(self,Vector3.ZERO,u,.0045,kit.PALE))
