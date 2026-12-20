extends "res://demo/cat_uv_pattern_flow/showcase/showcase_base.gd"

const DURATION := 7.0
const AREA := Rect2(90, 120, 1100, 500)

var _flow: CatUVPatternFlow


func _build() -> void:
	caption_text = "UV 스크롤 — scroll_speed"
	make_panel(AREA, Color("2f6fb0"))
	var rect := make_texture_rect(DOTS, AREA, Color(0.75, 0.9, 1.0, 0.9))
	_flow = CatUVPatternFlow.new()
	_flow.uv_rect = Rect2(Vector2.ZERO, AREA.size / DOT_TILE)
	rect.add_child(_flow)


func _step(_time: float) -> void:
	match enter_stage([2.3, 4.6]):
		0: _scroll(Vector2(1.0, 0.0))
		1: _scroll(Vector2(0.0, 1.0))
		2: _scroll(Vector2(-0.8, -0.8))


func _scroll(speed: Vector2) -> void:
	_flow.scroll_speed = speed
	set_info("scroll_speed = (%.1f, %.1f)" % [speed.x, speed.y])
