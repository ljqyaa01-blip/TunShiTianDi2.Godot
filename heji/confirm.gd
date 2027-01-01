extends CanvasLayer
## 返回选游戏确认框：原版边框字体，按 1280×720 画布缩放，
## 手指直点 + 虚拟摇杆/A/B 都能选；不暂停游戏，音乐照常。

const Cheats = preload("res://heji/cheats.gd")
const FONT_PATH := "res://assets/fonts/pixel_hans.ttf"
const BOARD_PATH := "res://assets/ui/board.png"
const GOLD := Color(0.85, 0.70, 0.35)
const GOLD_LIGHT := Color(0.94, 0.84, 0.59)
const WHITE := Color(0.95, 0.94, 0.90)

var _on_yes: Callable
var _on_no: Callable
var _sel := 1 # 默认选「继续游戏」，防手滑
var _buttons: Array = []
var _done := false
var _root: Control
var _held_dir := ""


func ask(text: String, on_yes: Callable, on_no: Callable) -> void:
	_on_yes = on_yes
	_on_no = on_no
	layer = 65
	add_to_group("heji_overlay")
	Cheats.overlay_open = true
	var font: FontFile = load(FONT_PATH)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_root = Control.new()
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var panel := PanelContainer.new()
	panel.size = Vector2(760, 300)
	panel.position = (Vector2(1280, 720) - panel.size) * 0.5
	var board := StyleBoxTexture.new()
	board.texture = load(BOARD_PATH)
	board.set_texture_margin_all(18)
	board.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", board)
	_root.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 36)
	panel.add_child(vbox)
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", WHITE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(label)
	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 40)
	vbox.add_child(hbox)
	for i in 2:
		var b := Button.new()
		b.text = ["确定返回", "继续游戏"][i]
		b.custom_minimum_size = Vector2(260, 72)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", font)
		b.add_theme_font_size_override("font_size", 36)
		b.add_theme_color_override("font_color", WHITE)
		b.pressed.connect(_choose.bind(i))
		hbox.add_child(b)
		_buttons.append(b)
	_fit()
	get_viewport().size_changed.connect(_fit)
	_highlight()


func _fit() -> void:
	if not is_instance_valid(_root):
		return
	var view := get_viewport().get_visible_rect().size
	var k := minf(view.x / 1280.0, view.y / 720.0)
	_root.scale = Vector2.ONE * k
	_root.position = (view - Vector2(1280, 720) * k) * 0.5


func _style(on: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.35, 0.27, 0.10) if on else Color(0.13, 0.14, 0.22)
	s.border_color = GOLD if on else Color(0.35, 0.36, 0.45)
	s.set_border_width_all(3 if on else 2)
	s.set_corner_radius_all(6)
	return s


func _highlight() -> void:
	for i in _buttons.size():
		_buttons[i].add_theme_stylebox_override("normal", _style(i == _sel))
		_buttons[i].add_theme_stylebox_override("hover", _style(i == _sel))
		_buttons[i].add_theme_stylebox_override("pressed", _style(true))
		_buttons[i].add_theme_color_override("font_color",
				GOLD_LIGHT if i == _sel else WHITE)


func _choose(i: int) -> void:
	if _done:
		return
	_done = true
	Cheats.overlay_open = false
	var cb := _on_yes if i == 0 else _on_no
	queue_free()
	if cb.is_valid():
		cb.call()


func handle_key(event: InputEvent) -> void:
	if _done or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_LEFT, KEY_A:
			_sel = 0
		KEY_RIGHT, KEY_D:
			_sel = 1
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Z, KEY_J:
			_choose(_sel)
			return
		KEY_ESCAPE, KEY_X, KEY_K:
			_choose(1)
			return
		_:
			return
	_highlight()


func _process(_delta: float) -> void:
	# 一代虚拟摇杆/A/B 走 Input 动作轮询。
	if _done:
		return
	var now := ""
	if Input.is_action_pressed("move_left"):
		now = "left"
	elif Input.is_action_pressed("move_right"):
		now = "right"
	if now != _held_dir:
		_held_dir = now
		if now == "left":
			_sel = 0
			_highlight()
		elif now == "right":
			_sel = 1
			_highlight()
	if Input.is_action_just_pressed("fc_confirm"):
		_choose(_sel)
	elif Input.is_action_just_pressed("fc_cancel"):
		_choose(1)


func _input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventScreenTouch and event.pressed:
		var local: Vector2 = _root.get_global_transform().affine_inverse() * event.position
		if local.distance_to(Vector2(130, 500)) < 150.0 \
				or local.distance_to(Vector2(1200, 450)) < 110.0 \
				or local.distance_to(Vector2(1100, 540)) < 110.0:
			return
		for i in _buttons.size():
			if _buttons[i].get_global_rect().has_point(event.position):
				_choose(i)
				get_viewport().set_input_as_handled()
				return
		get_viewport().set_input_as_handled()
