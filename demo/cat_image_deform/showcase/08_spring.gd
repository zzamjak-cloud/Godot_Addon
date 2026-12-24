extends "res://demo/cat_image_deform/showcase/showcase_base.gd"

const DURATION := 7.2
const LOOSE: Array[String] = ["HatTip", "HairL", "HairR", "CapeL", "CapeR"]

var _witches: Array[CatSpriteDeformMesh] = []


func _build() -> void:
	caption_text = "스프링 핀"
	for i in 2:
		var witch := make_character("witch", Vector2(340 + 600 * i, 350), 0.85, false)
		_witches.append(witch)
		if i == 1:
			for pin in witch.get_pins():
				if String(pin.name) in LOOSE:
					pin.spring_enabled = true
					pin.spring_frequency = 1.8
					pin.spring_damping = 0.18
			show_rig(witch, false)
		make_label(["spring_enabled = false", "spring_enabled = true"][i], Rect2(90 + 600 * i, 600, 500, 40), 28, SKY if i == 0 else AMBER)
	set_info("몸이 움직이면 모자와 머리카락, 망토가 늦게 따라오며 출렁인다")


func _step(time: float) -> void:
	# 1.2초마다 방향을 바꿔 빠르게 옮기고 멈춘다.
	var step := int(time / 1.2)
	var stops: Array[float] = [-70.0, 70.0]
	var k := ease(clampf(fmod(time, 1.2) / 0.28, 0.0, 1.0), -2.0)
	var x := lerpf(stops[step % 2], stops[(step + 1) % 2], k)
	for i in 2:
		_witches[i].position.x = 340 + 600 * i + x
