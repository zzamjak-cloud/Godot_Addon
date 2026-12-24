extends "res://demo/cat_image_deform/showcase/showcase_base.gd"

const DURATION := 7.2
const CHARACTERS: Array[String] = ["cat", "witch", "dragon", "jellyfish", "slime", "flower", "koi", "ghost"]


func _build() -> void:
	caption_text = "그림 한 장으로 애니메이션"
	for i in CHARACTERS.size():
		@warning_ignore("integer_division")
		make_character(CHARACTERS[i], Vector2(185 + 303 * (i % 4), 225 + 288 * (i / 4)), 0.56)
	set_info("PNG 한 장 + 핀 4~7개. 파츠 분리도 스프라이트 시트도 없다")
