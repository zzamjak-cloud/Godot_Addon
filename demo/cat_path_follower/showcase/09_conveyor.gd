extends "res://demo/cat_path_follower/showcase/showcase_base.gd"

const DURATION := 7.0


func _build() -> void:
	caption_text = "컨베이어 벨트 — 리본 + 에이전트"
	var path := make_path(Vector2.ZERO, [Vector2(230, 230), Vector2(560, 230), Vector2(760, 330), Vector2(1050, 250), Vector2(1100, 500), Vector2(760, 540), Vector2(500, 460), Vector2(220, 530)], false, false)
	path.is_loop = true
	path.relax_path()
	path.duration = 9.0
	path.follow_rotation = true
	make_ribbon(path, BELT, 74.0)
	for i in 9:
		var box := _make_box(Color.from_hsv(i / 9.0, 0.45, 0.95))
		path.add_agent(box)
		path.advance(1.0)
	set_info("벨트와 상자가 같은 속도로 움직임")


func _make_box(color: Color) -> Panel:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	style.set_border_width_all(4)
	style.border_color = color.darkened(0.35)
	var box := Panel.new()
	box.add_theme_stylebox_override(&"panel", style)
	box.size = Vector2(46, 46)
	box.pivot_offset = box.size * 0.5
	add_child(box)
	return box
