extends Node
## 전역 게임 상태 (Autoload: GameState)
## 데이터 로딩, 시뮬레이션 실시간 진행, 자동 저장, 복귀 정산을 담당한다.

const GameData = preload("res://scripts/core/game_data.gd")
const VillageSim = preload("res://scripts/core/village_sim.gd")
const SaveSystem = preload("res://scripts/save/save_system.gd")
const Tutorial = preload("res://scripts/core/tutorial.gd")

signal changed
signal offline_settled(summary: Dictionary)

var data: GameData
var sim: VillageSim
var last_offline_summary: Dictionary = {}

var _accum_ms: float = 0.0
var _save_timer: float = 0.0
var _autosave_sec: float = 30.0


func _ready() -> void:
	data = GameData.new()
	data.load_all()
	for e in data.errors:
		push_error("[데이터] " + e)
	for w in data.warnings:
		push_warning("[데이터] " + w)
	_autosave_sec = float(data.economy.get("autosave_interval_sec", 30))
	sim = VillageSim.new(data)
	_load_or_new()


func _process(delta: float) -> void:
	_accum_ms += delta * 1000.0
	var step := int(_accum_ms)
	if step > 0:
		_accum_ms -= step
		sim.advance(step)
		sim.last_processed_utc = maxf(sim.last_processed_utc, _now())
		changed.emit()
	_save_timer += delta
	if _save_timer >= _autosave_sec:
		save_now()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if sim != null:
				save_now()
		NOTIFICATION_APPLICATION_RESUMED:
			# 앱이 백그라운드에 있던 시간을 정산
			if sim != null:
				_settle_offline()


# ---------------------------------------------------------------- 조작 API

func build(building_id: String) -> String:
	var reason := sim.build(building_id)
	if reason == "":
		save_now()
	changed.emit()
	return reason


func upgrade(instance_id: String) -> String:
	var b = sim.find_instance(instance_id)
	if b == null:
		return "시설 없음"
	var reason := sim.upgrade(b)
	if reason == "":
		save_now()
	changed.emit()
	return reason


func needs_name() -> bool:
	return sim.player_name.strip_edges() == ""


func set_player_name(player_name: String) -> void:
	sim.player_name = player_name
	save_now()


func tutorial_complete_step() -> void:
	Tutorial.complete_step(sim)
	save_now()


func tutorial_skip() -> void:
	Tutorial.skip(sim)
	save_now()


func save_now() -> void:
	_save_timer = 0.0
	SaveSystem.save_game(sim.to_dict())


func reset_game() -> void:
	SaveSystem.delete_game()
	sim = VillageSim.new(data)
	sim.new_game("", _now())
	last_offline_summary = {}
	save_now()
	changed.emit()


## 개발용: 시간을 강제로 진행 (실제 시각 기준은 바꾸지 않음)
func debug_advance(seconds: int) -> void:
	sim.advance(seconds * 1000)
	changed.emit()


# ---------------------------------------------------------------- 내부

func _load_or_new() -> void:
	var saved := SaveSystem.load_game()
	if saved.is_empty():
		sim.new_game("", _now())
		save_now()
		return
	sim.from_dict(saved)
	_settle_offline()


func _settle_offline() -> void:
	var summary := sim.catch_up(_now())
	if float(summary["credited_sec"]) >= 1.0:
		last_offline_summary = summary
		offline_settled.emit(summary)
	save_now()
	changed.emit()


static func _now() -> float:
	return Time.get_unix_time_from_system()
