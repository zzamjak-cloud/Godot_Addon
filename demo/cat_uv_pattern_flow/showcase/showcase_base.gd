extends Control
## 쇼케이스 씬 공통 베이스. 배경·캡션·값 표시줄·한글 폰트를 만들고, 시간(t)에 따라 _step을 호출한다.
## DURATION은 각 씬 스크립트의 const이며 tools/record_cat_uv_pattern_flow.sh가 녹화 길이로 읽는다.

const SIZE := Vector2(1280, 720)
const DOTS: Texture2D = preload("res://demo/cat_uv_pattern_flow/textures/pattern_dots.png")
const SHEET: Texture2D = preload("res://demo/cat_uv_pattern_flow/textures/icon_sheet.png")
const ATLAS: Texture2D = preload("res://demo/cat_uv_pattern_flow/textures/atlas.png")
## 점무늬 한 칸(174x186)이 찌그러지지 않는 타일 크기(px)
const DOT_TILE := Vector2(174, 186)

var caption_text := ""
var bg_color := Color(0.15, 0.17, 0.23)
var t := 0.0
var font: SystemFont
var _info: Label
var _stage := -1


func _ready() -> void:
	position = Vector2.ZERO
	size = SIZE
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Apple SD Gothic Neo", "Noto Sans CJK KR", "Malgun Gothic"])
	font.font_weight = 700
	make_panel(Rect2(Vector2.ZERO, SIZE), bg_color)
	_info = make_label("", Rect2(0, SIZE.y - 70.0, SIZE.x, 50), 26, Color(0.62, 0.8, 0.95))
	_build()
	make_label(caption_text, Rect2(0, 28, SIZE.x, 60), 44, Color.WHITE)


## 서브클래스가 오버라이드한다.
func _build() -> void:
	pass


func _step(_time: float) -> void:
	pass


func _process(delta: float) -> void:
	t += delta
	_step(t)


func set_info(s: String) -> void:
	_info.text = s


## 시간 t가 경계 목록 중 몇 번째 구간인지(0부터). 구간이 그대로면 -1.
func enter_stage(bounds: Array[float]) -> int:
	var idx := 0
	for b in bounds:
		if t >= b:
			idx += 1
	if idx == _stage:
		return -1
	_stage = idx
	return idx


func make_panel(rect: Rect2, color: Color) -> ColorRect:
	var panel := ColorRect.new()
	panel.color = color
	panel.position = rect.position
	panel.size = rect.size
	add_child(panel)
	return panel


func make_texture_rect(texture: Texture2D, rect: Rect2, tint: Color = Color.WHITE, parent: Node = self) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = texture
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.position = rect.position
	tr.size = rect.size
	tr.modulate = tint
	parent.add_child(tr)
	return tr


func make_label(txt: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = rect.position
	l.size = rect.size
	add_child(l)
	return l
