class_name PixelUiFont
extends RefCounted
## 字形只在设计字号下栅格化。手机屏幕按整数像素放大，避免同一行笔画粗细不一。

const SMALL: FontFile = preload("res://gen1/assets/ui/pixel/grid_8.otf")
const MEDIUM: FontFile = preload("res://gen1/assets/ui/pixel/grid_10.otf")
const LARGE: FontFile = preload("res://gen1/assets/ui/pixel/grid_12.otf")


static func grid_size(height: float) -> int:
	if height >= 11.0:
		return 12
	return 10 if height >= 9.0 else 8


static func dot_size(ratio: float) -> float:
	if GameDisplay.small_screen():
		return maxf(1.0, floorf(ratio))
	if GameDisplay.touch_enabled:
		return maxf(1.0, ceilf(ratio - 0.5))
	return GameDisplay.art_scale(ratio)


## 每个全角字占用的逻辑宽度。与 HudSection 的实际字号取整一致。
static func full_width(points: int) -> float:
	var view := GameDisplay.render_size()
	var ratio := GameDisplay.frame_rect(view.x, view.y).size.y / GameDisplay.LOGICAL_HEIGHT
	var dot := dot_size(ratio)
	if GameDisplay.small_screen():
		return 12 * dot / ratio
	return grid_size(roundi(points * ratio) / dot) * dot / ratio


## 小屏大字排版是否生效。
static func large_text() -> bool:
	return GameDisplay.small_screen() and GameplaySettings.pixel_font()


## 同一行左侧标题和右侧数值各占多宽。先按 12 点阵放，放不下时两边一起换小一号，互不重叠。
## sample 是这一列可能出现的最长数值，用来让各行字号一致。
static func pair_boxes(row: Rect2i, label: String, value: String, sample := "") -> Array[Rect2i]:
	if not large_text():
		return [row, row]
	var units := [0.0, 0.0]
	for i in 2:
		for c in label if i == 0 else (sample if sample.length() > value.length() else value):
			units[i] += 0.5 if c.unicode_at(0) < 128 else 1.0
	var cell := full_width(9)
	if ceili(units[0] * cell) + ceili(units[1] * cell) + 2 > row.size.x:
		cell *= 10.0 / 12.0
	var left := row
	left.size.x = mini(row.size.x, ceili(units[0] * cell))
	var right := row
	right.size.x = mini(row.size.x - left.size.x, ceili(units[1] * cell))
	right.position.x = row.end.x - right.size.x
	return [left, right]


static func font_for(grid: int) -> FontFile:
	match grid:
		12: return LARGE
		10: return MEDIUM
	return SMALL


static func _text_width(font: Font, grid: int, caption: String, page: String) -> float:
	if page.is_empty():
		return font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, grid).x
	return font.get_multiline_string_size(page, HORIZONTAL_ALIGNMENT_LEFT, -1, grid).x


## bounds 是逻辑坐标。正常 UI 与战斗读数的父节点均以窗口像素为单位。
static func layout(node: Label, caption: String, bounds: Rect2, ratio: float,
		requested_px: float, align: Vector2, page := "") -> void:
	var dot := dot_size(ratio)
	var box := Rect2(bounds.position * ratio, bounds.size * ratio)
	var small := GameDisplay.small_screen()
	# 小屏一律从 12 点阵、整数倍率开始，放不下才逐级缩小。
	var grid := 12 if small else grid_size(requested_px / dot)
	var font := font_for(grid)
	var width := _text_width(font, grid, caption, page)
	# 字格上下各留有空隙，略高于行框时笔画仍在框内。
	while small and grid > 8 and (width * dot > box.size.x + 0.01 or (grid - 1.5) * dot > box.size.y):
		grid -= 2
		font = font_for(grid)
		width = _text_width(font, grid, caption, page)
	if small and grid == 8:
		# 最小点阵仍放不下时降低整数倍率，避免在 1024×768 下反而放大。
		var available := (box.size.x + 0.01) / maxf(width, 1.0)
		dot = clampf(floorf(minf(available, box.size.y / (grid - 1.5))), 1.0, dot)
	while not small and grid > 8 and (width * dot > box.size.x + 0.01 or
			(GameDisplay.touch_enabled and grid * dot > box.size.y + 0.01)):
		grid -= 2
		font = font_for(grid)
		width = _text_width(font, grid, caption, page)
	if GameDisplay.touch_enabled:
		# 高密度小窗先换点阵，再降低整数倍率。窄栏里的长物品名也不能越界。
		var fit := minf((box.size.x + 0.01) / maxf(width, 1.0), (box.size.y + 0.01) / grid)
		dot = clampf(floorf(fit), 1.0, dot)

	# 以场景中心为原点对齐整格，避免居中、右对齐或窗口变宽时产生半格偏移。
	var center: Vector2 = Vector2(GameDisplay.render_size()) * 0.5 - node.get_parent().global_position
	if not page.is_empty():
		width = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, grid).x
	var extent := Vector2(width, grid)
	var origin := box.position + (box.size - extent * dot) * align
	UiSkin.apply_label_font(node, font, grid)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	node.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.scale = Vector2.ONE * dot
	node.position = (origin - center).round() + center if GameDisplay.touch_enabled else center + ((origin - center) / dot).round() * dot
	node.size = extent.max(box.size / dot)
	node.text = caption


## 两套字模的数字上方都留了两格，实际笔画分别高 7 和 8 格。
## 以可见字面贴齐血条的两条边，避免整行字框挤进血条后再次缩小。
static func fit_digits(node: Label, caption: String, bounds: Rect2, ratio: float,
		align: HorizontalAlignment) -> void:
	var grid := 12 if bounds.size.y >= 8 else 10
	var font := font_for(grid)
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, grid).x
	var box := Rect2(bounds.position * ratio, bounds.size * ratio)
	var dot := box.size.y / (8.0 if grid == 12 else 7.0)
	UiSkin.apply_label_font(node, font, grid)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	node.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	node.scale = Vector2(minf(dot, box.size.x / width), dot)
	node.position = box.position - Vector2(0, 2 * dot)
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		node.position.x += box.size.x - width * node.scale.x
	node.size = Vector2(width, grid)
	node.text = caption


static func restore(node: Label) -> void:
	if node.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
		return
	if node.get_theme_font(&"font") not in [SMALL, MEDIUM, LARGE]:
		return
	node.scale = Vector2.ONE
	node.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
	node.remove_theme_font_override(&"font")
