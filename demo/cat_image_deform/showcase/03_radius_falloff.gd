extends "res://demo/cat_image_deform/showcase/showcase_base.gd"

const DURATION := 7.0

var _hosts: Array[CatSpriteDeformMesh] = []
var _pins: Array[CatDeformPin] = []
var _labels: Array[Label] = []


func _build() -> void:
	caption_text = "영향 반경과 감쇠 지수"
	for i in 2:
		var x := 360.0 + 560.0 * i
		var ghost := CatSpriteDeformMesh.new()
		ghost.texture = get_texture("ghost")
		ghost.position = Vector2(x, 342)
		ghost.subdivision_x = 14
		ghost.subdivision_y = 14
		add_child(ghost)
		_hosts.append(ghost)
		_pins.append(ghost.add_pin(Vector2(-20, -60), 170.0))
		show_rig(ghost, true, true)
		_labels.append(make_label("", Rect2(x - 250, 604, 500, 44), 30, SKY if i == 0 else AMBER))
	set_info("가중치 = (1 - 거리 / radius) ^ falloff_power")


func _step(time: float) -> void:
	var k := 0.5 - 0.5 * cos(time * TAU / 7.0)
	_pins[0].radius = lerpf(70.0, 260.0, k)
	_hosts[1].falloff_power = lerpf(0.5, 4.0, k)
	for pin in _pins:
		pin.position = pin.rest_position + Vector2(sin(time * TAU / 1.75) * 45.0, 0)
	_labels[0].text = "radius = %d" % _pins[0].radius
	_labels[1].text = "falloff_power = %.1f" % _hosts[1].falloff_power
