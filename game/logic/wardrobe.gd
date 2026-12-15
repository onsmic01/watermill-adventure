extends Control
const Rules=preload("res://logic/rules.gd")
const Art=preload("res://logic/equipped_art.gd")
const Ink=preload("res://logic/pixel_ink.gd")
const TITLES=["风车徽章","回响披肩","星雨发夹","霜华冠"]
var NOTE=["闪避时卷起一阵风，恢复 %d 点法力。"%Rules.gear.badge,"三连击收招后，残影再挥击一次。","受伤时生成三颗追踪附近敌人的星星。","碎冰会冻结周围另一只史莱姆。"]
var COST:Array=Rules.gear.price
const HAIR=["雪白","霞红","浅藤","黛青","蜜金"]
const CLOTH=["米白","朱红","青苔","紫丁香","极光"]
const ICONS=[
	["...##...##..","..#og#.#go#.","..#ogo#go#..","...#gggo#...","..##nWgn##..",".#ggngngog#.","#og#n##ggo#.","#g#.n#.#go#.","##..n#..##..","...#ng#.....","...#gn#.....","...####....."],
	["...######...",".##rrjjjr##.","#jn######nj#","#ljr####rrl#",".#rjroorrl#.","..###gg###..","...#rll#....","..#jrll#....","..#rl##l#...","..#ll#.#l#..",".#oo#...##..",".###........"],
	[".....#....W.","....#o#.....","....#o#..o..","...#oWo#....",".##oWWWo##..","#goWWWWWog#.",".##oWWWo##..","...#oWo#....","..o.#o#.....","....#o#.....",".W...#......","............"],
	[".....#......","....#i#.....","#...#W#...#.","#i.#iAi#.i#.","#Ai#ACi#iA#.",".#AiCWCAi#..",".#bCAWACb#..","..#bCAb#....","..#iCbAi#...","...######..."]]
const GOLD=Color("f6cc80")
const CREAM=Color("fff1d6")
const MUTED=Color("b4c6ce")
const MINT=Color("98dfbe")
var scene:Node
var art:=Art.new()
var preview:=Sprite2D.new()
const Traveler=preload("res://logic/traveler.gd")
var talent_open:=false
var guild_open:=false
var collection:=false
var show_views:=false
var view_mode:=0
var turns:Array[ImageTexture]=[]
var icons:Array=[]
var equipped:=0
var owned:=0
var concealed:=0
var model:=0
var hair:=0
var cloth:=0
var shop:=false
var info:=""
var hovered:=-1
var anim:=0.
var last:=-1
var direction:=1
var touch:Array[Rect2]=[]
var panel:=StyleBoxFlat.new()

func setup(root:Node):
	scene=root
	size=Vector2(1280,720)
	mouse_filter=Control.MOUSE_FILTER_STOP
	hide()
	add_child(preview)
	preview.position=Vector2(312,357)
	preview.centered=true
	preview.offset=Vector2(0,-32)
	preview.scale=Vector2.ONE*3.
	preview.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	preview.texture=ImageTexture.create_from_image(art.img)
	for rows in ICONS:
		var ink=Ink.new(Vector2i(12,12),Vector2i.ZERO,Art.COLORS)
		ink.stamp(Vector2.ZERO,rows)
		icons.append(ImageTexture.create_from_image(ink.img))
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 4:
		touch.append(Rect2(930,159+i*100,135,43))
	for i in 4:
		touch.append(Rect2(1077,159+i*100,54,43))
	for row in 2:
		for i in 5: touch.append(Rect2(186+i*60,455+row*84,48,43))
	touch.append(Rect2(1014,602,121,41))
	touch.append(Rect2(161,251,44,45))
	touch.append(Rect2(443,251,44,45))
	touch.append(Rect2(833,602,162,41))
	for i in 3:
		turns.append(ImageTexture.create_from_image(art.img))
		touch.append(Rect2(76+i*164,591,149,49))
	touch.append(Rect2(1040,591,164,49))
	touch.append(Rect2(350,72,65,40))
	touch.append(Rect2(425,72,65,40))
	touch.append(Rect2(748,72,171,40))
	for i in 6: touch.append(Rect2(151+i%3*195,243+floori(i/3.)*150,181,137))
	touch.append(Rect2(773,448,336,46))
	touch.append(Rect2(773,508,336,46))
	for i in 2: touch.append(Rect2(151+i*293,147,279,65))
	touch.append(Rect2(928,539,205,42))
	for i in 3: touch.append(Rect2(935,265+i*105,158,49))
	touch.append(Rect2(735,539,179,42))
	for i in 3: touch.append(Rect2(152+i*333,340,313,230))
	apply()

func reset():
	close()
	owned=0
	equipped=0
	concealed=0
	model=0
	hair=0
	cloth=0
	apply()

func has(id:int)->bool: return bool(equipped&(1<<id))
func count()->int:
	var n:=0
	for i in 4:
		if has(i): n+=1
	return n

func apply():
	art.boots=scene.mine.worn
	scene.sprite.art.boots=scene.mine.worn
	art.model=model
	scene.sprite.art.model=model
	art.colors(hair,cloth,equipped&~concealed)
	scene.sprite.art.colors(hair,cloth,equipped&~concealed)
	scene.sprite.last_pose=-1
	last=-1
	queue_redraw()

func reward():
	owned|=1
	if count()<2: equipped|=1
	scene.battle.coins+=12
	apply()

func open(at_cart:=false):
	if scene.paused or scene.battle.down>0.: return
	scene.cancel_trip()
	collection=false
	guild_open=false
	talent_open=false
	show_views=false
	preview.show()
	art.sheathed=false
	shop=at_cart or (not scene.inside and scene.hero.position.distance_to(scene.DOORS[5])<81)
	info="货车已开张   ·   点击价格购买，最多同时佩戴两件。" if shop else "在桥西南的货车购买饰品。眼睛图标只切换外观。"
	if scene.relics.clears>0: info="晶潮靴   ·   闪避落地冻结附近敌人。回到场景按 E 穿脱。"
	hovered=-1
	anim=0.
	direction=0
	apply()
	show()
	scene.sounds.freeze(true)
	scene.audio.stream_paused=true
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func close():
	if not visible: return
	hide()
	scene.sounds.freeze(false)
	scene.audio.stream_paused=false
	scene.has_pointer=false
	scene.hover=-1
	scene.animate(scene.walk)
	scene.vitals.queue_redraw()
	scene.refresh()

func _process(dt:float):
	if not visible: return
	anim+=dt
	var n:=int(anim*(30. if show_views else 18.))
	if n==last: return
	last=n
	if show_views:
		update_views()
		return
	var blink:=2 if fposmod(anim,3.2)>3.02 else 0
	art.west=direction>4
	preview.flip_h=art.west
	art.paint(mini(direction,8-direction),anim,0.,0.,0.,"",0.,blink)
	preview.texture.update(art.img)

func _gui_input(e):
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		hovered=-1
		for i in range(22 if show_views else 0,26 if show_views else touch.size()):
			if not show_views and i in range(22,26): continue
			if talent_open:
				if i not in [18,28] and i<44: continue
			elif guild_open:
				if i not in [18,28,40,41,42]: continue
			elif collection:
				if (i not in [18,28] and i<29) or i>=39: continue
			elif (i>=29 and i not in [39,43]): continue
			if touch[i].has_point(e.position):
				hovered=i
				break
		mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hovered>=0 else Control.CURSOR_ARROW
		queue_redraw()
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and hovered>=0:
		accept_event()
		choose(hovered)

func choose(i:int):
	if i>=44:
		scene.talents.take(i-44,scene.battle.killed)
		queue_redraw()
		return
	if i>=40 and i<43:
		scene.relics.cash(i-40,scene.battle)
		queue_redraw()
		return
	if i in [28,39,43]:
		talent_open=i==43 and not talent_open
		scene.talents.note=""
		if i==39: guild_open=not guild_open
		else: guild_open=false
		show_views=false
		collection=(not collection) if i==28 else false
		preview.visible=not collection and not guild_open and not talent_open
		scene.relics.feedback=""
		hovered=-1
		queue_redraw()
		return
	if i==21:
		talent_open=false
		collection=false
		guild_open=false
	if i>=29:
		var r=scene.relics
		r.feedback=""
		if i<=34: r.selected=i-29
		elif i==35: r.switch_slot()
		elif i==36: r.upgrade(scene.battle)
		elif i-37<r.slots.size(): r.selected=r.slots[i-37]
		queue_redraw()
		return
	if i>=26:
		model=i-26
		info="已切换为"+("女旅人" if model==0 else "男旅人")+"    ·    左右箭头可以查看八个方向。"
		apply()
		_process(0.)
		return
	if i==21 or i==25:
		show_views=not show_views
		view_mode=0
		art.sheathed=false
		preview.visible=not show_views
		anim=0.
		last=-1
		hovered=-1
		_process(0.)
		queue_redraw()
		return
	if i>=22 and i<=24:
		view_mode=i-22
		anim=0.
		last=-1
		_process(0.)
		return
	if i==18:
		close()
		return
	if i==19 or i==20:
		direction=posmod(direction+(-1 if i==19 else 1),8)
	elif i<4:
		var bit:=1<<i
		if owned&bit:
			if has(i):
				equipped&=~bit
				info="已卸下"+TITLES[i]
			elif count()>=2: info="两个饰品位已满，请先卸下一件。"
			else:
				equipped|=bit
				info="已佩戴"+TITLES[i]
		elif i==0: info="找齐三份订单，送到磨坊的绿门即可领取。"
		elif not shop: info="到桥西南的货车旁，与货商交谈即可购买。"
		elif scene.battle.coins<COST[i]: info="金币不足。完成订单委托或去村外挑战史莱姆。"
		else:
			scene.battle.coins-=COST[i]
			owned|=bit
			info="已购入"+TITLES[i]
			if count()<2:
				equipped|=bit
				info+="，已自动佩戴。"
	elif i<8:
		var id:=i-4
		if not has(id): info="先佩戴饰品，再调整显示。"
		else:
			concealed^=1<<id
			info="已隐藏外观，效果仍然生效。" if concealed&(1<<id) else "已恢复外观。"
	elif i<13:
		hair=i-8
		info="发色   ·   "+hair_name(hair)
	elif i<18:
		cloth=i-13
		info="衣装   ·   "+CLOTH[cloth]+("   颜色会随时间流转。" if cloth==4 else "")
	apply()

func hair_name(id:int)->String:
	return "栗棕" if model==1 and id==0 else HAIR[id]

func text_at(p:Vector2,s:String,sz:=18,c:=CREAM,width:=700,center:=false):
	draw_string(scene.font,p,s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,width,sz,c)

func card(r:Rect2,bg:Color,line:Color,radius:=8,stroke:=1):
	panel.set_corner_radius_all(radius)
	panel.set_border_width_all(stroke)
	panel.bg_color=bg
	panel.border_color=line
	draw_style_box(panel,r)

func button(i:int,s:String,active:=false):
	var r:=touch[i]
	var fill:=Color("386259") if active else Color("343e56")
	if hovered==i: fill=fill.lightened(.19)
	card(r,fill,MINT if active else Color("776a60"),6)
	text_at(r.position+Vector2(0,28),s,17,CREAM,r.size.x,true)

func _draw():
	if not visible: return
	if show_views:
		draw_views()
		return
	draw_rect(Rect2(0,0,1280,720),Color("101424b9"))
	card(Rect2(107,47,1066,632),Color("192435"),Color("f3c47d"),16,3)
	card(Rect2(115,55,1050,616),Color("202d3f"),Color("805d4b"),12,1)
	if talent_open:
		draw_talents()
		return
	if guild_open:
		draw_guild()
		return
	if collection:
		draw_collection()
		return
	button(28,"遗物收藏    I")
	button(39,"冒险公会    J")
	button(43,"天赋    K")
	text_at(Vector2(152,105),"旅人的行囊" if not shop else "桥西杂货车",29)
	text_at(Vector2(538,102),"饰品    %d / 2"%count(),21,GOLD)
	text_at(Vector2(978,102),"金币   %d"%scene.battle.coins,21,GOLD,146,true)
	card(Rect2(150,131,348,264),Color("324655"),Color("857b62"))
	for i in 32:
		var p=Vector2(170+posmod(i*79,305),154+posmod(i*131,194))
		draw_rect(Rect2(p,Vector2(3,3)),Color("acdfd35c"))
	draw_set_transform(Vector2(312,358),0,Vector2(1,.22))
	draw_circle(Vector2.ZERO,76,Color("1e333b"))
	draw_circle(Vector2.ZERO,51,Color("162639"))
	draw_set_transform(Vector2.ZERO)
	button(26,"女",model==0)
	button(27,"男",model==1)
	button(19,"‹")
	button(20,"›")
	for row in 2:
		var idx:=hair if row==0 else cloth
		text_at(Vector2(159,441+84*row),("发色     "+hair_name(idx)) if row==0 else ("衣装     "+CLOTH[idx]),17,MUTED)
		for col in 5:
			var key:=8+row*5+col
			var r:=touch[key]
			var shade:Color=Color(Art.HAIRS[col][3]) if row==0 else Color(Art.FABRICS[col][2])
			if row==0 and model==1 and col==0: shade=Color("934f38")
			card(r,Color("172033"),GOLD if idx==col else MUTED if hovered==key else Color("445268"),6,2)
			card(r.grow(-6),shade,shade,4)
			if col==4 and row==1:
				draw_rect(Rect2(r.position+Vector2(23,6),Vector2(19,31)),Color("977ddf"))
				text_at(r.position+Vector2(16,29),"✦",18,CREAM)
	for i in 4:
		var y:=131+i*100
		var active:=has(i)
		card(Rect2(529,y,617,90),Color("263f46") if active else Color("29374b"),Color("699b85") if active else Color("47566b"))
		card(Rect2(546,y+16,58,58),Color("182338"),Color("625451"))
		draw_texture_rect(icons[i],Rect2(552,y+22,46,46),false)
		text_at(Vector2(622,y+35),TITLES[i],21,GOLD)
		text_at(Vector2(622,y+65),NOTE[i],16,MUTED,302)
		var label:="卸下" if active else "佩戴"
		if not (owned&(1<<i)): label="委托奖励" if i==0 else "%d 金币"%COST[i]
		button(i,label,active)
		button(i+4,"")
		var eye:=touch[i+4].get_center()
		var c:=CREAM if active else Color("79869b")
		draw_set_transform(eye,0.,Vector2(1.,.64))
		draw_arc(Vector2.ZERO,12,0,TAU,10,c,3.)
		draw_set_transform(Vector2.ZERO)
		draw_circle(eye,3.5,c)
		if concealed&(1<<i): draw_line(eye+Vector2(-12,10),eye+Vector2(12,-10),Color("f4a087"),3)
	text_at(Vector2(540,569),"眼睛仅切换外观",16,MINT)
	draw_line(Vector2(153,590),Vector2(1132,590),Color("485569"),1)
	text_at(Vector2(158,630),info,18,CREAM,664)
	button(21,"三视图    V")
	button(18,"返回   B")


# The model sheet reuses the live character renderer and current cosmetics.
func update_views():
	art.west=false
	var time:=anim
	var action:=""
	var u:=0.
	if view_mode==2:
		time=fposmod(anim*.5,1.78)
		for move in Traveler.COMBO:
			var length:float=Rules.duration[move]
			if time<length:
				action=move
				u=time/length
				break
			time-=length
	art.sheathed=view_mode==0
	for i in 3:
		art.paint(i*2,anim,0.,0.,0.,action,u,0)
		turns[i].update(art.img)
	queue_redraw()

func draw_views():
	draw_rect(Rect2(0,0,1280,720),Color("152030"))
	card(Rect2(38,36,1204,647),Color("202e40"),Color("b99665"),14,2)
	card(Rect2(46,44,1188,631),Color("202e40"),Color("635441"),11,1)
	draw_texture_rect(icons[0],Rect2(80,73,38,38),false)
	text_at(Vector2(136,101),"旅人三视图",29)
	text_at(Vector2(320,100),"水车村    /    "+"发色 "+hair_name(hair)+"    ·    衣装 "+CLOTH[cloth],18,MUTED)
	text_at(Vector2(935,100),["常服","持剑","三连击    × 0.5"][view_mode],20,GOLD,254,true)
	draw_rect(Rect2(76,133,1128,422),Color("30475a"))
	for i in 96:
		var p=Vector2(83+posmod(i*79,1110),142+posmod(i*131,392))
		draw_rect(Rect2(p,Vector2(3,3)),Color("bcf5df2b"))
	for y in [182,344,470]:
		draw_dashed_line(Vector2(76,y),Vector2(1204,y),Color("cce4db2d"),1.,6.)
	for x in [452,828]:
		draw_line(Vector2(x,133),Vector2(x,555),Color("162739a1"),2.)
	for i in 3:
		var x:=264+i*376
		var base:=Vector2(x,470-view_mode*18)
		draw_set_transform(base,0,Vector2(1.,.16))
		draw_circle(Vector2.ZERO,90,Color("243747"))
		draw_circle(Vector2.ZERO,57,Color("192a39"))
		draw_set_transform(Vector2.ZERO)
		var zoom:int=[5,4,3][view_mode]
		var region:=Rect2(16,18,136,138)
		draw_texture_rect_region(turns[i],Rect2(base+Vector2(-68,-94)*zoom,region.size*zoom),region)
		text_at(Vector2(x-100,529),["正面","侧面","背面"][i],22,CREAM,200,true)
		for side in [-1,1]:
			var p:=Vector2(x+side*54,521)
			draw_rect(Rect2(p-Vector2(4,1),Vector2(8,2)),GOLD)
			draw_rect(Rect2(p-Vector2(1,4),Vector2(2,8)),GOLD)
	for i in 3: button(22+i,["收剑","持剑","慢速挥击"][i],view_mode==i)
	button(25,"返回    V")


# Small pixel emblems are painted at integer scale on both the tray and the detail panel.
const SIGILS=[
	["..##.##..",".#++#++#.","#++*++++#","#+**++++#",".#+++++#.","..#+++#..","...#+#...","....#...."],
	["...###...","..#...#..",".#######.","..#+*+#..","..#***#..","..#+*+#..",".#######.","....#....","...###..."],
	["....#....","...#+#...","...#++#..",".#.#+++#.","#+++#+++#","#++#*#++#",".#+***+#.","..#***#..","...###..."],
	["......###","....##++#","...#++*+#","..#++*+#.",".#++*###.",".#+*++#..",".#*###...","..#......",".#......."],
	["....#....","...#*#...","..#+++#..","..#*++#..",".#**+++#.",".#+++++#.","#########","...#*#...","....#...."],
	["....#....",".#..#..#.","...#+#...","..#+*+#..","##+***+##","..#+*+#..","...#+#...",".#..#..#.","....#...."]]
const HUES=["78e3be","ffd26f","ff8067","92c9ff","c0a0ff","75e6f7"]
func sigil(i:int,p:Vector2,z:int,lit:bool):
	var hue:=Color(HUES[i]) if lit else Color("738196")
	draw_circle(p,z*5.7,Color(hue,.095))
	for y in SIGILS[i].size():
		var row:String=SIGILS[i][y]
		for x in row.length():
			if row[x]==".": continue
			var color:=hue.darkened(.52) if row[x]=="#" else (hue.lightened(.68) if row[x]=="*" else hue)
			draw_rect(Rect2(p+Vector2(x-4.5,y-4.5)*z,Vector2.ONE*z),color)

func draw_collection():
	var r=scene.relics
	var k:int=r.selected
	var n:int=r.rank[k]
	var tier:Color=r.TINT[maxi(0,n-1)] if n else MUTED
	text_at(Vector2(151,105),"遗物收藏",29)
	text_at(Vector2(315,102),"%d / 6     ·     矿井通关 %d 次"%[6-r.rank.count(0),r.clears],18,MUTED)
	button(28,"返回行囊    I")
	text_at(Vector2(944,102),"星尘 %d    金币 %d"%[r.dust,scene.battle.coins],18,GOLD,203,true)
	for j in 2:
		var box:=touch[37+j]
		var full:bool=j<r.slots.size()
		card(box,Color("28474a") if full else Color("192637"),GOLD if hovered==37+j else (MINT if full else Color("50637a")))
		if full: sigil(r.slots[j],box.position+Vector2(38,33),4,true)
		text_at(box.position+Vector2(73,40),r.NAMES[r.slots[j]] if full else "空遗物位  0"+str(j+1),20,MINT if full else MUTED)
	for i in 6:
		var box:=touch[29+i]
		var level:int=r.rank[i]
		var c:Color=r.TINT[level-1] if level else Color("8595aa")
		card(box,Color("394859") if i==k or hovered==29+i else Color("27364a"),GOLD if i==k else (c if level else Color("45566a")),9,2 if i==k else 1)
		sigil(i,box.position+Vector2(90,47),6,level>0)
		text_at(box.position+Vector2(0,100),r.NAMES[i],19,CREAM if level else MUTED,181,true)
		text_at(box.position+Vector2(0,124),(r.GRADES[level-1] if level else "未发现")+("   ·   已佩戴" if i in r.slots else ""),15,c,181,true)
	card(Rect2(748,147,386,431),Color("182538"),Color("546479"))
	sigil(k,Vector2(803,208),7,true)
	text_at(Vector2(863,204),r.NAMES[k],25,CREAM)
	text_at(Vector2(864,233),r.GRADES[n-1] if n else "未发现",17,tier)
	var values:Array=r.cfg[r.STAT[k]]
	text_at(Vector2(772,288),r.NOTES[k]%values[maxi(n-1,0)],16,CREAM,344)
	text_at(Vector2(772,322),r.TIPS[k],15,MINT,344)
	draw_line(Vector2(772,344),Vector2(1109,344),Color("3f5168"))
	text_at(Vector2(772,378),"来源   ·   "+(["嫩芽史莱姆","余烬史莱姆","晶簇史莱姆"][k] if k<3 else "星落矿井宝箱"),17,GOLD)
	if n>0 and n<3: text_at(Vector2(772,414),"下一级   %s  →  %s"%[str(values[n-1]),str(values[n])],16,MUTED)
	button(35,("卸下" if k in r.slots else "佩戴") if n else "尚未获得",k in r.slots)
	button(36,("强化    ·    %d 星尘   %d 金币"%[r.cfg.upgrade[n-1],r.cfg.gold[n-1]]) if n in [1,2] else ("已达最高品质" if n else "获得后可强化"))
	text_at(Vector2(152,572),"野外最多 %d 次击败必掉一件    ·    矿井宝箱优先给未收集的遗物"%r.cfg.pity,16,MUTED)
	text_at(Vector2(152,631),r.feedback if r.feedback else "点击遗物查看详情。重复遗物会转为星尘，最多同时佩戴两件。",18,MINT)
	button(18,"关闭   B")


func draw_guild():
	var r=scene.relics
	var g:int=r.grade()
	var tint:Color=[Color("93cebe"),Color("e29c71"),Color("b2daf5"),GOLD,Color("e1b4ff")][g]
	text_at(Vector2(151,105),"冒险公会",29)
	text_at(Vector2(316,103),"水车村分会    /    常驻委托",18,MUTED)
	button(28,"遗物收藏    I")
	text_at(Vector2(944,102),"星尘 %d    金币 %d"%[r.dust,scene.battle.coins],18,GOLD,203,true)
	card(Rect2(151,132,980,87),Color("172738"),Color("526477"))
	sigil(3,Vector2(204,175),6,true)
	text_at(Vector2(261,185),r.TITLES[g]+"冒险者",24,tint)
	var start:int=int(r.guild.promotion[g])
	var goal:int=int(r.guild.promotion[mini(4,g+1)])
	var ratio:float=1. if g==4 else float(r.total()-start)/maxi(1,goal-start)
	text_at(Vector2(491,171),"累计交付  %d  份"%r.total(),17,CREAM)
	text_at(Vector2(826,171),"最高等级" if g==4 else "再交付 %d 份晋升%s"%[goal-r.total(),r.TITLES[g+1]],17,tint,269,true)
	draw_rect(Rect2(491,187,585,6),Color("36465a"))
	draw_rect(Rect2(491,187,585*ratio,6),tint)
	for i in 3:
		var y:=244+i*105
		var done:bool=r.ready(i)
		card(Rect2(151,y,980,91),Color("253f46") if done else Color("29384a"),MINT if done else Color("495b71"))
		sigil([0,5,4][i],Vector2(204,y+44),5,true)
		text_at(Vector2(260,y+38),["巡护林野","碎冰试炼","重启矿井"][i],21,GOLD)
		text_at(Vector2(260,y+67),["击败野外史莱姆","对怪物触发碎冰","开启矿井宝箱"][i],16,MUTED)
		text_at(Vector2(493,y+38),"%d / %d"%[r.jobs[i],r.guild.goal[i]],18,CREAM)
		draw_rect(Rect2(493,y+56,149,6),Color("142238"))
		draw_rect(Rect2(493,y+56,149*minf(1.,r.jobs[i]/float(r.guild.goal[i])),6),MINT)
		text_at(Vector2(691,y+53),"%d 金币    +    %d 星尘"%[r.guild.gold[i],r.guild.dust[i]],18,GOLD)
		button(40+i,"领取报酬" if done else "进行中",done)
	draw_line(Vector2(153,578),Vector2(1132,578),Color("485569"),1)
	text_at(Vector2(152,626),r.feedback if r.feedback else "自动接取，可重复交付。多出的进度保留到下一次委托。",18,MINT)
	button(18,"关闭   B")


func draw_talents():
	var t=scene.talents
	var kills:int=scene.battle.killed
	var full:bool=t.learned.size()>=t.cap()
	var ready:bool=t.pending(kills)
	text_at(Vector2(151,105),"旅人天赋",29)
	text_at(Vector2(323,103),"Lv.%d     ·     已领悟  %d / %d"%[t.level(kills),t.learned.size(),t.cap()],19,MUTED)
	button(28,"遗物收藏    I")
	text_at(Vector2(938,102),"累计击败  %d"%kills,18,GOLD,195,true)
	for j in 6:
		var box:=Rect2(152+333*(j%3),136+floori(j/3.)*70,313,62)
		card(box,Color("29394c") if j<t.learned.size() else Color("1b2839"),GOLD if j==0 else Color("495b71"))
		if j<t.learned.size():
			var id:int=t.learned[j]
			sigil(t.ICON[id],box.position+Vector2(33,32),4,true)
			text_at(box.position+Vector2(65,26),("先天   ·   " if j==0 else "")+t.TITLES[id],18,GOLD if j==0 else CREAM)
			text_at(box.position+Vector2(65,49),t.describe(id),15,MUTED)
		else:
			text_at(box.position+Vector2(0,39),"六芒星可解锁" if j==5 and t.cap()==5 else "尚未领悟",16,MUTED,313,true)
	var caption:="天赋位已满" if full else ("三选一    ·    领悟后无法撤回" if ready else "下次领悟   Lv.%d    ·    还需击败 %d 只怪物"%[t.next_level(),ceili((t.next_level()-1)*t.cfg.per_level)-kills])
	text_at(Vector2(153,316),caption,20,MINT)
	for j in 3:
		var box:=touch[44+j]
		var id:int=t.deck[j]
		var active:bool=ready and hovered==44+j
		card(box,Color("364757") if active else Color("273549"),GOLD if active else Color("607285"),11,2)
		sigil(t.ICON[id],box.position+Vector2(156,63),8,not full)
		if full:
			text_at(box.position+Vector2(0,148),"已完成领悟",20,MUTED,313,true)
			continue
		text_at(box.position+Vector2(0,138),t.TITLES[id],22,GOLD,313,true)
		text_at(box.position+Vector2(0,171),t.describe(id),17,CREAM,313,true)
		text_at(box.position+Vector2(0,208),"点击领悟" if ready else "候选天赋",16,MINT if ready else MUTED,313,true)
	text_at(Vector2(152,631),t.note if t.note else "先天天赋随机获得。升级后可保留选择机会，候选项会随进度保存。",17,CREAM)
	button(18,"关闭   B")
