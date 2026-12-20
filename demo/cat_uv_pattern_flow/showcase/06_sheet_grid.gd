extends "res://demo/cat_uv_pattern_flow/showcase/showcase_base.gd"

const DURATION := 7.0


func _build() -> void:
	caption_text = "스프라이트 시트 그리드 — CatUVSheetGridFlow"
	make_texture_rect(SHEET, Rect2(60, 240, 280, 280))
	make_label("시트 3×3", Rect2(60, 180, 280, 40), 24, Color.WHITE)
	make_panel(Rect2(400, 130, 820, 492), Color("2b3350"))
	var rect := make_texture_rect(SHEET, Rect2(400, 130, 820, 492))
	var grid := CatUVSheetGridFlow.new()
	grid.grid_count = Vector2(5, 3)
	grid.cell_gap = Vector2(0.2, 0.2)
	grid.scroll_speed = Vector2(0.6, 0.3)
	grid.switch_duration = 0.8
	rect.add_child(grid)
	set_info("sheet_tiles = (3, 3)    grid_count = (5, 3)    switch_duration = 0.8")
