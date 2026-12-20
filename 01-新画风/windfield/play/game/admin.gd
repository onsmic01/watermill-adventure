extends ColorRect
signal applied(destination:int,minutes:int,weather_index:int)
const NAMES=["保持当前位置","冒险者小镇","河湾","东岸岔路","西岸","高地","古橡林","北部河谷","东部高原","湖心洲","曲谷","望风崖","长风原","东缓坡"]
var conditions:=OptionButton.new()
var destination:=OptionButton.new()
var hours:=SpinBox.new()
var minutes:=SpinBox.new()
var confirm:=Button.new()
var initial:=0
var enabled:=false
var previous_mouse_mode:=Input.MOUSE_MODE_HIDDEN
var toggle:=CheckButton.new()
var settings:=VBoxContainer.new()
var layout:=VBoxContainer.new()

func _ready():
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color=Color("06101577")
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	center.add_child(panel)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("102522fa")
	style.border_color=Color("dab674")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(25)
	panel.add_theme_stylebox_override("panel",style)
	panel.add_child(layout)
	layout.add_theme_constant_override("separation",14)
	var box:=settings
	box.add_theme_constant_override("separation",14)
	var theme_ui:=Theme.new()
	theme_ui.default_font_size=17
	panel.theme=theme_ui
	var title:=Label.new()
	title.text="场景管理"
	title.add_theme_font_size_override("font_size",23)
	title.add_theme_color_override("font_color",Color("ffda92"))
	layout.add_child(title)
	toggle.text="管理模式"
	toggle.custom_minimum_size=Vector2(350,38)
	toggle.toggled.connect(settings.set_visible)
	layout.add_child(toggle)
	layout.add_child(settings)
	var row:=line(box,"传送地点")
	for n in NAMES: destination.add_item(n)
	destination.custom_minimum_size=Vector2(246,38)
	row.add_child(destination)
	row=line(box,"场景天气")
	for n in preload("res://weather.gd").NAMES: conditions.add_item(n)
	conditions.custom_minimum_size=Vector2(246,38)
	row.add_child(conditions)
	row=line(box,"游戏时间")
	for clock in [hours,minutes]:
		clock.max_value=23 if clock==hours else 59
		clock.suffix="时" if clock==hours else "分"
		clock.custom_minimum_size=Vector2(117,38)
		row.add_child(clock)
	row=line(box,"快速选择")
	for i in 4:
		var b=Button.new()
		b.text=["黎明","正午","黄昏","夜晚"][i]
		b.custom_minimum_size=Vector2(53,34)
		b.pressed.connect(set_time.bind([309,720,1131,1320][i]))
		row.add_child(b)
	var actions:=HBoxContainer.new()
	layout.add_child(actions)
	actions.alignment=BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation",12)
	var cancel:=Button.new()
	cancel.text="取消"
	cancel.pressed.connect(close)
	confirm.text="应用"
	confirm.pressed.connect(apply_selection)
	for b in [cancel,confirm]:
		b.custom_minimum_size=Vector2(116,40)
		actions.add_child(b)
	confirm.add_theme_color_override("font_color",Color("ffda92"))

func add_studio_entry(open_editor:Callable):
	var entry:=Button.new()
	entry.name="StudioEntry"
	entry.text="建筑与场景编辑器    F9"
	entry.custom_minimum_size=Vector2(350,40)
	entry.add_theme_color_override("font_color",Color("9fe4b6"))
	entry.pressed.connect(func():
		close()
		open_editor.call()
	)
	layout.add_child(entry)
	layout.move_child(entry,1)

func line(box,caption)->HBoxContainer:
	var row=HBoxContainer.new()
	box.add_child(row)
	row.add_theme_constant_override("separation",12)
	var label=Label.new()
	label.text=caption
	label.custom_minimum_size.x=92
	row.add_child(label)
	return row

func set_time(value:int):
	hours.value=value/60
	minutes.value=value%60

func open(hour:float,mode:int):
	previous_mouse_mode=Input.mouse_mode
	toggle.button_pressed=enabled
	settings.visible=enabled
	conditions.select(mode)
	initial=int(hour*60.)
	destination.select(0)
	set_time(initial)
	show()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func close():
	hide()
	Input.mouse_mode=previous_mouse_mode

func apply_selection():
	enabled=toggle.button_pressed
	if not enabled:
		close()
		applied.emit(0,-1,0)
		return
	if hours.get_line_edit().has_focus(): hours.apply()
	if minutes.get_line_edit().has_focus(): minutes.apply()
	var value=int(hours.value*60+minutes.value)
	close()
	applied.emit(destination.selected,value if value!=initial else -1,conditions.selected)



