extends "res://demo/cat_image_deform/showcase/showcase_base.gd"

const DURATION := 7.2


func _build() -> void:
	caption_text = "핀을 꽂은 곳이 움직인다"
	make_character("dragon", Vector2(335, 370), 1.05)
	show_rig(make_character("dragon", Vector2(945, 370), 1.05))
	make_label("결과", Rect2(135, 600, 400, 40), 30, SKY)
	make_label("메시와 핀", Rect2(745, 600, 400, 40), 30, AMBER)
	set_info("움직이지 않는 핀(발)은 그 자리를 붙잡아 둔다")
