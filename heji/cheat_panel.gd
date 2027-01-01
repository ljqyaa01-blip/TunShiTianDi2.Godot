extends CanvasLayer
## 合集金手指面板：两代共用，沿用作者原版边框（board.png）和点阵字体，
## 大小按游戏菜单的 1280×720 画布等比缩放，手指直点 + 虚拟摇杆/A/B 都能用。
## 打开时不暂停游戏：音乐照常放，游戏本体输入由 overlay_open 拦住。
## game: 1=一代 2=二代 0=选游戏画面（金钱/恢复不可用）

const Cheats = preload("res://heji/cheats.gd")
const FONT_PATH := "res://assets/fonts/pixel_hans.ttf"
const BOARD_PATH := "res://assets/ui/board.png"
const CURSOR_PATH := "res://assets/ui/cursor.png"

const GOLD := Color(0.85, 0.70, 0.35)
const GOLD_LIGHT := Color(0.94, 0.84, 0.59)
const INK := Color(0.10, 0.11, 0.20, 0.92)
const WHITE := Color(0.95, 0.94, 0.90)
const DIM := Color(0.62, 0.63, 0.68)

var _game := 0
var _callbacks := {}
var _font: FontFile
var _root: Control
var _rows: Array = []
var _row_nodes: Array = []
var _cursors: Array = []
var _sel_row := 0
var _sel_col := 0
var _closed := false
var _back_btn: Button
var _repeat := 0.0
var _held_dir := ""


func open(game: int, callbacks: Dictionary) -> void:
	_game = game
	_callbacks = callbacks
	layer = 64
	add_to_group("heji_overlay")
	Cheats.overlay_open = true
	_font = load(FONT_PATH)
	_build()
	_fit()
	get_viewport().size_changed.connect(_fit)
	_refresh()
	_highlight()


func _fit() -> void:
	if not is_instance_valid(_root):
		return
	var view := get_viewport().get_visible_rect().size
	var k := minf(view.x / 1280.0, view.y / 720.0)
	_root.scale = Vector2.ONE * k
	_root.position = (view - Vector2(1280, 720) * k) * 0.5


func _style(bg: Color, border: Color, width := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(4)
	return s


func _label(text: String, size: int, color := WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, size := 28) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", WHITE)
	b.add_theme_color_override("font_hover_color", GOLD_LIGHT)
	b.add_theme_color_override("font_disabled_color", DIM)
	b.add_theme_stylebox_override("normal", _style(INK, Color(0.35, 0.36, 0.45)))
	b.add_theme_stylebox_override("hover", _style(INK, GOLD))
	b.add_theme_stylebox_override("pressed", _style(Color(0.35, 0.27, 0.10), GOLD, 3))
	b.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), GOLD, 3))
	b.add_theme_stylebox_override("disabled", _style(INK, Color(0.25, 0.25, 0.3)))
	b.focus_mode = Control.FOCUS_NONE
	return b


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_root = Control.new()
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var defs := _row_defs()
	var row_h := 42.0
	var panel := PanelContainer.new()
	panel.position = Vector2(50, 24)
	panel.size = Vector2(1180, 672)
	var board := StyleBoxTexture.new()
	board.texture = load(BOARD_PATH)
	board.set_texture_margin_all(18)
	board.set_content_margin_all(30)
	panel.add_theme_stylebox_override("panel", board)
	_root.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)
	var head := HBoxContainer.new()
	var back := _button("← 返回", 26)
	back.custom_minimum_size = Vector2(150, 46)
	back.pressed.connect(close)
	_back_btn = back
	head.add_child(back)
	var title := _label("金手指", 42, GOLD_LIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(title)
	var gen := _label({0: "", 1: "第一代", 2: "第二代"}[_game], 26, DIM)
	gen.custom_minimum_size = Vector2(150, 46)
	gen.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gen.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(gen)
	vbox.add_child(head)
	for def in defs:
		vbox.add_child(_build_row(def, row_h))
	var foot := _label("摇杆上下左右移动 · A 确认 · B 返回 · 手指也能点", 22, DIM)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(foot)


func _row_defs() -> Array:
	var defs := [
		{"kind": "action", "key": "add_gold", "name": "金钱", "text": "+99999"},
	]
	if _game == 1:
		defs.append({"kind": "toggle", "key": "no_food", "name": "兵粮不消耗"})
	defs.append({"kind": "mult", "key": "xp_mult", "name": "经验倍率"})
	defs.append({"kind": "mult", "key": "gold_mult", "name": "金钱倍率"})
	if _game == 1:
		defs.append({"kind": "mult", "key": "food_mult", "name": "兵粮倍率"})
	defs.append({"kind": "action", "key": "heal", "name": "全队恢复", "text": "恢复"})
	defs.append({"kind": "toggle", "key": "one_hit", "name": "一击必杀"})
	defs.append({"kind": "toggle", "key": "free_tactics", "name": "计策无限用"})
	defs.append({"kind": "toggle", "key": "no_encounter", "name": "关随机遇敌"})
	defs.append({"kind": "toggle", "key": "noclip", "name": "穿墙"})
	defs.append({"kind": "choice", "key": "encounter_rate", "name": "遇敌率",
			"values": [0, 1, 2], "texts": ["低", "正常", "高"]})
	defs.append({"kind": "toggle", "key": "fast_march", "name": "行军加速"})
	return defs


func _build_row(def: Dictionary, row_h: float) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = row_h
	row.add_theme_constant_override("separation", 10)
	var cursor := TextureRect.new()
	cursor.texture = load(CURSOR_PATH)
	cursor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cursor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cursor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cursor.custom_minimum_size = Vector2(34, row_h)
	cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cursor)
	_cursors.append(cursor)
	var name := _label(def.name, 31)
	name.custom_minimum_size = Vector2(290, row_h)
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var entry := {"def": def, "buttons": [], "name_label": name}
	match def.kind:
		"action":
			var b := _button(def.text)
			b.custom_minimum_size = Vector2(240, row_h - 4)
			b.disabled = _game == 0 or not _callbacks.has(def.key)
			if b.disabled and _game == 0:
				b.text = "进游戏后可用"
				b.add_theme_font_size_override("font_size", 24)
			b.pressed.connect(_on_action.bind(def.key))
			row.add_child(b)
			entry.buttons.append(b)
		"toggle":
			var b := _button("关")
			b.custom_minimum_size = Vector2(240, row_h - 4)
			b.pressed.connect(_on_toggle.bind(def.key))
			row.add_child(b)
			entry.buttons.append(b)
		"mult":
			for v in Cheats.MULTS:
				var b := _button("×%d" % v)
				b.custom_minimum_size = Vector2(118, row_h - 4)
				b.pressed.connect(_on_set.bind(def.key, v))
				row.add_child(b)
				entry.buttons.append(b)
		"choice":
			for i in def.values.size():
				var b := _button(def.texts[i])
				b.custom_minimum_size = Vector2(158, row_h - 4)
				b.pressed.connect(_on_set.bind(def.key, def.values[i]))
				row.add_child(b)
				entry.buttons.append(b)
	_rows.append(entry)
	_row_nodes.append(row)
	return row


func _apply() -> void:
	if _callbacks.has("apply"):
		_callbacks.apply.call()


func _on_action(key: String) -> void:
	if _callbacks.has(key):
		_callbacks[key].call()
	_refresh()


func _on_toggle(key: String) -> void:
	Cheats.set_value(key, not Cheats.flag(key))
	_apply()
	_refresh()


func _on_set(key: String, value) -> void:
	Cheats.set_value(key, value)
	_apply()
	_refresh()


func _refresh() -> void:
	for entry in _rows:
		var def: Dictionary = entry.def
		match def.kind:
			"toggle":
				var on := Cheats.flag(def.key)
				var b: Button = entry.buttons[0]
				b.text = "开" if on else "关"
				_mark(b, on)
			"mult":
				var cur := Cheats.mult(def.key)
				for i in entry.buttons.size():
					_mark(entry.buttons[i], Cheats.MULTS[i] == cur)
			"choice":
				var cur := int(Cheats.get_value(def.key))
				for i in entry.buttons.size():
					_mark(entry.buttons[i], def.values[i] == cur)


func _mark(b: Button, on: bool) -> void:
	b.add_theme_stylebox_override("normal",
			_style(Color(0.35, 0.27, 0.10) if on else INK,
					GOLD if on else Color(0.35, 0.36, 0.45), 3 if on else 2))
	b.add_theme_color_override("font_color", GOLD_LIGHT if on else WHITE)


func _highlight() -> void:
	for r in _rows.size():
		_cursors[r].modulate = Color.WHITE if r == _sel_row else Color(1, 1, 1, 0)
		_rows[r].name_label.add_theme_color_override("font_color",
				GOLD_LIGHT if r == _sel_row else WHITE)
		for c in _rows[r].buttons.size():
			var b: Button = _rows[r].buttons[c]
			b.modulate = Color(1.3, 1.25, 1.1) if r == _sel_row and c == _sel_col else Color.WHITE


func _move(dr: int, dc: int) -> void:
	if dr != 0:
		_sel_row = wrapi(_sel_row + dr, 0, _rows.size())
		_sel_col = mini(_sel_col, _rows[_sel_row].buttons.size() - 1)
	if dc != 0:
		_sel_col = wrapi(_sel_col + dc, 0, _rows[_sel_row].buttons.size())
	_highlight()


func _confirm() -> void:
	var b: Button = _rows[_sel_row].buttons[_sel_col]
	if not b.disabled:
		b.pressed.emit()


## 二代虚拟摇杆/A/B 和键盘都经这里进来（front.handle 转交）。
func handle_key(event: InputEvent) -> void:
	if _closed or not event is InputEventKey or not event.pressed:
		return
	match event.keycode:
		KEY_UP, KEY_W:
			_move(-1, 0)
		KEY_DOWN, KEY_S:
			_move(1, 0)
		KEY_LEFT, KEY_A:
			if not event.echo:
				_move(0, -1)
		KEY_RIGHT, KEY_D:
			if not event.echo:
				_move(0, 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Z, KEY_J:
			if not event.echo:
				_confirm()
		KEY_ESCAPE, KEY_X, KEY_K:
			if not event.echo:
				close()


func _process(delta: float) -> void:
	# 一代虚拟摇杆/A/B 走 Input 动作，这里轮询；按住方向连走。
	if _closed or _game != 1:
		return
	var dirs := {"move_up": Vector2i(-1, 0), "move_down": Vector2i(1, 0),
			"move_left": Vector2i(0, -1), "move_right": Vector2i(0, 1)}
	var now := ""
	for action in dirs:
		if Input.is_action_pressed(action):
			now = action
			break
	if now != _held_dir:
		_held_dir = now
		_repeat = 0.36
		if now != "":
			_move(dirs[now].x, dirs[now].y)
	elif now != "":
		_repeat -= delta
		if _repeat <= 0.0:
			_repeat = 0.12
			_move(dirs[now].x, dirs[now].y)
	if Input.is_action_just_pressed("fc_confirm"):
		_confirm()
	if Input.is_action_just_pressed("fc_cancel"):
		close()


func _over_virtual_keys(point: Vector2) -> bool:
	# 摇杆和 A/B 在画面下角，那里的触点交给虚拟按键，不当面板点选。
	var local: Vector2 = _root.get_global_transform().affine_inverse() * point
	return local.distance_to(Vector2(130, 500)) < 150.0 \
			or local.distance_to(Vector2(1200, 450)) < 110.0 \
			or local.distance_to(Vector2(1100, 540)) < 110.0


func _input(event: InputEvent) -> void:
	if _closed:
		return
	if event is InputEventScreenTouch and event.pressed:
		if _over_virtual_keys(event.position):
			return
		if _back_btn and _back_btn.get_global_rect().has_point(event.position):
			close()
			get_viewport().set_input_as_handled()
			return
		for r in _rows.size():
			for c in _rows[r].buttons.size():
				var b: Button = _rows[r].buttons[c]
				if not b.disabled and b.get_global_rect().has_point(event.position):
					_sel_row = r
					_sel_col = c
					_highlight()
					b.pressed.emit()
					get_viewport().set_input_as_handled()
					return
		get_viewport().set_input_as_handled()
		return
	# 一代键盘已并入动作轮询；二代键盘经 front.handle 转交；
	# 选游戏画面没有游戏本体，这里直接收键盘。
	if _game == 0:
		handle_key(event)


func close() -> void:
	if _closed:
		return
	_closed = true
	Cheats.overlay_open = false
	if _callbacks.has("on_close"):
		_callbacks.on_close.call()
	queue_free()
