extends "res://demo/cat_uv_pattern_flow/showcase/showcase_base.gd"

const DURATION := 8.0
const AREA := Rect2(90, 120, 1100, 500)

var _flow: CatUVPatternFlow


func _build() -> void:
	caption_text = "왜곡 — wave_amplitude · twirl"
	var rect := make_texture_rect(DOTS, AREA)
	_flow = CatUVPatternFlow.new()
	_flow.scroll_speed = Vector2(0.15, 0.0)
	_flow.uv_rect = Rect2(Vector2.ZERO, AREA.size / (DOT_TILE * 0.6))
	_flow.color_mode = CatUVPatternFlow.ColorMode.GRADIENT
	_flow.gradient_start = Color("19b5c9")
	_flow.gradient_end = Color("3557d6")
	_flow.pattern_shade = 0.35
	_flow.wave_length = 320.0
	rect.add_child(_flow)


func _step(time: float) -> void:
	_flow.wave_amplitude = 26.0 * smoothstep(0.6, 1.6, time) * (1.0 - smoothstep(3.6, 4.4, time))
	_flow.twirl = 140.0 * sin(clampf((time - 4.2) / 3.6, 0.0, 1.0) * PI)
	if time < 4.2:
		set_info("물결 · wave_amplitude = %.0fpx" % _flow.wave_amplitude)
	else:
		set_info("소용돌이 · twirl = %.0f°" % _flow.twirl)
