extends "res://demo/cat_image_deform/showcase/showcase_base.gd"

const DURATION := 6.0

var _cats: Array[CatSpriteDeformMesh] = []


func _build() -> void:
	caption_text = "그림에 맞춘 메시"
	for i in 2:
		var x := 340.0 + 600.0 * i
		var cat := CatSpriteDeformMesh.new()
		cat.texture = get_texture("cat")
		cat.position = Vector2(x, 345)
		cat.scale = Vector2(0.92, 0.92)
		cat.subdivision_x = 22
		cat.subdivision_y = 22
		cat.fit_to_alpha = i == 1
		add_child(cat)
		cat.add_pin(Vector2(169, -51), 140.0)
		show_rig(cat)
		_cats.append(cat)
		make_label(["fit_to_alpha = false", "fit_to_alpha = true"][i], Rect2(x - 250, 606, 500, 40), 28, SKY if i == 0 else AMBER)
	set_info("빈 칸을 버리고, 꼬리를 당겨도 떨어져 있는 얼굴은 덜 끌려간다")


func _step(time: float) -> void:
	for cat in _cats:
		var tail := cat.get_pins()[0]
		tail.position = tail.rest_position + Vector2(sin(time * TAU / 2.0) * 42.0, 0)
