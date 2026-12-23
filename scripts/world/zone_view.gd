extends Node2D
## 한 구역(마을 / 생산 구역)의 화면 표현.
## zones.json의 지형·부지 데이터로 그리고, VillageSim 상태를 주기적으로 반영한다.

const TILE := 32
const BuildingView = preload("res://scripts/world/building_view.gd")
const ResidentView = preload("res://scripts/world/resident_view.gd")
const RoadLayer = preload("res://scripts/world/road_layer.gd")

const TEX_GRASS := "res://assets/tiles/grass_tileset.png.png"
const TEX_DIRT := "res://assets/tiles/dirt_tileset.png.png"
const TEX_WATER := "res://assets/tiles/water_tileset_32x32.png"
const TEX_PLOT := "res://assets/tiles/building_plot.png.png"

var zone_id: String = ""
var map_px: Vector2 = Vector2.ZERO

var _data
var _ground: Node2D
var _plots_layer: Node2D
var _objects: Node2D                    # Y 정렬: 건물·주민
var _building_views: Dictionary = {}    # instance_id -> BuildingView
var _plot_nodes: Dictionary = {}        # plot_id -> Node2D (빈 부지 표시)
var _resident_views: Dictionary = {}    # character_id -> ResidentView
var _last_stats: Dictionary = {}        # instance_id -> {produced, sold} (떠오르는 글자용)


func setup(data, id: String) -> void:
	_data = data
	zone_id = id
	var z: Dictionary = data.zones[id]
	map_px = Vector2(int(z["width_tiles"]) * TILE, int(z["height_tiles"]) * TILE)

	_ground = Node2D.new()
	add_child(_ground)
	_plots_layer = Node2D.new()
	add_child(_plots_layer)
	_objects = Node2D.new()
	_objects.y_sort_enabled = true
	add_child(_objects)

	_draw_ground()
	for p in data.zone_plots(id):
		_make_plot_node(p)


func initial_camera_pos() -> Vector2:
	var t: Array = _data.zones[zone_id].get("initial_camera_tile", [0, 0])
	return Vector2(int(t[0]) * TILE + TILE * 0.5, int(t[1]) * TILE + TILE * 0.5)


## 시뮬레이션 상태를 화면에 반영 (건설·업그레이드·상태·주민)
func sync(sim) -> void:
	var used_plots: Dictionary = {}
	for b in sim.buildings:
		if b.zone_id != zone_id:
			continue
		used_plots[b.plot_id] = true
		var view = _building_views.get(b.instance_id)
		if view == null:
			var plot: Dictionary = _data.plot_def(b.plot_id)
			if plot.is_empty():
				continue
			view = BuildingView.new()
			_objects.add_child(view)
			view.setup(_data, b, plot)
			_building_views[b.instance_id] = view
		else:
			view.refresh(_data, b)
		_check_pops(sim, b, view)
	for pid in _plot_nodes:
		var node: Node2D = _plot_nodes[pid]
		node.visible = not used_plots.has(pid)
		if node.visible:
			_update_plot_label(node, sim)
	_sync_residents(sim)


## 월드 좌표에서 터치된 대상: {"kind":"building","instance_id":..} / {"kind":"plot","plot_id":..} / {}
func pick(world_pos: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_y := -INF
	for iid in _building_views:
		var v = _building_views[iid]
		if v.hit_rect.has_point(world_pos) and v.position.y > best_y:
			best_y = v.position.y
			best = {"kind": "building", "instance_id": iid}
	if not best.is_empty():
		return best
	for pid in _plot_nodes:
		var node: Node2D = _plot_nodes[pid]
		if node.visible and Rect2(node.position, node.get_meta("size")).has_point(world_pos):
			return {"kind": "plot", "plot_id": pid}
	return {}


## 누적 생산·판매가 늘었으면 건물 위에 "+밀 1", "+30G" 표시
func _check_pops(sim, b, view) -> void:
	var produced: Dictionary = sim.stats.get("produced", {}).get(b.building_id, {})
	var sold: Dictionary = sim.stats.get("sold", {}).get(b.building_id, {})
	var key: String = b.instance_id
	if _last_stats.has(key):
		var last: Dictionary = _last_stats[key]
		var before_p: Dictionary = last["produced"]
		for item in produced:
			var d := int(produced[item]) - int(before_p.get(item, 0))
			if d > 0:
				view.pop("+%s %d" % [_data.item_name(String(item)), d], Color("#fff6e0"))
		var gold := 0
		var before_s: Dictionary = last["sold"]
		for item in sold:
			var d2 := int(sold[item]) - int(before_s.get(item, 0))
			if d2 > 0:
				gold += d2 * _unit_price(String(item))
		if gold > 0:
			view.pop("+%dG" % gold, Color("#ffd75e"))
	_last_stats[key] = {"produced": produced.duplicate(), "sold": sold.duplicate()}


func _unit_price(item_id: String) -> int:
	var sale: Variant = _data.items.get(item_id, {}).get("sale")
	if sale is Dictionary:
		return int(sale.get("unit_price_gold", 0))
	return 0


func building_view(instance_id: String):
	return _building_views.get(instance_id)


# ---------------------------------------------------------------- 지형

func has_background() -> bool:
	var bg: Variant = _data.zones[zone_id].get("background")
	return bg is Dictionary and ResourceLoader.exists(String(bg.get("path", "")))


func _draw_ground() -> void:
	# 배경 그림이 있으면 길·물·장식이 그림에 들어 있으므로 그림 한 장만 깐다.
	if has_background():
		var bg: Dictionary = _data.zones[zone_id]["background"]
		var spr := Sprite2D.new()
		spr.texture = load(String(bg["path"]))
		spr.centered = false
		spr.scale = Vector2.ONE * float(bg.get("scale", 1.0))
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_ground.add_child(spr)
		return
	var grass := _tiled_sprite(TEX_GRASS, Rect2(Vector2.ZERO, map_px))
	_ground.add_child(grass)
	var t: Dictionary = _data.terrain.get(zone_id, {})
	var roads := RoadLayer.new()
	roads.name = "Roads"
	roads.map_tiles = Vector2i(int(map_px.x) / TILE, int(map_px.y) / TILE)
	_ground.add_child(roads)
	roads.setup(t.get("roads", []), String(t.get("road_style", "dirt")), _load_tex(TEX_DIRT), _load_tex(TEX_GRASS))
	for r in t.get("water", []):
		var rect := _tile_rect(r)
		var tex: Texture2D = _load_tex(TEX_WATER)
		if tex == null:
			continue
		# 물 타일셋 좌상단 3×3칸(가장자리 포함)을 9분할로 늘려 연못을 만든다
		var pond := NinePatchRect.new()
		pond.texture = tex
		pond.region_rect = Rect2(0, 0, 96, 96)
		pond.patch_margin_left = 32
		pond.patch_margin_top = 32
		pond.patch_margin_right = 32
		pond.patch_margin_bottom = 32
		pond.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
		pond.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
		pond.position = rect.position
		pond.size = rect.size
		pond.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ground.add_child(pond)


func _make_plot_node(p: Dictionary) -> void:
	var o: Array = p["tile_origin"]
	var f: Array = p["footprint_tiles"]
	var node := Node2D.new()
	node.position = Vector2(int(o[0]) * TILE, int(o[1]) * TILE)
	var size := Vector2(int(f[0]) * TILE, int(f[1]) * TILE)
	node.set_meta("size", size)
	node.set_meta("building_id", String(p["allowed_building_id"]))
	if has_background():
		# 그림 속 빈 터가 보이도록 반투명 테두리만 얹는다.
		var frame := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.97, 0.85, 0.16)
		sb.border_color = Color(1.0, 0.96, 0.82, 0.85)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(18)
		frame.add_theme_stylebox_override("panel", sb)
		frame.size = size
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.add_child(frame)
	else:
		var spr := _tiled_sprite(TEX_PLOT, Rect2(Vector2.ZERO, size))
		spr.modulate = Color(1, 1, 1, 0.75)
		node.add_child(spr)
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var WorldText = load("res://scripts/world/world_text.gd")
	WorldText.setup(label, 14, Color("#fff6e0"), Color("#3b2414"))
	WorldText.set_box(label, size)
	node.add_child(label)
	node.set_meta("label", label)
	_plots_layer.add_child(node)
	_plot_nodes[String(p["plot_id"])] = node


func _update_plot_label(node: Node2D, sim) -> void:
	var bid: String = node.get_meta("building_id")
	var label: Label = node.get_meta("label")
	var bname := String(_data.building_name(bid))
	if not sim.unlocked.get(bid, false):
		label.text = "%s\n(잠김)" % bname
		node.modulate = Color(0.75, 0.75, 0.75)
	else:
		label.text = "%s\n건설 가능 · %dG" % [bname, sim.build_cost(bid)]
		node.modulate = Color(1, 1, 1)


# ---------------------------------------------------------------- 주민

func _sync_residents(sim) -> void:
	var wanted: Dictionary = {}
	for entry in sim.present_residents():
		var r: Dictionary = entry["resident"]
		var b = entry["instance"]
		if b.zone_id != zone_id:
			continue
		var id := String(r["id"])
		wanted[id] = true
		if not _resident_views.has(id):
			var feet := _work_spot(b.plot_id, 0)
			var idle: Dictionary = r.get("sprites", {}).get("idle", {})
			_spawn_resident(id, String(idle.get("path", "")), feet, String(r.get("name", {}).get("ko", "")), idle.get("direction_cells"))
	# 주인공: 빵집 앞
	if zone_id == "village":
		var bakery = sim.find_building("bakery")
		if bakery != null and bakery.zone_id == zone_id:
			wanted["protagonist"] = true
			if not _resident_views.has("protagonist"):
				var pname := String(sim.player_name)
				var idle: Dictionary = _protagonist_idle()
				_spawn_resident("protagonist", String(idle.get("path", "")), _work_spot(bakery.plot_id, 2), pname, idle.get("direction_cells"))
	for id in _resident_views.keys():
		if not wanted.has(id):
			_resident_views[id].queue_free()
			_resident_views.erase(id)


func _spawn_resident(id: String, sprite_path: String, feet: Vector2, display_name: String, direction_cells: Variant) -> void:
	var v := ResidentView.new()
	_objects.add_child(v)
	v.setup(id, sprite_path, feet, display_name, direction_cells)
	_resident_views[id] = v


## 부지 출입 셀 기준 작업 위치(발 위치). offset_tiles만큼 오른쪽으로 비켜 선다.
func _work_spot(plot_id: String, offset_tiles: int) -> Vector2:
	var p: Dictionary = _data.plot_def(plot_id)
	var cells: Array = p.get("interaction_tiles", [])
	var cell: Array = cells[0] if not cells.is_empty() else p["tile_origin"]
	return Vector2((int(cell[0]) + offset_tiles) * TILE + TILE * 0.5, int(cell[1]) * TILE + TILE - 2)


func _protagonist_idle() -> Dictionary:
	for c in _data.characters.get("characters", []):
		if String(c.get("id", "")) == "protagonist":
			return c.get("sprites", {}).get("idle", {})
	return {}


# ---------------------------------------------------------------- 도우미

func _tiled_sprite(path: String, rect: Rect2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _load_tex(path)
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(Vector2.ZERO, rect.size)
	s.position = rect.position
	return s


static func _tile_rect(r: Array) -> Rect2:
	return Rect2(int(r[0]) * TILE, int(r[1]) * TILE, int(r[2]) * TILE, int(r[3]) * TILE)


static func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		push_warning("텍스처 없음: " + path)
		return null
	return load(path)
