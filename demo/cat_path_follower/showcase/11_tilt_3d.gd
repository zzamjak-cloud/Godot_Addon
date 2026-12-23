extends "res://demo/cat_path_follower/showcase/showcase_base_3d.gd"

const DURATION := 6.0

var _path: CatPathFollower3D


func _build() -> void:
	caption_text = "기울기 — set_point_tilt"
	_path = CatPathFollower3D.new()
	_path.position.y = 0.8
	add_child(_path)
	_path.set_polygon(4, 5.0, 45.0, 0.8)
	_path.follow_rotation = true
	_path.duration = 4.0
	make_ribbon(_path, BELT, 1.6)
	for i in 3:
		_path.add_agent(make_arrow([AMBER, SKY, Color("ff7fa8")][i]))
		_path.advance(4.0 / 3.0)


func _step(time: float) -> void:
	var tilt := -45.0 * (0.5 - 0.5 * cos(time * TAU / 6.0))
	for i in _path.point_count:
		_path.set_point_tilt(i, tilt)
	set_info("set_point_tilt(i, %.0f°) — 띠와 물체가 함께 기움" % tilt)
