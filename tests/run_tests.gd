extends SceneTree
## 생산·경제 로직 자동 테스트 (생산 및 경제 시스템 설계서 10장 기반)
## 실행: Godot --headless --path <프로젝트> --script res://tests/run_tests.gd

const GameData = preload("res://scripts/core/game_data.gd")
const VillageSim = preload("res://scripts/core/village_sim.gd")
const SaveSystem = preload("res://scripts/save/save_system.gd")
const NameRules = preload("res://scripts/core/name_rules.gd")
const Tutorial = preload("res://scripts/core/tutorial.gd")
const RoadLayer = preload("res://scripts/world/road_layer.gd")
const BuildingView = preload("res://scripts/world/building_view.gd")
const ResidentView = preload("res://scripts/world/resident_view.gd")

var data: GameData
var _pass := 0
var _fail := 0


func _init() -> void:
	data = GameData.new()
	data.load_all()
	print("=== 데이터 검증 ===")
	for w in data.warnings:
		print("  [경고] ", w)
	_check("데이터 오류 없음 (%d건)" % data.errors.size(), data.errors.is_empty())
	for e in data.errors:
		print("  [오류] ", e)

	print("=== 생산·경제 테스트 ===")
	_test_wheat()
	_test_mill()
	_test_bake_and_sell()
	_test_output_full()
	_test_logistics_limit()
	_test_save_mid_job()
	_test_stock_persists()
	_test_offline_equivalence()
	_test_offline_cap_and_repeat()
	_test_clock_rewind()
	_test_cafe_without_milk()
	_test_general_store_no_gold()
	_test_unlock_chain()
	_test_full_chain_10min()
	_test_upgrade()
	_test_build_rules()
	_test_save_file_roundtrip()
	_test_performance()
	_test_residents_and_unlock_text()
	_test_layout_data()
	print("=== 첫 실행 경험 테스트 ===")
	_test_name_rules()
	_test_josa()
	_test_tutorial_flow()
	print("=== 화면 다듬기 테스트 ===")
	_test_visual_helpers()
	_test_scripts_compile()

	print("=== 결과: 통과 %d / 실패 %d ===" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


# ---------------------------------------------------------------- 도우미

func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		_pass += 1
		print("  [통과] ", name)
	else:
		_fail += 1
		print("  [실패] ", name, ("  → " + detail) if detail != "" else "")


func _new_sim() -> VillageSim:
	var sim := VillageSim.new(data)
	sim.new_game("테스트", 0.0)
	return sim


## 해금·골드 조건을 무시하고 시설을 설치
func _force_build(sim: VillageSim, id: String):
	sim.unlocked[id] = true
	sim.gold += sim.build_cost(id)
	var reason := sim.build(id)
	assert(reason == "", reason)
	return sim.find_building(id)


## 빵집이 없는 빈 마을 (특정 시설만 단독 테스트할 때)
func _empty_sim() -> VillageSim:
	var sim := _new_sim()
	sim.buildings.clear()
	return sim


# ---------------------------------------------------------------- 테스트

func _test_wheat() -> void:
	var sim := _empty_sim()
	var farm = _force_build(sim, "wheat_farm")
	sim.advance(10000)
	_check("밀 생산: 10초 → 밀 1", int(farm.output.get("wheat", 0)) == 1, str(farm.output))


func _test_mill() -> void:
	var sim := _empty_sim()
	var mill = _force_build(sim, "flour_mill")
	mill.input["wheat"] = 1
	sim.advance(10000)
	_check("가공: 밀 1 → 10초 → 밀가루 1", int(mill.input.get("wheat", 0)) == 0 and int(mill.output.get("flour", 0)) == 1, "%s %s" % [mill.input, mill.output])


func _test_bake_and_sell() -> void:
	var sim := _new_sim()
	var bakery = sim.find_building("bakery")
	bakery.input = {"flour": 1}
	sim.advance(0)
	sim.advance(15000)
	_check("생산: 밀가루 1 → 15초 → 식빵 1 (판매 시작)", sim.stat("produced", "bakery", "bread") == 1 and not bakery.sale_job.is_empty())
	var g := sim.gold
	sim.advance(5000)
	_check("판매: 5초 → 골드 +10", sim.gold - g == 10 and sim.stat("sold", "bakery", "bread") == 1, "gold %d→%d" % [g, sim.gold])


func _test_output_full() -> void:
	var sim := _empty_sim()
	var farm = _force_build(sim, "wheat_farm")
	sim.advance(700000)
	_check("출력 포화: 밀 60/60에서 대기", int(farm.output.get("wheat", 0)) == 60 and farm.state == "OUTPUT_FULL", "%s %s" % [farm.output, farm.state])
	var mill = _force_build(sim, "flour_mill")
	_check("포화 해소: 제분소 설치 시 자동 이전 후 생산 재개", int(farm.output.get("wheat", 0)) < 60 and not farm.job.is_empty() and int(mill.input.get("wheat", 0)) > 0)


func _test_logistics_limit() -> void:
	var sim := _empty_sim()
	var farm = _force_build(sim, "wheat_farm")
	var mill = _force_build(sim, "flour_mill")
	farm.job = {}
	mill.job = {}
	farm.output = {"wheat": 8}
	mill.input = {"wheat": 29}
	sim._run_logistics()
	_check("운송: 밀 8, 제분소 29/30 → 1개만 이전", int(farm.output.get("wheat", 0)) == 7 and int(mill.input.get("wheat", 0)) == 30, "%s %s" % [farm.output, mill.input])


func _test_save_mid_job() -> void:
	var sim := _empty_sim()
	var mill = _force_build(sim, "flour_mill")
	mill.input["wheat"] = 1
	sim.advance(5000)
	var json := JSON.stringify(sim.to_dict())
	var sim2 := VillageSim.new(data)
	sim2.from_dict(JSON.parse_string(json))
	var mill2 = sim2.find_building("flour_mill")
	_check("진행 중 저장: 복구 후 남은 시간 5초", int(mill2.job.get("remaining_ms", -1)) == 5000, str(mill2.job))
	sim2.advance(5000)
	_check("진행 중 저장: 추가 5초에 완료, 재료 중복 차감 없음", int(mill2.output.get("flour", 0)) == 1 and int(mill2.input.get("wheat", 0)) == 0 and sim2.find_negative() == "")


func _test_stock_persists() -> void:
	var sim := _empty_sim()
	var farm = _force_build(sim, "wheat_farm")
	sim.advance(700000)
	var before: Dictionary = farm.output.duplicate()
	var g := sim.gold
	sim.advance(3 * 24 * 3600 * 1000)
	_check("시간 경과: 3일 지나도 기존 재고·골드 동일", farm.output == before and sim.gold == g)


func _full_chain_sim() -> VillageSim:
	var sim := _new_sim()
	_force_build(sim, "wheat_farm")
	_force_build(sim, "flour_mill")
	return sim


func _test_offline_equivalence() -> void:
	var a := _full_chain_sim()
	var b := _full_chain_sim()
	for i in 3600:
		a.advance(1000)
	b.advance(3600 * 1000)
	var da := a.to_dict()
	var db := b.to_dict()
	_check("오프라인 비교: 1초씩 1시간 vs 한 번에 1시간 결과 동일", JSON.stringify(da) == JSON.stringify(db), "gold %d vs %d" % [a.gold, b.gold])


func _test_offline_cap_and_repeat() -> void:
	var sim := _full_chain_sim()
	sim.last_processed_utc = 1000.0
	var t0 := sim.sim_time_ms
	var s1 := sim.catch_up(1000.0 + 24 * 3600)
	_check("상한 초과: 24시간 경과 → 12시간만 인정", is_equal_approx(float(s1["credited_sec"]), 43200.0) and sim.sim_time_ms - t0 == 43200000)
	_check("상한 초과: 정산 골드 증가", int(s1["gold_delta"]) > 0, str(s1["gold_delta"]))
	var g := sim.gold
	var s2 := sim.catch_up(1000.0 + 24 * 3600)
	_check("반복 복귀: 같은 시각 재정산 시 보상 중복 없음", float(s2["credited_sec"]) == 0.0 and sim.gold == g)


func _test_clock_rewind() -> void:
	var sim := _full_chain_sim()
	sim.last_processed_utc = 5000.0
	var g := sim.gold
	var s := sim.catch_up(100.0)
	_check("시각 역행: 경과 0, 기준 시각 유지", float(s["credited_sec"]) == 0.0 and sim.gold == g and sim.last_processed_utc == 5000.0)


func _test_cafe_without_milk() -> void:
	var sim := _empty_sim()
	var cafe = _force_build(sim, "cafe")
	cafe.input = {"coffee_beans": 5}
	sim.advance(60000)
	_check("카페: 우유 없으면 라테 대기, 아메리카노 생산", sim.stat("produced", "cafe", "americano") > 0 and sim.stat("produced", "cafe", "latte") == 0)
	cafe.input["milk"] = 2
	sim.advance(120000)
	_check("카페: 우유 공급 시 라테 생산", sim.stat("produced", "cafe", "latte") > 0)


func _test_general_store_no_gold() -> void:
	var sim := _empty_sim()
	var store = _force_build(sim, "general_store")
	sim.gold = 0
	store.job = {}
	store.output = {"wooden_box": 3}
	sim.advance(0)
	_check("잡화점: 골드 부족 시 도매 정지", store.state == "NO_GOLD" and store.job.is_empty(), store.state)
	sim.advance(5000)
	_check("잡화점: 기존 재고는 계속 판매", sim.stat("sold", "general_store", "wooden_box") >= 1 and sim.gold >= 0)


func _test_unlock_chain() -> void:
	var sim := _new_sim()
	_check("해금: 시작 시 밀밭 잠김", not sim.unlocked.get("wheat_farm", false))
	sim.advance(20000)
	_check("해금: 첫 식빵 판매(20초) 후 밀밭 해금", sim.unlocked.get("wheat_farm", false))
	_check("해금: 밀밭 건설", sim.build("wheat_farm") == "")
	sim.advance(10000)
	_check("해금: 첫 밀 수확 후 제분소 해금", sim.unlocked.get("flour_mill", false))
	_check("해금: 제분소 건설", sim.build("flour_mill") == "")
	_check("해금: 제분소 건설 후 창고 해금", sim.unlocked.get("warehouse", false))
	_check("해금: 주민 주택은 마을 레벨 미정으로 잠김", not sim.unlocked.get("house", false))


func _test_full_chain_10min() -> void:
	var sim := _new_sim()
	sim.advance(20000)
	sim.build("wheat_farm")
	sim.advance(10000)
	sim.build("flour_mill")
	var g := sim.gold
	sim.advance(600000)
	var bakery = sim.find_building("bakery")
	_check("체인 10분: 밀→밀가루→식빵→골드 흐름 동작", sim.gold > g and sim.stat("produced", "flour_mill", "flour") > 0, "gold %d→%d" % [g, sim.gold])
	_check("체인 10분: 음수 재고·골드 없음", sim.find_negative() == "", sim.find_negative())
	# 정상상태 매출은 빵 생산 병목(15초당 10골드 = 분당 40골드)을 넘지 않아야 함
	var per_min := float(sim.gold - g) / 10.0
	_check("체인 10분: 분당 매출 ≤ 40골드 (병목 준수, 실제 %.1f)" % per_min, per_min <= 40.0 + 0.001)
	_check("체인 10분: 빵집 상태 정상", bakery.state in ["PRODUCING", "NO_INPUT"], bakery.state)


func _test_upgrade() -> void:
	var sim := _new_sim()
	var bakery = sim.find_building("bakery")
	_check("업그레이드 비용: 빵집 1→2 = 300", sim.upgrade_cost(bakery) == 300)
	var g := sim.gold
	_check("업그레이드: 빵집 Lv2", sim.upgrade(bakery) == "" and bakery.level == 2 and g - sim.gold == 300)
	_check("업그레이드: 용량 1.5배 (30→45)", sim.input_capacity(bakery) == 45 and sim.output_capacity(bakery) == 45)
	_check("업그레이드 비용: 빵집 2→3 = 600", sim.upgrade_cost(bakery) == 600)
	# 진행 중 작업은 그대로, 다음 작업부터 0.8배 (15초 → 12초)
	sim.advance(20000)
	var next_total := int(bakery.job.get("total_ms", 0))
	_check("업그레이드: 다음 생산 시간 12초", next_total == 12000, str(next_total))
	sim.advance(7000)  # 27초: Lv2로 구운 식빵의 판매 시작
	var sale_total := int(bakery.sale_job.get("total_ms", 0))
	_check("업그레이드: 판매 주기는 5초 그대로", sale_total == 5000, str(sale_total))
	sim.gold = 0
	_check("업그레이드: 골드 부족 거절", sim.upgrade(bakery) == "골드가 부족해요" and bakery.level == 2)


func _test_build_rules() -> void:
	var sim := _new_sim()
	_check("건설: 잠긴 시설 거절", sim.build("flour_mill") == "아직 잠겨 있어요")
	sim.unlocked["wheat_farm"] = true
	sim.gold = 100
	_check("건설: 골드 부족 거절 (골드 차감 없음)", sim.build("wheat_farm") == "골드가 부족해요" and sim.gold == 100)
	sim.gold = 1000
	sim.build("wheat_farm")
	_check("건설: 같은 부지 중복 설치 거절", sim.build("wheat_farm") == "빈 부지가 없어요")
	_check("건설: 부지 좌표 기록", sim.find_building("wheat_farm").plot_id == "p_wheat")


func _test_save_file_roundtrip() -> void:
	var sim := _full_chain_sim()
	sim.advance(123456)
	var ok := SaveSystem.save_game(sim.to_dict(), "test_save")
	SaveSystem.save_game(sim.to_dict(), "test_save")  # 두 번째 저장으로 .bak 생성
	var loaded := SaveSystem.load_game("test_save")
	var sim2 := VillageSim.new(data)
	sim2.from_dict(loaded)
	_check("저장 파일: 저장·불러오기 후 상태 동일", ok and JSON.stringify(sim2.to_dict()) == JSON.stringify(sim.to_dict()))
	var f := FileAccess.open("user://test_save.json", FileAccess.WRITE)
	f.store_string("{손상된 파일")
	f.close()
	var from_bak := SaveSystem.load_game("test_save")
	_check("저장 파일: 본 파일 손상 시 백업에서 복구", not from_bak.is_empty())
	SaveSystem.delete_game("test_save")


func _test_performance() -> void:
	var sim := _full_chain_sim()
	sim.upgrade(sim.find_building("bakery"))
	var t := Time.get_ticks_msec()
	sim.advance(43200 * 1000)
	var ms := Time.get_ticks_msec() - t
	_check("성능: 12시간 오프라인 정산 %d ms (< 1000, 이전 1566)" % ms, ms < 1000)


func _test_residents_and_unlock_text() -> void:
	var sim := _new_sim()
	_check("주민: 시작 시 토담만 등장 (주민 1)", sim.population() == 1)
	var lines := sim.unlock_conditions_text("wheat_farm")
	_check("해금 안내: 밀밭 조건 문구 '(0/1)'", lines.size() == 1 and lines[0].contains("(0/1)"), str(lines))
	sim.advance(20000)
	sim.build("wheat_farm")
	_check("주민: 밀밭 건설 후 황보리 등장 (주민 2)", sim.population() == 2)


func _test_layout_data() -> void:
	# 부지끼리 겹치지 않고, 도로와 겹치지 않으며, 출입 셀이 도로에 닿는지
	for zid in data.zones:
		var occupied: Dictionary = {}
		var overlap := ""
		for p in data.zone_plots(zid):
			var o: Array = p["tile_origin"]
			var f: Array = p["footprint_tiles"]
			for x in range(int(o[0]), int(o[0]) + int(f[0])):
				for y in range(int(o[1]), int(o[1]) + int(f[1])):
					var key := Vector2i(x, y)
					if occupied.has(key):
						overlap = "%s↔%s" % [occupied[key], p["plot_id"]]
					occupied[key] = p["plot_id"]
		_check("배치(%s): 부지끼리 겹침 없음" % zid, overlap == "", overlap)
		var road: Dictionary = {}
		for r in data.terrain.get(zid, {}).get("roads", []):
			for x in range(int(r[0]), int(r[0]) + int(r[2])):
				for y in range(int(r[1]), int(r[1]) + int(r[3])):
					road[Vector2i(x, y)] = true
		var on_road := ""
		for cell in occupied:
			if road.has(cell):
				on_road = "%s@%s" % [occupied[cell], cell]
		_check("배치(%s): 부지가 도로를 침범하지 않음" % zid, on_road == "", on_road)
		var cut := ""
		for p in data.zone_plots(zid):
			for c in p.get("interaction_tiles", []):
				var cell := Vector2i(int(c[0]), int(c[1]))
				var touches := road.has(cell)
				for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					touches = touches or road.has(cell + d)
				if not touches:
					cut += "%s " % p["plot_id"]
		_check("배치(%s): 출입 셀이 도로에 닿음" % zid, cut == "", cut)

	# 지도 개편: 예전 저장(밀밭이 production 구역)도 현재 부지 구역으로 옮겨 불러온다
	var sim := _new_sim()
	_force_build(sim, "wheat_farm")
	var saved: Dictionary = sim.to_dict()
	for bd in saved["buildings"]:
		if String(bd["building_id"]) == "wheat_farm":
			bd["zone_id"] = "production"
	var loaded := VillageSim.new(data)
	loaded.from_dict(saved)
	var farm = loaded.find_building("wheat_farm")
	_check("지도 개편: 예전 저장의 시설 구역을 부지 기준으로 갱신",
			farm != null and farm.zone_id == data.plot_def("p_wheat")["zone_id"], str(farm.zone_id if farm else "없음"))
	_check("지도 개편: 건설 시 구역 = 부지 구역", sim.find_building("wheat_farm").zone_id == data.building_zone("wheat_farm"))


func _test_name_rules() -> void:
	var rules: Dictionary = data.characters.get("name_rules", {})
	var msgs: Dictionary = rules.get("error_messages_ko", {})
	var cases := [
		["보리", ""],
		["  고양이  ", ""],
		["Kim 2", ""],
		["", "required"],
		["   ", "required"],
		["가나다라마바사아자차카타파", "too_long"],
		["가나다라마바사아자차카타", ""],
		["a  b", "invalid_characters"],
		["빵!", "invalid_characters"],
		["빵😀", "invalid_characters"],
		[" 앞뒤", ""],
	]
	var bad := ""
	for c in cases:
		var got := NameRules.validate(rules, String(c[0]))
		var want := "" if String(c[1]) == "" else String(msgs.get(String(c[1]), "?"))
		if got != want:
			bad += "'%s'→'%s' " % [c[0], got]
	_check("이름 규칙: 길이·공백·특수문자·이모지 검사 (%d건)" % cases.size(), bad == "", bad)
	_check("이름 규칙: 앞뒤 공백 제거", NameRules.normalize(rules, "  고양이 ") == "고양이")


func _test_josa() -> void:
	var cases := [
		["{name:은는} 왔다", "보리", "보리는 왔다"],
		["{name:은는} 왔다", "곰", "곰은 왔다"],
		["{name:이가}", "토담", "토담이"],
		["{name:을를}", "보리", "보리를"],
		["저는 {name:이에요}.", "토담", "저는 토담이에요."],
		["저는 {name:이에요}.", "보리", "저는 보리예요."],
		["{name:은는}", "Kim", "Kim은(는)"],
		["{name:이가}", "고양이3", "고양이3이"],
		["안녕 {name}!", "냥", "안녕 냥!"],
	]
	var bad := ""
	for c in cases:
		var got := Tutorial.format_text(String(c[0]), String(c[1]))
		if got != String(c[2]):
			bad += "%s→%s " % [c[2], got]
	_check("대사: 이름·조사 치환 (%d건)" % cases.size(), bad == "", bad)


func _test_tutorial_flow() -> void:
	_check("튜토리얼: 프롤로그·단계 데이터 있음",
			not data.tutorial.get("prologue", []).is_empty() and Tutorial.steps(data).size() >= 5)
	var missing := ""
	for id in Tutorial.speakers_in(data):
		var sheet := Tutorial.speaker_sheet(id)
		if sheet != "" and not ResourceLoader.exists(sheet):
			missing += id + " "
	_check("튜토리얼: 화자 이미지 모두 있음", missing == "", missing)

	var sim := _new_sim()
	var s0: Dictionary = Tutorial.ready_step(data, sim)
	_check("튜토리얼: 시작하자마자 토담 인사", String(s0.get("id", "")) == "todam_welcome")
	Tutorial.complete_step(sim)
	_check("튜토리얼: 판매 전에는 다음 단계 대기", Tutorial.ready_step(data, sim).is_empty())
	_check("튜토리얼: 대기 중 안내 문구 표시", Tutorial.current_hint(data, sim) != "")
	sim.advance(20000)
	_check("튜토리얼: 첫 판매 후 밀밭 안내", String(Tutorial.ready_step(data, sim).get("id", "")) == "first_sale")
	Tutorial.complete_step(sim)
	sim.build("wheat_farm")
	_check("튜토리얼: 밀밭 건설 후 황보리 등장", String(Tutorial.ready_step(data, sim).get("id", "")) == "farm_built")

	var lines := Tutorial.resolve_lines(data, Tutorial.ready_step(data, sim).get("lines", []), "나비")
	_check("튜토리얼: 화자 이름 황보리 + 주인공 이름 치환",
			String(lines[0]["name"]) == "황보리" and String(lines[0]["text"]).contains("나비"), str(lines[0]))

	var restored := VillageSim.new(data)
	restored.from_dict(sim.to_dict())
	_check("튜토리얼: 진행 단계 저장·복원", restored.tutorial_step == sim.tutorial_step and restored.player_name == "테스트")
	Tutorial.skip(restored)
	_check("튜토리얼: 건너뛰면 종료·안내 숨김",
			Tutorial.is_done(data, restored) and Tutorial.current_hint(data, restored) == "")
	var old_save: Dictionary = sim.to_dict()
	old_save.erase("tutorial")
	restored.from_dict(old_save)
	_check("튜토리얼: 예전 저장(필드 없음)도 0단계부터", restored.tutorial_step == 0 and not restored.tutorial_skipped)


func _test_visual_helpers() -> void:
	# 도로: 가로 3칸 + 가운데에서 아래로 1칸 (T자)
	var cells: Dictionary = RoadLayer.road_cells([[0, 0, 3, 1], [1, 1, 1, 1]])
	_check("도로: 셀 집합 4칸", cells.size() == 4)
	var m_mid: int = RoadLayer.neighbor_mask(cells, Vector2i(1, 0))
	var m_end: int = RoadLayer.neighbor_mask(cells, Vector2i(0, 0))
	_check("도로: T자 가운데 이웃 = 좌·우·아래", m_mid == (RoadLayer.LEFT | RoadLayer.RIGHT | RoadLayer.DOWN), str(m_mid))
	_check("도로: 끝 칸 이웃 = 오른쪽만", m_end == RoadLayer.RIGHT, str(m_end))
	for zid in data.terrain:
		var style := String(data.terrain[zid].get("road_style", ""))
		_check("도로(%s): road_style 지정" % zid, style in ["stone", "dirt"], style)

	# 건물 배율: 부지 폭에 맞추고 0.25 단위, 높이 제한
	var s1: float = BuildingView.display_scale(Vector2(192, 160), Vector2(180, 170), 0.95, 1.0)
	var s2: float = BuildingView.display_scale(Vector2(288, 256), Vector2(176, 160), 0.95, 1.0)
	var s3: float = BuildingView.display_scale(Vector2(128, 64), Vector2(100, 150), 0.95, 1.0)
	_check("건물 배율: 빵집 부지 6×5 → 1.0배", is_equal_approx(s1, 1.0), str(s1))
	_check("건물 배율: 밀밭 부지 9×8 → 1.5배", is_equal_approx(s2, 1.5), str(s2))
	_check("건물 배율: 얕은 부지는 높이 제한 (≤0.77 → 0.75)", is_equal_approx(s3, 0.75), str(s3))

	# 캐릭터 방향
	var dirs := [ResidentView.dir_for(Vector2(10, 2)), ResidentView.dir_for(Vector2(-10, 0)),
			ResidentView.dir_for(Vector2(0, 5)), ResidentView.dir_for(Vector2(1, -8))]
	_check("캐릭터: 이동 방향 → 오른쪽·왼쪽·아래·위", dirs == ["right", "left", "down", "up"], str(dirs))
	var no_cells := ""
	for r in data.residents.get("residents", []):
		var dc: Variant = r.get("sprites", {}).get("idle", {}).get("direction_cells")
		if not (dc is Dictionary):
			no_cells += String(r.get("id")) + " "
	_check("캐릭터: 모든 주민에 방향 칸 지정", no_cells == "", no_cells)


## 콘솔 테스트(--script) 모드에서는 Autoload(GameState)가 등록되지 않으므로
## GameState를 직접 참조하는 game_ui.gd / game_main.gd / title_main.gd / debug_main.gd는
## 여기서 제외하고 실제 게임 실행(F5) 로그로 검증한다.
func _test_scripts_compile() -> void:
	for path in ["res://scripts/world/world_camera.gd", "res://scripts/world/building_view.gd",
			"res://scripts/world/resident_view.gd", "res://scripts/world/zone_view.gd",
			"res://scripts/core/game_state.gd", "res://scripts/core/game_data.gd",
			"res://scripts/core/village_sim.gd", "res://scripts/save/save_system.gd",
			"res://scripts/core/name_rules.gd", "res://scripts/core/tutorial.gd",
			"res://scripts/ui/dialogue_box.gd", "res://scripts/world/road_layer.gd"]:
		var s: Script = load(path)
		_check("스크립트 컴파일: %s" % path.get_file(), s != null and s.can_instantiate())
