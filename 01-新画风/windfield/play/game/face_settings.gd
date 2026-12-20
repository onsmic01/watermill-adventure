extends RefCounted

const FILE="user://luna_faces.cfg"
const GROUPS=["脸型","眼型","眉眼","鼻子","嘴唇与下巴","肤色与妆容"]
const LABELS=[
	["脸部宽度","脸部长度","额头宽度","额头饱满","颧骨宽度","脸颊饱满","下颌宽度","下巴长度"],
	["眼睛宽度","眼睛高度","双眼间距","眼睛位置","眼尾倾角","外眼角高度","内眼角高度","眼窝前后"],
	["眉毛高度","眉间距离","眉尾倾角","眉峰弧度","眉毛长度","眉毛粗细","虹膜大小","瞳孔大小"],
	["鼻梁宽度","鼻梁高度","鼻尖宽度","鼻尖前后","鼻尖上翘","鼻翼宽度","鼻子位置","山根高度"],
	["嘴巴宽度","嘴巴位置","嘴角上扬","嘴唇厚度","嘴唇前后","下巴宽度","下巴前后","唇色浓度"],
	["肤色明度","冷暖色调","腮红浓度","肤色饱和","眉色深浅","瞳色变化","眼神高光","眼线深浅"]
]
var path:=FILE
var current:=PackedInt32Array()
var slot:=1
var cfg:=ConfigFile.new()
var material:ShaderMaterial

func _init(file:=FILE):
	path=file
	current.resize(48)
	if cfg.load(path)==OK:
		slot=clampi(int(cfg.get_value("active","slot",1)),1,3)
		var data=read_slot(slot)
		if data.size()==48:current=data

func read_slot(id:int)->PackedInt32Array:
	var data=cfg.get_value("faces",str(id),PackedInt32Array())
	if not data is PackedInt32Array or data.size()!=48:return PackedInt32Array()
	for i in data.size():data[i]=clampi(data[i],-100,100)
	return data.duplicate()

func save_slot(id:int)->bool:
	var next:=ConfigFile.new()
	for n in range(1,4):
		var data=read_slot(n)
		if data.size()==48:next.set_value("faces",str(n),data)
	next.set_value("faces",str(id),current.duplicate())
	next.set_value("active","slot",id)
	if next.save(path)!=OK:return false
	cfg=next
	slot=id
	return true

func apply(original:=false):
	if not material:return
	for n in 12:
		var i:=n*4
		var v:=Vector4(current[i],current[i+1],current[i+2],current[i+3])*.01
		material.set_shader_parameter("sculpt"+str(n),Vector4.ZERO if original else v)
