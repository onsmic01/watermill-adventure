extends RefCounted
const TILE=Vector2(1672,941)
const COLS=5
const ROWS=3
const SIZE=TILE*Vector2(COLS,ROWS)
const BLOCKS=[
	preload("res://assets/environment/liujin/A01.tres"),
	preload("res://assets/environment/liujin/A02.tres"),
	preload("res://assets/environment/liujin/A03.tres"),
	preload("res://assets/environment/liujin/A04.tres"),
	preload("res://assets/environment/liujin/A05.tres"),
	preload("res://assets/environment/liujin/B01.tres"),
	preload("res://assets/environment/liujin/B02.tres"),
	preload("res://assets/environment/liujin/B03.tres"),
	preload("res://assets/environment/liujin/B04.tres"),
	preload("res://assets/environment/liujin/B05.tres"),
	preload("res://assets/environment/liujin/C01.tres"),
	preload("res://assets/environment/liujin/C02.tres"),
	preload("res://assets/environment/liujin/C03.tres"),
	preload("res://assets/environment/liujin/C04.tres"),
	preload("res://assets/environment/liujin/C05.tres"),
]

static func origin(i:int)->Vector2:
	return TILE*Vector2(i%COLS,i/COLS)

static func index(p:Vector2)->int:
	return floori(p.y/TILE.y)*COLS+floori(p.x/TILE.x)

static func allows(p:Vector2)->bool:
	if not Rect2(Vector2(0,18),SIZE-Vector2(14,34)).has_point(p): return false
	var i:=index(p)
	var local:=p-origin(i)
	var block=BLOCKS[i]
	if p.y>1480 and p.y<1768:
		return block.bridge.y>0 and local.x>=block.bridge.x and local.x<=block.bridge.y
	return block.allows(local)

static func wooden(p:Vector2)->bool:
	if not Rect2(Vector2.ZERO,SIZE).has_point(p): return false
	var i:=index(p)
	return BLOCKS[i].deck.has_point(p-origin(i))
