extends "res://demo/cat_path_follower/showcase/showcase_base.gd"

const DURATION := 7.0
const POINTS: Array[Vector2] = [Vector2(130, 380), Vector2(380, 380), Vector2(640, 380), Vector2(900, 380), Vector2(1150, 380)]

var _path: CatPathFollower2D


func _build() -> void:
	caption_text = "실행 중 경로 바꾸기 — set_point_position"
	_path = make_path(Vector2.ZERO, POINTS)
	show_points(_path)
	_path.target = make_arrow(AMBER, 1.4)
	_path.follow_rotation = true
	_path.duration = 2.5
	_path.loop_type = CatPathFollower2D.LoopType.YOYO
	set_info("set_point_position(i, 전역 좌표) → relax_path()")


func _step(time: float) -> void:
	for i in range(1, 4):
		_path.set_point_position(i, POINTS[i] + Vector2(0, 170.0 * sin(time * 1.8 + i * 1.9) * minf(time, 1.0)))
	_path.relax_path()
