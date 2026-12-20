extends RefCounted

# West bank, middle meadow and upper shelf. XY = centre, ZW = half-extents.
const SITES: Array[Vector4]=[
	Vector4(-28.,15.4,3.2,2.4),
	Vector4(0.,4.,3.8,2.3),
	Vector4(1.,-19.,4.,2.55)
]
const LEVELS=Vector3(.24,4.86,9.84)
const SAVE="user://river-foundations.cfg"
# Retain legacy slot numbers for existing saves. Slot 2 is retired.
const AVAILABLE=0b101
static var enabled:int=0:
	set(value): enabled=value & AVAILABLE

static func restore():
	var file:=ConfigFile.new()
	if file.load(SAVE)==OK:
		enabled=int(file.get_value("preview","mask",0))&7

static func toggle(key:int):
	if key==KEY_2: return
	if key==KEY_B:
		enabled=AVAILABLE if enabled==0 else 0
	else:
		enabled^=1<<(key-KEY_1)
	var file:=ConfigFile.new()
	file.set_value("preview","mask",enabled)
	if file.save(SAVE)!=OK:
		push_warning("Cannot save foundation visibility")

static func grade(p:Vector2,h:float)->float:
	if enabled==0: return h
	for i in SITES.size():
		if enabled&(1<<i):
			var s:=SITES[i]
			var d:=maxf(absf(p.x-s.x)-s.z,absf(p.y-s.y)-s.w)
			if d<1.05: return lerpf(LEVELS[i],h,smoothstep(0.,1.05,d))
	return h

static func sync(materials:Array):
	for mat in materials:
		mat.set_shader_parameter("sites",SITES)
		mat.set_shader_parameter("levels",LEVELS)
		mat.set_shader_parameter("active_sites",enabled)

