extends Control
## 대화 상자: 하단 말풍선(초상화·이름·본문), 글자 타이핑, 탭으로 다음 줄, 건너뛰기.
## 대사는 Tutorial.resolve_lines() 결과([{name, sheet, text}])를 받는다. GameState를 참조하지 않는다.

signal finished                 # 마지막 줄까지 본 경우
signal skipped                  # 건너뛰기를 누른 경우

const C_TEXT := Color("#3b2414")
const C_CREAM := Color("#fff3d6")
const CHARS_PER_SEC := 38.0

var _lines: Array = []
var _index: int = 0
var _typing_pos: float = 0.0
var _box: PanelContainer
var _portrait_frame: PanelContainer
var _portrait: TextureRect
var _name_tag: PanelContainer
var _name_label: Label
var _text: Label
var _next_mark: Label
var _skip_btn: Button
var _blink: float = 0.0


func _ready() -> void:
	# 트리에 들어간 뒤라 offset까지 함께 맞춰야 화면 전체를 덮는다(크기 0 방지).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.22)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_box = PanelContainer.new()
	_box.anchor_left = 0.0
	_box.anchor_right = 1.0
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = 14
	_box.offset_right = -14
	_box.offset_top = -330
	_box.offset_bottom = -26
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override("panel", _style(Color("#fbf3e2"), 20, Color("#7a4a2a"), 5, 20))
	add_child(_box)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(row)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.custom_minimum_size = Vector2(150, 150)
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_theme_stylebox_override("panel", _style(Color("#f1dcb4"), 16, Color("#c99a5b"), 3, 6))
	row.add_child(_portrait_frame)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	_name_tag = PanelContainer.new()
	_name_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_tag.add_theme_stylebox_override("panel", _style(Color("#8a5a33"), 12, Color(0, 0, 0, 0), 0, 12))
	top.add_child(_name_tag)
	_name_label = Label.new()
	_name_label.label_settings = _ls(24, C_CREAM)
	_name_tag.add_child(_name_label)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	_skip_btn = Button.new()
	_skip_btn.text = "건너뛰기 ▶▶"
	_skip_btn.flat = true
	_skip_btn.add_theme_font_size_override("font_size", 20)
	_skip_btn.add_theme_color_override("font_color", Color("#9c7a55"))
	_skip_btn.add_theme_color_override("font_hover_color", Color("#6e4526"))
	_skip_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_skip_btn.pressed.connect(_on_skip)
	top.add_child(_skip_btn)

	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.label_settings = _ls(25, C_TEXT)
	_text.label_settings.line_spacing = 6
	col.add_child(_text)

	_next_mark = Label.new()
	_next_mark.text = "▼"
	_next_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next_mark.label_settings = _ls(20, Color("#b07a45"))
	col.add_child(_next_mark)


func _process(delta: float) -> void:
	if not visible or _index >= _lines.size():
		return
	var total := _text.get_total_character_count()
	if _typing_pos < total:
		_typing_pos += delta * CHARS_PER_SEC
		_text.visible_characters = int(_typing_pos)
		_next_mark.modulate.a = 0.0
	else:
		_text.visible_characters = -1
		_blink += delta
		_next_mark.modulate.a = 0.4 + 0.6 * absf(sin(_blink * 3.0))


## lines: [{name, sheet, text}]
func play(lines: Array, can_skip: bool = true) -> void:
	_lines = lines
	_index = 0
	_skip_btn.visible = can_skip
	visible = not lines.is_empty()
	if visible:
		_show_line()
	else:
		finished.emit()


func is_playing() -> bool:
	return visible


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_advance()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and (event.is_action("ui_accept") or event.is_action("ui_select")):
		get_viewport().set_input_as_handled()
		_advance()


func _advance() -> void:
	if _typing_pos < _text.get_total_character_count():
		_typing_pos = float(_text.get_total_character_count())
		_text.visible_characters = -1
		return
	_index += 1
	if _index >= _lines.size():
		visible = false
		finished.emit()
	else:
		_show_line()


func _on_skip() -> void:
	visible = false
	_index = _lines.size()
	skipped.emit()


func _show_line() -> void:
	var line: Dictionary = _lines[_index]
	var speaker := String(line.get("name", ""))
	_name_tag.visible = speaker != ""
	_name_label.text = speaker
	_text.text = String(line.get("text", ""))
	if speaker == "":
		# 해설: 기울임 대신 색만 바꿔 구분
		_text.label_settings.font_color = Color("#6b4a2e")
	else:
		_text.label_settings.font_color = C_TEXT
	_text.visible_characters = 0
	_typing_pos = 0.0
	_blink = 0.0
	var tex := _portrait_texture(String(line.get("sheet", "")))
	_portrait.texture = tex
	_portrait_frame.visible = tex != null


## 초상화 파일(<id>_portrait.png)이 있으면 그것을, 없으면 대기 시트의 정면 칸(32x32)을 쓴다.
static func _portrait_texture(sheet_path: String) -> Texture2D:
	if sheet_path == "":
		return null
	var portrait_path := sheet_path.get_basename() + "_portrait.png"
	if ResourceLoader.exists(portrait_path):
		return load(portrait_path)
	if not ResourceLoader.exists(sheet_path):
		return null
	var sheet: Texture2D = load(sheet_path)
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	var cell := mini(sheet.get_width(), sheet.get_height()) / 2
	atlas.region = Rect2(0, 0, cell, cell)
	return atlas


static func _ls(font_size: int, color: Color) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font_size = font_size
	ls.font_color = color
	return ls


static func _style(bg: Color, radius: int, border: Color, border_w: int, pad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad * 0.7
	sb.content_margin_bottom = pad * 0.7
	return sb
