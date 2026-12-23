extends "res://demo/cat_path_follower/showcase/showcase_base.gd"

const DURATION := 8.0

var _path: CatPathFollower2D


func _build() -> void:
	caption_text = "경로 도구 — expand · rotate · scale · relax"
	_path = make_path(Vector2(640, 370))
	show_points(_path)
	_path.set_star(5, 210.0, 105.0)
	_path.target = make_arrow(AMBER, 1.4)
	_path.follow_rotation = true
	_path.duration = 3.0


func _process(delta: float) -> void:
	super(delta)
	if t < 2.0:
		set_info("expand_path(±px) — 중심에서 밀어내기")
		_path.expand_path((60.0 if t < 1.0 else -60.0) * delta)
	elif t < 4.0:
		set_info("rotate_path(각도) — 양수면 시계 방향")
		_path.rotate_path(36.0 * delta)
	elif t < 6.0:
		set_info("scale_path(배율)")
		_path.scale_path(pow(1.35 if t < 5.0 else 1.0 / 1.35, delta))
	elif enter_stage([6.0]) == 1:
		set_info("relax_path() — 모든 핸들을 부드럽게")
		_path.relax_path()
