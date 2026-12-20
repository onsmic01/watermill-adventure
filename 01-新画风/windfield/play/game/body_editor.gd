extends Control
var lab
var tune
var pane
var pages=[]
var choices=[]
var sliders=[]
var labels=[]
var numbers=[]
var controls=[]
var pose_tools=[]
var key_tools=[]
var independent:=false
var independent_button
var bone_info
var reset_button
var page:=0
var bone:=3
var pick:OptionButton
var mirror:=false
var link
var info
var title
var note
var undo_button
var redo_button
var dragging:=false
var stamp:=[]
var page_hint
var markers:Control
var silhouettes=[]
const SHAPES=["原比例","冒险","紧凑"]
var modes=["原版","推荐","自调","轻型"]
const EXTRA=[["size_delta","neck_width"],["seat_depth"]]
const EXTRA_NAMES=[["整体缩放","颈部粗细"],["臀部厚度"]]

func setup(owner_lab):
	lab=owner_lab
	tune=lab.hero.tuning
	markers=Control.new()
	markers.mouse_filter=MOUSE_FILTER_IGNORE
	lab.bar.add_child(markers)
	markers.draw.connect(draw_keys)
	mouse_filter=MOUSE_FILTER_IGNORE
	pane=lab.panel(self,Rect2(0,0,306,668))
	title=lab.label_at(pane,"",15,8,210,36,19,lab.GOLD)
	lab.button(pane,"返回 T",219,11,73,31,toggle,14)
	for i in modes.size():choices.append(lab.button(pane,modes[i],14+i*70,51,66,34,select.bind(i),15))
	for i in 4:pages.append(lab.button(pane,["体型","四肢","整段","关键帧"][i],14+i*70,96,66,33,set_page.bind(i),14))
	independent_button=lab.button(pane,"独立调骨",14,96,90,33,toggle_independent,14)
	bone_info=lab.label_at(pane,"",16,217,278,227,15,lab.IVORY)
	bone_info.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	info=lab.label_at(pane,"",15,133,280,29,13,lab.TEAL)
	pick=OptionButton.new()
	pick.position=Vector2(14,169)
	pick.size=Vector2(157,32)
	pick.focus_mode=FOCUS_NONE
	pick.add_theme_font_size_override("font_size",15)
	pick.add_theme_stylebox_override("normal",lab.box(lab.GREEN,6))
	pane.add_child(pick)
	pick.get_popup().max_size=Vector2i(300,470)
	for n in tune.BONES:pick.add_item("  "+n)
	pick.select(bone)
	pick.item_selected.connect(choose_bone)
	link=lab.button(pane,"左右联动",179,169,113,32,toggle_mirror,14)
	pose_tools=[pick,link]
	for i in 10:
		var row=Control.new()
		row.mouse_filter=MOUSE_FILTER_IGNORE
		pane.add_child(row)
		controls.append(row)
		labels.append(lab.label_at(row,"",14,0,71,34,14))
		var s=HSlider.new()
		row.add_child(s)
		s.position=Vector2(101,2)
		s.size=Vector2(115,30)
		s.step=1
		s.scrollable=false
		s.focus_mode=FOCUS_NONE
		s.tick_count=3
		s.add_theme_stylebox_override("slider",lab.box(lab.GREEN,3))
		s.add_theme_stylebox_override("grabber_area",lab.box(lab.GOLD,3))
		s.drag_started.connect(start_drag)
		s.drag_ended.connect(end_drag)
		s.value_changed.connect(change.bind(i))
		sliders.append(s)
		lab.button(row,"−",77,4,21,26,nudge.bind(i,-1),14)
		lab.button(row,"+",218,4,21,26,nudge.bind(i,1),14)
		var value=lab.button(row,"0",241,3,53,28,reset_value.bind(i),12)
		value.tooltip_text="点击数值归零"
		numbers.append(value)
	for i in 4:
		key_tools.append(lab.button(pane,["上一点","加关键帧","删帧","下一点"][i],14+70*i,451,66,30,key_action.bind(i),12))
	for j in 3:
		silhouettes.append(lab.button(pane,SHAPES[j],14+j*94,487,90,31,preview_shape.bind(j),14))
	page_hint=lab.label_at(pane,"",14,487,280,30,13,lab.TEAL)
	undo_button=lab.button(pane,"撤销",14,526,62,32,undo.bind(false),14)
	redo_button=lab.button(pane,"重做",81,526,62,32,undo.bind(true),14)
	reset_button=lab.button(pane,"重置本页",149,526,83,32,reset_page,13)
	lab.button(pane,"骨架",237,526,55,32,lab.show_bones,13)
	note=lab.label_at(pane,"",14,565,282,32,13,lab.IVORY)
	lab.button(pane,"切换角色  Tab",14,609,127,40,lab.swap,14)
	lab.button(pane,"保存并应用",148,609,144,40,save,15)
	hide()

func draw_keys():
	if not visible or page!=3 or independent:return
	for key in tune.track(clip(),bone):
		if key<0:continue
		var p=Vector2(lab.bar.size.x*key/10000.,0)
		var points=PackedVector2Array([p+Vector2.UP*5,p+Vector2.RIGHT*4,p+Vector2.DOWN*5,p+Vector2.LEFT*4])
		markers.draw_colored_polygon(points,lab.IVORY if key==at() else lab.GOLD)

func toggle():
	if lab.clean:lab.toggle_clean()
	visible=not visible
	markers.queue_redraw()
	lab.rail.visible=not visible
	lab.dragging=false
	if visible:
		note.text="编辑会转入自调，点击数值可归零"
		refresh()

func preview_shape(j):
	tune.luna_shape=j
	lab.entry.clear()
	lab.draw_pose()
	refresh()
	note.text="体型 · "+SHAPES[j]+"   /   尚未保存"

func select(i):
	tune.modes[lab.hero.index]=i
	tune.dirty=true
	lab.entry.clear()
	note.text="当前预览 · "+modes[i]+"   /   未写入存档"
	refresh()

func toggle_independent():
	independent=not independent
	if independent:
		lab.playing=false
		lab.entry.clear()
		if not lab.skeleton_on:lab.show_bones()
		if bone==0:choose_bone(7)
	note.text="拖关节点 · 仅移动选中骨点" if independent else "姿势模式 · 拖动会带动模型"
	refresh()

func update_lengths():
	if not independent:return
	var rig=lab.hero.rig
	var text="模型已锁定   /   当前骨段长度\n"
	for child in [bone]+Array(rig.get_bone_children(bone)):
		var parent=rig.get_bone_parent(child)
		if parent<1:continue
		var distance=rig.get_bone_global_pose(child).origin.distance_to(rig.get_bone_global_pose(parent).origin)
		text+="\n%s → %s    %.1f mm"%[tune.BONES[parent],tune.BONES[child],distance*1000.]
	bone_info.text=text+"\n\n沿骨骼拖动可调长短\n拖空白处旋转，再调整前后位置"

func set_page(i):
	independent=false
	note.text="姿势模式 · 拖动会带动模型"
	page=i
	if page==3:lab.playing=false
	refresh()

func choose_bone(i):
	bone=i
	pick.select(i)
	refresh()

func toggle_mirror():
	mirror=not mirror
	refresh()

func clip():
	return String(lab.moves[lab.selected].id)

func at():
	return roundi(clampf(lab.clock/lab.length,0.,1.)*10000.)

func current_stamp():
	return [lab.hero.index,lab.selected,at() if page==3 else -1]

func _process(_dt):
	if independent and is_visible_in_tree():update_lengths()
	if is_visible_in_tree() and not dragging and current_stamp()!=stamp:
		if not stamp.is_empty() and stamp[0]!=lab.hero.index:note.text="已切换角色 · 方案分别保存"
		refresh()

func refresh():
	markers.queue_redraw()
	stamp=current_stamp()
	var i=lab.hero.index
	page_hint.visible=i!=1
	for j in 3:
		silhouettes[j].visible=i==1
		lab.paint(silhouettes[j],tune.luna_shape==j)
	if i!=1:independent=false
	independent_button.visible=i==1
	bone_info.visible=independent
	reset_button.text="复位骨点" if independent else "重置本页"
	pick.set_item_disabled(0,independent)
	lab.paint(independent_button,independent)
	if i==1 and page<2:page=2
	for j in 2:pages[j].visible=i!=1
	for j in [1,3]:choices[j].visible=i!=1
	for j in 4:
		for button in [choices[j],pages[j]]:
			var slot=j if i==0 else (j/2 if button==choices[j] else j-2)
			button.position.x=14+slot*(70 if i==0 else 142)
			button.custom_minimum_size.x=66 if i==0 else 136
			button.size.x=button.custom_minimum_size.x
	if i==1:
		for j in [2,3]:
			pages[j].custom_minimum_size.x=90
			pages[j].size.x=90
			pages[j].position.x=14+94*(j-1)
	title.text="露娜  /  骨骼调整" if i==1 else "罗文  /  体型与动作"
	for j in modes.size():lab.paint(choices[j],tune.modes[i]==j)
	for j in 4:lab.paint(pages[j],page==j and not independent)
	for n in pose_tools:n.visible=page>=2
	for n in key_tools:n.visible=page==3 and not independent
	link.disabled=bone<6 or independent
	lab.paint(link,mirror and bone>=6 and not independent)
	var keys=tune.track(clip(),bone)
	var values=tune.sample(keys,at()) if page==3 else keys.get(-1,tune.ZERO)
	var count=keys.size()-int(keys.has(-1))
	info.text="全动作通用   /   相对原版的变化量" if page<2 else lab.moves[lab.selected].name+"  ·  "+("局部轴偏移" if page==2 else "%03d 帧   %s"%[roundi(lab.clock*30.),"◆ 已设点" if keys.has(at()) else "◇ 插值"])
	page_hint.text=["调整体型后可换动作检查","腿长变化会补偿脚底高度","仅影响当前动作，叠加在关键帧上","本关节 %d 个点 · 拖时间轴选帧"%count][page]
	if independent:
		info.text="全动作骨点校准 · 不改变人物外形"
		page_hint.text="切换到整段或关键帧可摆姿势"
		update_lengths()
	undo_button.disabled=tune.history[i].is_empty()
	redo_button.disabled=tune.future[i].is_empty()
	for j in 10:
		controls[j].visible=not independent and j<([10,9,6,6][page])
		if not controls[j].visible:continue
		controls[j].position.y=164+j*(32 if page==0 else 35) if page<2 else 206+j*40
		labels[j].text=EXTRA_NAMES[page][j-8] if j>=8 else (tune.LABELS[page*8+j] if page<2 else ["旋转 X","旋转 Y","旋转 Z","位移 X","位移 Y","位移 Z"][j])
		var s=sliders[j]
		var limit=30 if page<2 else (180 if j<3 else 150)
		s.set_block_signals(true)
		s.min_value=-limit
		s.max_value=limit
		s.value=tune.current().get(EXTRA[page][j-8],0) if j>=8 else (tune.current().shape[page*8+j] if page<2 else roundi(values[j]))
		s.set_block_signals(false)
		numbers[j].text="%+d"%int(s.value)+("%" if page<2 else ("°" if j<3 else "mm"))

func start_drag():
	if page==3:lab.playing=false
	dragging=true

func end_drag(_changed):
	dragging=false
	in_drag_edit=false
	refresh()

var in_drag_edit:=false
func begin():
	if page==3:lab.playing=false
	if not dragging or not in_drag_edit:tune.checkpoint()
	in_drag_edit=dragging
	lab.entry.clear()
	note.text="自调已修改 · 保存后下次启动生效"

func write_pose(values):
	var data=tune.current()
	var id=clip()
	if not data.clips.has(id):data.clips[id]={}
	var tracks=data.clips[id]
	var time=at() if page==3 else -1
	for target in targets():
		if not tracks.has(target):tracks[target]={}
		var v=values.duplicate()
		if target!=bone:
			for j in [1,2,3]:v[j]=-v[j]
		tracks[target][time]=v

func targets():
	if not mirror or bone<6:return [bone]
	return [bone,bone+(4 if (bone-6)%8<4 else -4)]

func change(value,j):
	begin()
	if page<2:
		if j>=8:tune.current()[EXTRA[page][j-8]]=int(value)
		else:tune.current().shape[page*8+j]=int(value)
		tune.dirty=true
	else:
		var keys=tune.track(clip(),bone)
		var v=(tune.sample(keys,at()) if page==3 else keys.get(-1,tune.ZERO)).duplicate()
		for k in 6:v[k]=roundi(v[k])
		v[j]=int(value)
		write_pose(v)
	refresh()

func nudge(j,amount):sliders[j].value+=amount
func reset_value(j):sliders[j].value=0

func key_action(id):
	lab.playing=false
	var keys=tune.track(clip(),bone)
	var t=at()
	if id==0 or id==3:
		var next=0 if id==0 else 10000
		for k in keys:
			if id==0 and k>=0 and k<t:next=maxi(next,k)
			if id==3 and k>t:next=mini(next,k)
		lab.clock=lab.length*next/10000.
	elif id==1:
		begin()
		var v=tune.sample(keys,t).duplicate()
		for k in 6:v[k]=roundi(v[k])
		write_pose(v)
	elif keys.has(t):
		begin()
		for b in targets():tune.track(clip(),b).erase(t)
	refresh()

func reset_page():
	begin()
	if independent:
		tune.current().get("pivots",{}).erase(bone)
		refresh()
		return
	if page<2:
		for j in 8:tune.current().shape[page*8+j]=0
		for field in EXTRA[page]:tune.current().erase(field)
		tune.dirty=true
	else:
		for b in targets():
			var keys=tune.track(clip(),b)
			for key in keys.keys():
				if (page==2)==(key==-1):keys.erase(key)
	refresh()

func undo(redo):
	tune.undo(redo)
	note.text="已重做" if redo else "已撤销"
	refresh()

func save():
	note.text="已保存本角色的自调和当前选择" if tune.save_current() else "保存失败 · 请检查体型配置文件"
