extends "res://demo/cat_image_deform/showcase/showcase_base.gd"

const DURATION := 6.0

var _cats: Array[CatSpriteDeformMesh] = []


func _build() -> void:
	caption_text = "움직임은 그대로, 정점만 줄이기"
	for i in 2:
		var x := 360.0 + 560.0 * i
		var cat: CatSpriteDeformMesh = load("res://demo/cat_image_deform/characters/cat.tscn").instantiate()
		cat.get_node(^"AnimationPlayer").free()
		cat.position = Vector2(x, 345)
		cat.subdivision_x = 24
		cat.subdivision_y = 24
		cat.simplify_mesh = i == 1
		add_child(cat)
		_cats.append(cat)
		show_rig(cat)
	set_info("subdivision 24 × 24 · 오른쪽만 simplify_mesh = true")
	await get_tree().process_frame
	await get_tree().process_frame
	for i in 2:
		make_label("정점 %d개" % _cats[i]._core.binding.base.size(), Rect2(110 + 560 * i, 604, 500, 44), 30, SKY if i == 0 else AMBER)


func _step(time: float) -> void:
	for cat in _cats:
		var head: CatDeformPin = cat.get_node(^"Head")
		head.position = head.rest_position + Vector2(sin(time * TAU / 3.0) * 34.0, 0)
		for pin_name: String in ["TailTip", "TailMid"]:
			var pin: CatDeformPin = cat.get_node(pin_name)
			pin.position = pin.rest_position + Vector2(sin(time * TAU / 2.0) * pin.radius * 0.35, 0)
