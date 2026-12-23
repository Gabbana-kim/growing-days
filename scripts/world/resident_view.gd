extends Node2D
## 월드에 표시되는 주민(NPC·주인공). 생산 로직과 무관한 시각 표현만 담당한다.
## 4방향 대기 시트(2×2, 프레임 32×32). 방향별 칸은 데이터의 sprites.idle.direction_cells를 따른다.
## (칸 배열은 육안 확인 전 가정값: 정면 [0,0] / 오른쪽 [1,0] / 뒤 [0,1] / 왼쪽 [1,1])

const FRAME := 32
const TILE := 32
const DEFAULT_CELLS := {"down": [0, 0], "right": [1, 0], "up": [0, 1], "left": [1, 1]}

var character_id: String = ""
var home: Vector2 = Vector2.ZERO    # 기준 위치(발 위치)
var facing: String = "down"
var _cells: Dictionary = DEFAULT_CELLS
var _sprite: Sprite2D
var _wander_timer: float = 0.0
var _moving: bool = false
var _rng := RandomNumberGenerator.new()


func setup(id: String, sprite_path: String, feet_pos: Vector2, display_name: String, direction_cells: Variant = null) -> void:
	character_id = id
	home = feet_pos
	position = feet_pos
	if direction_cells is Dictionary and not direction_cells.is_empty():
		_cells = direction_cells
	_rng.randomize()
	_wander_timer = _rng.randf_range(1.5, 4.0)
	var tex: Texture2D = load(sprite_path) if ResourceLoader.exists(sprite_path) else null
	_sprite = Sprite2D.new()
	if tex != null:
		_sprite.texture = tex
		_sprite.region_enabled = true
	_sprite.centered = false
	_sprite.offset = Vector2(-FRAME * 0.5, -FRAME + 2)
	add_child(_sprite)
	set_facing("down")

	# 발밑 그림자
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(Vector2(cos(a) * 8.0, sin(a) * 3.0 - 1.0))
	shadow.polygon = pts
	shadow.color = Color(0.1, 0.07, 0.03, 0.22)
	add_child(shadow)
	move_child(shadow, 0)

	if display_name != "":
		var label := Label.new()
		label.text = display_name
		var WorldText = load("res://scripts/world/world_text.gd")
		WorldText.setup(label, 10, Color("#fff6e0"), Color("#3b2414"), 3)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		WorldText.set_box(label, Vector2(80, 14))
		label.position = Vector2(-40, -FRAME - 12)
		add_child(label)
	# 숨쉬기 느낌의 작은 위아래 움직임
	var tw := create_tween().set_loops()
	tw.tween_property(_sprite, "position:y", -1.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_sprite, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)


func set_facing(dir: String) -> void:
	facing = dir
	if _sprite == null or _sprite.texture == null:
		return
	var c: Variant = _cells.get(dir, _cells.get("down", [0, 0]))
	var col := 0
	var row := 0
	if c is Array and c.size() >= 2:
		col = int(c[0])
		row = int(c[1])
	_sprite.region_rect = Rect2(col * FRAME, row * FRAME, FRAME, FRAME)


## 이동 벡터 → 방향 이름
static func dir_for(delta: Vector2) -> String:
	if absf(delta.x) >= absf(delta.y):
		return "right" if delta.x > 0.0 else "left"
	return "down" if delta.y > 0.0 else "up"


func _process(delta: float) -> void:
	if _moving:
		return
	_wander_timer -= delta
	if _wander_timer > 0.0:
		return
	_wander_timer = _rng.randf_range(2.5, 6.0)
	# 기준 위치 근처(좌우 1타일, 앞뒤 반 타일)에서 천천히 이동
	var target := home + Vector2(_rng.randi_range(-1, 1) * TILE, _rng.randi_range(-1, 1) * TILE * 0.25)
	var move := target - position
	if move.length() < 2.0:
		# 제자리: 가끔 두리번거림
		set_facing(["down", "left", "right", "down"][_rng.randi_range(0, 3)])
		return
	set_facing(dir_for(move))
	_moving = true
	var tw := create_tween()
	tw.tween_property(self, "position", target, move.length() / 26.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_on_arrived)


func _on_arrived() -> void:
	_moving = false
	if _rng.randf() < 0.6:
		set_facing("down")
