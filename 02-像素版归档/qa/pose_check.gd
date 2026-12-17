extends SceneTree
const Art=preload("res://logic/equipped_art.gd")
var DIR:String="res://../qa/v"+str(ProjectSettings.get_setting("application/config/version"))+"/"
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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var args:=OS.get_cmdline_user_args()
	var label:=args[0] if args.size()>0 else "poses"
	if "--preview" in args: preview()
	var panel=Image.create(8*78,6*76,false,Image.FORMAT_RGBA8)
	panel.fill(Color("679169"))
	for row in 6:
		for i in 8:
			a.model=int(row/3.)
			a.west=false
			a.sheathed=i<3
			a.paint(row%3,0.,[0.,0.,2.4,0.,0.,0.,0.,0.][i],1. if i in [1,2] else 0.,1. if i==2 else 0.,["","","","slash","slash","return","cast","cast"][i],[0.,0.,0.,.19,.39,.48,.16,.47][i],0)
			panel.blend_rect(a.img,Rect2i(50,44,78,76),Vector2i(i*78,row*76))
	panel.resize(1248,912,Image.INTERPOLATE_NEAREST)
	panel.save_png(DIR+label+"-poses.png")
	a.sheathed=false
	var grid:=Image.create(8*112,7*112,false,Image.FORMAT_RGBA8)
	grid.fill(Color("639579"))
	for row in 7:
		var action:String=["run","run","run","slash","return","finish","slash"][row]
		for col in 8:
			pose(1 if row in [2,4,6] else 0,[2,0,3,2,1,0,4][row],action,col/8. if row<3 else col/7.,1. if row<3 else 0.)
			draw_cell(grid,col,row)
	grid.resize(grid.get_width()*3/2,grid.get_height()*3/2,Image.INTERPOLATE_NEAREST)
	grid.save_png(DIR+label+".png")
	quit(1 if verify()+verify_width()+verify_stride()+verify_joints()+verify_swings()>0 else 0)

# Sweep a single straight arm through a full circle, measuring the silhouette
# outside the elbow and hand along the bone normal.
func verify_width()->int:
	var failed:=0
	var widest:=0.
	for body in 2:
		a.model=body
		for j in 72:
			var axis:=Vector2.from_angle(j*TAU/72.)
			var bone=a.rig.sword_arm
			bone.reach(Vector2.ZERO,axis*12.,1.)
			a.img.fill(Color.TRANSPARENT)
			a.limb(bone,false)
			var ext:=a.img.get_used_rect()
			for y in range(ext.position.y,ext.end.y):
				for x in range(ext.position.x,ext.end.x):
					var v:=Vector2(Vector2i(x,y)-a.origin)
					if v.dot(axis)<6.3 or v.dot(axis)>8.5 or a.img.get_pixel(x,y).a==0.: continue
					var offset:=absf(v.dot(axis.orthogonal()))
					widest=maxf(offset,widest)
					if offset>2.45: failed+=1
	print("FOREARM_TEST angles=144 max_half_width=",widest," outliers=",failed)
	return failed

func preview():
	var file:=FileAccess.open(DIR+"motion.bin",FileAccess.WRITE)
	for frame in 180:
		var panel:=Image.create(320,158,false,Image.FORMAT_RGBA8)
		panel.fill(Color("668861"))
		var t:=frame/30.
		var action:=""
		var u:=0.
		var motion:=smoothstep(.24,.42,t)*(1.-smoothstep(2.78,2.96,t))
		var speed:=smoothstep(1.44,1.62,t)
		var cycle:=TAU*(154./78.*t+(260./102.-154./78.)*maxf(t-1.53,0.))
		for move in [["slash",3.1,.42],["return",3.55,.42],["finish",4.,.57],["cast",4.92,.86]]:
			if t>=move[1] and t<move[1]+move[2]:
				action=move[0]
				u=(t-move[1])/move[2]
		for row in 2:
			for col in 4:
				a.model=row
				a.sheathed=false
				a.paint([0,1,2,3][col],t,cycle,motion,speed,action,u,0)
				var at:=Vector2i(col*80,row*79)
				if (row+col)%2: panel.fill_rect(Rect2i(at,Vector2i(80,79)),Color("72996b"))
				panel.blend_rect(a.img,Rect2i(46,42,80,79),at)
		panel.resize(960,474,Image.INTERPOLATE_NEAREST)
		var bytes:=panel.save_png_to_buffer()
		file.store_32(bytes.size())
		file.store_buffer(bytes)
	file.close()

func verify():
	var mask:=BitMap.new()
	var tested:=0
	var measured:=0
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
						var bones:=[rig.free_arm,rig.legs[0],rig.legs[1]]
						if action not in ["slash","return","finish"]: bones.append(rig.sword_arm)
						for bone in bones:
							measured+=2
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
	print("BONE_TEST samples=",measured," max_error_px=",worst," planted_frames=",planted," max_foot_drift_px=",drift)
	return failed+int(worst>.0001 or drift>.0001 or planted!=1152)

func verify_stride()->int:
	var failed:=0
	var worst:=0.
	var lowest:=0.
	for speed in [0.,.25,.5,.75,1.]:
		var mid:=a.rig.contact_time(speed)*.5
		var stride:=a.rig.stride_length(speed)
		for i in 101:
			var phase:=i/100.
			var eased:=a.rig.Timing.ease_at(phase,.40,.59)
			if not is_finite(eased) or eased<0. or eased>1.:
				failed+=1
			a.paint(2,0.,phase*TAU,1.,speed,"",0.,0)
			lowest=maxf(lowest,a.neck.y)
			if absf(phase-mid)<.04:
				var travel:float=(phase-mid)*stride
				worst=maxf(worst,absf(travel+(a.rig.legs[0].tip.x+2.4)*1.25))
	print("STRIDE_TEST mid_contact_slip_px=",worst," max_body_drop_px=",lowest," curve_errors=",failed)
	return failed+int(worst>.5 or lowest>4.)

# Trace only the interior. A ring of dark outline pixels counts as a cut
# even when the alpha silhouette is one piece or the torso hides the gap.
func connected(root:Vector2,tip:Vector2,edge:Color)->bool:
	var start:=a.origin+Vector2i(root.round())
	var end:=a.origin+Vector2i(tip.round())
	var todo:Array[Vector2i]=[start]
	var seen:={start:true}
	while not todo.is_empty():
		var p:Vector2i=todo.pop_back()
		var color:=a.img.get_pixelv(p)
		if color.a<.99 or color.to_rgba32() in [edge.to_rgba32(),a.ink.y.to_rgba32()]: continue
		if p==end: return true
		for offset in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
			var q:Vector2i=p+offset
			if not seen.has(q):
				seen[q]=true
				todo.append(q)
	return false

func verify_joints()->int:
	var failed:=0
	var count:=0
	for model in 2:
		a.model=model
		for d in 5:
			for action in ["","run","slash","return","finish","cast","dash"]:
				for frame in 24:
					var t:=frame/24.
					a.boots=frame%2==1
					a.paint(d,t,t*TAU,1.,0. if action=="" else 1.,"" if action=="run" else action,t,0)
					for i in 2:
						var arm=a.rig.sword_arm if i==0 else a.rig.free_arm
						a.img.fill(Color.TRANSPARENT)
						if i==1 or action not in ["slash","return","finish"]:
							a.limb(arm,i==1)
							if not connected(arm.root,arm.tip,a.ink.edge): failed+=1
							count+=1
						a.img.fill(Color.TRANSPARENT)
						var leg=a.rig.legs[i]
						a.stride_leg(i,sin(d*PI/4.),cos(d*PI/4.))
						if not connected(leg.root,(leg.tip+Vector2(0,a.Rig.BOOT)).round()-Vector2(0,3),a.ink.seam): failed+=1
						count+=1
	print("JOINT_TEST paths=",count," interrupted=",failed)
	return failed

func verify_swings()->int:
	var failed:=0
	var checked:=0
	a.body_only=false
	a.cloth_color=0
	var mask:=BitMap.new()
	for d in 5:
		for action in ["slash","return","finish"]:
			for frame in 12:
				a.img.fill(Color.TRANSPARENT)
				a.draw_swing(Vector2.ZERO,d,action,frame)
				# Exclude translucent trails and verify the whole opaque sprite.
				mask.create_from_image_alpha(a.img,.98)
				if mask.opaque_to_polygons(a.img.get_used_rect(),.1).size()!=1:
					failed+=1
					if failed<6: print("SPLIT ",d,action,frame)
				var grip:=Vector2.ZERO
				for y in range(-13,14):
					for x in range(-13,14):
						var p:=Vector2i(x,y)
						var color:=a.img.get_pixelv(a.origin+p)
						if color.to_html(false) in ["ffdbc3","e6a38d"] and p.length()>grip.length():
							grip=Vector2(p)
				if grip.length()<9. or grip.length()>12.5 or not connected(Vector2.ZERO,grip,a.ink.edge):
					failed+=1
				checked+=1
	if a.swing_frame(.379)!=4 or a.swing_frame(.38)!=5: failed+=1
	print("SWING_TEST frames=",checked," failures=",failed)
	return failed
