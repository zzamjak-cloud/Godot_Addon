extends "res://demo/cat_image_deform/showcase/showcase_base.gd"

const DURATION := 6.0
const SETTINGS: Array[Vector2i] = [Vector2i(2, 2), Vector2i(8, 4), Vector2i(16, 16)]


func _build() -> void:
	caption_text = "메시 분할 수"
	var fish: Array[CatSpriteDeformMesh] = []
	for i in 3:
		var koi := make_character("koi", Vector2(225.0 + 415.0 * i, 350), 0.78)
		koi.subdivision_x = SETTINGS[i].x
		koi.subdivision_y = SETTINGS[i].y
		show_rig(koi)
		fish.append(koi)
	set_info("성기면 꺾이고, 촘촘하면 부드럽다. 모바일은 8 × 8 이하 권장")
	await get_tree().process_frame
	await get_tree().process_frame
	for i in 3:
		var text := "%d × %d  (정점 %d개)" % [SETTINGS[i].x, SETTINGS[i].y, fish[i]._core.binding.base.size()]
		make_label(text, Rect2(25.0 + 415.0 * i, 560, 400, 44), 28, AMBER)
