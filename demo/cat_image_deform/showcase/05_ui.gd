extends "res://demo/cat_image_deform/showcase/showcase_base.gd"

const DURATION := 6.0

var _images: Array[CatImageDeformMesh] = []


func _build() -> void:
	caption_text = "UI 이미지 — CatImageDeformMesh"
	for i in 3:
		var image := CatImageDeformMesh.new()
		image.texture = get_texture(["slime", "witch", "ghost"][i])
		image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.position = Vector2(90 + 390 * i, 165)
		image.size = Vector2(320, 320)
		add_child(image)
		for pin in image.add_corner_pins():
			pin.radius = 400.0
		_images.append(image)
		show_rig(image, false)
		make_label(["누르면 출렁", "숨쉬기", "기울이기"][i], Rect2(image.position.x, 540, 320, 44), 30, AMBER)
	set_info("TextureRect를 그대로 대신한다. add_corner_pins()로 네 모서리에 핀 배치")


func _step(time: float) -> void:
	var squash := exp(-fmod(time, 1.5) * 3.5) * sin(fmod(time, 1.5) * 18.0) * 75.0
	var breath := sin(time * TAU / 2.0) * 12.0
	var lean := sin(time * TAU / 3.0) * 48.0
	for i in 4:
		var side := Vector2(-1 if i % 2 == 0 else 1, -1 if i < 2 else 1)
		var offsets: Array[Vector2] = [
			Vector2(side.x * squash, squash if i < 2 else 0.0),
			Vector2(side.x * breath * 0.4, -breath if i < 2 else 0.0),
			Vector2(lean if i < 2 else 0.0, 0),
		]
		for k in 3:
			var pin := _images[k].get_pins()[i]
			pin.position = pin.rest_position + offsets[k]
