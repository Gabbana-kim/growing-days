extends Control
## 첫 화면 흐름: 타이틀 → (처음이면) 이름 입력 → 프롤로그 → 로딩 → 게임
## 이미 이름이 저장돼 있으면 타이틀 → 로딩 → 게임.

const NameRules = preload("res://scripts/core/name_rules.gd")
const Tutorial = preload("res://scripts/core/tutorial.gd")
const DialogueBox = preload("res://scripts/ui/dialogue_box.gd")

const GAME_SCENE := "res://scenes/main/game.tscn"
const MIN_LOADING_SEC := 1.4
const C_TEXT := Color("#3b2414")
const C_CREAM := Color("#fff3d6")
const TIPS := [
	"토담이 오븐을 데우는 중…",
	"황보리가 밀밭에 물을 주는 중…",
	"곰두리가 물레방아를 살피는 중…",
	"앱을 꺼 두어도 마을은 최대 12시간 동안 일해요.",
	"시설을 업그레이드하면 생산이 빨라지고 창고가 넓어져요.",
]

var _bg: TextureRect
var _title_layer: Control
var _logo: TextureRect
var _start_btn: TextureButton
var _restart_btn: Button
var _restart_armed: bool = false
var _name_layer: Control
var _name_edit: LineEdit
var _name_error: Label
var _dialogue: DialogueBox
var _loading_layer: Control
var _bar_clip: Control
var _bar_full_w: float = 0.0
var _tip: Label
var _loading: bool = false
var _loading_time: float = 0.0
var _started: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg = TextureRect.new()
	_bg.texture = load("res://assets/ui/title/title_background.png")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_build_title()
	_build_name_input()
	_build_loading()
	_dialogue = DialogueBox.new()
	add_child(_dialogue)
	_dialogue.finished.connect(_start_loading)
	_dialogue.skipped.connect(_start_loading)


func _process(delta: float) -> void:
	if not _loading:
		return
	_loading_time += delta
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(GAME_SCENE, progress)
	var real := 1.0
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS and not progress.is_empty():
		real = float(progress[0])
	var shown := minf(real, _loading_time / MIN_LOADING_SEC)
	_set_bar(shown)
	if shown >= 1.0 and status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_loading = false
		var scene: PackedScene = null
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			scene = ResourceLoader.load_threaded_get(GAME_SCENE)
		if scene != null:
			get_tree().change_scene_to_packed(scene)
		else:
			get_tree().change_scene_to_file(GAME_SCENE)


# ================================================================ 타이틀

func _build_title() -> void:
	_title_layer = _full_layer()
	add_child(_title_layer)

	_logo = TextureRect.new()
	_logo.texture = load("res://assets/ui/title/game_logo.png")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_top_center(_logo, 660, 220, 70)
	_title_layer.add_child(_logo)
	var bob := create_tween().set_loops()
	bob.tween_property(_logo, "position:y", 82.0, 1.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property(_logo, "position:y", 70.0, 1.6).set_trans(Tween.TRANS_SINE)

	_start_btn = TextureButton.new()
	_start_btn.texture_normal = load("res://assets/ui/title/start_button.png")
	_start_btn.ignore_texture_size = true
	_start_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_place_bottom_center(_start_btn, 420, 140, 230)
	_start_btn.pivot_offset = Vector2(210, 70)
	_start_btn.pressed.connect(_on_start)
	_title_layer.add_child(_start_btn)
	var pulse := create_tween().set_loops()
	pulse.tween_property(_start_btn, "scale", Vector2(1.05, 1.05), 0.8).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_start_btn, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)

	# 이미 저장된 게임이 있을 때만: 처음부터(이름 입력·프롤로그) 다시 시작
	if not GameState.needs_name():
		_restart_btn = Button.new()
		_restart_btn.text = "처음부터 새로 시작"
		_restart_btn.flat = true
		_restart_btn.add_theme_font_size_override("font_size", 24)
		_restart_btn.add_theme_color_override("font_color", C_CREAM)
		_restart_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		_restart_btn.add_theme_color_override("font_outline_color", C_TEXT)
		_restart_btn.add_theme_constant_override("outline_size", 6)
		_restart_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		_place_bottom_center(_restart_btn, 520, 56, 160)
		_restart_btn.pressed.connect(_on_restart)
		_title_layer.add_child(_restart_btn)

	var ver := Label.new()
	ver.text = "v%s" % String(ProjectSettings.get_setting("application/config/version", "0.1"))
	ver.label_settings = _ls(18, C_CREAM, C_TEXT, 4)
	ver.anchor_left = 1.0
	ver.anchor_right = 1.0
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = -160
	ver.offset_right = -16
	ver.offset_top = -44
	ver.offset_bottom = -12
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title_layer.add_child(ver)


func _on_start() -> void:
	if _started:
		return
	_started = true
	_title_layer.visible = false
	if GameState.needs_name():
		_name_layer.visible = true
		_name_edit.grab_focus()
	else:
		_start_loading()


## 실수로 저장을 지우지 않게 두 번 눌러야 초기화한다.
func _on_restart() -> void:
	if _started:
		return
	if not _restart_armed:
		_restart_armed = true
		_restart_btn.text = "한 번 더 누르면 저장이 지워져요"
		_restart_btn.add_theme_color_override("font_color", Color("#ffd0c4"))
		return
	GameState.reset_game()
	_restart_btn.visible = false
	_on_start()


# ================================================================ 이름 입력

func _build_name_input() -> void:
	_name_layer = _full_layer()
	_name_layer.visible = false
	_name_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_name_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_layer.add_child(dim)

	var rules: Dictionary = GameState.data.characters.get("name_rules", {})
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", DialogueBox._style(Color("#fbf3e2"), 22, Color("#7a4a2a"), 5, 28))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -310
	panel.offset_right = 310
	panel.offset_top = -260
	panel.offset_bottom = 160
	_name_layer.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	panel.add_child(v)

	var portrait := TextureRect.new()
	portrait.texture = DialogueBox._portrait_texture(Tutorial.speaker_sheet(Tutorial.PROTAGONIST))
	portrait.custom_minimum_size = Vector2(0, 128)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	v.add_child(portrait)

	var prompt := Label.new()
	prompt.text = String(rules.get("prompt_ko", "주인공의 이름을 입력해 주세요."))
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.label_settings = _ls(28, C_TEXT, Color(0, 0, 0, 0), 0)
	v.add_child(prompt)

	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = String(rules.get("placeholder_ko", "이름"))
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_edit.custom_minimum_size = Vector2(0, 72)
	_name_edit.add_theme_font_size_override("font_size", 30)
	_name_edit.add_theme_color_override("font_color", C_TEXT)
	_name_edit.add_theme_color_override("font_placeholder_color", Color("#b39b7d"))
	_name_edit.add_theme_color_override("caret_color", C_TEXT)
	_name_edit.add_theme_stylebox_override("normal", DialogueBox._style(Color.WHITE, 14, Color("#c99a5b"), 3, 14))
	_name_edit.add_theme_stylebox_override("focus", DialogueBox._style(Color.WHITE, 14, Color("#8a5a33"), 4, 14))
	_name_edit.text_submitted.connect(_on_name_submitted)
	_name_edit.text_changed.connect(_on_name_changed)
	v.add_child(_name_edit)

	_name_error = Label.new()
	_name_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_error.custom_minimum_size = Vector2(0, 30)
	_name_error.label_settings = _ls(20, Color("#c0392b"), Color(0, 0, 0, 0), 0)
	v.add_child(_name_error)

	var ok := Button.new()
	ok.text = "이 이름으로 시작"
	ok.custom_minimum_size = Vector2(0, 70)
	ok.add_theme_font_size_override("font_size", 26)
	ok.add_theme_color_override("font_color", C_CREAM)
	ok.add_theme_color_override("font_hover_color", C_CREAM)
	ok.add_theme_color_override("font_pressed_color", C_CREAM)
	ok.add_theme_stylebox_override("normal", DialogueBox._style(Color("#8a5a33"), 14, Color(0, 0, 0, 0), 0, 12))
	ok.add_theme_stylebox_override("hover", DialogueBox._style(Color("#9c6a40"), 14, Color(0, 0, 0, 0), 0, 12))
	ok.add_theme_stylebox_override("pressed", DialogueBox._style(Color("#6e4526"), 14, Color(0, 0, 0, 0), 0, 12))
	ok.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	ok.pressed.connect(_on_name_confirm)
	v.add_child(ok)


func _on_name_changed(_text: String) -> void:
	_name_error.text = ""


func _on_name_submitted(_text: String) -> void:
	_on_name_confirm()


func _on_name_confirm() -> void:
	var rules: Dictionary = GameState.data.characters.get("name_rules", {})
	var err := NameRules.validate(rules, _name_edit.text)
	if err != "":
		_name_error.text = err
		return
	var player_name := NameRules.normalize(rules, _name_edit.text)
	_name_edit.release_focus()
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()
	GameState.set_player_name(player_name)
	_name_layer.visible = false
	_play_prologue(player_name)


func _play_prologue(player_name: String) -> void:
	var lines: Array = GameState.data.tutorial.get("prologue", [])
	if lines.is_empty():
		_start_loading()
		return
	_bg.texture = load("res://assets/ui/title/loading_background.png")
	_dialogue.play(Tutorial.resolve_lines(GameState.data, lines, player_name), true)


# ================================================================ 로딩

func _build_loading() -> void:
	_loading_layer = _full_layer()
	_loading_layer.visible = false
	add_child(_loading_layer)

	var bar_w := 600.0
	var bar_h := 200.0
	var bar_root := Control.new()
	bar_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_bottom_center(bar_root, bar_w, bar_h, 150)
	_loading_layer.add_child(bar_root)

	var frame := TextureRect.new()
	frame.texture = load("res://assets/ui/title/loading_bar_frame.png")
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.size = Vector2(bar_w, bar_h)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_root.add_child(frame)

	# 채움 이미지는 틀과 같은 캔버스 크기라 겹쳐 놓고 왼쪽부터 잘라서 보여준다.
	_bar_clip = Control.new()
	_bar_clip.clip_contents = true
	_bar_clip.size = Vector2(0, bar_h)
	_bar_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_root.add_child(_bar_clip)
	var fill := TextureRect.new()
	fill.texture = load("res://assets/ui/title/loading_bar_fill.png")
	fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill.stretch_mode = TextureRect.STRETCH_SCALE
	fill.size = Vector2(bar_w, bar_h)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_clip.add_child(fill)
	_bar_full_w = bar_w

	_tip = Label.new()
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.label_settings = _ls(24, C_CREAM, C_TEXT, 6)
	_place_bottom_center(_tip, 640, 60, 120)
	_loading_layer.add_child(_tip)


## p(0~1) → 채움 이미지의 실제 막대 구간(가로 5.9%~94.1%)에 맞춰 자른다.
func _set_bar(p: float) -> void:
	_bar_clip.size.x = _bar_full_w * (0.059 + 0.882 * clampf(p, 0.0, 1.0))


func _start_loading() -> void:
	if _loading:
		return
	_bg.texture = load("res://assets/ui/title/loading_background.png")
	_title_layer.visible = false
	_name_layer.visible = false
	_loading_layer.visible = true
	_tip.text = String(TIPS[randi() % TIPS.size()])
	_set_bar(0.0)
	_loading_time = 0.0
	if ResourceLoader.load_threaded_request(GAME_SCENE) != OK:
		push_warning("게임 화면 비동기 로딩 요청 실패 — 일반 로딩으로 진행")
	_loading = true


# ================================================================ 도우미

func _full_layer() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _place_top_center(c: Control, w: float, h: float, top: float) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 0.0
	c.anchor_bottom = 0.0
	c.offset_left = -w / 2.0
	c.offset_right = w / 2.0
	c.offset_top = top
	c.offset_bottom = top + h


func _place_bottom_center(c: Control, w: float, h: float, bottom: float) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = -w / 2.0
	c.offset_right = w / 2.0
	c.offset_top = -bottom - h
	c.offset_bottom = -bottom


static func _ls(font_size: int, color: Color, outline: Color, outline_size: int) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font_size = font_size
	ls.font_color = color
	ls.outline_color = outline
	ls.outline_size = outline_size
	return ls
