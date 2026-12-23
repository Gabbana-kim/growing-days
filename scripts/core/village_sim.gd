extends RefCounted
## 마을 경제·생산 시뮬레이션
## 화면과 완전히 독립적이며, 실시간 진행과 오프라인 정산이 같은 advance()를 사용한다.
## 시간은 정수 ms, 수량은 정수로만 다룬다.

const GameData = preload("res://scripts/core/game_data.gd")
const BuildingState = preload("res://scripts/core/building_state.gd")

const SAVE_VERSION := 1

var data: GameData
var player_name: String = ""
var gold: int = 0
var buildings: Array = []                 # Array of BuildingState
var unlocked: Dictionary = {}             # building_id -> true (한번 달성하면 유지)
var stats: Dictionary = {"produced": {}, "sold": {}}  # [kind][building_id][item_id] = 누적 수량
var sim_time_ms: int = 0                  # 누적 시뮬레이션 시간
var last_processed_utc: float = 0.0       # 마지막으로 정산한 실제 시각(초)
var tutorial_step: int = 0                # 다음에 보여줄 튜토리얼 단계 (tutorial.json steps 인덱스)
var tutorial_skipped: bool = false
var _next_instance: int = 1

# 성능용 캐시 (저장하지 않음). 시설 추가·레벨 변경 시 무효화한다.
var _cap_cache: Dictionary = {}           # instance_id -> {in, out, limits, tmult, smult}
var _by_building: Dictionary = {}         # building_id -> Array[BuildingState]
var _cached_count: int = -1
var _active_routes: Array = []            # [{item, srcs, dsts, target_stock}]
var _all_unlocked: bool = false


func _init(game_data: GameData) -> void:
	data = game_data


# ================================================================ 게임 시작

func new_game(name: String, now_utc: float) -> void:
	player_name = name
	gold = int(data.economy.get("starting_gold", 0))
	buildings.clear()
	unlocked.clear()
	stats = {"produced": {}, "sold": {}}
	sim_time_ms = 0
	last_processed_utc = now_utc
	tutorial_step = 0
	tutorial_skipped = false
	_next_instance = 1
	_all_unlocked = false
	_invalidate_cache()
	for id in data.building_order:
		var def: Dictionary = data.buildings[id]
		if def.get("starting_building", false):
			unlocked[id] = true
			var b: BuildingState = _place(id, _free_plot_id(id))
			var start: Dictionary = def.get("inventory", {}).get("starting_input", {})
			for item in start:
				b.add(b.input, String(item), int(start[item]))
	refresh_unlocks()
	_settle()


# ================================================================ 시간 진행

## 시뮬레이션을 ms만큼 진행한다. 다음 완료 이벤트 단위로 건너뛰므로 긴 시간도 빠르다.
func advance(ms: int) -> void:
	_ensure_cache()
	_settle()
	var left := maxi(ms, 0)
	while left > 0:
		var step := _next_event_ms()
		if step < 0 or step > left:
			_tick(left)
			sim_time_ms += left
			left = 0
		else:
			_tick(step)
			sim_time_ms += step
			left -= step
			_complete_finished()
			_settle()
	# 해금은 생산에 영향을 주지 않으므로(건설은 유저 행동) 진행 구간 끝에서 한 번만 확인한다.
	# 해금 조건은 누적 수치라 매 이벤트마다 확인한 결과와 같다.
	refresh_unlocks()


## 미접속 정산. 경과 시간은 [0, 상한]으로 제한하고, 기준 시각은 뒤로 돌리지 않는다.
func catch_up(now_utc: float) -> Dictionary:
	var cap := float(data.economy.get("offline", {}).get("max_elapsed_sec", 43200))
	var real_sec := now_utc - last_processed_utc
	var credited := clampf(real_sec, 0.0, cap)
	var before := snapshot()
	advance(int(credited * 1000.0))
	last_processed_utc = maxf(last_processed_utc, now_utc)
	var after := snapshot()
	return {
		"real_sec": maxf(real_sec, 0.0),
		"credited_sec": credited,
		"gold_delta": int(after["gold"]) - int(before["gold"]),
		"produced": _diff(after["produced"], before["produced"]),
		"sold": _diff(after["sold"], before["sold"]),
		"bottlenecks": bottlenecks(),
	}


func snapshot() -> Dictionary:
	return {"gold": gold, "produced": totals("produced"), "sold": totals("sold")}


# ================================================================ 건설·업그레이드

## 건설 가능 여부. 가능하면 "" 반환, 아니면 사유.
func build_check(building_id: String) -> String:
	if not data.buildings.has(building_id):
		return "알 수 없는 시설"
	if not unlocked.get(building_id, false):
		return "아직 잠겨 있어요"
	if _free_plot_id(building_id) == "":
		return "빈 부지가 없어요"
	if gold < build_cost(building_id):
		return "골드가 부족해요"
	return ""


func build_cost(building_id: String) -> int:
	return int(data.building_def(building_id).get("build_cost_gold", 0))


func build(building_id: String) -> String:
	var reason := build_check(building_id)
	if reason != "":
		return reason
	gold -= build_cost(building_id)
	_place(building_id, _free_plot_id(building_id))
	refresh_unlocks()
	_settle()
	return ""


func upgrade_cost(b: BuildingState) -> int:
	var mults: Array = data.economy.get("upgrade_cost_multipliers", [])
	var idx := b.level - 1
	if idx < 0 or idx >= mults.size():
		return -1
	var base := int(data.building_def(b.building_id).get("upgrade_base_cost_gold", 0))
	return int(round(float(base) * float(mults[idx])))


func upgrade_check(b: BuildingState) -> String:
	if b.level >= int(data.building_def(b.building_id).get("max_level", 1)):
		return "최대 레벨이에요"
	var cost := upgrade_cost(b)
	if cost < 0:
		return "업그레이드 정보 없음"
	if gold < cost:
		return "골드가 부족해요"
	return ""


## 진행 중인 작업의 종료 시각은 유지하고, 다음 작업부터 새 속도·용량을 적용한다.
func upgrade(b: BuildingState) -> String:
	var reason := upgrade_check(b)
	if reason != "":
		return reason
	gold -= upgrade_cost(b)
	b.level += 1
	_invalidate_cache()
	_settle()
	return ""


# ================================================================ 조회

func find_building(building_id: String) -> BuildingState:
	for b: BuildingState in buildings:
		if b.building_id == building_id:
			return b
	return null


func find_instance(instance_id: String) -> BuildingState:
	for b: BuildingState in buildings:
		if b.instance_id == instance_id:
			return b
	return null


func count_built(building_id: String) -> int:
	var n := 0
	for b: BuildingState in buildings:
		if b.building_id == building_id:
			n += 1
	return n


func input_capacity(b: BuildingState) -> int:
	return int(_caps(b)["in"])


func output_capacity(b: BuildingState) -> int:
	return int(_caps(b)["out"])


## 품목별 입력 상한. 없으면 -1.
func input_item_limit(b: BuildingState, item: String) -> int:
	return int(_caps(b)["limits"].get(item, -1))


## 화면에 등장 중인 주민 (배정 시설이 운영 중일 때 등장)
func present_residents() -> Array:
	var result: Array = []
	for r in data.residents.get("residents", []):
		if not r.get("availability", {}).get("enabled", false):
			continue
		var bid := String(r.get("occupation", {}).get("workplace_building_id", ""))
		var b := find_building(bid)
		if b != null:
			result.append({"resident": r, "instance": b})
	return result


func population() -> int:
	var n := 0
	for p in present_residents():
		if p["resident"].get("availability", {}).get("count_toward_population", true):
			n += 1
	return n


func input_free_for(b: BuildingState, item: String) -> int:
	var free := input_capacity(b) - BuildingState.sum_dict(b.input)
	var lim := input_item_limit(b, item)
	if lim >= 0:
		free = mini(free, lim - int(b.input.get(item, 0)))
	return maxi(free, 0)


func output_free(b: BuildingState) -> int:
	var reserved := 0
	if not b.job.is_empty():
		reserved = BuildingState.sum_dict(b.job["reserved_out"])
	return maxi(output_capacity(b) - BuildingState.sum_dict(b.output) - reserved, 0)


func totals(kind: String) -> Dictionary:
	var result: Dictionary = {}
	var by_building: Dictionary = stats.get(kind, {})
	for bid in by_building:
		var per_item: Dictionary = by_building[bid]
		for item in per_item:
			result[item] = int(result.get(item, 0)) + int(per_item[item])
	return result


func stat(kind: String, building_id: String, item_id: String) -> int:
	return int(stats.get(kind, {}).get(building_id, {}).get(item_id, 0))


func stat_building_total(kind: String, building_id: String) -> int:
	var per_item: Dictionary = stats.get(kind, {}).get(building_id, {})
	return BuildingState.sum_dict(per_item)


## 마을 레벨: village_levels.json 확정 전까지 고정값
func village_level() -> int:
	return int(data.economy.get("village_level", {}).get("current_default", 1))


func bottlenecks() -> Array:
	var result: Array = []
	for b: BuildingState in buildings:
		if b.state in [BuildingState.STATE_NO_INPUT, BuildingState.STATE_OUTPUT_FULL, BuildingState.STATE_NO_GOLD]:
			result.append({"instance_id": b.instance_id, "building_id": b.building_id, "state": b.state})
	return result


## 재고·골드에 음수가 있는지 검사 (QA용)
func find_negative() -> String:
	if gold < 0:
		return "gold=%d" % gold
	for b: BuildingState in buildings:
		for store in [b.input, b.output]:
			for item in store:
				if int(store[item]) < 0:
					return "%s %s=%d" % [b.instance_id, item, store[item]]
	return ""


# ================================================================ 해금

func refresh_unlocks() -> void:
	if _all_unlocked:
		return
	var remaining := 0
	for id in data.building_order:
		if unlocked.get(id, false):
			continue
		var conds: Array = data.building_def(id).get("unlock", {}).get("all_of", [])
		var ok := true
		for c in conds:
			if not _condition_met(c):
				ok = false
				break
		if ok:
			unlocked[id] = true
		else:
			remaining += 1
	_all_unlocked = remaining == 0


## 해금 조건을 진행도와 함께 한국어로 설명
func unlock_conditions_text(building_id: String) -> PackedStringArray:
	var lines: PackedStringArray = []
	for c in data.building_def(building_id).get("unlock", {}).get("all_of", []):
		var bname := data.building_name(String(c.get("building_id", "")))
		var iname := data.item_name(String(c.get("item_id", "")))
		var need := int(c.get("count", c.get("level", 1)))
		var done := _condition_met(c)
		var mark := "[완료] " if done else ""
		match String(c.get("type", "")):
			"item_sold":
				lines.append("%s%s에서 %s %d개 판매 (%d/%d)" % [mark, bname, iname, need, mini(stat("sold", String(c["building_id"]), String(c["item_id"])), need), need])
			"item_produced":
				lines.append("%s%s에서 %s %d개 생산 (%d/%d)" % [mark, bname, iname, need, mini(stat("produced", String(c["building_id"]), String(c["item_id"])), need), need])
			"building_constructed":
				lines.append("%s%s 건설" % [mark, bname])
			"shop_items_sold":
				lines.append("%s%s 상품 %d개 판매 (%d/%d)" % [mark, bname, need, mini(stat_building_total("sold", String(c["building_id"])), need), need])
			"building_items_produced":
				lines.append("%s%s에서 %d개 생산" % [mark, bname, need])
			"village_level":
				lines.append("%s마을 레벨 %d (현재 %d)" % [mark, need, village_level()])
	return lines


## 해금 조건과 같은 형식의 조건 검사 (튜토리얼 등 외부용)
func condition_met(c: Dictionary) -> bool:
	return _condition_met(c)


func _condition_met(c: Dictionary) -> bool:
	match String(c.get("type", "")):
		"item_sold":
			return stat("sold", String(c["building_id"]), String(c["item_id"])) >= int(c["count"])
		"item_produced":
			return stat("produced", String(c["building_id"]), String(c["item_id"])) >= int(c["count"])
		"building_constructed":
			return count_built(String(c["building_id"])) > 0
		"shop_items_sold":
			return stat_building_total("sold", String(c["building_id"])) >= int(c["count"])
		"building_items_produced":
			return stat_building_total("produced", String(c["building_id"])) >= int(c["count"])
		"village_level":
			return village_level() >= int(c["level"])
	push_warning("알 수 없는 해금 조건: %s" % c)
	return false


# ================================================================ 내부: 배치

func _free_plot_id(building_id: String) -> String:
	var used: Dictionary = {}
	for b: BuildingState in buildings:
		used[b.plot_id] = true
	for p in data.plots_for(building_id):
		if not used.has(String(p["plot_id"])):
			return String(p["plot_id"])
	return ""


func _place(building_id: String, plot_id: String) -> BuildingState:
	var b := BuildingState.new()
	b.instance_id = "%s_%03d" % [building_id, _next_instance]
	_next_instance += 1
	b.building_id = building_id
	b.plot_id = plot_id
	b.zone_id = _plot_zone(plot_id, building_id)
	b.level = 1
	buildings.append(b)
	_invalidate_cache()
	return b


## 부지가 속한 구역. 지도 개편으로 부지가 다른 구역으로 옮겨져도 이 값을 따른다.
func _plot_zone(plot_id: String, building_id: String) -> String:
	var p: Dictionary = data.plot_def(plot_id)
	if not p.is_empty():
		return String(p["zone_id"])
	return data.building_zone(building_id)


func _invalidate_cache() -> void:
	_cap_cache.clear()
	_by_building.clear()
	for b: BuildingState in buildings:
		if not _by_building.has(b.building_id):
			_by_building[b.building_id] = []
		_by_building[b.building_id].append(b)
	_cached_count = buildings.size()
	# 출발·도착 시설이 모두 있는 물류 경로만 미리 골라 둔다
	_active_routes.clear()
	for route in data.routes:
		var srcs: Array = _by_building.get(String(route["source_building_id"]), [])
		var dsts: Array = _by_building.get(String(route["target_building_id"]), [])
		if not srcs.is_empty() and not dsts.is_empty():
			_active_routes.append({
				"item": String(route["item_id"]),
				"srcs": srcs,
				"dsts": dsts,
				"target_stock": float(route.get("target_stock", 999999)),
			})


## 외부에서 buildings 배열을 직접 바꾼 경우에도 캐시가 어긋나지 않게 한다.
func _ensure_cache() -> void:
	if _cached_count != buildings.size():
		_invalidate_cache()


func _caps(b: BuildingState) -> Dictionary:
	var c: Variant = _cap_cache.get(b.instance_id)
	if c != null and int(c["level"]) == b.level:
		return c
	var eff: Dictionary = data.level_effect(b.level)
	var smult := float(eff.get("storage_multiplier", 1.0))
	var inv: Dictionary = data.building_def(b.building_id).get("inventory", {})
	var limits: Dictionary = {}
	var raw_limits: Dictionary = inv.get("input_item_limits", {})
	for item in raw_limits:
		limits[String(item)] = int(floor(float(raw_limits[item]) * smult))
	var result := {
		"level": b.level,
		"in": int(floor(float(inv.get("input_capacity", 0)) * smult)),
		"out": int(floor(float(inv.get("output_capacity", 0)) * smult)),
		"limits": limits,
		"smult": smult,
		"tmult": float(eff.get("time_multiplier", 1.0)),
	}
	_cap_cache[b.instance_id] = result
	return result


func _storage_mult(b: BuildingState) -> float:
	return float(_caps(b)["smult"])


func _scaled_duration(b: BuildingState, r: Dictionary) -> int:
	return maxi(1, int(round(float(r["duration_ms"]) * float(_caps(b)["tmult"]))))


# ================================================================ 내부: 진행

## 자동 공급과 작업 시작을 더 이상 변화가 없을 때까지 반복
func _settle() -> void:
	for i in 8:
		var moved := _run_logistics()
		var started := _start_all()
		if not moved and not started:
			break


func _start_all() -> bool:
	var started := false
	for b: BuildingState in buildings:
		if b.job.is_empty() and _try_start_production(b):
			started = true
		if b.sale_job.is_empty() and _try_start_sale(b):
			started = true
	return started


func _try_start_production(b: BuildingState) -> bool:
	var list: Array = data.production_recipes(b.building_id)
	if list.is_empty():
		b.state = BuildingState.STATE_IDLE
		return false
	var n := list.size()
	var blocked_output := false
	var blocked_gold := false
	for i in n:
		var idx := (b.rr_index + i) % n
		var r: Dictionary = list[idx]
		var reason := _check_production(b, r)
		if reason == "":
			_start_production(b, r)
			b.rr_index = (idx + 1) % n
			b.state = BuildingState.STATE_PRODUCING
			return true
		elif reason == BuildingState.STATE_OUTPUT_FULL:
			blocked_output = true
		elif reason == BuildingState.STATE_NO_GOLD:
			blocked_gold = true
	if blocked_output:
		b.state = BuildingState.STATE_OUTPUT_FULL
	elif blocked_gold:
		b.state = BuildingState.STATE_NO_GOLD
	else:
		b.state = BuildingState.STATE_NO_INPUT
	return false


func _check_production(b: BuildingState, r: Dictionary) -> String:
	var outputs: Dictionary = r.get("outputs", {})
	if BuildingState.sum_dict(outputs) > output_free(b):
		return BuildingState.STATE_OUTPUT_FULL
	var inputs: Dictionary = r.get("inputs", {})
	for item in inputs:
		if int(b.input.get(item, 0)) < int(inputs[item]):
			return BuildingState.STATE_NO_INPUT
	if int(r.get("cost_gold", 0)) > gold:
		return BuildingState.STATE_NO_GOLD
	return ""


func _start_production(b: BuildingState, r: Dictionary) -> void:
	var in_process: Dictionary = {}
	var inputs: Dictionary = r.get("inputs", {})
	for item in inputs:
		var n := int(inputs[item])
		b.add(b.input, String(item), -n)
		in_process[String(item)] = n
	gold -= int(r.get("cost_gold", 0))
	var reserved: Dictionary = BuildingState.to_int_dict(r.get("outputs", {}))
	var total := _scaled_duration(b, r)
	b.job = {
		"recipe_id": String(r["recipe_id"]),
		"remaining_ms": total,
		"total_ms": total,
		"in_process": in_process,
		"reserved_out": reserved,
	}


func _try_start_sale(b: BuildingState) -> bool:
	for r in data.sale_recipes(b.building_id):
		var inputs: Dictionary = r.get("inputs", {})
		var ok := true
		for item in inputs:
			if int(b.output.get(item, 0)) + int(b.input.get(item, 0)) < int(inputs[item]):
				ok = false
				break
		if not ok:
			continue
		var in_process: Dictionary = {}
		for item in inputs:
			var need := int(inputs[item])
			var from_out := mini(need, int(b.output.get(item, 0)))
			b.add(b.output, String(item), -from_out)
			b.add(b.input, String(item), -(need - from_out))
			in_process[String(item)] = need
		# 판매 주기는 레벨 효과를 받지 않는다 (경제 설계서 7.2)
		var total := maxi(1, int(r["duration_ms"]))
		b.sale_job = {
			"recipe_id": String(r["recipe_id"]),
			"remaining_ms": total,
			"total_ms": total,
			"in_process": in_process,
			"reserved_out": {},
		}
		return true
	return false


func _next_event_ms() -> int:
	var best := -1
	for b: BuildingState in buildings:
		if not b.job.is_empty():
			var rem := int(b.job["remaining_ms"])
			if best < 0 or rem < best:
				best = rem
		if not b.sale_job.is_empty():
			var rem2 := int(b.sale_job["remaining_ms"])
			if best < 0 or rem2 < best:
				best = rem2
	return best


func _tick(ms: int) -> void:
	for b: BuildingState in buildings:
		if not b.job.is_empty():
			b.job["remaining_ms"] = int(b.job["remaining_ms"]) - ms
		if not b.sale_job.is_empty():
			b.sale_job["remaining_ms"] = int(b.sale_job["remaining_ms"]) - ms


func _complete_finished() -> void:
	for b: BuildingState in buildings:
		if not b.job.is_empty() and int(b.job["remaining_ms"]) <= 0:
			var outs: Dictionary = b.job["reserved_out"]
			for item in outs:
				b.add(b.output, String(item), int(outs[item]))
				_add_stat("produced", b.building_id, String(item), int(outs[item]))
			b.job = {}
			b.state = BuildingState.STATE_IDLE
		if not b.sale_job.is_empty() and int(b.sale_job["remaining_ms"]) <= 0:
			var r: Dictionary = data.recipes.get(String(b.sale_job["recipe_id"]), {})
			gold += int(r.get("gold_reward", 0))
			var sold: Dictionary = b.sale_job["in_process"]
			for item in sold:
				_add_stat("sold", b.building_id, String(item), int(sold[item]))
			b.sale_job = {}


## 즉시 자동 공급. 한 번의 이전은 출발 차감과 도착 증가가 함께 일어난다.
func _run_logistics() -> bool:
	var moved := false
	for route: Dictionary in _active_routes:
		var item: String = route["item"]
		var stock: float = route["target_stock"]
		for src: BuildingState in route["srcs"]:
			for dst: BuildingState in route["dsts"]:
				var avail := int(src.output.get(item, 0))
				if avail <= 0:
					break
				var target := int(floor(stock * _storage_mult(dst)))
				var want := target - int(dst.input.get(item, 0))
				var amount := mini(avail, mini(input_free_for(dst, item), want))
				if amount > 0:
					src.add(src.output, item, -amount)
					dst.add(dst.input, item, amount)
					moved = true
	return moved


func _add_stat(kind: String, building_id: String, item: String, n: int) -> void:
	var by_building: Dictionary = stats[kind]
	if not by_building.has(building_id):
		by_building[building_id] = {}
	var per_item: Dictionary = by_building[building_id]
	per_item[item] = int(per_item.get(item, 0)) + n


static func _diff(after: Dictionary, before: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for k in after:
		var d := int(after[k]) - int(before.get(k, 0))
		if d != 0:
			result[k] = d
	return result


# ================================================================ 저장

func to_dict() -> Dictionary:
	var list: Array = []
	for b: BuildingState in buildings:
		list.append(b.to_dict())
	var unlocked_ids: Array = unlocked.keys()
	unlocked_ids.sort()
	return {
		"save_version": SAVE_VERSION,
		"player": {"character_id": "protagonist", "name": player_name},
		"gold": gold,
		"buildings": list,
		"unlocked": unlocked_ids,
		"stats": stats.duplicate(true),
		"sim_time_ms": sim_time_ms,
		"last_processed_utc": last_processed_utc,
		"next_instance": _next_instance,
		"tutorial": {"step": tutorial_step, "skipped": tutorial_skipped},
	}


func from_dict(d: Dictionary) -> void:
	player_name = String(d.get("player", {}).get("name", ""))
	gold = int(d.get("gold", 0))
	sim_time_ms = int(d.get("sim_time_ms", 0))
	last_processed_utc = float(d.get("last_processed_utc", 0.0))
	_next_instance = int(d.get("next_instance", 1))
	var tut: Dictionary = d.get("tutorial", {})
	tutorial_step = int(tut.get("step", 0))
	tutorial_skipped = bool(tut.get("skipped", false))
	unlocked.clear()
	for id in d.get("unlocked", []):
		unlocked[String(id)] = true
	stats = {"produced": {}, "sold": {}}
	var saved_stats: Dictionary = d.get("stats", {})
	for kind in ["produced", "sold"]:
		var by_building: Dictionary = saved_stats.get(kind, {})
		for bid in by_building:
			stats[kind][String(bid)] = BuildingState.to_int_dict(by_building[bid])
	buildings.clear()
	for bd in d.get("buildings", []):
		var b := BuildingState.new()
		b.from_dict(bd)
		if not data.buildings.has(b.building_id):
			push_warning("저장된 시설 정의가 없어 제외: %s" % b.building_id)
			continue
		# 지도 개편: 저장된 구역 대신 현재 부지 정의의 구역을 쓴다
		b.zone_id = _plot_zone(b.plot_id, b.building_id)
		# 데이터에서 사라진 레시피의 작업은 재료를 돌려주고 취소
		if not b.job.is_empty() and not data.recipes.has(String(b.job["recipe_id"])):
			for item in b.job["in_process"]:
				b.add(b.input, String(item), int(b.job["in_process"][item]))
			b.job = {}
		if not b.sale_job.is_empty() and not data.recipes.has(String(b.sale_job["recipe_id"])):
			for item in b.sale_job["in_process"]:
				b.add(b.output, String(item), int(b.sale_job["in_process"][item]))
			b.sale_job = {}
		buildings.append(b)
	_all_unlocked = false
	_invalidate_cache()
	refresh_unlocks()
	_settle()
