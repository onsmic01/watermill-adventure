extends Control

var lab
var data
var pane:Panel
var toolbar:Panel
var categories=[]
var labels=[]
var sliders=[]
var numbers=[]
var slots=[]
var views=[]
var status:Label
var badge:Label
var history=[]
var future=[]
var drag_start=PackedInt32Array()
var chosen:=1
var tab:=0
var original:=false
var turning:=false
var size_y:=.90
var restore_state=[]
var hidden_scenery=[]
var saved_values=PackedInt32Array()
var undo_button:Button
var redo_button:Button

func setup(owner_lab):
	lab=owner_lab
	data=lab.hero.sculpt
	chosen=data.slot
	saved_values=data.current.duplicate()
	mouse_filter=MOUSE_FILTER_IGNORE
	pane=lab.panel(self,Rect2(0,0,450,684))
	lab.label_at(pane,"露娜  /  面部调整",22,12,265,38,22)
	undo_button=lab.button(pane,"撤销",286,17,67,31,undo,14)
	redo_button=lab.button(pane,"重做",361,17,67,31,redo,14)
	for i in 6:
		categories.append(lab.button(pane,data.GROUPS[i],22+(i%3)*137,63+int(i/3)*39,131,33,select_tab.bind(i)))
	for row in 8:
		var y=151+row*42
		labels.append(lab.label_at(pane,"",22,y,95,32,15))
		var slider=HSlider.new()
		slider.position=Vector2(124,y+1)
		slider.size=Vector2(206,30)
		slider.min_value=-100
		slider.max_value=100
		slider.step=1
		slider.tick_count=3
		slider.scrollable=false
		slider.focus_mode=FOCUS_NONE
		slider.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		slider.add_theme_stylebox_override("slider",lab.box(lab.GREEN,3))
		slider.add_theme_stylebox_override("grabber_area",lab.box(lab.GOLD,3))
		slider.add_theme_stylebox_override("grabber_area_highlight",lab.box(lab.IVORY,3))
		pane.add_child(slider)
		sliders.append(slider)
		slider.drag_started.connect(begin_drag)
		slider.drag_ended.connect(end_drag)
		slider.value_changed.connect(change.bind(row))
		var value=lab.label_at(pane,"",330,y,49,32,15,lab.GOLD)
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		numbers.append(value)
		lab.button(pane,"归零",382,y+2,46,28,reset_one.bind(row),12)
	lab.button(pane,"本组归零",22,496,128,34,reset.bind(false),14)
	lab.button(pane,"全部归零",160,496,128,34,reset.bind(true),14)
	var compare=lab.button(pane,"按住看原版",298,496,130,34,func():pass,14)
	compare.button_down.connect(compare_to.bind(true))
	compare.button_up.connect(compare_to.bind(false))
	status=lab.label_at(pane,"",22,539,406,26,14,lab.TEAL)
	for i in 3:
		slots.append(lab.button(pane,"",22+i*88,573,81,34,select_slot.bind(i+1),13))
	lab.button(pane,"读取",288,573,140,34,read,14)
	lab.button(pane,"返回实验室",22,624,156,42,leave)
	var save=lab.button(pane,"保存并应用",188,624,240,42,save_face,16)
	lab.paint(save,true)
	toolbar=lab.panel(self,Rect2(0,0,574,86))
	for i in 5:
		views.append(lab.button(toolbar,["左侧","左斜","正面","右斜","右侧"][i],12+90*i,10,84,34,view.bind(i),14))
	lab.button(toolbar,"视角复位",465,10,97,34,reset_camera,14)
	lab.label_at(toolbar,"拖动旋转     滚轮缩放     Ctrl+Z 撤销     按住空格对比原版",35,48,520,28,14,lab.TEAL)
	badge=lab.label_at(self,"",24,22,470,36,17,lab.IVORY)
	badge.add_theme_constant_override("outline_size",6)
	hide()

func arrange():
	var area=get_viewport_rect().size/lab.scale
	pane.position=Vector2(area.x-468,(area.y-684.)*.5)
	toolbar.position=Vector2((area.x-468-574)*.5,area.y-105.)

var preview_head:MeshInstance3D
var standard_head:Mesh
var portrait

func enter():
	if visible:return
	restore_state=[lab.selected,lab.clock,lab.playing,lab.angle,lab.tilt,lab.zoom,lab.clean,lab.skeleton_on,lab.hero.index]
	if lab.hero.index!=1:lab.swap()
	if portrait:portrait.detach()
	preview_head=lab.hero.model.find_child("LunaHead",true,false)
	standard_head=preview_head.mesh
	if portrait:portrait.enter()
	if not lab.clean:lab.toggle_clean()
	if lab.skeleton_on:lab.show_bones()
	for node in [lab.world.land.grove]+lab.world.land.grass_tiles:
		if node.visible:
			node.hide()
			hidden_scenery.append(node)
	lab.dragging=false
	lab.scrubbing=false
	lab.start(lab.moves.find_custom(func(m):return m.id=="Idle"))
	lab.entry.clear()
	lab.clock=.1
	lab.playing=false
	show()
	arrange()
	reset_camera()
	select_tab(tab)
	lab.draw_pose()

func leave():
	compare_to(false)
	if portrait:portrait.leave()
	preview_head.mesh=standard_head
	preview_head.set_surface_override_material(0,data.material)
	preview_head=null
	standard_head=null
	turning=false
	for node in hidden_scenery:node.show()
	hidden_scenery.clear()
	hide()
	var s=restore_state
	if lab.hero.index!=s[8]:lab.swap()
	lab.sync_luna()
	lab.start(s[0])
	lab.entry.clear()
	lab.clock=s[1]
	lab.playing=s[2]
	lab.angle=s[3]
	lab.tilt=s[4]
	lab.zoom=s[5]
	if lab.clean!=s[6]:lab.toggle_clean()
	if lab.skeleton_on!=s[7]:lab.show_bones()
	lab.draw_pose()

func camera(cam):
	var area=get_viewport_rect().size/lab.scale
	cam.size=size_y
	cam.rotation_degrees=Vector3(lab.tilt,0,0)
	var rig=lab.hero.rig
	var head=rig.global_transform*rig.get_bone_global_pose(lab.hero.head_bone).origin
	if portrait:
		portrait.frame(cam,head,area)
		return
	var focus=head+Vector3.UP*.083
	cam.position=focus+cam.basis.z*35.+cam.basis.x*(size_y*234./area.y)+cam.basis.y*(size_y*.042)

func select_tab(i):
	tab=i
	for k in 6:lab.paint(categories[k],k==tab)
	refresh()

func refresh():
	var locked:bool=portrait!=null and not portrait.active
	for control in pane.get_children():
		if control is Button and control.text!="返回实验室":control.disabled=locked
	for slider in sliders:slider.editable=not locked
	for row in 8:
		labels[row].text=data.LABELS[tab][row]
		var v=data.current[tab*8+row]
		sliders[row].set_value_no_signal(v)
		numbers[row].text=str(v)
	select_slot(chosen)
	undo_button.disabled=locked or history.is_empty()
	redo_button.disabled=locked or future.is_empty()
	badge.text="高精度基础脸" if original else ("高精度预览   ·   尚未保存" if data.current!=saved_values else "露娜   ·   高精度三维预览")
	if portrait and portrait.active:
		badge.text="复刻基础脸" if original else "露娜   ·   参考图复刻"+("   ·   尚未保存" if data.current!=saved_values else "")
	elif locked:
		badge.text="露娜   ·   白毛4   ·   原模型预览"
		status.text="白毛4 保持原貌，切换至复刻脸后可调整参数"

func select_slot(i):
	chosen=i
	for j in 3:
		var used=data.read_slot(j+1).size()>0
		slots[j].text="方案 %d"%[j+1]+("  •" if used else "")
		lab.paint(slots[j],j+1==chosen)
	status.text="方案 %d   ·   "%chosen+("已有存档，保存将覆盖该方案" if data.read_slot(chosen).size() else "空存档，保存后下次启动自动使用")
	if portrait and portrait.active:
		status.text="方案 %d   ·   "%chosen+("将覆盖已有参数" if data.read_slot(chosen).size() else "空存档")+"，返回实验室可预览动作"

func record(old):
	if old==data.current:return
	history.append(old)
	if history.size()>100:history.pop_front()
	future.clear()

func begin_drag():
	drag_start=data.current.duplicate()

func end_drag(_changed):
	if drag_start.size():record(drag_start)
	drag_start=PackedInt32Array()
	refresh()

func change(value,row):
	var old=data.current.duplicate() if drag_start.is_empty() else drag_start
	data.current[tab*8+row]=int(value)
	if drag_start.is_empty():record(old)
	data.apply(original)
	refresh()

func reset_one(row):
	change(0,row)

func reset(all):
	var old=data.current.duplicate()
	if all:data.current.fill(0)
	else:
		for i in 8:data.current[tab*8+i]=0
	record(old)
	data.apply(original)
	refresh()

func undo():
	if history.is_empty():return
	future.append(data.current.duplicate())
	data.current=history.pop_back()
	data.apply(original)
	refresh()

func redo():
	if future.is_empty():return
	history.append(data.current.duplicate())
	data.current=future.pop_back()
	data.apply(original)
	refresh()

func compare_to(on):
	original=on
	data.apply(original)
	refresh()

func read():
	var values=data.read_slot(chosen)
	if values.is_empty():
		status.text="方案 %d 还没有保存过"%chosen
		return
	record_if_different(values)
	status.text="已读取方案 %d，保存后设为启动造型"%chosen

func record_if_different(values):
	var old=data.current.duplicate()
	data.current=values
	record(old)
	data.apply(original)
	refresh()

func save_face():
	if not data.save_slot(chosen):
		status.text="保存失败，请检查本地目录写入权限"
		return
	saved_values=data.current.duplicate()
	refresh()
	status.text="已保存方案 %d，下次启动自动使用"%chosen
	if portrait and portrait.active:status.text="已保存复刻脸方案 %d，默认头型仍为白毛4"%chosen

func view(i):
	lab.angle=(i-2)*PI*.25
	lab.tilt=-4.
	if portrait:lab.tilt=0.
	for j in 5:lab.paint(views[j],j==i)

func reset_camera():
	size_y=.74 if portrait else .90
	view(2)

func handle(e):
	if e is InputEventKey and not e.echo:
		if e.keycode==KEY_SPACE:compare_to(e.pressed)
		if e.pressed:
			if e.keycode in [KEY_ESCAPE,KEY_V]:leave()
			elif portrait and not portrait.active and e.ctrl_pressed:return true
			elif e.ctrl_pressed and e.keycode==KEY_Z:undo()
			elif e.ctrl_pressed and e.keycode==KEY_Y:redo()
			elif e.ctrl_pressed and e.keycode==KEY_S:save_face()
			elif e.keycode in [KEY_F11,KEY_F]:return false
	if e is InputEventMouseButton:
		if not e.pressed and e.button_index==MOUSE_BUTTON_LEFT:turning=false
		if e.pressed and get_viewport().gui_get_hovered_control()==null:
			if e.button_index==MOUSE_BUTTON_LEFT:turning=true
			if e.button_index==MOUSE_BUTTON_WHEEL_UP:size_y=maxf(.43,size_y*.90)
			if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:size_y=minf(2.2,size_y/.90)
	if e is InputEventMouseMotion and turning:
		lab.angle+=e.relative.x*.008
		lab.tilt=clampf(lab.tilt-e.relative.y*.16,-55.,40.)
		for b in views:lab.paint(b,false)
	return true
