extends RefCounted

const FILE="user://body_motion_v1.cfg"
# Snapshot of Rowan's hand-tuned proportions, narrowed at chest, waist and pelvis.
const SLIM=[5,3,-3,-2,-5,-4,-8,-1,0,-2,-9,-10,-6,0,-7,-1]
const LABELS=["头部大小","颈部长度","肩宽","胸腔厚度","腰围","胸宽","胯宽","躯干长度","上臂粗细","前臂粗细","手掌大小","腿长","大腿粗细","小腿粗细","鞋靴大小","手臂长度"]
const PRESETS=[
	[10,-15,8,12,0,0,0,0,12,15,8,-5,10,0,12,0],
	[8,-12,3,6,0,0,0,0,6,8,5,-4,6,0,8,0]]
const BONES=["根节点","骨盆","脊柱","胸部","颈部","头部","左锁骨","左上臂","左前臂","左手","右锁骨","右上臂","右前臂","右手","左大腿","左小腿","左脚","左脚趾","右大腿","右小腿","右脚","右脚趾"]
const ZERO=[0,0,0,0,0,0]
var luna_shape:=0
var modes=[0,0]
var custom=[]
var history=[[],[]]
var future=[[],[]]
var hero
var skin:Skin
var source:Skin
var dirty:=true
var read_error:=false
var path:String

func _init(actor,config_path:=FILE):
	hero=actor
	path=config_path
	var cfg=ConfigFile.new()
	if FileAccess.file_exists(path):read_error=cfg.load(path)!=OK
	var shape_id=cfg.get_value("active","luna_shape",0)
	if shape_id is int and shape_id in [0,1,2]:luna_shape=shape_id
	for i in 2:
		var key="white_dress" if i==1 else str(i)
		var data=cfg.get_value("custom",key,blank())
		if not valid(data):
			read_error=true
			data=blank()
		custom.append(data)
		var mode=cfg.get_value("active",key,0)
		if mode in [0,1,2,3] and not read_error:modes[i]=mode

func valid(data):
	if not data is Dictionary or not data.get("shape") is Array or data.shape.size()!=16 or not data.get("clips") is Dictionary:return false
	for name in ["size_delta","neck_width","seat_depth"]:
		var value=data.get(name,0)
		if not value is int or abs(value)>30:return false
	for v in data.shape:
		if not v is int or abs(v)>30:return false
	var pivots=data.get("pivots",{})
	if not pivots is Dictionary:return false
	for b in pivots:
		if not b is int or b<1 or b>=22 or not pivots[b] is Vector3 or not pivots[b].is_finite():return false
	for clip in data.clips.values():
		if not clip is Dictionary:return false
		for bone in clip:
			if not bone is int or bone<0 or bone>=22 or not clip[bone] is Dictionary:return false
			for key in clip[bone]:
				if not key is int or key< -1 or key>10000:return false
				var values=clip[bone][key]
				if not values is Array or values.size()!=6:return false
				for n in values:
					if not n is int or abs(n)>180:return false
	return true

func blank():
	var s=[]
	s.resize(16)
	s.fill(0)
	return {"shape":s,"clips":{}}

func current():
	var i=hero.index
	if modes[i]==2:return custom[i]
	if modes[i]==3:
		return {"shape":SLIM,"clips":{},"size_delta":0,"neck_width":-7,"seat_depth":-5}
	return {"shape":PRESETS[i],"clips":{}} if modes[i]==1 else blank()

func save_current():
	var cfg=ConfigFile.new()
	if read_error or (FileAccess.file_exists(path) and cfg.load(path)!=OK):return false
	var i=hero.index
	var key="white_dress" if i==1 else str(i)
	cfg.set_value("custom",key,custom[i])
	cfg.set_value("active",key,modes[i])
	if i==1:cfg.set_value("active","luna_shape",luna_shape)
	return cfg.save(path)==OK

func checkpoint():
	var i=hero.index
	history[i].append([modes[i],custom[i].duplicate(true)])
	if history[i].size()>60:history[i].pop_front()
	future[i].clear()
	if modes[i]!=2:custom[i]=current().duplicate(true)
	modes[i]=2

func undo(redo:bool):
	var i=hero.index
	var src=future[i] if redo else history[i]
	var dst=history[i] if redo else future[i]
	if src.is_empty():return
	dst.append([modes[i],custom[i]])
	var old=src.pop_back()
	modes[i]=old[0]
	custom[i]=old[1]
	dirty=true

func track(clip,bone):
	if modes[hero.index]!=2:return {}
	return custom[hero.index].clips.get(clip,{}).get(bone,{})

# -1 is the whole clip. Nonnegative keys are fractions of its duration.
func sample(keys,at):
	if keys.has(at):return keys[at]
	var lo=0
	var hi=10000
	for key in keys:
		if key>=0 and key<at:lo=maxi(lo,key)
		if key>at:hi=mini(hi,key)
	var a=keys.get(lo,ZERO)
	var b=keys.get(hi,ZERO)
	var out=[]
	for j in 6:out.append(lerpf(a[j],b[j],smoothstep(lo,hi,at)))
	return out

func reset_skin():
	calibration.clear()
	source=hero.hands.skin
	skin=null
	sync_size()
	dirty=true

func sync_size():
	if hero.index==1:
		hero.model.scale=Vector3.ONE*hero.CHARACTER_SCALE
		return
	var factor=1.+.01*current().get("size_delta",0)
	hero.model.scale=Vector3.ONE*hero.CHARACTER_SCALE*factor

# Widen each bone in bind space without cascading width to its children.
func fit_skin(shape):
	sync_size()
	var rig=hero.rig
	var neck=current().get("neck_width",0)
	var seat=current().get("seat_depth",0)
	var changed=shape!=blank().shape or neck!=0 or seat!=0
	if changed:
		if not skin:skin=source.duplicate()
		for b in source.get_bind_count():
			var p:Transform3D=source.get_bind_pose(b)
			var center=p.affine_inverse().origin
			var basis=Basis.IDENTITY
			var girth=0
			var length_change=0
			match b:
				1:basis=Basis.from_scale(Vector3(1.+.01*shape[6],1.,1.+.005*shape[6]+.01*seat))
				2:basis=Basis.from_scale(Vector3(1.+.01*shape[4],1.+.01*shape[7],1.+.01*shape[4]))
				3:basis=Basis.from_scale(Vector3(1.+.01*shape[5],1.+.01*shape[7],1.+.01*shape[3]))
				4:girth=neck;length_change=shape[1]
				6,10:length_change=shape[2]
				7,11:girth=shape[8];length_change=shape[15]
				8,12:girth=shape[9];length_change=shape[15]
				14,18:girth=shape[12];length_change=shape[11]
				15,19:girth=shape[13];length_change=shape[11]
			if girth or length_change:
				var axis:Vector3=(rig.get_bone_global_rest(b+1).origin-center).normalized()
				var radial=Basis.IDENTITY*(1.+.01*girth)
				var adjust=axis*(.01*(length_change-girth))
				basis=Basis(radial.x+adjust*axis.x,radial.y+adjust*axis.y,radial.z+adjust*axis.z)
			skin.set_bind_pose(b,p*Transform3D(basis,center-basis*center))
	for part in hero.model.find_children("*","MeshInstance3D",true,false):
		if part.skin==source or (skin and part.skin==skin):
			part.skin=skin if changed else source
	dirty=false

func apply(clip,phase):
	apply_shape(clip,phase)
	if hero.index==0 and hero.fixed_costume and hero.player.current_animation in hero.RUN_IDS:
		hero.black_robe.fit_run_boots(hero)
	if clip in hero.RUN_IDS:
		var gait:String=hero.player.current_animation
		if gait=="GreatRun":
			# Preserve the previous greatsword correction, then reduce remaining pitch.
			hero.ease_weapon_run_torso(.8*.8)
		elif gait=="ShieldRun" or (gait=="Run" and hero.run_slot in [1,3]):
			hero.ease_weapon_run_torso(.8)
		hero.steady_run_waist()

func apply_shape(clip,phase):
	var i=hero.index
	if i==1:
		hero.white_character.fit_proportions(hero)
		if modes[i]==2:apply_offsets(clip,phase,custom[i])
		return
	hero.footing.tuning_start=hero.footing.saved.size()
	if hero.fixed_costume:
		hero.black_robe.gait(hero,clip,phase)
		hero.black_robe.fit_proportions(hero)
	if dirty:fit_skin(current().shape)
	if modes[i]==0:return
	var data=current()
	var s=data.shape
	var r=hero.rig
	var foot=hero.footing
	var legs=s[11]!=0 or s[14]!=0
	var gap=foot.sole_gap() if legs else 0.
	for pair in [[5,1],[3,7],[4,7],[6,7],[10,7],[7,2],[11,2],[8,15],[9,15],[12,15],[13,15],[15,11],[16,11],[19,11],[20,11]]:
		var b=pair[0]
		var amount=s[pair[1]]
		if amount==0:continue
		foot.remember(b)
		r.set_bone_pose_position(b,r.get_bone_pose_position(b)*(1.+amount*.01))
	for pair in [[5,0],[9,10],[13,10],[16,14],[20,14]]:
		var b=pair[0]
		var amount=s[pair[1]]
		if amount==0:continue
		foot.saved_scales.append([b,r.get_bone_pose_scale(b)])
		r.set_bone_pose_scale(b,r.get_bone_pose_scale(b)*(1.+amount*.01))
	if legs:foot.set_jump_gap(gap)
	apply_offsets(clip,phase,data)

func apply_offsets(clip,phase,data):
	var r=hero.rig
	var foot=hero.footing
	var tracks=data.clips.get(String(clip),{})
	for b in tracks:
		var keys=tracks[b]
		var all=keys.get(-1,ZERO)
		var frame=sample(keys,roundi(clampf(phase,0.,1.)*10000.))
		var rot=Vector3.ZERO
		var shift=Vector3.ZERO
		for j in 3:
			rot[j]=deg_to_rad(all[j]+frame[j])
			shift[j]=.001*(all[j+3]+frame[j+3])
		foot.remember(b)
		r.set_bone_pose_rotation(b,(r.get_bone_pose_rotation(b)*Quaternion.from_euler(rot)).normalized())
		r.set_bone_pose_position(b,r.get_bone_pose_position(b)+shift)




# Laboratory calibration. Translate each bone in its own coordinate system
# and subtract its parent's offset, so untouched joints stay in place.
# The inverse translation on each skin bind keeps G * bind unchanged.
var calibration:Dictionary={}
func calibrate():
	if hero.index!=1:return
	var shifts:Dictionary=custom[1].get("pivots",{}) if modes[1]==2 else {}
	if shifts!=calibration:
		calibration=shifts.duplicate()
		if not skin:skin=source.duplicate()
		for slot in source.get_bind_count():
			var name=source.get_bind_name(slot)
			var b=hero.rig.find_bone(name) if name!=&"" else source.get_bind_bone(slot)
			var bind=source.get_bind_pose(slot)
			bind.origin-=shifts.get(b,Vector3.ZERO)
			skin.set_bind_pose(slot,bind)
		hero.hands.skin=source if shifts.is_empty() else skin
	if shifts.is_empty():return
	var rig:Skeleton3D=hero.rig
	for b in range(1,rig.get_bone_count()):
		var parent=rig.get_bone_parent(b)
		if not shifts.has(b) and not shifts.has(parent):continue
		var local=rig.get_bone_pose(b)
		hero.footing.remember(b)
		rig.set_bone_pose_position(b,local.origin+local.basis*shifts.get(b,Vector3.ZERO)-shifts.get(parent,Vector3.ZERO))

func original_pose(b:int)->Transform3D:
	var t:Transform3D=hero.rig.get_bone_global_pose(b)
	t.origin-=t.basis*calibration.get(b,Vector3.ZERO)
	return t

func leave_calibration():
	if calibration.is_empty():return
	hero.footing.restore_tuning()
	hero.hands.skin=source
	calibration.clear()
