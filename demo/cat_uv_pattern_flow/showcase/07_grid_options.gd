extends "res://demo/cat_uv_pattern_flow/showcase/showcase_base.gd"

const DURATION := 8.0
const AREA := Rect2(90, 120, 1100, 500)

var _grid: CatUVSheetGridFlow


func _build() -> void:
	caption_text = "셀 수·간격·교체 주기"
	make_panel(AREA, Color("24404a"))
	var rect := make_texture_rect(SHEET, AREA)
	_grid = CatUVSheetGridFlow.new()
	_grid.scroll_speed = Vector2(0.5, 0.0)
	rect.add_child(_grid)


func _step(_time: float) -> void:
	match enter_stage([2.0, 4.0, 6.0]):
		0: _set_grid(Vector2(6.6, 3), 0.1, 1.0)
		1: _set_grid(Vector2(6.6, 3), 0.5, 1.0)
		2: _set_grid(Vector2(13.2, 6), 0.1, 1.0)
		3: _set_grid(Vector2(13.2, 6), 0.1, 0.15)


func _set_grid(count: Vector2, gap: float, duration: float) -> void:
	_grid.grid_count = count
	_grid.cell_gap = Vector2(gap, gap)
	_grid.switch_duration = duration
	set_info("grid_count = (%.1f, %d)    cell_gap = %.1f    switch_duration = %.2f" % [count.x, count.y, gap, duration])
