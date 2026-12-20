extends "res://base_wear.gd"

# Keep the base rig's continuous inseam and wrist weights. UV2.y identifies
# the pattern piece, UV2.x stays zero so wind only moves the outer cape.
var suit:int
var pieces:=PackedVector2Array()
var section:=0

func make(skeleton:Skeleton3D,is_luna:bool,id:int)->ArrayMesh:
	rig=skeleton
	luna=is_luna
	suit=id
	var arrays=cloth().surface_get_arrays(0)
	arrays[Mesh.ARRAY_TEX_UV2]=pieces
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func tube(rows:Array,side:=1.):
	var part:=0 if section==0 else (1 if section%2 else 2)
	section+=1
	if part==0:
		# Raised scarf, folded standing collar, or crossed jacket.
		if suit==1:
			rows[2][1]*=1.52
			rows[2][2]*=1.52
			rows[3][1]*=1.74
			rows[3][2]*=1.69
			rows[4][1]*=1.50
			rows[4][2]*=1.52
			rows[2][0]+=19.
			rows[3][0]+=13.
		for i in range(6,rows.size()):
			var scale:=1.0
			if i>=12 and i<=14:scale=1.08
			if i>=15:scale=1.07 if suit!=2 else .98
			rows[i][1]*=scale
			rows[i][2]*=scale
	elif part==1:
		# Gathered linen, fitted under-armour and bell sleeves.
		var profile:Array=[
			[1,1,1.04,1.12,1.24,1.34,1.39,1.22,1.13,1.06,1.12,1.09,1.,1.09,1.06,1.,1.],
			[1,1,1,1,1,1,1,1,1,1,.94,.94,.94,1,1,1,1],
			[1,1,1.04,1.13,1.15,1.21,1.32,1.42,1.46,1.52,1.60,1.88,1.,1.,1.,1.,1.]
		][suit-1]
		for i in rows.size():
			rows[i][1]*=profile[i]
			rows[i][2]*=profile[i]
	elif suit==3:
		# Keep the martial trousers fuller at the thigh and taper into the boot wrap.
		for i in range(4,rows.size()):
			var fullness:=1.+.12*smoothstep(.35,.65,rows[i][0]*.001)
			rows[i][1]*=fullness
			rows[i][2]*=fullness
	var start:=vertices.size()
	super.tube(rows,side)
	for k in range(start,vertices.size()):
		var row:=floori(float(k-start)/N)
		pieces.append(Vector2(0.,part))
		if part==0:
			pieces[k].y=.25*sin(TAU*((k-start)%N)/N)
			uv[k].x=vertices[k].x/(1. if luna else 1.31)
			if suit==1 and row in [3,4,5,6,7]:
				var front:=maxf(0.,sin(TAU*((k-start)%N)/N))
				vertices[k].y-=front*front*[.012,.016,.024,.032,.030][row-3]
				vertices[k].z+=front*.023
				uv[k].y=vertices[k].y/(1. if luna else 1.079)
		elif part==1:
			uv[k].x=rows[row][8]*.1
