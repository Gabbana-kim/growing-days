extends Node2D
## 도로 자동 연결 그리기.
## 각 도로 셀의 상하좌우 이웃을 보고 가장자리 선·둥근 바깥 모서리·안쪽 모서리 점을 그린다.
## (dirt_road / stone_road 시트는 칸 배열이 확인되지 않아, 이음매 없는 흙 타일과 코드로 그린 돌길을 쓴다.)

const TILE := 32
const UP := 1
const RIGHT := 2
const DOWN := 4
const LEFT := 8

const STONE_COLORS := [Color("#cfc5b3"), Color("#bdb19d"), Color("#d8cfbf"), Color("#c4b8a4")]
const MORTAR := Color("#8c806d")

var cells: Dictionary = {}          # Vector2i -> true
var style: String = "dirt"
var map_tiles: Vector2i = Vector2i.ZERO   # 맵 크기(타일). 설정되면 맵 가장자리는 도로가 이어지는 것으로 본다.
var _dirt: Texture2D
var _grass: Texture2D
var _edge: Color = Color(0.32, 0.21, 0.10, 0.55)


func setup(rects: Array, road_style: String, dirt_tex: Texture2D, grass_tex: Texture2D) -> void:
	cells = road_cells(rects)
	style = road_style
	_dirt = dirt_tex
	_grass = grass_tex
	if style == "stone":
		_edge = Color(0.27, 0.23, 0.19, 0.65)
	queue_redraw()


## [[x, y, w, h], ...] → 셀 집합
static func road_cells(rects: Array) -> Dictionary:
	var result: Dictionary = {}
	for r in rects:
		for x in range(int(r[0]), int(r[0]) + int(r[2])):
			for y in range(int(r[1]), int(r[1]) + int(r[3])):
				result[Vector2i(x, y)] = true
	return result


## 이웃 도로 비트 (UP 1, RIGHT 2, DOWN 4, LEFT 8)
static func neighbor_mask(road: Dictionary, cell: Vector2i) -> int:
	var m := 0
	if road.has(cell + Vector2i.UP):
		m |= UP
	if road.has(cell + Vector2i.RIGHT):
		m |= RIGHT
	if road.has(cell + Vector2i.DOWN):
		m |= DOWN
	if road.has(cell + Vector2i.LEFT):
		m |= LEFT
	return m


func _draw() -> void:
	for key in cells:
		var cell: Vector2i = key
		var p := Vector2(cell * TILE)
		if style == "stone":
			_draw_stone(cell, p)
		elif _dirt != null:
			var src := Vector2(posmod(cell.x, 4) * TILE, posmod(cell.y, 4) * TILE)
			draw_texture_rect_region(_dirt, Rect2(p, Vector2(TILE, TILE)), Rect2(src, Vector2(TILE, TILE)))
		else:
			draw_rect(Rect2(p, Vector2(TILE, TILE)), Color("#c79a63"))
		_draw_edges(cell, p, neighbor_mask(cells, cell) | _outside_bits(cell))


## 맵 밖으로 이어지는 도로는 끊긴 것처럼 그리지 않는다.
func _outside_bits(cell: Vector2i) -> int:
	if map_tiles == Vector2i.ZERO:
		return 0
	var m := 0
	if cell.y == 0:
		m |= UP
	if cell.x == map_tiles.x - 1:
		m |= RIGHT
	if cell.y == map_tiles.y - 1:
		m |= DOWN
	if cell.x == 0:
		m |= LEFT
	return m


func _is_road_or_outside(cell: Vector2i) -> bool:
	if cells.has(cell):
		return true
	return map_tiles != Vector2i.ZERO and (cell.x < 0 or cell.y < 0 or cell.x >= map_tiles.x or cell.y >= map_tiles.y)


func _draw_edges(cell: Vector2i, p: Vector2, m: int) -> void:
	var up := (m & UP) == 0
	var right := (m & RIGHT) == 0
	var down := (m & DOWN) == 0
	var left := (m & LEFT) == 0
	# 바깥 모서리(양쪽 이웃이 없음): 풀로 계단형 둥근 모서리
	var tl := up and left
	var tr := up and right
	var br := down and right
	var bl := down and left
	if up:
		_edge_line(p, Vector2(6 if tl else 0, 0), Vector2(TILE - (6 if tr else 0), 2))
	if down:
		_edge_line(p, Vector2(6 if bl else 0, TILE - 2), Vector2(TILE - (6 if br else 0), TILE))
	if left:
		_edge_line(p, Vector2(0, 6 if tl else 0), Vector2(2, TILE - (6 if bl else 0)))
	if right:
		_edge_line(p, Vector2(TILE - 2, 6 if tr else 0), Vector2(TILE, TILE - (6 if br else 0)))
	if tl:
		_round_corner(p, false, false)
	if tr:
		_round_corner(p, true, false)
	if br:
		_round_corner(p, true, true)
	if bl:
		_round_corner(p, false, true)
	# 안쪽 모서리(두 이웃은 도로인데 대각선이 풀): 작은 점으로 꺾임 표시
	var diag := [
		[UP | LEFT, Vector2i(-1, -1), Vector2(0, 0)],
		[UP | RIGHT, Vector2i(1, -1), Vector2(TILE - 2, 0)],
		[DOWN | RIGHT, Vector2i(1, 1), Vector2(TILE - 2, TILE - 2)],
		[DOWN | LEFT, Vector2i(-1, 1), Vector2(0, TILE - 2)],
	]
	for d in diag:
		var bits: int = d[0]
		var off: Vector2i = d[1]
		if (m & bits) == bits and not _is_road_or_outside(cell + off):
			draw_rect(Rect2(p + Vector2(d[2]), Vector2(2, 2)), _edge)


func _edge_line(p: Vector2, a: Vector2, b: Vector2) -> void:
	draw_rect(Rect2(p + a, b - a), _edge)


## 셀의 한 모서리를 6px 계단으로 깎고(풀로 덮음) 외곽선을 잇는다.
func _round_corner(p: Vector2, flip_x: bool, flip_y: bool) -> void:
	var grass_rects := [Rect2(0, 0, 6, 2), Rect2(0, 2, 4, 2), Rect2(0, 4, 2, 2)]
	var line_rects := [Rect2(4, 2, 2, 2), Rect2(2, 4, 2, 2), Rect2(6, 0, 2, 2), Rect2(0, 6, 2, 2)]
	for r in grass_rects:
		var w := _flip(p, r, flip_x, flip_y)
		if _grass != null:
			var src := Vector2(posmod(int(w.position.x), 128), posmod(int(w.position.y), 128))
			draw_texture_rect_region(_grass, w, Rect2(src, w.size))
		else:
			draw_rect(w, Color("#6f9e3f"))
	for r in line_rects:
		draw_rect(_flip(p, r, flip_x, flip_y), _edge)


static func _flip(p: Vector2, r: Rect2, flip_x: bool, flip_y: bool) -> Rect2:
	var x := r.position.x
	var y := r.position.y
	if flip_x:
		x = TILE - x - r.size.x
	if flip_y:
		y = TILE - y - r.size.y
	return Rect2(p + Vector2(x, y), r.size)


## 돌길: 16px 돌을 줄마다 반 칸씩 엇갈려 깐다. 돌 색은 전역 위치로 정해 셀 경계에서도 이어진다.
func _draw_stone(cell: Vector2i, p: Vector2) -> void:
	var cell_rect := Rect2(p, Vector2(TILE, TILE))
	draw_rect(cell_rect, MORTAR)
	for row in 2:
		var gy := cell.y * 2 + row
		var shift := 8 if gy % 2 != 0 else 0
		for k in range(-1, 3):
			var x0 := p.x + k * 16 + shift
			var stone := Rect2(x0 + 1, p.y + row * 16 + 1, 14, 14).intersection(cell_rect)
			if stone.size.x <= 0.0 or stone.size.y <= 0.0:
				continue
			var gx := int(floor(x0 / 16.0))
			var col: Color = STONE_COLORS[posmod(gx * 7 + gy * 13 + (gx * gy) % 5, STONE_COLORS.size())]
			draw_rect(stone, col)
			var top := Rect2(x0 + 1, p.y + row * 16 + 1, 14, 2).intersection(cell_rect)
			if top.size.x > 0.0:
				draw_rect(top, col.lightened(0.18))
			var bottom := Rect2(x0 + 1, p.y + row * 16 + 13, 14, 2).intersection(cell_rect)
			if bottom.size.x > 0.0:
				draw_rect(bottom, col.darkened(0.2))
