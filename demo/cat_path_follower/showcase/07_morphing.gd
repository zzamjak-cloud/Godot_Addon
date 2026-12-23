extends "res://demo/cat_path_follower/showcase/showcase_base.gd"

const DURATION := 8.0

var _path: CatPathFollower2D


func _build() -> void:
	caption_text = "스냅샷 모핑 — switch_to_snapshot"
	_path = make_path(Vector2(640, 370))
	show_points(_path)
	_path.set_circle(200.0, 10)
	_path.rotate_path(-90.0)
	_path.save_as_snapshot("원")
	_path.set_star(5, 250.0, 110.0)
	_path.save_as_snapshot("별")
	_path.set_points(_flower())
	_path.save_as_snapshot("꽃")
	_path.switch_to_snapshot(0, 0.0)
	_path.morphing_duration = 0.8
	_path.target = make_arrow(AMBER, 1.4)
	_path.follow_rotation = true
	_path.duration = 3.0
	_path.move_child(make_ribbon(_path, BELT, 34.0), 0)


func _flower() -> Curve2D:
	var c := Curve2D.new()
	for i in 10:
		var d := Vector2.from_angle(TAU * i / 10.0 - PI * 0.5)
		var side := -d.orthogonal()
		var outer := i % 2 == 0
		var handle := side * (95.0 if outer else -20.0)
		c.add_point(d * (250.0 if outer else 130.0), -handle, handle)
	return c


func _step(_time: float) -> void:
	match enter_stage([1.2, 3.4, 5.6]):
		0: set_info("스냅샷 0 「원」")
		1: _switch(1)
		2: _switch(2)
		3: _switch(0)


func _switch(index: int) -> void:
	_path.switch_to_snapshot(index)
	set_info("switch_to_snapshot(%d) 「%s」 — morphing_duration = 0.8초" % [index, _path.get_snapshot(index).snapshot_name])
