extends Node2D
## 월드에 표시되는 시설 하나. 위치는 부지 하단 중앙(Y 정렬 기준점).
## 로직 상태는 VillageSim의 BuildingState에서 읽기만 한다.

const TILE := 32
const WorldText := preload("res://scripts/world/world_text.gd")

var instance_id: String = ""
var building_id: String = ""
var shown_level: int = 0
var footprint_px: Vector2 = Vector2.ZERO
var hit_rect: Rect2 = Rect2()       # 월드 좌표 기준 터치 영역

var _sprite: Sprite2D
var _placeholder: ColorRect
var _status: Label
var _bar: ProgressBar
var _level_badge: Label
var _visual_height: float = 0.0
var _shadow: Polygon2D
var _pop_count: int = 0

static var _used_cache: Dictionary = {}     # 텍스처 경로 -> 불투명 영역


func setup(data, b, plot: Dictionary) -> void:
	instance_id = b.instance_id
	building_id = b.building_id
	var origin: Array = plot["tile_origin"]
	var fp: Array = plot["footprint_tiles"]
	footprint_px = Vector2(int(fp[0]) * TILE, int(fp[1]) * TILE)
	var top_left := Vector2(int(origin[0]) * TILE, int(origin[1]) * TILE)
	position = top_left + Vector2(footprint_px.x * 0.5, footprint_px.y)

	_status = Label.new()
	WorldText.setup(_status, 13, Color("#fff6e0"), Color("#3b2414"))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.z_index = 5
	add_child(_status)

	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(56, 7)
	_bar.size = Vector2(56, 7)
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.z_index = 5
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.23, 0.14, 0.08, 0.85)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#f2c14e")
	fill.set_corner_radius_all(3)
	_bar.add_theme_stylebox_override("background", bg)
	_bar.add_theme_stylebox_override("fill", fill)
	add_child(_bar)

	_level_badge = Label.new()
	WorldText.setup(_level_badge, 12, Color("#ffe9a8"), Color("#3b2414"))
	_level_badge.z_index = 5
	add_child(_level_badge)

	refresh(data, b)


func refresh(data, b) -> void:
	if b.level != shown_level:
		shown_level = b.level
		_apply_visual(data)
	var state_text := ""
	match b.state:
		"NO_INPUT":
			state_text = "재료 부족"
		"OUTPUT_FULL":
			state_text = "창고 가득"
		"NO_GOLD":
			state_text = "골드 부족"
	_status.text = state_text
	_status.visible = state_text != ""
	_bar.visible = not b.job.is_empty()
	_bar.value = b.progress()
	_level_badge.text = "Lv%d" % b.level
	_layout_overlays()


func _apply_visual(data) -> void:
	var path := ""
	for lv in range(shown_level, 0, -1):
		path = data.sprite_path(building_id, lv)
		if path != "":
			break
	if _sprite != null:
		_sprite.queue_free()
		_sprite = null
	if _placeholder != null:
		_placeholder.queue_free()
		_placeholder = null
	if _shadow != null:
		_shadow.queue_free()
		_shadow = null
	var tex: Texture2D = load(path) if path != "" and ResourceLoader.exists(path) else null
	if tex != null:
		var def: Dictionary = data.building_def(building_id)
		var vis: Dictionary = def.get("visual", {})
		var used := opaque_rect(tex, path)
		var pivot := Vector2(used.get_center().x, used.end.y)
		var pv: Variant = vis.get("pivot_px")
		if pv is Dictionary:
			pivot.y = float(pv["y"])
		var s := display_scale(footprint_px, used.size, float(vis.get("footprint_fill", 0.95)), float(vis.get("display_scale", 1.0)))
		_sprite = Sprite2D.new()
		_sprite.texture = tex
		_sprite.centered = false
		_sprite.offset = -pivot
		_sprite.scale = Vector2(s, s)
		add_child(_sprite)
		move_child(_sprite, 0)
		_add_shadow(used.size.x * s * 0.48, maxf(6.0, 9.0 * s))
		_visual_height = (pivot.y - used.position.y) * s
		var vis_w := used.size.x * s
		var visual_rect := Rect2(position + Vector2(-vis_w * 0.5, -_visual_height), Vector2(vis_w, _visual_height))
		var plot_rect := Rect2(position + Vector2(-footprint_px.x * 0.5, -footprint_px.y), footprint_px)
		hit_rect = visual_rect.merge(plot_rect)
	else:
		# 이미지가 아직 없는 시설: 부지 크기 색 상자와 이름으로 표시
		_placeholder = ColorRect.new()
		_placeholder.color = Color("#c79a63")
		_placeholder.size = footprint_px - Vector2(8, 8)
		_placeholder.position = Vector2(-footprint_px.x * 0.5 + 4, -footprint_px.y + 4)
		var name_label := Label.new()
		name_label.text = data.building_name(building_id)
		WorldText.setup(name_label, 16, Color("#fff6e0"), Color("#3b2414"))
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		WorldText.set_box(name_label, _placeholder.size)
		_placeholder.add_child(name_label)
		add_child(_placeholder)
		move_child(_placeholder, 0)
		_visual_height = footprint_px.y
		hit_rect = Rect2(position + Vector2(-footprint_px.x * 0.5, -footprint_px.y), footprint_px)


func _layout_overlays() -> void:
	var top := -_visual_height
	_bar.position = Vector2(-28, top - 4)
	WorldText.set_box(_status, Vector2(120, 18))
	_status.position = Vector2(-60, top - 26)
	_level_badge.position = Vector2(footprint_px.x * 0.5 - 30, -18)


## 생산·판매 결과를 건물 위로 떠오르는 글자로 보여준다.
func pop(text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	WorldText.setup(label, 15, color, Color("#3b2414"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	WorldText.set_box(label, Vector2(140, 20))
	label.z_index = 10
	_pop_count = (_pop_count + 1) % 3
	var start := Vector2(-70 + (_pop_count - 1) * 18, -_visual_height - 44)
	label.position = start
	add_child(label)
	var tw := label.create_tween().set_parallel(true)
	tw.tween_property(label, "position:y", start.y - 30.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 1.4).set_delay(0.5)
	tw.chain().tween_callback(label.queue_free)


func _add_shadow(rx: float, ry: float) -> void:
	_shadow = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a) * rx, sin(a) * ry - ry * 0.4))
	_shadow.polygon = pts
	_shadow.color = Color(0.1, 0.07, 0.03, 0.2)
	add_child(_shadow)
	move_child(_shadow, 0)


## 이미지의 불투명 영역 (여백 제외). 경로별로 한 번만 계산한다.
static func opaque_rect(tex: Texture2D, path: String) -> Rect2:
	if _used_cache.has(path):
		return _used_cache[path]
	var r := Rect2(Vector2.ZERO, tex.get_size())
	var img := tex.get_image()
	if img != null:
		if img.is_compressed():
			img.decompress()
		var used := img.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			r = Rect2(used)
	_used_cache[path] = r
	return r


## 건물 표시 배율: 불투명 폭이 부지 폭 × fill에 맞도록, 높이는 부지 깊이의 1.8배까지.
## 도트가 덜 뭉개지도록 0.25 단위로 맞춘다. visual.display_scale로 건물별 미세 조정.
static func display_scale(footprint: Vector2, visible_size: Vector2, fill: float, extra: float) -> float:
	if visible_size.x <= 0.0 or visible_size.y <= 0.0:
		return 1.0
	var s := footprint.x * fill / visible_size.x * extra
	s = minf(s, footprint.y * 1.8 / visible_size.y)
	return maxf(0.25, snappedf(s, 0.25))
