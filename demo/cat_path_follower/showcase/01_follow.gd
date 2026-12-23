extends "res://demo/cat_path_follower/showcase/showcase_base.gd"

const DURATION := 6.0

const WAVE: Array[Vector2] = [Vector2(120, 210), Vector2(340, 330), Vector2(600, 180), Vector2(860, 330), Vector2(1160, 210)]


func _build() -> void:
	caption_text = "경로 따라가기 — CatPathFollower2D"
	for i in 2:
		var points: Array[Vector2] = []
		for p in WAVE:
			points.append(p + Vector2(0, 230 * i))
		var path := make_path(Vector2.ZERO, points)
		path.target = make_arrow([SKY, AMBER][i], 1.4)
		path.duration = 3.0
		path.follow_rotation = i == 1
		make_label("follow_rotation = %s" % ["false", "true"][i], Rect2(440, 335 + 230 * i, 400, 40), 24, [SKY, AMBER][i])
	set_info("duration = 3.0초, 정점 간격이 달라도 같은 속도로 이동")
