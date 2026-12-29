extends Node2D
## Attach to a Node2D in the world. Visual only; does not grant inventory items.
## Set icon_texture, amount and caption before add_child(). Position at the field.
signal finished

@export var icon_texture: Texture2D
@export var amount: int = 1
@export var caption: String = "황금 밀 획득!"
@export var caption_font: Font
@export_range(0.8, 3.0, 0.05) var duration: float = 1.45
@export_range(0.5, 4.0, 0.1) var effect_scale: float = 1.0
@export var auto_free: bool = true

const GOLD := Color("#ffca4e")
const CREAM := Color("#fff6c5")
const ORANGE := Color("#e6a12b")
const EDGE := Color("#815022")
const STAR_COUNT := 14
var _elapsed: float = 0.0
var _complete: bool = false
var _particles: Array[Vector3] = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 30
	# Store directions once, so stars do not jump between frames.
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(STAR_COUNT):
		var angle: float = TAU * float(i) / float(STAR_COUNT) + rng.randf_range(-0.13, 0.13)
		_particles.append(Vector3(cos(angle), sin(angle), rng.randf_range(0.72, 1.2)))
	queue_redraw()

func _process(delta: float) -> void:
	if _complete:
		return
	_elapsed = minf(_elapsed + delta, duration)
	queue_redraw()
	if _elapsed >= duration:
		_complete = true
		finished.emit()
		if auto_free:
			queue_free()
		else:
			hide()
			set_process(false)

func _draw() -> void:
	if _complete or _particles.is_empty():
		return
	var t: float = clampf(_elapsed / duration, 0.0, 1.0)
	var fade: float = 1.0 - smoothstep(0.67, 1.0, t)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * effect_scale)

	# A brief pixelated halo radiates from the harvesting tile.
	var wave: float = clampf(t / 0.42, 0.0, 1.0)
	if wave < 1.0:
		var radius: float = lerpf(8.0, 40.0, 1.0 - pow(1.0 - wave, 2.0))
		var ring_alpha: float = (1.0 - wave) * 0.9
		for i in range(20):
			var a: float = float(i) * TAU / 20.0
			var p: Vector2 = Vector2(cos(a) * radius, sin(a) * radius * 0.48).round()
			_pixel(p, 2, Color(GOLD, ring_alpha))

	# Staggered golden stars expand and drift upwards.
	for i in range(_particles.size()):
		var particle: Vector3 = _particles[i]
		var delay: float = float(i % 4) * 0.035
		var q: float = clampf((t - delay) / (1.0 - delay), 0.0, 1.0)
		if t < delay:
			continue
		var intensity: float = sin(PI * clampf(q * 1.6, 0.0, 1.0))
		var sparkle_alpha: float = maxf(intensity, 0.24) * fade * smoothstep(0.0, 0.075, q)
		var distance: float = lerpf(7.0, 58.0 * particle.z, 1.0 - pow(1.0 - q, 2.0))
		var pos: Vector2 = (Vector2(particle.x * distance, particle.y * distance * 0.66) + Vector2(0, -34 * q)).round()
		var size: int = 2 if i % 3 == 0 else 1
		_star(pos, size, sparkle_alpha)

	# Pop from the field and float gently; nearest-neighbor sampling preserves pixels.
	var pop: float = clampf(t / 0.19, 0.0, 1.0)
	var icon_s: float = lerpf(0.35, 1.0, 1.0 - pow(1.0 - pop, 3.0)) + sin(pop * PI) * 0.37
	var lift: float = lerpf(0.0, -33.0, 1.0 - pow(1.0 - t, 2.0))
	var icon_pos: Vector2 = Vector2(0.0, lift - 12.0).round()
	if icon_texture != null:
		var extent: Vector2 = icon_texture.get_size() * icon_s
		draw_texture_rect(icon_texture, Rect2((icon_pos - extent * 0.5).round(), extent.round()), false, Color(1, 1, 1, fade))
		if t >= 0.18 and t <= 0.58:
			_star(icon_pos + Vector2(15, -15), 2, sin((t - 0.18) / 0.40 * PI) * fade)

	# Floating reward caption, with a dark outline for map readability.
	var text_alpha: float = fade * smoothstep(0.12, 0.25, t)
	if text_alpha > 0.0:
		var font: Font = caption_font if caption_font != null else ThemeDB.fallback_font
		var message: String = ("+" + str(amount)) if caption.is_empty() else ("%s +%d" % [caption, amount])
		var font_size: int = 12
		var width: float = font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var baseline: Vector2 = Vector2(-width * 0.5, icon_pos.y - 25.0).round()
		draw_string_outline(font, baseline, message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(EDGE, text_alpha))
		draw_string(font, baseline, message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(CREAM, text_alpha))

func _pixel(pos: Vector2, size: int, color: Color) -> void:
	var s: float = float(size)
	draw_rect(Rect2(pos - Vector2.ONE * floorf(s / 2.0), Vector2.ONE * s), color)

func _star(pos: Vector2, size: int, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var s: float = float(size)
	_pixel(pos + Vector2(-s, 0), size, Color(ORANGE, alpha))
	_pixel(pos + Vector2(s, 0), size, Color(GOLD, alpha))
	_pixel(pos + Vector2(0, -s), size, Color(CREAM, alpha))
	_pixel(pos + Vector2(0, s), size, Color(GOLD, alpha))
	_pixel(pos, size, Color(CREAM, alpha))
