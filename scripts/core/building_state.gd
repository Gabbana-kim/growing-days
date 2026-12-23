extends RefCounted
## 설치된 시설 인스턴스의 런타임 상태 (저장 대상)

const STATE_IDLE := "IDLE"
const STATE_PRODUCING := "PRODUCING"
const STATE_NO_INPUT := "NO_INPUT"
const STATE_OUTPUT_FULL := "OUTPUT_FULL"
const STATE_NO_GOLD := "NO_GOLD"

var instance_id: String = ""
var building_id: String = ""
var zone_id: String = ""
var plot_id: String = ""
var level: int = 1
var input: Dictionary = {}    # item_id -> 수량 (사용 가능)
var output: Dictionary = {}   # item_id -> 수량 (사용 가능)
## 생산 작업: {recipe_id, remaining_ms, total_ms, in_process:{}, reserved_out:{}} / 비어 있으면 없음
var job: Dictionary = {}
## 판매 작업: {recipe_id, remaining_ms, total_ms, in_process:{}}
var sale_job: Dictionary = {}
var state: String = STATE_IDLE
var rr_index: int = 0         # 여러 레시피 순환 순번 (저장)


static func sum_dict(d: Dictionary) -> int:
	var total := 0
	for k in d:
		total += int(d[k])
	return total


static func to_int_dict(d: Variant) -> Dictionary:
	var result: Dictionary = {}
	if d is Dictionary:
		for k in d:
			var n := int(d[k])
			if n != 0:
				result[String(k)] = n
	return result


## 재고 증감. 음수 재고는 만들지 않는다.
func add(store: Dictionary, item: String, n: int) -> void:
	var cur := int(store.get(item, 0))
	var next := cur + n
	if next < 0:
		push_error("음수 재고 방지: %s %s %d%+d" % [instance_id, item, cur, n])
		next = 0
	if next == 0:
		store.erase(item)
	else:
		store[item] = next


func progress() -> float:
	if job.is_empty():
		return 0.0
	return 1.0 - float(job["remaining_ms"]) / maxf(1.0, float(job["total_ms"]))


func sale_progress() -> float:
	if sale_job.is_empty():
		return 0.0
	return 1.0 - float(sale_job["remaining_ms"]) / maxf(1.0, float(sale_job["total_ms"]))


func to_dict() -> Dictionary:
	return {
		"instance_id": instance_id,
		"building_id": building_id,
		"zone_id": zone_id,
		"plot_id": plot_id,
		"level": level,
		"input": input.duplicate(),
		"output": output.duplicate(),
		"job": job.duplicate(true),
		"sale_job": sale_job.duplicate(true),
		"rr_index": rr_index,
	}


func from_dict(d: Dictionary) -> void:
	instance_id = String(d.get("instance_id", ""))
	building_id = String(d.get("building_id", ""))
	zone_id = String(d.get("zone_id", ""))
	plot_id = String(d.get("plot_id", ""))
	level = int(d.get("level", 1))
	input = to_int_dict(d.get("input", {}))
	output = to_int_dict(d.get("output", {}))
	job = _job_from(d.get("job", {}))
	sale_job = _job_from(d.get("sale_job", {}))
	rr_index = int(d.get("rr_index", 0))
	state = STATE_PRODUCING if not job.is_empty() else STATE_IDLE


static func _job_from(j: Variant) -> Dictionary:
	if not (j is Dictionary) or j.is_empty():
		return {}
	return {
		"recipe_id": String(j.get("recipe_id", "")),
		"remaining_ms": int(j.get("remaining_ms", 0)),
		"total_ms": int(j.get("total_ms", 1)),
		"in_process": to_int_dict(j.get("in_process", {})),
		"reserved_out": to_int_dict(j.get("reserved_out", {})),
	}
