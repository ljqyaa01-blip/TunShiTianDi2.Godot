extends Control
## 合集选游戏画面：左右双卡片，手指直点 + 摇杆/键盘选择。
## 进一代走 gen1/boot，进二代走二代原启动场景；两代菜单里可返回这里。

const CheatPanel = preload("res://heji/cheat_panel.gd")
const FONT_PATH := "res://assets/fonts/pixel_hans.ttf"
const BOARD_PATH := "res://assets/ui/board.png"
const GEN1_SCENE := "res://gen1/game/main/boot.tscn"
const GEN2_SCENE := "res://game/launcher/start.tscn"

const NAVY := Color(0.05, 0.06, 0.14)
const GOLD := Color(0.85, 0.70, 0.35)
const GOLD_LIGHT := Color(0.94, 0.84, 0.59)
const WHITE := Color(0.95, 0.94, 0.90)
const DIM := Color(0.62, 0.63, 0.68)

var _font: FontFile
var _sel := 1 # 0 一代 / 1 二代
var _cards: Array = []
var _panel_open := false
var _cheat_btn: Button


func _ready() -> void:
	_font = load(FONT_PATH)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	_fit()
	get_viewport().size_changed.connect(_fit)
	_highlight()
	_start_music()


func _fit() -> void:
	var view := get_viewport_rect().size
	var k := minf(view.x / 1280.0, view.y / 720.0)
	scale = Vector2.ONE * k
	position = (view - Vector2(1280, 720) * k) * 0.5


func _style(bg: Color, border: Color, width := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(6)
	return s


func _label(text: String, size: int, color := WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = NAVY
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var petals := TextureRect.new()
	petals.texture = load("res://assets/title/petals.png")
	petals.modulate = Color(1, 1, 1, 0.25)
	petals.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	petals.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	petals.set_anchors_preset(Control.PRESET_FULL_RECT)
	petals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(petals)
	var title := _label("吞食天地合集", 64, GOLD_LIGHT)
	title.position = Vector2(0, 24)
	title.size = Vector2(1280, 90)
	add_child(title)
	var line := ColorRect.new()
	line.color = GOLD
	line.position = Vector2(340, 122)
	line.size = Vector2(600, 3)
	add_child(line)
	var cheat := Button.new()
	cheat.text = "金手指"
	cheat.position = Vector2(1090, 34)
	cheat.size = Vector2(150, 56)
	cheat.add_theme_font_override("font", _font)
	cheat.add_theme_font_size_override("font_size", 30)
	cheat.add_theme_color_override("font_color", WHITE)
	cheat.add_theme_stylebox_override("normal", _style(Color(0.13, 0.14, 0.22), Color(0.35, 0.36, 0.45)))
	cheat.add_theme_stylebox_override("hover", _style(Color(0.13, 0.14, 0.22), GOLD))
	cheat.focus_mode = Control.FOCUS_NONE
	cheat.pressed.connect(_open_cheats)
	_cheat_btn = cheat
	add_child(cheat)
	_cards.append(_card(90, "res://heji/gen1_logo.png", "吞食天地 第一代", "八章战役", 0))
	_cards.append(_card(670, "res://heji/gen2_logo.png", "吞食天地2 诸葛孔明传",
			"六章主线 + 通关后伐吴", 1))
	var hint := _label("点卡片进入游戏 · 摇杆也能选", 28, DIM)
	hint.position = Vector2(0, 640)
	hint.size = Vector2(1280, 44)
	add_child(hint)


func _card(x: float, logo_path: String, title: String, sub: String, index: int) -> Button:
	var card := Button.new()
	card.position = Vector2(x, 150)
	card.size = Vector2(520, 440)
	card.focus_mode = Control.FOCUS_NONE
	card.clip_contents = true
	card.pressed.connect(_enter.bind(index))
	card.mouse_entered.connect(func() -> void:
		_sel = index
		_highlight())
	add_child(card)
	var logo := TextureRect.new()
	logo.texture = load(logo_path)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.position = Vector2(20, 40)
	logo.size = Vector2(480, 240)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(logo)
	var name := _label(title, 40)
	name.position = Vector2(0, 310)
	name.size = Vector2(520, 56)
	card.add_child(name)
	var sub_l := _label(sub, 28, DIM)
	sub_l.position = Vector2(0, 372)
	sub_l.size = Vector2(520, 42)
	card.add_child(sub_l)
	return card


func _highlight() -> void:
	for i in _cards.size():
		_cards[i].pivot_offset = _cards[i].size * 0.5
		_cards[i].scale = Vector2.ONE * (1.03 if i == _sel else 0.99)
		_cards[i].modulate = Color(1.08, 1.05, 1.0) if i == _sel else Color(0.82, 0.82, 0.88)
		var card: Button = _cards[i]
		var board := StyleBoxTexture.new()
		board.texture = load(BOARD_PATH)
		board.set_texture_margin_all(18)
		if i == _sel:
			board.modulate_color = Color(1.5, 1.25, 0.7)
		card.add_theme_stylebox_override("normal", board)
		card.add_theme_stylebox_override("hover", board)
		card.add_theme_stylebox_override("pressed", board)
		card.add_theme_stylebox_override("focus", board)


func _open_cheats() -> void:
	if _panel_open:
		return
	_panel_open = true
	var panel = CheatPanel.new()
	add_child(panel)
	panel.open(0, {"on_close": func() -> void: _panel_open = false})


func _enter(index: int) -> void:
	if _panel_open:
		return
	get_tree().change_scene_to_file(GEN1_SCENE if index == 0 else GEN2_SCENE)


func _input(event: InputEvent) -> void:
	if _panel_open:
		return
	if event is InputEventScreenTouch and event.pressed:
		if _cheat_btn.get_global_rect().has_point(event.position):
			_open_cheats()
			return
		for i in _cards.size():
			if _cards[i].get_global_rect().has_point(event.position):
				_sel = i
				_highlight()
				_enter(i)
				return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_A:
				_sel = 0
				_highlight()
			KEY_RIGHT, KEY_D:
				_sel = 1
				_highlight()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Z, KEY_J:
				_enter(_sel)


func _start_music() -> void:
	# 选游戏画面放二代标题曲。返回选游戏时二代的音乐节点还在根上，
	# 直接复用它换回标题曲，避免两首叠在一起；首次打开则新建一个
	# 挂在自己身上，进游戏换场景时自动停掉，不和游戏里的音乐打架。
	var existing = get_tree().root.get_node_or_null("Music")
	if existing != null and existing.has_method("audition"):
		existing.audition(0)
		return
	var music = preload("res://game/audio/music.tscn").instantiate()
	add_child(music)
	music.audition(0)
