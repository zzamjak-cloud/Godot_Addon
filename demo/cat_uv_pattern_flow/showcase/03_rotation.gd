extends "res://demo/cat_uv_pattern_flow/showcase/showcase_base.gd"

const DURATION := 8.0

var _flows: Array[CatUVPatternFlow] = []


func _build() -> void:
	caption_text = "회전과 비율 보정 — rotation_speed · aspect_compensation"
	for i in 2:
		var area := Rect2(70 + 590 * i, 180, 550, 400)
		make_panel(area, Color("1f7a6d") if i == 0 else Color("8a4b3a"))
		var rect := make_texture_rect(DOTS, area, Color(1, 1, 1, 0.85))
		var flow := CatUVPatternFlow.new()
		flow.uv_rect = Rect2(Vector2.ZERO, Vector2(550, 400) / DOT_TILE * 1.3)
		flow.aspect_compensation = i == 0
		rect.add_child(flow)
		_flows.append(flow)
		make_label("aspect_compensation = %s" % ("true" if i == 0 else "false (찌그러짐)"), Rect2(area.position - Vector2(0, 48), Vector2(550, 40)), 24, Color.WHITE)


func _step(_time: float) -> void:
	match enter_stage([4.0]):
		0: _rotate(45.0, Vector2.ZERO)
		1: _rotate(-45.0, Vector2(0.5, 0.0))


func _rotate(speed: float, scroll: Vector2) -> void:
	for flow in _flows:
		flow.rotation_speed = speed
		flow.scroll_speed = scroll
	set_info("rotation_speed = %d°/s    scroll_speed = (%.1f, %.1f)" % [speed, scroll.x, scroll.y])
