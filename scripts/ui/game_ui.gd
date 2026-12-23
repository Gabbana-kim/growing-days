extends CanvasLayer
## 게임 화면 UI: 상단 HUD, 하단 메뉴(건설·거래·꾸미기·지도), 하단 시트 패널, 알림.
## 게임 로직은 GameState를 통해서만 호출한다.

signal zone_requested(zone_id: String)

const C_TEXT := Color("#3b2414")
const C_CREAM := Color("#fff3d6")
const C_BROWN := Color("#8a5a33")

const STATE_KO := {
	"IDLE": "대기 중",
	"PRODUCING": "생산 중",
	"NO_INPUT": "재료 부족 — 공급을 기다리는 중",
	"OUTPUT_FULL": "저장 공간 부족 — 판매·운송되면 다시 생산",
	"NO_GOLD": "골드 부족 — 도매 입고 대기",
}
const ZONE_KO := {"village": "마을", "production": "새 터"}

var current_zone: String = "village"

var _gold_label: Label
var _level_label: Label
var _pop_label: Label
var _zone_label: Label
var _hint: PanelContainer
var _hint_label: Label
var _toast: Label
var _toast_time: float = 0.0
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: RichTextLabel
var _panel_actions: VBoxContainer
var _actions_scroll: ScrollContainer
var _body_fn: Callable = Callable()
var _actions: Array = []        # [{button, check: Callable, text_fn: Callable}]
var _refresh: float = 0.0


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 8)
	root.add_child(margin)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)

	col.add_child(_build_hud())

	_zone_label = Label.new()
	_zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_label.label_settings = _ls(20, C_CREAM, C_TEXT, 5)
	_zone_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_zone_label)

	_hint = PanelContainer.new()
	_hint.visible = false
	_hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_stylebox_override("panel", _box(Color(0.23, 0.14, 0.08, 0.78), 14, Color("#e9b65a"), 2, 14))
	_hint_label = Label.new()
	_hint_label.label_settings = _ls(21, Color("#ffe9a8"), Color(0, 0, 0, 0), 0)
	_hint.add_child(_hint_label)
	col.add_child(_hint)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)

	_toast = Label.new()
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.label_settings = _ls(22, C_CREAM, C_TEXT, 6)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_toast)

	col.add_child(_build_panel())
	col.add_child(_build_bottom_menu())

	set_zone(current_zone)
	_update_hud()


func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast.text = ""
	_refresh += delta
	if _refresh < 0.25:
		return
	_refresh = 0.0
	_update_hud()
	if _panel.visible:
		_update_panel()


# ================================================================ 공개 API

func set_zone(zone_id: String) -> void:
	current_zone = zone_id
	if _zone_label != null:
		_zone_label.text = "— %s —" % ZONE_KO.get(zone_id, zone_id)


## 튜토리얼 다음 할 일 표시 (빈 문자열이면 숨김)
func set_hint(text: String) -> void:
	if _hint == null:
		return
	_hint.visible = text != ""
	if _hint_label.text != "▶ " + text:
		_hint_label.text = "▶ " + text


func toast(text: String, seconds: float = 2.5) -> void:
	_toast.text = text
	_toast_time = seconds


func close_panel() -> void:
	_panel.visible = false
	_body_fn = Callable()
	_actions.clear()


func show_building(instance_id: String) -> void:
	var sim = GameState.sim
	var b = sim.find_instance(instance_id)
	if b == null:
		return
	var data = GameState.data
	_open_panel(String(data.building_name(b.building_id)), _building_body.bind(instance_id))
	if int(data.building_def(b.building_id).get("max_level", 1)) > 1:
		_add_action(_upgrade_text.bind(instance_id), _do_upgrade.bind(instance_id), _upgrade_check.bind(instance_id))
	_add_action(_const_text.bind("닫기"), close_panel, Callable())
	_update_panel()


func show_plot(plot_id: String) -> void:
	var data = GameState.data
	var sim = GameState.sim
	var plot: Dictionary = data.plot_def(plot_id)
	var bid := String(plot.get("allowed_building_id", ""))
	_open_panel("빈 부지 · %s" % data.building_name(bid), _plot_body.bind(bid))
	if sim.unlocked.get(bid, false):
		_add_action(_build_label.bind(bid, false), _build.bind(bid), _build_check.bind(bid))
	_add_action(_const_text.bind("닫기"), close_panel, Callable())
	_update_panel()


func show_build_list() -> void:
	var data = GameState.data
	var sim = GameState.sim
	_open_panel("건설", _build_list_body)
	for id in data.building_order:
		var bid: String = id
		if not sim.unlocked.get(bid, false) or sim.build_check(bid) == "빈 부지가 없어요":
			continue
		_add_action(_build_label.bind(bid, true), _build.bind(bid), _build_check.bind(bid))
	_add_action(_const_text.bind("닫기"), close_panel, Callable())
	_update_panel()


func show_trade() -> void:
	_open_panel("거래 · 창고", _trade_body)
	_add_action(_const_text.bind("[개발] 시간 +1분"), _dev_advance.bind(60), Callable())
	_add_action(_const_text.bind("[개발] 시간 +1시간"), _dev_advance.bind(3600), Callable())
	_add_action(_const_text.bind("[개발] 새 게임"), _confirm_reset, Callable())
	_add_action(_const_text.bind("닫기"), close_panel, Callable())
	_update_panel()


func show_map() -> void:
	_open_panel("지도", _map_body)
	for zid in ["village", "production"]:
		_add_action(_map_label.bind(String(zid)), _go_zone.bind(String(zid)), Callable())
	_add_action(_const_text.bind("닫기"), close_panel, Callable())
	_update_panel()


func show_offline(summary: Dictionary) -> void:
	_open_panel("다녀오셨어요!", _offline_body.bind(summary))
	_add_action(_const_text.bind("확인"), close_panel, Callable())
	_update_panel()


# ---------------------------------------------------------------- 버튼용 콜백

func _const_text(t: String) -> String:
	return t


func _build_label(bid: String, with_zone: bool) -> String:
	var data = GameState.data
	var prefix := ""
	if with_zone:
		prefix = "%s · " % ZONE_KO.get(String(data.building_zone(bid)), "")
	return "%s%s 건설 (%sG)" % [prefix, data.building_name(bid), _fmt(GameState.sim.build_cost(bid))]


func _build_check(bid: String) -> String:
	return GameState.sim.build_check(bid)


func _do_upgrade(instance_id: String) -> void:
	_do(GameState.upgrade(instance_id), "업그레이드 완료!")


func _dev_advance(seconds: int) -> void:
	GameState.debug_advance(seconds)
	toast("시간 +%d초" % seconds, 1.2)


func _map_label(zid: String) -> String:
	if zid == current_zone:
		return "%s (현재 위치)" % ZONE_KO[zid]
	return "%s로 이동" % ZONE_KO[zid]


func _go_zone(zid: String) -> void:
	close_panel()
	zone_requested.emit(zid)


func _toast_soon() -> void:
	toast("꾸미기는 준비 중이에요")


# ================================================================ 패널 본문

func _building_body(instance_id: String) -> String:
	var sim = GameState.sim
	var data = GameState.data
	var b = sim.find_instance(instance_id)
	if b == null:
		return "시설을 찾을 수 없어요."
	var lines: PackedStringArray = []
	lines.append("[b]Lv%d[/b] · %s · %s" % [b.level, ZONE_KO.get(b.zone_id, b.zone_id), STATE_KO.get(b.state, b.state)])
	for entry in sim.present_residents():
		if entry["instance"] == b:
			lines.append("담당: %s" % String(entry["resident"].get("name", {}).get("ko", "")))
	if not b.job.is_empty():
		lines.append("생산 진행 %d%%  (%s)" % [int(b.progress() * 100.0), _recipe_text(String(b.job["recipe_id"]), b)])
	if not b.sale_job.is_empty():
		lines.append("판매 진행 %d%%  (%s)" % [int(b.sale_progress() * 100.0), _recipe_text(String(b.sale_job["recipe_id"]), b)])
	if sim.input_capacity(b) > 0:
		lines.append("입력 재고 %d/%d · %s" % [_sum(b.input), sim.input_capacity(b), _items(b.input)])
	if sim.output_capacity(b) > 0:
		lines.append("출력 재고 %d/%d · %s" % [_sum(b.output), sim.output_capacity(b), _items(b.output)])
	var recipes: PackedStringArray = []
	for r in data.production_recipes(b.building_id) + data.sale_recipes(b.building_id):
		recipes.append(_recipe_text(String(r["recipe_id"]), b))
	if not recipes.is_empty():
		lines.append("[color=#7a5a3a]레시피: %s[/color]" % " / ".join(recipes))
	return "\n".join(lines)


func _plot_body(bid: String) -> String:
	var sim = GameState.sim
	var data = GameState.data
	var lines: PackedStringArray = []
	if sim.unlocked.get(bid, false):
		lines.append("건설 비용: %sG  (보유 %sG)" % [_fmt(sim.build_cost(bid)), _fmt(sim.gold)])
		var recipes: PackedStringArray = []
		for r in data.production_recipes(bid) + data.sale_recipes(bid):
			recipes.append(_recipe_text(String(r["recipe_id"]), null))
		if not recipes.is_empty():
			lines.append("하는 일: %s" % " / ".join(recipes))
	else:
		lines.append("[b]아직 잠겨 있어요.[/b] 열리는 조건:")
		for t in sim.unlock_conditions_text(bid):
			lines.append("· " + t)
	return "\n".join(lines)


func _build_list_body() -> String:
	var sim = GameState.sim
	var data = GameState.data
	var lines: PackedStringArray = ["보유 골드 [b]%sG[/b]" % _fmt(sim.gold)]
	var locked: PackedStringArray = []
	for id in data.building_order:
		if sim.unlocked.get(id, false):
			continue
		locked.append("· %s — %s" % [data.building_name(id), ", ".join(sim.unlock_conditions_text(id))])
	if not locked.is_empty():
		lines.append("[color=#7a5a3a]잠긴 시설[/color]")
		lines.append_array(locked)
	return "\n".join(lines)


func _trade_body() -> String:
	var sim = GameState.sim
	var data = GameState.data
	var lines: PackedStringArray = []
	lines.append("보유 골드 [b]%sG[/b]" % _fmt(sim.gold))
	lines.append("누적 판매: %s" % _items(sim.totals("sold")))
	lines.append("누적 생산: %s" % _items(sim.totals("produced")))
	lines.append("")
	for b in sim.buildings:
		var stock: Dictionary = b.input.duplicate()
		for k in b.output:
			stock[k] = int(stock.get(k, 0)) + int(b.output[k])
		lines.append("%s: %s" % [data.building_name(b.building_id), _items(stock)])
	return "\n".join(lines)


func _map_body() -> String:
	var sim = GameState.sim
	var lines: PackedStringArray = []
	for zid in ["village", "production"]:
		var count := 0
		var issues := 0
		for b in sim.buildings:
			if b.zone_id == zid:
				count += 1
				if b.state in ["NO_INPUT", "OUTPUT_FULL", "NO_GOLD"]:
					issues += 1
		lines.append("%s · 시설 %d곳%s" % [ZONE_KO[zid], count, (" · 확인 필요 %d곳" % issues) if issues > 0 else ""])
	return "\n".join(lines)


func _offline_body(summary: Dictionary) -> String:
	var sec := int(summary.get("credited_sec", 0))
	var lines: PackedStringArray = []
	lines.append("[b]%d시간 %d분[/b] 동안 마을이 일했어요." % [sec / 3600, (sec / 60) % 60])
	if float(summary.get("real_sec", 0)) > float(summary.get("credited_sec", 0)) + 1.0:
		lines.append("[color=#7a5a3a](최대 12시간까지 정산돼요)[/color]")
	lines.append("골드 [b]%+d[/b]" % int(summary.get("gold_delta", 0)))
	lines.append("생산: %s" % _items(summary.get("produced", {})))
	lines.append("판매: %s" % _items(summary.get("sold", {})))
	var issues: Array = summary.get("bottlenecks", [])
	if not issues.is_empty():
		var names: PackedStringArray = []
		for i in issues:
			names.append("%s(%s)" % [GameState.data.building_name(String(i["building_id"])), String(STATE_KO.get(i["state"], i["state"])).split(" —")[0]])
		lines.append("확인 필요: %s" % ", ".join(names))
	return "\n".join(lines)


# ================================================================ 동작

func _build(bid: String) -> void:
	var reason: String = GameState.build(bid)
	if reason == "":
		toast("%s 건설 완료!" % GameState.data.building_name(bid))
		close_panel()
		var zid := String(GameState.data.building_zone(bid))
		if zid != "" and zid != current_zone:
			zone_requested.emit(zid)
	else:
		toast(reason)


func _do(reason: String, ok_text: String) -> void:
	toast(ok_text if reason == "" else reason)


func _confirm_reset() -> void:
	GameState.reset_game()
	close_panel()
	# 새 게임은 이름 입력·프롤로그부터 다시
	get_tree().change_scene_to_file("res://scenes/main/title.tscn")


func _upgrade_text(instance_id: String) -> String:
	var sim = GameState.sim
	var b = sim.find_instance(instance_id)
	if b == null:
		return "-"
	var cost: int = sim.upgrade_cost(b)
	if cost < 0 or b.level >= int(GameState.data.building_def(b.building_id).get("max_level", 1)):
		return "최대 레벨"
	return "업그레이드 Lv%d → Lv%d (%sG)" % [b.level, b.level + 1, _fmt(cost)]


func _upgrade_check(instance_id: String) -> String:
	var b = GameState.sim.find_instance(instance_id)
	if b == null:
		return "없음"
	return GameState.sim.upgrade_check(b)


func _recipe_text(recipe_id: String, b) -> String:
	var data = GameState.data
	var r: Dictionary = data.recipes.get(recipe_id, {})
	if r.is_empty():
		return recipe_id
	var ins: PackedStringArray = []
	for item in r.get("inputs", {}):
		ins.append("%s %d" % [data.item_name(String(item)), int(r["inputs"][item])])
	if int(r.get("cost_gold", 0)) > 0:
		ins.append("%dG" % int(r["cost_gold"]))
	var outs: PackedStringArray = []
	for item in r.get("outputs", {}):
		outs.append("%s %d" % [data.item_name(String(item)), int(r["outputs"][item])])
	if int(r.get("gold_reward", 0)) > 0:
		outs.append("%dG" % int(r["gold_reward"]))
	var ms := float(r["duration_ms"])
	if b != null:
		ms *= float(data.level_effect(b.level).get("time_multiplier", 1.0))
	var left := " + ".join(ins) if not ins.is_empty() else "시간"
	return "%s → %s · %s초" % [left, " + ".join(outs), str(snappedf(ms / 1000.0, 0.1))]


# ================================================================ 패널 구성

func _open_panel(title: String, body_fn: Callable) -> void:
	_panel_title.text = title
	_body_fn = body_fn
	_actions.clear()
	for c in _panel_actions.get_children():
		c.queue_free()
	_panel.visible = true


func _add_action(text_fn: Callable, on_press: Callable, check: Callable) -> void:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 62)
	btn.add_theme_font_size_override("font_size", 22)
	btn.add_theme_color_override("font_color", C_CREAM)
	btn.add_theme_color_override("font_hover_color", C_CREAM)
	btn.add_theme_color_override("font_pressed_color", C_CREAM)
	btn.add_theme_color_override("font_disabled_color", Color("#efe2c8"))
	btn.add_theme_stylebox_override("normal", _box(C_BROWN, 12))
	btn.add_theme_stylebox_override("hover", _box(Color("#9c6a40"), 12))
	btn.add_theme_stylebox_override("pressed", _box(Color("#6e4526"), 12))
	btn.add_theme_stylebox_override("disabled", _box(Color("#c8b391"), 12))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.pressed.connect(on_press)
	_panel_actions.add_child(btn)
	_actions.append({"button": btn, "check": check, "text_fn": text_fn})


func _update_panel() -> void:
	if _body_fn.is_valid():
		_panel_body.text = String(_body_fn.call())
	for a in _actions:
		var btn: Button = a["button"]
		if not is_instance_valid(btn):
			continue
		btn.text = String(a["text_fn"].call())
		var check: Callable = a["check"]
		var reason := String(check.call()) if check.is_valid() else ""
		btn.disabled = reason != ""
		btn.tooltip_text = reason


func _build_panel() -> PanelContainer:
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.add_theme_stylebox_override("panel", _box(Color("#fbf3e2"), 18, Color("#7a4a2a"), 4, 18))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	_panel_title = Label.new()
	_panel_title.label_settings = _ls(28, C_TEXT, Color(0, 0, 0, 0), 0)
	v.add_child(_panel_title)
	_panel_body = RichTextLabel.new()
	_panel_body.bbcode_enabled = true
	_panel_body.fit_content = true
	_panel_body.scroll_active = false
	_panel_body.add_theme_color_override("default_color", C_TEXT)
	_panel_body.add_theme_font_size_override("normal_font_size", 21)
	_panel_body.add_theme_font_size_override("bold_font_size", 22)
	v.add_child(_panel_body)
	_actions_scroll = ScrollContainer.new()
	_actions_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_actions_scroll)
	_panel_actions = VBoxContainer.new()
	_panel_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_actions.add_theme_constant_override("separation", 8)
	_actions_scroll.add_child(_panel_actions)
	_panel_actions.resized.connect(_on_actions_resized)
	return _panel


## 버튼이 많으면 스크롤 (최대 약 4.5개 높이)
func _on_actions_resized() -> void:
	_actions_scroll.custom_minimum_size.y = minf(_panel_actions.size.y, 330.0)


func _build_hud() -> Control:
	var hud := HBoxContainer.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.alignment = BoxContainer.ALIGNMENT_CENTER
	hud.add_theme_constant_override("separation", 6)
	_gold_label = _hud_pill(hud, "res://assets/ui/hud_currency_panel.png", "res://assets/items/item_gold.png")
	_level_label = _hud_pill(hud, "res://assets/ui/hud_level_panel.png", "")
	_pop_label = _hud_pill(hud, "res://assets/ui/hud_population_panel.png", "")
	return hud


func _hud_pill(parent: Control, bg_path: String, icon_path: String) -> Label:
	var box := Control.new()
	box.custom_minimum_size = Vector2(228, 57)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	var bg := TextureRect.new()
	bg.texture = load(bg_path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bg)
	if icon_path != "":
		var icon := TextureRect.new()
		icon.texture = load(icon_path)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(10, 9)
		icon.size = Vector2(39, 39)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)
	var label := Label.new()
	label.position = Vector2(62, 0)
	label.size = Vector2(156, 57)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.label_settings = _ls(23, C_CREAM, Color("#2a170b"), 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	return label


func _build_bottom_menu() -> Control:
	var bar := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/bottom_menu_panel.png")
	sb.texture_margin_left = 40
	sb.texture_margin_right = 40
	sb.texture_margin_top = 30
	sb.texture_margin_bottom = 30
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	bar.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	bar.add_child(row)
	_menu_button(row, "건설", "res://assets/ui/icon_build.png", show_build_list, false)
	_menu_button(row, "거래", "res://assets/ui/icon_trade.png", show_trade, false)
	_menu_button(row, "꾸미기", "", _toast_soon, true)
	_menu_button(row, "지도", "", show_map, false)
	return bar


func _menu_button(parent: Control, text: String, icon_path: String, on_press: Callable, dim: bool) -> void:
	var btn := Button.new()
	btn.text = text
	btn.flat = true
	btn.custom_minimum_size = Vector2(150, 112 if icon_path != "" else 112)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if icon_path != "":
		btn.icon = load(icon_path)
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	btn.add_theme_font_size_override("font_size", 24)
	var color := Color("#bfa98a") if dim else C_CREAM
	btn.add_theme_color_override("font_color", color)
	btn.add_theme_color_override("font_hover_color", Color("#ffe9a8"))
	btn.add_theme_color_override("font_pressed_color", Color("#ffe9a8"))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.pressed.connect(on_press)
	parent.add_child(btn)


func _update_hud() -> void:
	var sim = GameState.sim
	_gold_label.text = _fmt(sim.gold)
	_level_label.text = "마을 Lv %d" % sim.village_level()
	_pop_label.text = "주민 %d" % sim.population()


# ================================================================ 도우미

func _items(d: Dictionary) -> String:
	if d.is_empty():
		return "-"
	var parts: PackedStringArray = []
	for item in d:
		parts.append("%s %d" % [GameState.data.item_name(String(item)), int(d[item])])
	return ", ".join(parts)


static func _sum(d: Dictionary) -> int:
	var n := 0
	for k in d:
		n += int(d[k])
	return n


static func _fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func _ls(font_size: int, color: Color, outline: Color, outline_size: int) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font_size = font_size
	ls.font_color = color
	ls.outline_color = outline
	ls.outline_size = outline_size
	return ls


static func _box(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), border_w: int = 0, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad * 0.6
	sb.content_margin_bottom = pad * 0.6
	return sb
