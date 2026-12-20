extends RefCounted
# Screen-parallel circle in world units, centred on the middle of the player.
# Cache the silhouette once. The transparent padding never triggers a fade.
const RADIUS=1.90
const MAX_FADE=.76
var mask:=BitMap.new()
var scale:=Vector2.ONE
var amount:=0.

func bind(src:Image):
	var im=src.duplicate()
	if im.is_compressed(): im.decompress()
	var size=im.get_size()
	im.resize(192,192,Image.INTERPOLATE_BILINEAR)
	mask.create_from_image_alpha(im,.43)
	scale=Vector2(192.,192.)/Vector2(size)
	amount=0.

func intersects(pixel:Vector2,metres:Vector2)->bool:
	var r=Vector2.ONE*RADIUS/metres*scale
	var c=pixel*scale
	if c.x< -r.x or c.y< -r.y or c.x>192.+r.x or c.y>192.+r.y: return false
	for y in range(maxi(0,floori(c.y-r.y)),mini(192,ceili(c.y+r.y))):
		var delta=(y+.5-c.y)/r.y
		var width=r.x*sqrt(maxf(0.,1.-delta*delta))
		for x in range(maxi(0,floori(c.x-width)),mini(192,ceili(c.x+width))):
			if mask.get_bit(x,y): return true
	return false

func update(ink:ShaderMaterial,hit:bool,dt:float):
	var next=move_toward(amount,MAX_FADE if hit else 0.,dt*4.8)
	if next!=amount:
		amount=next
		ink.set_shader_parameter("object_fade",amount)

