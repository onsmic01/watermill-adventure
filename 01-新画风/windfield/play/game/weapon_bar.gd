extends Panel

const NAMES:=["空手","剑盾","魔杖","大剑","弓箭"]
const GREAT_CHAIN:=["GreatSlash","GreatStep","GreatSweep"]
const ATTACKS:=["","Cut","Wand","GreatSlash","Shot"]
const STANCES:=["Idle","Guard","Mage","Idle","Archer"]
const GEAR:=["","shield","wand","great","bow"]
const TIPS:=["卸下武器","挥剑 · 连按可接横扫和突进斩，K 举盾","左键挥杖，右键施法","大剑连击 · 斜劈 → 跨步挥砍 → 双手横扫","按住左键拉弓，松开放箭"]
var slots:Array[Button]=[]
var lab
var caption:Label
var field:bool

func setup(owner_lab,in_field:bool):
	lab=owner_lab
	field=in_field
	theme=lab.theme
	var w:=80 if field else 51
	size=Vector2(5*(w+5)+19,102) if field else Vector2(275,85)
	add_theme_stylebox_override("panel",lab.box(lab.INK if field else Color.TRANSPARENT,14))
	caption=lab.label_at(self,"",12 if field else 0,5 if field else 0,size.x-16,22,13,lab.TEAL)
	for i in 5:
		var b=lab.button(self,"",(12 if field else 0)+i*(w+5),30 if field else 23,w,62 if field else 57,lab.equip.bind(i),13)
		b.tooltip_text=TIPS[i]
		b.draw.connect(draw_slot.bind(b,i))
		slots.append(b)
	refresh()

func refresh():
	for i in slots.size():
		lab.paint(slots[i],lab.weapon==i)
		slots[i].queue_redraw()
	caption.text="装备栏    ·    "+["选择武器","左键 挥剑","左键挥杖　右键施法","左键 挥砍","按住左键拉弓，松开放箭"][lab.weapon]
	if lab.weapon==2:
		caption.text="魔杖　·　左键挥杖　右键施法" if not field else "2 魔杖　·　左键挥杖　右键施法　　Shift 跑　Ctrl 翻滚"
	elif lab.weapon:
		var mode:="专用" if lab.hero.dedicated_run else "通用"
		if field:caption.text+="    1–4 切换   0 卸下    F7 跑步："+mode
		else:caption.text=NAMES[lab.weapon]+"   /   F7 跑步对比   "+mode
	elif field:caption.text+="      1–4 切换    0 卸下"

func draw_slot(b:Button,i:int):
	var ink:Color=lab.INK if lab.weapon==i else lab.IVORY
	var gold:=Color("9c4825") if lab.weapon==i else Color("f5c379")
	var steel:=Color("24525a") if lab.weapon==i else Color("a7ded4")
	var font=b.get_theme_font("font")
	b.draw_string(font,Vector2(0,b.size.y-6),NAMES[i],HORIZONTAL_ALIGNMENT_CENTER,b.size.x,13,ink)
	if field:b.draw_string(font,Vector2(6,15),str(i),HORIZONTAL_ALIGNMENT_LEFT,-1,11,ink)
	b.draw_set_transform(Vector2(b.size.x*.5,20),0.)
	if i==0:
		b.draw_arc(Vector2.ZERO,11,0,TAU,32,ink,1.7,true)
		b.draw_line(Vector2(-8,8),Vector2(8,-8),ink,1.7,true)
	elif i==4:
		b.draw_polyline(PackedVector2Array([Vector2(-7,-14),Vector2(2,-11),Vector2(7,-4),Vector2(7,4),Vector2(2,11),Vector2(-7,14)]),gold,2.6,true)
		b.draw_line(Vector2(-7,-14),Vector2(-7,14),ink,1.,true)
		b.draw_line(Vector2(-13,0),Vector2(14,0),ink,1.7,true)
		b.draw_colored_polygon(PackedVector2Array([Vector2(10,-4),Vector2(16,0),Vector2(10,4)]),steel)
	else:
		b.draw_set_transform(Vector2(b.size.x*.5,20),.68)
		b.draw_line(Vector2(0,16),Vector2(0,-8),gold,3,true)
		if i==2:
			b.draw_arc(Vector2(0,-10),7,-.2,PI+.2,16,gold,2.5,true)
			b.draw_colored_polygon(PackedVector2Array([Vector2(0,-17),Vector2(4,-10),Vector2(0,-5),Vector2(-4,-10)]),steel)
		else:
			var w:=4.8 if i==3 else 2.6
			b.draw_colored_polygon(PackedVector2Array([Vector2(-w,7),Vector2(-w,-10),Vector2(0,-18),Vector2(w,-10),Vector2(w,7)]),steel)
			b.draw_line(Vector2(0,-13),Vector2(0,6),ink,1.3,true)
			b.draw_line(Vector2(-8,7),Vector2(8,7),gold,3,true)
			if i==1:
				b.draw_circle(Vector2(-7,1),8,gold)
				b.draw_circle(Vector2(-7,1),6,lab.GREEN)
				b.draw_circle(Vector2(-7,1),2.6,lab.GOLD)
	b.draw_set_transform(Vector2.ZERO)
