extends RefCounted
## 월드(카메라 확대 영향을 받는 곳)에 띄우는 글자를 선명하게 만드는 도우미.
## 작은 글자를 그대로 확대하면 도트 필터(nearest) 때문에 깨지므로,
## 글자를 OVERSAMPLE배 크게 그린 뒤 같은 비율로 줄이고 부드러운 필터를 쓴다.

const OVERSAMPLE := 4.0


## 글자 설정을 만들고 라벨에 적용한다. box_size·pos는 월드 기준(줄이기 전) 값.
static func setup(label: Label, font_size: int, color: Color, outline: Color, outline_size: int = 4) -> void:
	var ls := LabelSettings.new()
	ls.font_size = int(font_size * OVERSAMPLE)
	ls.font_color = color
	ls.outline_size = int(outline_size * OVERSAMPLE)
	ls.outline_color = outline
	label.label_settings = ls
	label.scale = Vector2.ONE / OVERSAMPLE
	label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


## 월드 기준 크기를 라벨 내부 크기로 바꿔 넣는다.
static func set_box(label: Label, box_size: Vector2) -> void:
	label.size = box_size * OVERSAMPLE
