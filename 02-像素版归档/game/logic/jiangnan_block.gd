extends Resource
# 每块以左上角为 (0,0)，所有坐标均为块内像素。
@export var title:String
@export var texture:Texture2D
@export var buildings:Array[Rect2]=[]
@export var lamps:PackedVector2Array
@export var windows:PackedVector2Array
@export var trees:PackedVector2Array
@export var eaves:PackedVector2Array
@export var pond:PackedVector2Array
@export var walkways:Array[Rect2]=[]
@export var bridge:=Vector2.ZERO
@export var deck:=Rect2()
@export var foreground:PackedVector2Array

func allows(p:Vector2)->bool:
	for rect in buildings:
		if rect.has_point(p): return false
	if not pond.is_empty() and Geometry2D.is_point_in_polygon(p,pond):
		for rect in walkways:
			if rect.has_point(p): return true
		return false
	return true
