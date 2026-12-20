extends "res://demo/cat_uv_pattern_flow/showcase/showcase_base.gd"

const DURATION := 6.0


func _build() -> void:
	caption_text = "아틀라스·Sprite2D 지원"
	var source := make_texture_rect(ATLAS, Rect2(70, 230, 300, 300))
	source.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	make_label("원본 아틀라스", Rect2(70, 180, 300, 40), 24, Color.WHITE)

	var region := AtlasTexture.new()
	region.atlas = ATLAS
	region.region = Rect2(0, 0, 128, 128)
	var rect := make_texture_rect(region, Rect2(440, 230, 360, 300))
	var flow := CatUVPatternFlow.new()
	flow.uv_rect = Rect2(0, 0, 3.6, 3.0)
	flow.scroll_speed = Vector2(0.6, 0.6)
	rect.add_child(flow)
	make_label("TextureRect + AtlasTexture", Rect2(440, 180, 360, 40), 24, Color.WHITE)

	var sprite := Sprite2D.new()
	sprite.texture = ATLAS
	sprite.region_enabled = true
	sprite.region_rect = Rect2(128, 0, 128, 128)
	sprite.position = Vector2(1040, 380)
	sprite.scale = Vector2.ONE * 300.0 / 128.0
	add_child(sprite)
	var sprite_flow := CatUVPatternFlow.new()
	sprite_flow.uv_rect = Rect2(0, 0, 3, 3)
	sprite_flow.scroll_speed = Vector2(0.8, 0.0)
	sprite.add_child(sprite_flow)
	make_label("Sprite2D + region_rect", Rect2(860, 180, 360, 40), 24, Color.WHITE)
	set_info("texture_repeat 설정 없이 영역 안에서만 반복")
