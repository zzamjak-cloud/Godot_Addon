extends "res://demo/cat_uv_pattern_flow/showcase/showcase_base.gd"

const DURATION := 6.0
const AREA := Rect2(90, 120, 1100, 500)

var _flow: CatUVPatternFlow


func _build() -> void:
	caption_text = "타일링 — uv_rect"
	make_panel(AREA, Color("7a4fa3"))
	var rect := make_texture_rect(DOTS, AREA, Color(1.0, 0.85, 1.0, 0.9))
	_flow = CatUVPatternFlow.new()
	_flow.scroll_speed = Vector2(0.4, 0.4)
	rect.add_child(_flow)


func _step(time: float) -> void:
	var tiles := lerpf(1.5, 5.0, 0.5 - 0.5 * cos(time / DURATION * TAU))
	var count := AREA.size / DOT_TILE / (AREA.size.y / DOT_TILE.y) * tiles
	_flow.uv_rect = Rect2(Vector2.ZERO, count)
	set_info("uv_rect.size = (%.1f, %.1f)" % [count.x, count.y])
