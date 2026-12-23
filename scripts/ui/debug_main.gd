extends Control
## 개발용 테스트 화면 (체크리스트 2단계: 골드·재고·시간 상태 확인)
## 실제 게임 UI가 만들어지면 교체한다.

const STATE_KO := {
	"IDLE": "대기",
	"PRODUCING": "생산 중",
	"NO_INPUT": "재료 부족",
	"OUTPUT_FULL": "저장 공간 부족",
	"NO_GOLD": "골드 부족",
}

var _info: RichTextLabel
var _actions: VBoxContainer
var _toast: Label
var _signature := ""
var _refresh := 0.0
var _action_buttons: Dictionary = {}   # Button -> Callable(검사)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#f6efe0")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)

	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.scroll_active = false
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_color_override("default_color", Color("#3b2f22"))
	_info.add_theme_font_size_override("normal_font_size", 22)
	_info.add_theme_font_size_override("bold_font_size", 24)
	col.add_child(_info)

	_toast = Label.new()
	_toast.add_theme_color_override("font_color", Color("#a0522d"))
	_toast.add_theme_font_size_override("font_size", 22)
	col.add_child(_toast)

	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 8)
	col.add_child(_actions)

	var dev := HBoxContainer.new()
	dev.add_theme_constant_override("separation", 8)
	col.add_child(dev)
	_add_dev_button(dev, "+1분", func(): GameState.debug_advance(60))
	_add_dev_button(dev, "+1시간", func(): GameState.debug_advance(3600))
	_add_dev_button(dev, "저장", _on_save_pressed)
	_add_dev_button(dev, "새 게임", _on_reset_pressed)

	GameState.offline_settled.connect(_on_offline)
	if not GameState.last_offline_summary.is_empty():
		_on_offline(GameState.last_offline_summary)
	if not GameState.data.errors.is_empty():
		_show_toast("데이터 오류 %d건 — 출력 로그 확인" % GameState.data.errors.size())
	_rebuild_actions()
	_update_info()


func _process(delta: float) -> void:
	_refresh += delta
	if _refresh < 0.25:
		return
	_refresh = 0.0
	var sig := _make_signature()
	if sig != _signature:
		_rebuild_actions()
	else:
		for btn: Button in _action_buttons:
			btn.disabled = String(_action_buttons[btn].call()) != ""
	_update_info()


# ---------------------------------------------------------------- 정보 표시

func _update_info() -> void:
	var sim = GameState.sim
	var data = GameState.data
	var t: int = int(sim.sim_time_ms / 1000)
	var lines: PackedStringArray = []
	lines.append("[b]마을이 자라는 시간 — 개발 테스트 화면[/b]")
	lines.append("골드 [b]%s[/b]   ·   진행 시간 %02d:%02d:%02d" % [_fmt(sim.gold), t / 3600, (t / 60) % 60, t % 60])
	lines.append("")
	for zone_id in ["village", "production"]:
		lines.append("[b]■ %s[/b]" % String(data.zones.get(zone_id, {}).get("name_ko", zone_id)))
		var any := false
		for b in sim.buildings:
			if b.zone_id != zone_id:
				continue
			any = true
			var head := "[b]%s[/b] Lv%d · %s" % [data.building_name(b.building_id), b.level, STATE_KO.get(b.state, b.state)]
			if not b.job.is_empty():
				head += " %d%%" % int(b.progress() * 100.0)
			if not b.sale_job.is_empty():
				head += " · 판매 중 %d%%" % int(b.sale_progress() * 100.0)
			lines.append(head)
			if sim.input_capacity(b) > 0:
				lines.append("    입력 %d/%d  %s" % [_sum(b.input), sim.input_capacity(b), _items(b.input)])
			if sim.output_capacity(b) > 0:
				lines.append("    출력 %d/%d  %s" % [_sum(b.output), sim.output_capacity(b), _items(b.output)])
		if not any:
			lines.append("    (아직 시설 없음)")
		lines.append("")
	var locked: PackedStringArray = []
	for id in data.building_order:
		if not sim.unlocked.get(id, false):
			locked.append(data.building_name(id))
	lines.append("누적 판매: %s" % _items(sim.totals("sold")))
	lines.append("누적 생산: %s" % _items(sim.totals("produced")))
	lines.append("잠김: %s" % (", ".join(locked) if not locked.is_empty() else "없음"))
	_info.text = "\n".join(lines)


# ---------------------------------------------------------------- 버튼

func _make_signature() -> String:
	var sim = GameState.sim
	var parts: PackedStringArray = []
	for id in GameState.data.building_order:
		parts.append("%s:%d:%d" % [id, int(sim.unlocked.get(id, false)), sim.count_built(id)])
	for b in sim.buildings:
		parts.append("%s@%d" % [b.instance_id, b.level])
	return "|".join(parts)


func _rebuild_actions() -> void:
	_signature = _make_signature()
	_action_buttons.clear()
	for c in _actions.get_children():
		c.queue_free()
	var sim = GameState.sim
	var data = GameState.data
	for id in data.building_order:
		if not sim.unlocked.get(id, false) or sim.build_check(id) == "빈 부지가 없어요":
			continue
		var bid: String = id
		var label := "건설 · %s (%sG)" % [data.building_name(bid), _fmt(sim.build_cost(bid))]
		_add_action(label, func(): _report(GameState.build(bid)), func(): return GameState.sim.build_check(bid))
	for b in sim.buildings:
		var cost: int = sim.upgrade_cost(b)
		if b.level >= int(data.building_def(b.building_id).get("max_level", 1)) or cost < 0:
			continue
		var iid: String = b.instance_id
		var label2 := "업그레이드 · %s Lv%d→%d (%sG)" % [data.building_name(b.building_id), b.level, b.level + 1, _fmt(cost)]
		_add_action(label2, func(): _report(GameState.upgrade(iid)), _upgrade_check.bind(iid))


func _upgrade_check(iid: String) -> String:
	var inst = GameState.sim.find_instance(iid)
	if inst == null:
		return "없음"
	return GameState.sim.upgrade_check(inst)


func _on_save_pressed() -> void:
	GameState.save_now()
	_show_toast("저장했어요")


func _on_reset_pressed() -> void:
	GameState.reset_game()
	_show_toast("새 게임을 시작했어요")


func _add_action(text: String, on_press: Callable, check: Callable) -> void:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 64)
	btn.add_theme_font_size_override("font_size", 22)
	btn.pressed.connect(on_press)
	btn.disabled = String(check.call()) != ""
	_actions.add_child(btn)
	_action_buttons[btn] = check


func _add_dev_button(parent: Control, text: String, on_press: Callable) -> void:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 56)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 20)
	btn.pressed.connect(on_press)
	parent.add_child(btn)


func _report(reason: String) -> void:
	_show_toast("완료!" if reason == "" else reason)


func _show_toast(text: String) -> void:
	_toast.text = text


func _on_offline(summary: Dictionary) -> void:
	var sec := int(summary["credited_sec"])
	_show_toast("다녀오셨어요! %d분 동안 골드 %+d, 생산 %s" % [sec / 60, int(summary["gold_delta"]), _items(summary["produced"])])


# ---------------------------------------------------------------- 포맷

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
