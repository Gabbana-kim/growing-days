extends RefCounted
## 게임 데이터 로딩 및 참조 검증 (data/*.json)
## 화면·저장과 독립된 읽기 전용 정의 데이터를 보관한다.

var buildings: Dictionary = {}          # building_id -> 정의
var building_order: Array[String] = []  # buildings.json 순서
var items: Dictionary = {}              # item_id -> 정의
var recipes: Dictionary = {}            # recipe_id -> 정의
var routes: Array = []                  # logistics routes
var economy: Dictionary = {}
var zones: Dictionary = {}              # zone_id -> 정의
var plots: Array = []
var terrain: Dictionary = {}            # zone_id -> {roads: [[x,y,w,h]], water: [...]}
var characters: Dictionary = {}
var residents: Dictionary = {}
var tutorial: Dictionary = {}           # 프롤로그·튜토리얼 대사 (tutorial.json)

var errors: PackedStringArray = []
var warnings: PackedStringArray = []

var _production_by_building: Dictionary = {}
var _sale_by_building: Dictionary = {}


func load_all(base_dir: String = "res://data") -> bool:
	errors.clear()
	warnings.clear()
	buildings.clear()
	building_order.clear()
	items.clear()
	recipes.clear()
	routes.clear()
	zones.clear()
	plots.clear()
	_production_by_building.clear()
	_sale_by_building.clear()

	var b: Variant = _read_json(base_dir + "/buildings.json")
	if b is Dictionary:
		for def in b.get("buildings", []):
			var id: String = def["building_id"]
			buildings[id] = def
			building_order.append(id)

	var it: Variant = _read_json(base_dir + "/items.json")
	if it is Dictionary:
		for def in it.get("items", []):
			items[String(def["item_id"])] = def

	var rc: Variant = _read_json(base_dir + "/recipes.json")
	if rc is Dictionary:
		for def in rc.get("recipes", []):
			var rid: String = def["recipe_id"]
			recipes[rid] = def
			var bid: String = def["building_id"]
			var target: Dictionary = _sale_by_building if String(def.get("slot", "production")) == "sale" else _production_by_building
			if not target.has(bid):
				target[bid] = []
			target[bid].append(def)

	var lg: Variant = _read_json(base_dir + "/logistics.json")
	if lg is Dictionary:
		routes = lg.get("routes", [])

	var ec: Variant = _read_json(base_dir + "/economy.json")
	if ec is Dictionary:
		economy = ec

	var zn: Variant = _read_json(base_dir + "/zones.json")
	if zn is Dictionary:
		for z in zn.get("zones", []):
			zones[String(z["zone_id"])] = z
		plots = zn.get("plots", [])
		terrain = zn.get("terrain", {})

	var ch: Variant = _read_json(base_dir + "/characters.json")
	if ch is Dictionary:
		characters = ch

	var rs: Variant = _read_json(base_dir + "/residents.json")
	if rs is Dictionary:
		residents = rs

	tutorial = {}
	if FileAccess.file_exists(base_dir + "/tutorial.json"):
		var tu: Variant = _read_json(base_dir + "/tutorial.json")
		if tu is Dictionary:
			tutorial = tu
	else:
		warnings.append("tutorial.json 없음 — 프롤로그·튜토리얼 생략")

	_validate()
	return errors.is_empty()


# ---------------------------------------------------------------- 조회

func building_def(building_id: String) -> Dictionary:
	return buildings.get(building_id, {})


func building_name(building_id: String) -> String:
	return String(building_def(building_id).get("name_ko", building_id))


func item_name(item_id: String) -> String:
	return String(items.get(item_id, {}).get("name_ko", item_id))


func production_recipes(building_id: String) -> Array:
	return _production_by_building.get(building_id, [])


func sale_recipes(building_id: String) -> Array:
	return _sale_by_building.get(building_id, [])


func level_effect(level: int) -> Dictionary:
	for e in economy.get("level_effects", []):
		if int(e["level"]) == level:
			return e
	return {"level": level, "time_multiplier": 1.0, "storage_multiplier": 1.0}


func plots_for(building_id: String) -> Array:
	var result: Array = []
	for p in plots:
		if String(p["allowed_building_id"]) == building_id:
			result.append(p)
	return result


func plot_def(plot_id: String) -> Dictionary:
	for p in plots:
		if String(p["plot_id"]) == plot_id:
			return p
	return {}


## 시설이 지어지는 구역 = 그 시설 부지의 구역 (부지가 없으면 buildings.json의 zone_id)
func building_zone(building_id: String) -> String:
	var ps := plots_for(building_id)
	if not ps.is_empty():
		return String(ps[0]["zone_id"])
	return String(building_def(building_id).get("zone_id", ""))


func zone_plots(zone_id: String) -> Array:
	var result: Array = []
	for p in plots:
		if String(p["zone_id"]) == zone_id:
			result.append(p)
	return result


func sprite_path(building_id: String, level: int) -> String:
	var visual: Dictionary = building_def(building_id).get("visual", {})
	for lv in visual.get("levels", []):
		if int(lv["level"]) == level and lv.get("sprite_path") != null:
			return String(lv["sprite_path"])
	return ""


# ---------------------------------------------------------------- 내부

func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		errors.append("데이터 파일 없음: %s" % path)
		return null
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	var err := json.parse(text)
	if err != OK:
		errors.append("JSON 파싱 실패: %s (줄 %d) %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	return json.data


func _validate() -> void:
	# 건물 → 해금 조건 참조
	for id in building_order:
		var def: Dictionary = buildings[id]
		for c in def.get("unlock", {}).get("all_of", []):
			if c.has("building_id") and not buildings.has(String(c["building_id"])):
				errors.append("[%s] 해금 조건의 알 수 없는 시설: %s" % [id, c["building_id"]])
			if c.has("item_id") and not items.has(String(c["item_id"])):
				errors.append("[%s] 해금 조건의 알 수 없는 아이템: %s" % [id, c["item_id"]])
		for item in def.get("inventory", {}).get("starting_input", {}):
			if not items.has(String(item)):
				errors.append("[%s] 시작 재고의 알 수 없는 아이템: %s" % [id, item])
		# 실제 스프라이트 파일 존재 여부
		for lv in def.get("visual", {}).get("levels", []):
			var p: Variant = lv.get("sprite_path")
			if p != null and not _asset_exists(String(p)):
				errors.append("[%s] 건물 이미지 없음: %s" % [id, p])
		if not def.get("starting_building", false) and plots_for(id).is_empty():
			warnings.append("[%s] 배치 가능한 부지 없음" % id)

	# 레시피 참조
	for rid in recipes:
		var r: Dictionary = recipes[rid]
		if not buildings.has(String(r["building_id"])):
			errors.append("[%s] 알 수 없는 시설: %s" % [rid, r["building_id"]])
		for key in ["inputs", "outputs"]:
			for item in r.get(key, {}):
				if not items.has(String(item)):
					errors.append("[%s] 알 수 없는 아이템: %s" % [rid, item])
		if int(r.get("duration_ms", 0)) <= 0:
			errors.append("[%s] duration_ms는 1 이상이어야 함" % rid)
		# 판매가가 items.json과 일치하는지
		if String(r.get("slot", "")) == "sale":
			for item in r.get("inputs", {}):
				var sale: Variant = items.get(String(item), {}).get("sale")
				if sale is Dictionary and int(sale.get("unit_price_gold", -1)) != int(r.get("gold_reward", 0)):
					errors.append("[%s] 판매가가 items.json(%s)과 다름" % [rid, sale.get("unit_price_gold")])

	# 물류 경로
	for route in routes:
		var rid2: String = route.get("route_id", "?")
		for key in ["source_building_id", "target_building_id"]:
			if not buildings.has(String(route.get(key, ""))):
				errors.append("[%s] 알 수 없는 시설: %s" % [rid2, route.get(key)])
		if not items.has(String(route.get("item_id", ""))):
			errors.append("[%s] 알 수 없는 아이템: %s" % [rid2, route.get("item_id")])

	# 구역 배경 그림
	for zid in zones:
		var bg: Variant = zones[zid].get("background")
		if bg is Dictionary and not _asset_exists(String(bg.get("path", ""))):
			warnings.append("[%s] 배경 그림 없음 — 타일 지형으로 대신 그림: %s" % [zid, bg.get("path")])

	# 부지
	var seen: Dictionary = {}
	for p in plots:
		var pid: String = p["plot_id"]
		if seen.has(pid):
			errors.append("부지 ID 중복: %s" % pid)
		seen[pid] = true
		if not buildings.has(String(p["allowed_building_id"])):
			errors.append("[%s] 알 수 없는 시설: %s" % [pid, p["allowed_building_id"]])
		if not zones.has(String(p["zone_id"])):
			errors.append("[%s] 알 수 없는 구역: %s" % [pid, p["zone_id"]])
		else:
			var z: Dictionary = zones[String(p["zone_id"])]
			var o: Array = p["tile_origin"]
			var f: Array = p["footprint_tiles"]
			if int(o[0]) < 0 or int(o[1]) < 0 or int(o[0]) + int(f[0]) > int(z["width_tiles"]) or int(o[1]) + int(f[1]) > int(z["height_tiles"]):
				errors.append("[%s] 부지가 맵 범위를 벗어남" % pid)

	# 아이템 아이콘
	for iid in items:
		var icon: Variant = items[iid].get("icon_path")
		if icon != null and not _asset_exists(String(icon)):
			errors.append("[%s] 아이콘 없음: %s" % [iid, icon])

	# 캐릭터 이미지 (저장 상태로 표시된 파일만 검사)
	var sheets: Array = []
	for c in characters.get("characters", []):
		sheets.append(c)
	for r2 in residents.get("residents", []):
		sheets.append(r2)
	for c in sheets:
		var idle: Variant = c.get("sprites", {}).get("idle")
		if idle is Dictionary and String(idle.get("asset_status", "")) == "saved_not_engine_verified":
			if not _asset_exists(String(idle.get("path", ""))):
				errors.append("[%s] 캐릭터 이미지 없음: %s" % [c.get("id"), idle.get("path")])

	# 튜토리얼 대사·조건
	var speaker_ids: Dictionary = {"narration": true, "protagonist": true}
	for r3 in residents.get("residents", []):
		speaker_ids[String(r3.get("id", ""))] = true
	var talk: Array = tutorial.get("prologue", []).duplicate()
	for s in tutorial.get("steps", []):
		talk.append_array(s.get("lines", []))
		for c2 in s.get("trigger", []):
			if c2.has("building_id") and not buildings.has(String(c2["building_id"])):
				errors.append("[튜토리얼 %s] 알 수 없는 시설: %s" % [s.get("id"), c2["building_id"]])
			if c2.has("item_id") and not items.has(String(c2["item_id"])):
				errors.append("[튜토리얼 %s] 알 수 없는 아이템: %s" % [s.get("id"), c2["item_id"]])
	for l in talk:
		if not speaker_ids.has(String(l.get("speaker", "narration"))):
			errors.append("[튜토리얼] 알 수 없는 화자: %s" % l.get("speaker"))


func _asset_exists(path: String) -> bool:
	return FileAccess.file_exists(path) or ResourceLoader.exists(path)
