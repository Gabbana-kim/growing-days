extends Camera2D
## 월드 카메라: 한 손가락 드래그 이동, 두 손가락 핀치 확대·축소, 마우스 휠 확대, 탭 감지.
## 맵 밖이 보이지 않도록 위치와 배율을 제한한다.

signal tapped(world_pos: Vector2)

const TAP_SLOP := 14.0         # 이 거리(px) 이하로 움직였으면 탭으로 본다
const MAX_ZOOM := 3.0

var map_size: Vector2 = Vector2(1024, 1024)
var _touches: Dictionary = {}   # index -> 화면 좌표
var _drag_dist: float = 0.0
var _pinch_dist: float = 0.0
var _pinch_zoom: float = 1.0
var _multi: bool = false        # 이번 터치 중 두 손가락이 닿은 적이 있음


func _ready() -> void:
	anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	get_viewport().size_changed.connect(_clamp)


## 구역 전환 시 맵 크기와 시작 위치 설정
func setup(size_px: Vector2, center: Vector2, start_zoom: float = 1.6) -> void:
	map_size = size_px
	position = center
	_set_zoom(start_zoom)


func min_zoom() -> float:
	var vp := get_viewport_rect().size
	return maxf(vp.x / map_size.x, vp.y / map_size.y)


func screen_to_world(screen_pos: Vector2) -> Vector2:
	var vp := get_viewport_rect().size
	return position + (screen_pos - vp * 0.5) / zoom.x


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_drag(event)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(event.position, zoom.x * 1.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(event.position, zoom.x / 1.1)
	elif event is InputEventMagnifyGesture:
		_zoom_at(event.position, zoom.x * event.factor)


func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_touches[event.index] = event.position
		if _touches.size() == 1:
			_drag_dist = 0.0
			_multi = false
		elif _touches.size() == 2:
			_multi = true
			_begin_pinch()
	else:
		var was_single := _touches.size() == 1
		_touches.erase(event.index)
		if was_single and not _multi and _drag_dist <= TAP_SLOP:
			tapped.emit(screen_to_world(event.position))
			get_viewport().set_input_as_handled()
		if _touches.size() == 2:
			_begin_pinch()


func _on_drag(event: InputEventScreenDrag) -> void:
	_touches[event.index] = event.position
	if _touches.size() == 1:
		_drag_dist += event.relative.length()
		position -= event.relative / zoom.x
		_clamp()
	elif _touches.size() >= 2:
		var pts: Array = _touches.values()
		var a: Vector2 = pts[0]
		var b: Vector2 = pts[1]
		var d := a.distance_to(b)
		if _pinch_dist > 0.0:
			_zoom_at((a + b) * 0.5, _pinch_zoom * d / _pinch_dist)


func _begin_pinch() -> void:
	var pts: Array = _touches.values()
	var a: Vector2 = pts[0]
	var b: Vector2 = pts[1]
	_pinch_dist = maxf(a.distance_to(b), 1.0)
	_pinch_zoom = zoom.x


## 화면의 한 점을 고정한 채 확대·축소
func _zoom_at(screen_pos: Vector2, target: float) -> void:
	var before := screen_to_world(screen_pos)
	_set_zoom(target)
	var vp := get_viewport_rect().size
	position = before - (screen_pos - vp * 0.5) / zoom.x
	_clamp()


func _set_zoom(z: float) -> void:
	var lo := min_zoom()
	var v := clampf(z, lo, maxf(lo, MAX_ZOOM))
	zoom = Vector2(v, v)
	_clamp()


func _clamp() -> void:
	var lo := min_zoom()
	if zoom.x < lo:
		zoom = Vector2(lo, lo)
	var half := get_viewport_rect().size * 0.5 / zoom.x
	if map_size.x <= half.x * 2.0:
		position.x = map_size.x * 0.5
	else:
		position.x = clampf(position.x, half.x, map_size.x - half.x)
	if map_size.y <= half.y * 2.0:
		position.y = map_size.y * 0.5
	else:
		position.y = clampf(position.y, half.y, map_size.y - half.y)
