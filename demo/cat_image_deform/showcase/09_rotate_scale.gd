extends "res://demo/cat_image_deform/showcase/showcase_base.gd"

const DURATION := 6.0

var _head: CatDeformPin
var _top: CatDeformPin
var _labels: Array[Label] = []


func _build() -> void:
	caption_text = "핀 회전과 크기"
	var cat := make_character("cat", Vector2(360, 365), 0.95, false)
	_head = cat.get_node(^"Head")
	_head.radius = 200.0
	var ghost := make_character("ghost", Vector2(920, 365), 0.95, false)
	_top = ghost.get_node(^"Head")
	for i in 2:
		_labels.append(make_label("", Rect2(110 + 560 * i, 600, 500, 40), 30, SKY if i == 0 else AMBER))
	show_rig(cat, false, true, _head)
	show_rig(ghost, false, true, _top)
	set_info("핀을 돌리거나 키우면 반경 안의 그림이 함께 돌고 커진다")


func _step(time: float) -> void:
	_head.rotation = sin(time * TAU / 3.0) * 0.42
	_top.scale = Vector2.ONE * (1.0 + 0.32 * sin(time * TAU / 2.0))
	_labels[0].text = "rotation = %d°" % rad_to_deg(_head.rotation)
	_labels[1].text = "scale = %.2f" % _top.scale.x
