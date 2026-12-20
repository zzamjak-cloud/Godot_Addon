@tool
@icon("res://addons/cat_uv_pattern_flow/icons/cat_uv_pattern_flow.svg")
class_name CatUVPatternFlow
extends CatUVFlowBase
## 부모(TextureRect·Sprite2D)의 텍스처를 패턴으로 반복하며 UV를 스크롤·회전시킨다.
## 변환 순서: 회전(중심 0.5, 0.5, 비율 보정) → 타일링 → 오프셋. 스크롤은 회전된 패턴 축을 따라 흐른다.
## 좌표는 Godot 기준(v 아래 +, 회전 양수 = 시계 방향).

const _MATERIAL: ShaderMaterial = preload("res://addons/cat_uv_pattern_flow/shaders/cat_uv_pattern_flow.tres")

@export_group("스크롤")
## 초당 UV 이동량. 양수면 무늬가 왼쪽(x)·위쪽(y)으로 흐른다.
@export var scroll_speed: Vector2 = Vector2(0.1, 0.0):
	set(value):
		scroll_speed = value
		_update_process()
## 크기 = 타일링 수, 위치 = 기본 오프셋.
@export var uv_rect: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0):
	set(value):
		uv_rect = value
		_apply_all()

@export_group("회전")
## 패턴 각도(도). 양수 = 시계 방향.
@export_range(-360.0, 360.0, 0.1, "or_less", "or_greater", "suffix:°") var rotation: float = 0.0:
	set(value):
		rotation = value
		_apply_all()
## 초당 회전 각도(도).
@export_range(-360.0, 360.0, 0.1, "or_less", "or_greater", "suffix:°/s") var rotation_speed: float = 0.0:
	set(value):
		rotation_speed = value
		_update_process()
## 정사각형이 아닌 영역에서 회전해도 무늬가 찌그러지지 않게 한다.
@export var aspect_compensation: bool = true:
	set(value):
		aspect_compensation = value
		_apply_all()

var _offset: Vector2 = Vector2.ZERO
var _anim_angle: float = 0.0


## 스크롤 누적 오프셋을 직접 지정한다(uv_rect.position에 더해진다).
func set_offset(offset: Vector2) -> void:
	_offset = offset
	_apply_all()


## 재생 상태는 그대로 두고 오프셋·각도만 처음으로 되돌린다.
func reset_offset() -> void:
	_reset_flow()
	_apply_all()


func advance(dt: float) -> void:
	_offset = (_offset + scroll_speed * dt).posmod(1.0)
	_anim_angle = fposmod(_anim_angle + rotation_speed * dt, 360.0)
	_apply_all()


func _needs_process() -> bool:
	return scroll_speed != Vector2.ZERO or rotation_speed != 0.0


func _get_material() -> ShaderMaterial:
	return _MATERIAL


func _reset_flow() -> void:
	_offset = Vector2.ZERO
	_anim_angle = 0.0


func _apply_all() -> void:
	if _target == null:
		return
	_set_param(&"flow_matrix", compute_uv_matrix(rotation + _anim_angle, _get_aspect()))
	var origin := uv_rect.position + _offset
	_set_param(&"flow_st", Vector4(uv_rect.size.x, uv_rect.size.y, origin.x, origin.y))


## UV 회전 행렬 (m00, m01, m10, m11). 샘플 좌표를 반대로 돌려 화면의 무늬가 degrees만큼 시계 방향으로 돈다.
static func compute_uv_matrix(degrees: float, aspect: float) -> Vector4:
	var c := cos(deg_to_rad(degrees))
	var s := sin(deg_to_rad(degrees))
	return Vector4(c, s / aspect, -s * aspect, c)


func _get_aspect() -> float:
	if not aspect_compensation:
		return 1.0
	var size: Vector2 = _target.size if _target is TextureRect else _target.get_rect().size
	return maxf(0.001, size.x / size.y) if size.y > 0.0001 else 1.0
