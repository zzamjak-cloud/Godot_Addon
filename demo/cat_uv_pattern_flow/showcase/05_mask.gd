extends "res://demo/cat_uv_pattern_flow/showcase/showcase_base.gd"

const DURATION := 6.0

var _card: Panel


func _build() -> void:
	caption_text = "모양대로 잘라 쓰기 — clip_children"
	_card = Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("ff9f1c")
	style.set_corner_radius_all(70)
	_card.add_theme_stylebox_override(&"panel", style)
	_card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_card.size = Vector2(620, 380)
	_card.pivot_offset = _card.size * 0.5
	_card.position = Vector2(330, 175)
	add_child(_card)
	var rect := make_texture_rect(DOTS, Rect2(Vector2.ZERO, _card.size), Color(1, 1, 1, 0.45), _card)
	var flow := CatUVPatternFlow.new()
	flow.uv_rect = Rect2(Vector2.ZERO, _card.size / DOT_TILE * 1.6)
	flow.rotation = 20.0
	flow.scroll_speed = Vector2(0.7, 0.0)
	rect.add_child(flow)
	set_info("Panel(clip_children) > TextureRect > CatUVPatternFlow    rotation = 20°")


func _step(time: float) -> void:
	_card.scale = Vector2.ONE * (1.0 + 0.05 * sin(time / DURATION * TAU * 2.0))
