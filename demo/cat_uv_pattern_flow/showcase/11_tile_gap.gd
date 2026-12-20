extends "res://demo/cat_uv_pattern_flow/showcase/showcase_base.gd"

const DURATION := 6.0
const AREA := Rect2(90, 120, 1100, 500)
const ICON := 100.0

var _flow: CatUVPatternFlow


func _build() -> void:
	caption_text = "무늬 간격 — tile_gap"
	make_panel(AREA, Color("243056"))
	var frame := SHEET.get_size() / 3.0
	var icon := AtlasTexture.new()
	icon.atlas = SHEET
	icon.region = Rect2(Vector2(2, 0) * frame, frame)
	_flow = CatUVPatternFlow.new()
	_flow.scroll_speed = Vector2(0.4, 0.4)
	_flow.uv_rect = Rect2(Vector2.ZERO, AREA.size / ICON)
	_flow.rotation = -20.0
	make_texture_rect(icon, AREA).add_child(_flow)


func _step(time: float) -> void:
	var gap := 1.2 * (0.5 - 0.5 * cos(time / DURATION * TAU))
	_flow.tile_gap = Vector2(gap, gap)
	set_info("아이콘 크기는 그대로 · tile_gap = (%.2f, %.2f)" % [gap, gap])
