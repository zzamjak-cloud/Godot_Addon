extends "res://demo/cat_path_follower/showcase/showcase_base_3d.gd"

const DURATION := 8.0

var _path: CatPathFollower3D


func _build() -> void:
	caption_text = "3D 모핑 — switch_to_snapshot"
	_path = CatPathFollower3D.new()
	add_child(_path)
	_path.set_circle(4.2, 10)
	_path.rotate_path(90.0)
	_path.save_as_snapshot("원")
	for i in 10:
		_path.set_point_position(i, _path.get_point_global_position(i) + Vector3.UP * (2.2 if i % 2 == 0 else 0.0))
	_path.relax_path()
	_path.save_as_snapshot("물결")
	_path.set_star(5, 5.6, 2.8)
	_path.relax_path()
	_path.save_as_snapshot("별")
	_path.switch_to_snapshot(0, 0.0)
	_path.morphing_duration = 0.8
	_path.follow_rotation = true
	_path.duration = 4.0
	_path.target = make_arrow(AMBER)
	make_ribbon(_path, BELT, 1.1)


func _step(_time: float) -> void:
	match enter_stage([1.2, 3.4, 5.6]):
		0: set_info("스냅샷 0 「원」")
		1: _switch(1)
		2: _switch(2)
		3: _switch(0)


func _switch(index: int) -> void:
	_path.switch_to_snapshot(index)
	set_info("switch_to_snapshot(%d) 「%s」" % [index, _path.get_snapshot(index).snapshot_name])
