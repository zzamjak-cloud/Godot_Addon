extends "res://demo/cat_path_follower/showcase/showcase_base_3d.gd"

const DURATION := 7.5

var _path: CatPathFollower3D


func _build() -> void:
	caption_text = "3D 경로 따라가기 — CatPathFollower3D"
	_path = CatPathFollower3D.new()
	add_child(_path)
	_path.set_circle(4.6, 8)
	for i in 8:
		_path.set_point_position(i, _path.get_point_global_position(i) * Vector3(1.25, 1, 0.8) + Vector3.UP * (2.0 if i % 2 == 1 else 0.0))
	_path.relax_path()
	_path.duration = 5.0
	_path.target = make_arrow(AMBER)
	var track := make_ribbon(_path, null, 0.7)
	track.base_material = make_material(Color(0.42, 0.5, 0.72))


func _step(_time: float) -> void:
	match enter_stage([2.0, 4.8]):
		0: set_info("follow_rotation = false")
		1:
			_path.follow_rotation = true
			set_info("follow_rotation = true — 경사까지 따라 회전")
		2:
			_path.keep_upright = true
			set_info("keep_upright = true — 세운 채 좌우로만 회전")
