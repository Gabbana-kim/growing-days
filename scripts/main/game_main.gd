extends Node
## 게임 메인 화면: 두 구역(마을·생산) 월드, 카메라, UI를 연결한다.
## 구역을 전환해도 생산은 GameState(VillageSim)에서 계속 진행된다.

const ZoneView = preload("res://scripts/world/zone_view.gd")
const WorldCamera = preload("res://scripts/world/world_camera.gd")
const GameUI = preload("res://scripts/ui/game_ui.gd")
const DialogueBox = preload("res://scripts/ui/dialogue_box.gd")
const Tutorial = preload("res://scripts/core/tutorial.gd")

const ZONE_IDS := ["village", "production"]
const SYNC_INTERVAL := 0.2

var _zones: Dictionary = {}          # zone_id -> ZoneView
var _camera: WorldCamera
var _ui: GameUI
var _current: String = ""
var _cam_memory: Dictionary = {}     # zone_id -> {pos, zoom}
var _sync_timer: float = 0.0
var _dialogue: DialogueBox
var _tutorial_delay: float = 0.6     # 화면이 뜬 직후 바로 말 걸지 않도록


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#6f9e3f"))
	var world := Node2D.new()
	world.name = "World"
	add_child(world)
	for zid in ZONE_IDS:
		var zv := ZoneView.new()
		zv.name = "Zone_" + zid
		world.add_child(zv)
		zv.setup(GameState.data, zid)
		zv.visible = false
		_zones[zid] = zv

	_camera = WorldCamera.new()
	_camera.name = "Camera"
	world.add_child(_camera)
	_camera.make_current()
	_camera.tapped.connect(_on_tapped)

	_ui = GameUI.new()
	_ui.name = "UI"
	add_child(_ui)
	_ui.zone_requested.connect(switch_zone)
	GameState.offline_settled.connect(_ui.show_offline)

	var talk_layer := CanvasLayer.new()
	talk_layer.name = "Dialogue"
	talk_layer.layer = 20
	add_child(talk_layer)
	_dialogue = DialogueBox.new()
	talk_layer.add_child(_dialogue)
	_dialogue.finished.connect(_on_tutorial_lines_done)
	_dialogue.skipped.connect(_on_tutorial_skipped)

	switch_zone("village")
	if not GameState.last_offline_summary.is_empty():
		_ui.show_offline(GameState.last_offline_summary)
	if not GameState.data.errors.is_empty():
		_ui.toast("데이터 오류 %d건 — 출력 로그를 확인해 주세요" % GameState.data.errors.size(), 6.0)


func _process(delta: float) -> void:
	_sync_timer += delta
	if _sync_timer >= SYNC_INTERVAL:
		_sync_timer = 0.0
		_sync_current()
		_check_tutorial()
	if _tutorial_delay > 0.0:
		_tutorial_delay -= delta


# ---------------------------------------------------------------- 튜토리얼

func _check_tutorial() -> void:
	var data = GameState.data
	var sim = GameState.sim
	_ui.set_hint(Tutorial.current_hint(data, sim))
	if _tutorial_delay > 0.0 or _dialogue.is_playing():
		return
	var step: Dictionary = Tutorial.ready_step(data, sim)
	if step.is_empty():
		return
	_dialogue.play(Tutorial.resolve_lines(data, step.get("lines", []), sim.player_name), true)


func _on_tutorial_lines_done() -> void:
	GameState.tutorial_complete_step()
	_ui.set_hint(Tutorial.current_hint(GameState.data, GameState.sim))
	_tutorial_delay = 0.8


func _on_tutorial_skipped() -> void:
	GameState.tutorial_skip()
	_ui.set_hint("")
	_ui.toast("안내를 건너뛰었어요")


func switch_zone(zone_id: String) -> void:
	if not _zones.has(zone_id):
		return
	if _current != "":
		_cam_memory[_current] = {"pos": _camera.position, "zoom": _camera.zoom.x}
		_zones[_current].visible = false
	_current = zone_id
	var zv: ZoneView = _zones[zone_id]
	zv.visible = true
	var mem: Dictionary = _cam_memory.get(zone_id, {})
	_camera.setup(zv.map_px, mem.get("pos", zv.initial_camera_pos()), float(mem.get("zoom", 1.6)))
	_ui.set_zone(zone_id)
	_sync_current()


func _sync_current() -> void:
	if _current != "":
		_zones[_current].sync(GameState.sim)


func _on_tapped(world_pos: Vector2) -> void:
	var hit: Dictionary = _zones[_current].pick(world_pos)
	match String(hit.get("kind", "")):
		"building":
			_ui.show_building(String(hit["instance_id"]))
		"plot":
			_ui.show_plot(String(hit["plot_id"]))
		_:
			_ui.close_panel()
