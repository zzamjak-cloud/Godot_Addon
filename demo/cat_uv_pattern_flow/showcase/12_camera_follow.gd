extends "res://demo/cat_uv_pattern_flow/showcase/showcase_base.gd"

const DURATION := 8.0
const AREA := Rect2(90, 120, 1100, 500)

var _camera: Camera2D
var _player: Sprite2D


func _build() -> void:
	caption_text = "카메라 연동 — camera_follow"
	var view := SubViewport.new()
	view.size = Vector2i(AREA.size)
	var box := SubViewportContainer.new()
	box.position = AREA.position
	box.add_child(view)
	add_child(box)

	# 화면에 고정된 배경 두 겹: 먼 무늬는 느리게, 가까운 무늬는 빠르게 따라온다.
	var back := CanvasLayer.new()
	back.layer = -1
	view.add_child(back)
	var far := _layer(back, DOTS, DOT_TILE * 0.6, 0.15)
	far.color_mode = CatUVPatternFlow.ColorMode.GRADIENT
	far.gradient_start = Color("2b3a78")
	far.gradient_end = Color("6a4fb0")
	far.pattern_shade = 0.12
	var frame := SHEET.get_size() / 3.0
	var paw := AtlasTexture.new()
	paw.atlas = SHEET
	paw.region = Rect2(Vector2(2, 0) * frame, frame)
	var near := _layer(back, paw, Vector2(90, 90), 0.45)
	near.tile_gap = Vector2(1.2, 0.8)
	(near.get_parent() as TextureRect).modulate = Color(1, 1, 1, 0.55)

	var ground := Polygon2D.new()
	ground.polygon = PackedVector2Array([Vector2(-900, 400), Vector2(2600, 400), Vector2(2600, 700), Vector2(-900, 700)])
	ground.color = Color("2fd6a3")
	view.add_child(ground)
	for i in 20:
		var post := Polygon2D.new()
		post.polygon = PackedVector2Array([Vector2(0, 340), Vector2(26, 340), Vector2(26, 400), Vector2(0, 400)])
		post.position.x = -880.0 + i * 170.0
		post.color = Color("1f9d7a")
		view.add_child(post)
	_player = Sprite2D.new()
	_player.texture = SHEET
	_player.hframes = 3
	_player.vframes = 3
	_player.frame = 0
	_player.scale = Vector2.ONE * 110.0 / (SHEET.get_width() / 3.0)
	view.add_child(_player)
	_camera = Camera2D.new()
	view.add_child(_camera)


func _layer(parent: Node, texture: Texture2D, tile: Vector2, follow: float) -> CatUVPatternFlow:
	var rect := make_texture_rect(texture, Rect2(Vector2.ZERO, AREA.size), Color.WHITE, parent)
	var flow := CatUVPatternFlow.new()
	flow.scroll_speed = Vector2.ZERO
	flow.uv_rect = Rect2(Vector2.ZERO, AREA.size / tile)
	flow.camera_follow = Vector2(follow, follow)
	rect.add_child(flow)
	return flow


func _step(time: float) -> void:
	var x := 550.0 - 550.0 * cos(time / DURATION * TAU)
	var jump := absf(sin(time * TAU * 0.75)) * 110.0
	_player.position = Vector2(x, 345.0 - jump)
	_player.rotation = x / 60.0
	_camera.position = Vector2(x, 250.0 - jump * 0.5)
	set_info("먼 무늬 camera_follow = 0.15 · 가까운 무늬 = 0.45 · 땅 = 1.0")
