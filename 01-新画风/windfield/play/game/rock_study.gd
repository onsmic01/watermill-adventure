extends RefCounted
const CENTER=Vector2(490,-160)
const HALF=32.
# Local x, z, length and breadth radii, rise. All beds dip to the southwest.
const BEDS=[
 [-11,-6,7,3.2,1.25],[-4,-7,5,2.7,.79],[3,-9,4,1.9,.53],
 [-13,-1,4,1.9,.42],[-5,-3,5.6,2.1,.68],[6,-4,7,2.5,1.04],
 [13,-5,4,1.7,.58],[16,-2,3,1.55,.4],[-14,7,5,2,.62],
 [-8,5,6,2.5,.86],[1,4,5,2,.52],[9,4,6,2.6,.96],
 [6,8,5,1.7,.35],[-2,10,4,1.6,.28]]
const ROCKS=[
 [-12,-6,1.85,.2],[-9.4,-6.3,1.05,2.1],[-14,-5,.69,-1.],
 [5,-4,1.36,1.4],[7,-4.4,.75,.3],[12,-6,.54,3.],
 [-6,4.5,.91,2.6],[-7.4,5,.45,0.],[11,4,1.24,-.5],[10,5,.59,1.9],
 [-16,1,.58,1.7],[1,-8,.45,.7],[4,9,.6,1.1]]

static func bake(img:Image,offset:Vector2,cell:float,materials:Array):
	var n:=FastNoiseLite.new()
	n.frequency=.34
	n.seed=512
	var side:=roundi(HALF/cell)
	var origin:=Vector2i((CENTER+offset)/cell)
	var mask:=Image.create(2*side+1,2*side+1,false,Image.FORMAT_R8)
	for j in range(-side,side+1):
		for i in range(-side,side+1):
			var p:=Vector2(i,j)*cell
			var v:=n.get_noise_2dv(p)
			var q:=Vector2(p.x-.21*p.y,p.y+.24*p.x)
			var d:=(q/Vector2(22,14)).length()+v*.24+.11*sin(q.y*1.35+v)
			var rise:=0.
			for b in BEDS:
				var a:=p-Vector2(b[0],b[1])
				var u:=absf(a.x/b[2])
				var w:=absf((a.y+.26*a.x)/b[3])
				var edge:=maxf(maxf(u,w),.69*u+.74*w)+v*.13
				rise=maxf(rise,b[4]*clampf((1.-edge)*1.65,0.,1.04-edge*.33))
			var cover:=maxf(1.-smoothstep(.52,1.04,d),smoothstep(.01,.26,rise))
			mask.set_pixel(i+side,j+side,Color(cover,0,0))
			var at:=origin+Vector2i(i,j)
			var c:=img.get_pixelv(at)
			c.r+=rise+.065*v*cover
			img.set_pixelv(at,c)
	var tex:=ImageTexture.create_from_image(mask)
	for mat in materials:
		mat.set_shader_parameter("bed_center",CENTER)
		mat.set_shader_parameter("bed_span",mask.get_width()*cell)
		mat.set_shader_parameter("bed_mask",tex)
