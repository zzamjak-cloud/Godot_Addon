extends "res://demo/cat_image_deform/showcase/showcase_base.gd"

const DURATION := 6.0
const POINTS: Array[Vector2] = [Vector2(-75, -175), Vector2(-85, -35), Vector2(170, -50)]
const RADII: Array[float] = [100.0, 85.0, 85.0]
const PULLS: Array[Vector2] = [Vector2(-45, -35), Vector2(-42, 8), Vector2(60, -35)]

var _cat: CatSpriteDeformMesh
var _pin: CatDeformPin
var _index := -1


func _build() -> void:
	caption_text = "실행 중에 핀을 꽂고 당기기"
	_cat = CatSpriteDeformMesh.new()
	_cat.texture = get_texture("cat")
	_cat.position = Vector2(640, 400)
	_cat.scale = Vector2(0.95, 0.95)
	_cat.subdivision_x = 16
	_cat.subdivision_y = 16
	add_child(_cat)
	show_rig(_cat, false, true)


func _step(time: float) -> void:
	var index := mini(int(time / 2.0), POINTS.size() - 1)
	if index == _index:
		return
	_index = index
	if _pin != null:
		_cat.remove_pin(_pin)
	_pin = _cat.add_pin(POINTS[index], RADII[index])
	set_info("add_pin(위치, 반경)")
	var tween := create_tween()
	tween.tween_interval(0.25)
	tween.tween_callback(set_info.bind("핀의 position을 Tween으로 이동"))
	tween.tween_property(_pin, "position", POINTS[index] + PULLS[index], 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_pin, "position", POINTS[index], 1.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
