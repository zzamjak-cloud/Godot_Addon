extends "res://demo/cat_uv_pattern_flow/showcase/showcase_base.gd"

const DURATION := 8.0
const AREA := Rect2(90, 120, 1100, 500)
const STEP := 1.6
## 시작 색, 끝 색, 각도, 무늬 밝기
const THEMES := [
	["5b8cff", "9b5cff", 90.0, 0.25],
	["ff8a5c", "ff4f8b", 45.0, 0.3],
	["2fd6a3", "1f8fd0", 0.0, 0.3],
	["ffd75e", "ff9a3d", 90.0, -0.18],
	["2a2f5a", "5a2f6b", 135.0, 0.12],
]

var _flow: CatUVPatternFlow


func _build() -> void:
	caption_text = "그라데이션 색 — color_mode"
	var rect := make_texture_rect(DOTS, AREA)
	_flow = CatUVPatternFlow.new()
	_flow.scroll_speed = Vector2(0.3, 0.3)
	_flow.uv_rect = Rect2(Vector2.ZERO, AREA.size / (DOT_TILE * 0.8))
	_flow.rotation = -15.0
	_flow.color_mode = CatUVPatternFlow.ColorMode.GRADIENT
	rect.add_child(_flow)


func _step(time: float) -> void:
	var i := int(time / STEP) % THEMES.size()
	var now: Array = THEMES[i]
	var next: Array = THEMES[(i + 1) % THEMES.size()]
	var k := smoothstep(0.88, 1.0, fmod(time, STEP) / STEP)
	_flow.gradient_start = Color(now[0]).lerp(Color(next[0]), k)
	_flow.gradient_end = Color(now[1]).lerp(Color(next[1]), k)
	_flow.gradient_angle = lerpf(now[2], next[2], k)
	_flow.pattern_shade = lerpf(now[3], next[3], k)
	set_info("같은 흰 무늬 한 장 · gradient_angle = %d° · pattern_shade = %.2f" % [roundi(_flow.gradient_angle), _flow.pattern_shade])
