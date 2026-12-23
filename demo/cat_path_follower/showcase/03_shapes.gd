extends "res://demo/cat_path_follower/showcase/showcase_base.gd"

const DURATION := 7.0

var _path: CatPathFollower2D


func _build() -> void:
	caption_text = "모양 생성 — set_circle · set_polygon · set_star"
	_path = make_path(Vector2(640, 370))
	show_points(_path)
	_path.target = make_arrow(AMBER, 1.4)
	_path.follow_rotation = true
	_path.duration = 2.4


func _step(_time: float) -> void:
	match enter_stage([1.75, 3.5, 5.25]):
		0:
			_path.set_circle(220.0)
			set_info("set_circle(220)")
		1:
			_path.set_polygon(6, 230.0)
			set_info("set_polygon(6, 230)")
		2:
			_path.set_polygon(4, 240.0, 45.0, 0.5)
			set_info("set_polygon(4, 240, 45, 0.5) — 모서리 둥글기 0.5")
		3:
			_path.set_star(5, 250.0, 110.0)
			set_info("set_star(5, 250, 110)")
