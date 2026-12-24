extends "res://demo/cat_image_deform/showcase/showcase_base.gd"

const DURATION := 7.2
## 캐릭터별 {핀 이름: [프리셋, 늦춤, 좌우 뒤집기]}. AnimationPlayer 없이 이 값만으로 움직인다.
const SETUP := {
	"cat": {"Head": ["nod", 0.0], "TailTip": ["tail", 0.2], "TailMid": ["tail", 0.05]},
	"jellyfish": {"Dome": ["jelly", 0.0], "ArmL": ["sway", 0.2], "ArmC": ["sway", 0.3], "ArmR": ["sway", 0.4], "Tip": ["tail", 0.4]},
	"dragon": {"Head": ["nod", 0.1], "WingL": ["wing", 0.0], "WingR": ["wing", 0.0, true], "TailTip": ["tail", 0.2]},
}


func _build() -> void:
	caption_text = "모션 프리셋"
	var x := 215.0
	for id: String in SETUP:
		var character := make_character(id, Vector2(x, 345), 0.82, false)
		var names := PackedStringArray()
		for pin in character.get_pins():
			if not SETUP[id].has(String(pin.name)):
				continue
			var setup: Array = SETUP[id][String(pin.name)]
			pin.motion_preset = load("res://addons/cat_image_deform/presets/%s.tres" % setup[0])
			pin.motion_delay = setup[1]
			pin.motion_mirror = setup.size() > 2
			if setup[0] not in names:
				names.append(setup[0])
		make_label(" · ".join(names), Rect2(x - 200, 585, 400, 44), 30, AMBER)
		x += 425.0
	set_info("핀마다 프리셋을 고르면 바로 움직인다. 키를 찍지 않아도 된다")
