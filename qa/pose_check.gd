extends SceneTree
const Art=preload("res://logic/traveler_art.gd")
const DIR="res://../qa/v0.5.2/"
const RECT=Rect2i(28,32,112,112)
var a:=Art.new()

func pose(body:int,d:int,action:String,u:float,move:float):
	a.model=body
	a.west=d>4
	var run:=1. if action=="run" else 0.
	a.paint(mini(d,8-d),.6*u,u*TAU,move,run,action if action!="run" else "",u,0)

func draw_cell(sheet:Image,col:int,row:int):
	var tex:=a.img.get_region(RECT)
	if a.west: tex.flip_x()
	sheet.blend_rect(tex,Rect2i(0,0,112,112),Vector2i(col,row)*112)

func _init():
	var label:=OS.get_cmdline_user_args()[0]
	var grid:=Image.create(8*112,7*112,false,Image.FORMAT_RGBA8)
	grid.fill(Color("639579"))
	for row in 7:
		var action:String=["run","run","run","slash","return","finish","slash"][row]
		for col in 8:
			pose(1 if row in [2,4,6] else 0,[2,0,3,2,1,0,4][row],action,col/8. if row<3 else col/7.,1. if row<3 else 0.)
			draw_cell(grid,col,row)
	grid.resize(grid.get_width()*3/2,grid.get_height()*3/2,Image.INTERPOLATE_NEAREST)
	grid.save_png(DIR+label+".png")
	quit(1 if verify()>0 else 0)
func verify():
	var mask:=BitMap.new()
	var tested:=0
	var worst:=0.
	var drift:=0.
	var planted:=0
	var feet:=[Vector2.ZERO,Vector2.ZERO]
	var failed:=0
	var examples:Dictionary={}
	a.body_only=true
	for body in 2:
		for d in 8:
			for action in ["run","walk","slash","return","finish","cast"]:
				for move in ([1.] if action in ["run","walk"] else [0.,.42,1.]):
					for j in 24:
						var u:=j/24.
						a.model=body
						a.west=d>4
						a.paint(mini(d,8-d),u,u*TAU+.97*move,move,0. if action=="walk" else move,"" if action in ["run","walk"] else action,u,0)
						var rig:=a.rig
						for bone in [rig.sword_arm,rig.free_arm,rig.legs[0],rig.legs[1]]:
							worst=maxf(worst,absf(bone.root.distance_to(bone.joint)-bone.length_a))
							worst=maxf(worst,absf(bone.joint.distance_to(bone.tip)-bone.length_b))
						if move==0. and action in ["slash","return","finish"]:
							planted+=1
							for i in 2:
								if action=="slash" and j==0: feet[i]=rig.legs[i].tip
								drift=maxf(drift,feet[i].distance_to(rig.legs[i].tip))
						mask.create_from_image_alpha(a.img)
						var pieces:=mask.opaque_to_polygons(a.img.get_used_rect(),.1)
						var key:=str(body)+"/"+str(d)
						tested+=1
						if pieces.size()!=1:
							failed+=1
							if failed<=6: print([body,d,action,move,j,a.neck,a.img.get_used_rect()])
							if not examples.has(key):
								var dims:Array=[]
								for part in pieces:
									var r:=Rect2(part[0],Vector2.ZERO)
									for v in part: r=r.expand(v)
									dims.append([r.position+Vector2(a.img.get_used_rect().position-a.origin)-a.neck,r.size])
								examples[key]=[action,j,dims]
	a.body_only=false
	print("BODY_CHECK ",tested," disconnected ",failed)
	for key in examples: print(key,examples[key])
	print("BONE_TEST samples=",tested*8," max_error_px=",worst," planted_frames=",planted," max_foot_drift_px=",drift)
	return failed+int(worst>.0001 or drift>.0001 or planted!=1152)
