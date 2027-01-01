extends CanvasLayer
## 合集金手指面板：两代共用同一套样子，手指直点 + 摇杆/键盘选择。
## 用法：var panel = preload("res://heji/cheat_panel.gd").new()
##       add_child(panel); panel.open(game, callbacks)
## game: 1=一代 2=二代 0=选游戏画面（金钱/恢复不可用）
## callbacks: {"add_gold": Callable, "heal": Callable, "apply": Callable}
## apply 在任意设置改动后调用，由各代把设置同步进自己原有系统。

const Cheats = preload("res://heji/cheats.gd")
const FONT_PATH := "res://assets/fonts/pixel_hans.ttf"
const BOARD_PATH := "res://assets/ui/board.png"

const NAVY := Color(0.05, 0.06, 0.14, 0.97)
const GOLD := Color(0.85, 0.70, 0.35)
const GOLD_LIGHT := Color(0.94, 0.84, 0.59)
const INK := Color(0.13, 0.14, 0.22)
const WHITE := Color(0.95, 0.94, 0.90)
const DIM := Color(0.62, 0.63, 0.68)

var _game := 0
var _callbacks := {}
var _font: FontFile
var _root: Control
var _rows: Array = [] # {kind, key, buttons:[Button], values:[]}
var _sel_row := 0
var _sel_col := 0
var _closed := false
var _back_btn: Button


func open(game: int, callbacks: Dictionary) -> void:
	_game = game
	_callbacks = callbacks
	layer = 64
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_font = load(FONT_PATH)
	_build()
	_refresh()
	_highlight()


func _style(bg: Color, border: Color, width := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(6)
	return s


func _label(text: String, size: int, color := WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, size := 30) -> Button:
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
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var view := get_viewport().get_visible_rect().size
	var panel_w := minf(980.0, view.x - 40.0)
	var row_h := 52.0
	var defs := _row_defs()
	var panel_h := 120.0 + defs.size() * (row_h + 3.0) + 64.0
	var panel := PanelContainer.new()
	panel.position = Vector2((view.x - panel_w) * 0.5, maxf(10.0, (view.y - panel_h) * 0.5))
	panel.size = Vector2(panel_w, panel_h)
	var board := StyleBoxTexture.new()
	board.texture = load(BOARD_PATH)
	board.set_texture_margin_all(18)
	board.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", board)
	_root.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	panel.add_child(vbox)
	var head := HBoxContainer.new()
	var back := _button("← 返回", 28)
	back.custom_minimum_size = Vector2(150, 48)
	back.pressed.connect(close)
	_back_btn = back
	head.add_child(back)
	var title := _label("金手指", 44, GOLD_LIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(title)
	var gen := _label({0: "", 1: "第一代", 2: "第二代"}[_game], 28, DIM)
	gen.custom_minimum_size = Vector2(150, 48)
	gen.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(gen)
	vbox.add_child(head)
	for def in defs:
		vbox.add_child(_build_row(def, row_h))
	var foot := _label("手指点选 · 摇杆上下左右移动 · 确认键切换 · 返回键关闭", 22, DIM)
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
	row.custom_minimum_size.y = row_h - 4
	row.add_theme_constant_override("separation", 10)
	var name := _label(def.name, 32)
	name.custom_minimum_size = Vector2(300, row_h - 4)
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var entry := {"def": def, "buttons": []}
	match def.kind:
		"action":
			var b := _button(def.text)
			b.custom_minimum_size = Vector2(230, row_h - 6)
			b.disabled = _game == 0 or not _callbacks.has(def.key)
			if b.disabled and _game == 0:
				b.text = "进游戏后可用"
				b.add_theme_font_size_override("font_size", 24)
			b.pressed.connect(_on_action.bind(def.key))
			row.add_child(b)
			entry.buttons.append(b)
		"toggle":
			var b := _button("关")
			b.custom_minimum_size = Vector2(230, row_h - 6)
			b.pressed.connect(_on_toggle.bind(def.key))
			row.add_child(b)
			entry.buttons.append(b)
		"mult":
			for v in Cheats.MULTS:
				var b := _button("×%d" % v)
				b.custom_minimum_size = Vector2(112, row_h - 6)
				b.pressed.connect(_on_set.bind(def.key, v))
				row.add_child(b)
				entry.buttons.append(b)
		"choice":
			for i in def.values.size():
				var b := _button(def.texts[i])
				b.custom_minimum_size = Vector2(150, row_h - 6)
				b.pressed.connect(_on_set.bind(def.key, def.values[i]))
				row.add_child(b)
				entry.buttons.append(b)
	_rows.append(entry)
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
				b.add_theme_stylebox_override("normal",
						_style(Color(0.35, 0.27, 0.10) if on else INK,
								GOLD if on else Color(0.35, 0.36, 0.45),
								3 if on else 2))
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
		for c in _rows[r].buttons.size():
			var b: Button = _rows[r].buttons[c]
			b.modulate = Color(1.25, 1.25, 1.25) if r == _sel_row and c == _sel_col else Color.WHITE


func _input(event: InputEvent) -> void:
	if _closed:
		return
	if event is InputEventScreenTouch and event.pressed:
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
		# 点面板外不关闭，防止误触；返回按钮在左上角
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var handled := true
		match event.keycode:
			KEY_UP, KEY_W:
				_sel_row = wrapi(_sel_row - 1, 0, _rows.size())
				_sel_col = mini(_sel_col, _rows[_sel_row].buttons.size() - 1)
			KEY_DOWN, KEY_S:
				_sel_row = wrapi(_sel_row + 1, 0, _rows.size())
				_sel_col = mini(_sel_col, _rows[_sel_row].buttons.size() - 1)
			KEY_LEFT, KEY_A:
				_sel_col = wrapi(_sel_col - 1, 0, _rows[_sel_row].buttons.size())
			KEY_RIGHT, KEY_D:
				_sel_col = wrapi(_sel_col + 1, 0, _rows[_sel_row].buttons.size())
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Z, KEY_J:
				var b: Button = _rows[_sel_row].buttons[_sel_col]
				if not b.disabled:
					b.pressed.emit()
			KEY_ESCAPE, KEY_X, KEY_K:
				close()
			_:
				handled = false
		if handled:
			_highlight()
			get_viewport().set_input_as_handled()


func close() -> void:
	if _closed:
		return
	_closed = true
	get_tree().paused = false
	if _callbacks.has("on_close"):
		_callbacks.on_close.call()
	queue_free()
