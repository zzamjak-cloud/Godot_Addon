extends "res://demo/cat_path_follower/showcase/showcase_base.gd"

const DURATION := 7.0

var _ribbons: Array[CatPathRibbon2D] = []


func _build() -> void:
	caption_text = "타일 리본 — CatPathRibbon2D"
	var outer := _make_track(134.0)
	_ribbons.append(make_ribbon(outer, TOOTH, 52.0))
	var inner := _make_track(100.0)
	_ribbons.append(make_ribbon(inner, BODY, 60.0))


## 양 끝이 반원인 트랙.
func _make_track(radius: float) -> CatPathFollower2D:
	var path := make_path(Vector2(640, 370), [], false, false)
	var k := radius * 0.5523
	var c := Curve2D.new()
	c.add_point(Vector2(-330, -radius), Vector2(-k, 0))
	c.add_point(Vector2(330, -radius), Vector2.ZERO, Vector2(k, 0))
	c.add_point(Vector2(330 + radius, 0), Vector2(0, -k), Vector2(0, k))
	c.add_point(Vector2(330, radius), Vector2(k, 0))
	c.add_point(Vector2(-330, radius), Vector2.ZERO, Vector2(-k, 0))
	c.add_point(Vector2(-330 - radius, 0), Vector2(0, k), Vector2(0, -k))
	path.set_points(c)
	path.is_loop = true
	path.duration = 4.0
	return path


func _step(_time: float) -> void:
	match enter_stage([1.2, 3.2, 5.2]):
		0: _set_scroll(false, false, "enable_scroll = false")
		1: _set_scroll(true, false, "enable_scroll = true — 한 바퀴에 duration")
		2: _set_scroll(true, true, "invert_scroll = true")
		3:
			_set_scroll(true, false, "flip_x = true — 그림만 뒤집기")
			for r in _ribbons:
				r.flip_x = true


func _set_scroll(on: bool, inverted: bool, info: String) -> void:
	for r in _ribbons:
		r.enable_scroll = on
		r.invert_scroll = inverted
	set_info(info)
