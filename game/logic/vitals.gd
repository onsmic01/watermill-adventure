extends Control
const Rules=preload("res://logic/rules.gd")
var scene:Node
var font:Font
var card:=StyleBoxFlat.new()

func setup(world):
	scene=world
	font=world.font
	card.bg_color=Color("202332eb")
	card.border_color=Color("e2b66b")
	card.set_border_width_all(2)
	card.set_corner_radius_all(9)
	card.shadow_size=4
	card.shadow_color=Color("22161755")
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,720)

func label(at:Vector2,s:String,tint:Color,px:=16,w:=160):
	draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,w,px,tint)

func plaque(at:Vector2,extent:Vector2):
	draw_style_box(card,Rect2(at,extent))

func meter(at:Vector2,value:float,maximum:float,low:Color,light:Color):
	draw_rect(Rect2(at,Vector2(146,14)),Color("100f1f"))
	var w:=roundf(142.*value/maximum)
	draw_rect(Rect2(at+Vector2(2,2),Vector2(w,10)),low)
	draw_rect(Rect2(at+Vector2(2,2),Vector2(w,4)),light)
	var number:="%d / %d"%[value,maximum]
	label(at+Vector2(153,13),number,Color("fff2d7"),15,86)

func icon(at:Vector2,rows:Array,base:Color):
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x]==".": continue
			draw_rect(Rect2(at+Vector2(x,y)*2.5,Vector2(2.5,2.5)),Color("fff2cc") if rows[y][x]=="+" else base)

func _draw():
	if not scene: return
	var b=scene.battle
	if b.down>0.:
		draw_rect(Rect2(0,0,1280,720),Color("19213e8a"))
		plaque(Vector2(442,205),Vector2(396,91))
		draw_string(font,Vector2(442,245),"旅人失去了意识",HORIZONTAL_ALIGNMENT_CENTER,396,25,Color("ffdbad"))
		draw_string(font,Vector2(442,275),"即将在村桥醒来",HORIZONTAL_ALIGNMENT_CENTER,396,17,Color("fff2e4"))
		return
	if scene.sprite.art.hit: draw_rect(Rect2(0,0,1280,720),Color(1,.19,.2,.08))
	plaque(Vector2(24,22),Vector2(284,85))
	icon(Vector2(42,37),[".##.##.","#+#####","#######",".#####.","..###..","...#..."],Color("ff7b79"))
	icon(Vector2(42,57),["...#...","..###..",".##+##.","##+####","#######",".#####.","..###.."],Color("6cdafa"))
	meter(Vector2(71,37),b.health,Rules.player.hp,Color("c14964"),Color("ff857c"))
	meter(Vector2(71,59),b.mana,Rules.player.mana,Color("4173be"),Color("6cdbfc"))
	icon(Vector2(43,80),[".####.","#+####","#+####","######",".####."],Color("f4b53a"))
	label(Vector2(71,93),str(b.coins),Color("ffd682"))
	label(Vector2(172,93),"史莱姆  × "+str(b.killed),Color("e6e9dc"),15)
	if scene.mine.active and scene.mine.stage==1 and not b.foes.is_empty():
		var boss=b.foes[0]
		plaque(Vector2(447,24),Vector2(386,61))
		label(Vector2(475,50),"晶核之主      %d / %d"%[boss.hp,boss.max_hp],Color("ffdf9f"),18,340)
		draw_rect(Rect2(475,61,330,9),Color("120f24"))
		draw_rect(Rect2(475,61,330.*boss.hp/boss.max_hp,9),Color("54e5da"))
	if scene.relics.clears>0:
		plaque(Vector2(24,204),Vector2(236,36))
		label(Vector2(38,228),"E  晶潮靴   ·   "+("已卸下" if not scene.mine.worn else ("%.1f 秒"%scene.mine.cool if scene.mine.cool>0 else "冰环就绪")),Color("90ffeb"),16,208)
	var talent=scene.talents
	var y_t:=248 if scene.relics.clears>0 else 204
	if talent.pending(b.killed) or (not scene.inside and scene.time<10):
		plaque(Vector2(24,y_t),Vector2(236,36))
		var msg:String="K   可选新天赋" if talent.pending(b.killed) else "K   先天 · "+talent.TITLES[talent.learned[0]]
		label(Vector2(38,y_t+24),"Lv.%d   "%talent.level(b.killed)+msg,Color("ffdf9f"),16,214)
		y_t+=44
	if not scene.inside and (scene.relics.ready(0) or scene.relics.ready(1) or scene.relics.ready(2)):
		var y:=y_t
		plaque(Vector2(24,y),Vector2(236,36))
		label(Vector2(38,y+24),"J   公会有可领取的报酬",Color("ffdc85"),16,215)
	if not scene.inside or scene.mine.active:
		var s=scene.sprite
		if scene.beacons.lit.count(true)==3:
			plaque(Vector2(1046,595),Vector2(208,44))
			var cd:float=scene.beacons.cooldown
			label(Vector2(1060,623),"C  春潮   ·   "+("就绪" if cd<=0. else "%.1f 秒"%cd),Color("9deaca"),16,185)
		for i in 2:
			var p:=Vector2(1046+i*107,649)
			plaque(p,Vector2(101,45))
			if scene.has_pointer and hit_button(scene.pointer)==i:
				draw_rect(Rect2(p+Vector2(5,4),Vector2(91,36)),Color("fff6ce21"))
			var cd:float=s.spell_cd if i==0 else s.cooldown
			var caption:="Q  冰晶" if i==0 else "空格  闪避"
			var c:=Color("ddedff") if i==0 else Color("faedc9")
			if cd>.01: caption="%.1f 秒"%cd
			elif i==0 and b.mana<scene.ice_cost(): caption="法力不足"
			draw_string(font,p+Vector2(0,27),caption,HORIZONTAL_ALIGNMENT_CENTER,101,16,c)
			draw_rect(Rect2(p+Vector2(6,36),Vector2(89*(1.-cd/(1.3 if i==0 else .76)),3)),c)


func hit_button(p:Vector2)->int:
	if scene.inside and not scene.mine.active: return -1
	if scene.beacons.lit.count(true)==3 and Rect2(1046,595,208,44).has_point(p): return 2
	for i in 2:
		if Rect2(1046+i*107,649,101,45).has_point(p): return i
	return -1
