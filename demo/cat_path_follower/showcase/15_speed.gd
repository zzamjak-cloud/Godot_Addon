extends "res://demo/cat_path_follower/showcase/showcase_base_3d.gd"

const DURATION := 7.0

var _paths: Array[CatPathFollower3D] = []


func _build() -> void:
	caption_text = "이동 속도 — speed"
	for i in 2:
		var path := CatPathFollower3D.new()
		path.position = [Vector3(-3.0, 0, 0.6), Vector3(5.2, 0, 0.6)][i]
		add_child(path)
		path.set_circle([3.6, 1.6][i], 8)
		path.follow_rotation = true
		path.duration = 4.0
		path.target = make_arrow([AMBER, SKY][i])
		make_ribbon(path, BELT, 1.0)
		_paths.append(path)


func _step(_time: float) -> void:
	match enter_stage([3.0]):
		0: set_info("duration = 4.0 — 길이가 다르면 속도도 다름")
		1:
			for path in _paths:
				path.speed = 4.0
			set_info("speed = 4.0 m/s — 길이와 상관없이 같은 속도")
