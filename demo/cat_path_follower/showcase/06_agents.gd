extends "res://demo/cat_path_follower/showcase/showcase_base.gd"

const DURATION := 7.0
const COUNT := 14

var _path: CatPathFollower2D
var _added := 0


func _build() -> void:
	caption_text = "에이전트 — add_agent"
	_path = make_path(Vector2.ZERO, [Vector2(180, 380), Vector2(400, 190), Vector2(640, 380), Vector2(880, 570), Vector2(1100, 380), Vector2(880, 190), Vector2(640, 380), Vector2(400, 570)], false)
	_path.is_loop = true
	_path.relax_path()
	_path.follow_rotation = true
	_path.duration = 5.0


func _step(time: float) -> void:
	if _added < COUNT and time >= _added * 0.25:
		_path.add_agent(make_arrow(Color.from_hsv(_added / float(COUNT), 0.55, 1.0)))
		_added += 1
		set_info("0.25초마다 add_agent(node) — agent_count = %d" % _path.agent_count)
