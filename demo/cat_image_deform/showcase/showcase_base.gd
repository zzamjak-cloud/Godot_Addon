extends Node2D
## 쇼케이스 씬 공통 베이스. 배경·캡션·값 표시줄·캐릭터를 만들고, 시간(t)에 따라 _step을 호출한다.
## DURATION은 각 씬 스크립트의 const이며 tools/record_cat_image_deform.sh가 녹화 길이로 읽는다.

const SIZE := Vector2(1280, 720)
const AMBER := Color("ffb13b")
const SKY := Color("8fd3ff")

var caption_text := ""
var t := 0.0
var font: SystemFont
var _info: Label


func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Apple SD Gothic Neo", "Noto Sans CJK KR", "Malgun Gothic"])
	font.font_weight = 700
	var bg := ColorRect.new()
	bg.color = Color(0.15, 0.17, 0.23)
	bg.size = SIZE
	add_child(bg)
	_info = make_label("", Rect2(0, SIZE.y - 66.0, SIZE.x, 50), 26, Color(0.62, 0.8, 0.95))
	_build()
	make_label(caption_text, Rect2(0, 24, SIZE.x, 60), 44, Color.WHITE)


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


## characters/ 아래의 "그림 한 장 + 핀 + idle 애니메이션" 씬을 놓는다.
func make_character(id: String, at: Vector2, factor: float = 1.0, play: bool = true) -> CatSpriteDeformMesh:
	var character: CatSpriteDeformMesh = load("res://demo/cat_image_deform/characters/%s.tscn" % id).instantiate()
	character.position = at
	character.scale = Vector2(factor, factor)
	if not play:
		character.get_node(^"AnimationPlayer").free()
	add_child(character)
	return character


func get_texture(id: String) -> Texture2D:
	return load("res://demo/cat_image_deform/textures/%s.png" % id)


## 메시·핀·반경을 이미지 위에 겹쳐 그린다. 모션과 스프링으로 움직인 실제 핀 자리를 매 프레임 따라간다. only를 주면 그 핀만 표시한다.
func show_rig(host: CanvasItem, wire: bool = true, circles: bool = false, only: CatDeformPin = null) -> Node2D:
	var overlay := Node2D.new()
	host.add_child(overlay)
	overlay.draw.connect(func() -> void:
		var core: CatPinDeformCore = host._core
		if core.binding == null or core.pins.is_empty():
			return
		if wire:
			var lines := PackedVector2Array()
			for vertex in core.binding.get_edges():
				lines.append(core.points[vertex])
			overlay.draw_multiline(lines, Color(1, 1, 1, 0.35), 1.5, true)
		for i in core.pins.size():
			if only != null and core.pins[i] != only:
				continue
			if circles:
				overlay.draw_arc(core.pins[i].rest_position, core.pins[i].radius, 0, TAU, 64, Color(SKY, 0.7), 2.5, true)
			overlay.draw_circle(core._pose_positions[i], 13, Color.BLACK, true, -1, true)
			overlay.draw_circle(core._pose_positions[i], 10, AMBER, true, -1, true))
	get_tree().process_frame.connect(overlay.queue_redraw)
	return overlay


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
