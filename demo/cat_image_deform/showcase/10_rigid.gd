extends "res://demo/cat_image_deform/showcase/showcase_base.gd"

const DURATION := 6.0

var _cats: Array[CatSpriteDeformMesh] = []


func _build() -> void:
	caption_text = "변형 방식"
	for i in 2:
		var x := 340.0 + 600.0 * i
		var cat := make_character("cat", Vector2(x, 365), 0.95, false)
		cat.subdivision_x = 14
		cat.subdivision_y = 14
		cat.deform_mode = CatPinDeformCore.Mode.RIGID if i == 1 else CatPinDeformCore.Mode.SMOOTH
		show_rig(cat)
		_cats.append(cat)
		make_label(["SMOOTH — 당긴 곳만 늘어난다", "RIGID — 모양을 지키며 따라간다"][i], Rect2(x - 290, 606, 580, 40), 27, SKY if i == 0 else AMBER)
	set_info("같은 핀을 같은 만큼 움직인 결과")


func _step(time: float) -> void:
	var sway := sin(time * TAU / 3.0)
	for cat in _cats:
		var head: CatDeformPin = cat.get_node(^"Head")
		head.position = head.rest_position + Vector2(sway * 85.0, absf(sway) * 22.0)
