extends "res://demo/cat_path_follower/showcase/showcase_base.gd"

const DURATION := 8.0

var _paths: Array[CatPathFollower2D] = []


func _build() -> void:
	caption_text = "루프 방식과 이징 — loop_type · movement_curve"
	var names: Array[String] = ["NONE", "RESTART", "YOYO", "YOYO + movement_curve"]
	var colors: Array[Color] = [PINK, SKY, GREEN, AMBER]
	var ease_curve := Curve.new()
	ease_curve.add_point(Vector2(0, 0))
	ease_curve.add_point(Vector2(1, 1))
	for i in 4:
		var y := 180.0 + 125.0 * i
		var path := make_path(Vector2.ZERO, [Vector2(400, y), Vector2(780, y - 26), Vector2(1160, y)])
		path.target = make_arrow(colors[i], 1.2)
		path.duration = 2.0
		path.loop_type = [CatPathFollower2D.LoopType.NONE, CatPathFollower2D.LoopType.RESTART, CatPathFollower2D.LoopType.YOYO, CatPathFollower2D.LoopType.YOYO][i]
		if i == 3:
			path.movement_curve = ease_curve
		make_label(names[i], Rect2(40, y - 22, 320, 40), 24, colors[i])
		_paths.append(path)
	set_info("duration = 2.0초, 끝나면 completed, 한 바퀴마다 looped 신호")
