@tool
@icon("res://addons/cat_uv_pattern_flow/icons/cat_uv_pattern_flow.svg")
class_name CatUVPatternFlow
extends CatUVFlowBase
## 부모(TextureRect·Sprite2D)의 텍스처를 패턴으로 반복하며 UV를 스크롤·회전시킨다.
## 변환 순서: 왜곡 → 회전(중심 0.5, 0.5, 비율 보정) → 타일링 → 오프셋. 스크롤은 회전된 패턴 축을 따라 흐른다.
## 좌표는 Godot 기준(v 아래 +, 회전 양수 = 시계 방향).

const _MATERIAL: ShaderMaterial = preload("res://addons/cat_uv_pattern_flow/shaders/cat_uv_pattern_flow.tres")

enum ColorMode {
	TEXTURE,  ## 텍스처 색을 그대로 쓴다.
	GRADIENT,  ## 텍스처는 모양으로만 쓰고, 그라데이션 배경과 거기서 만든 무늬 색으로 칠한다.
}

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
## 무늬 사이 간격(무늬 한 장 대비). 무늬 크기는 그대로 두고 사이만 투명하게 띄운다.
@export var tile_gap: Vector2 = Vector2.ZERO:
	set(value):
		tile_gap = value.max(Vector2.ZERO)
		_apply_all()
## 현재 Camera2D가 움직일 때 무늬가 따라 흐르는 정도. 0 = 화면에 고정, 1 = 월드와 같은 속도.
## CanvasLayer에 둔 화면 고정 배경에 쓴다. 재생 중에만 따라간다.
@export var camera_follow: Vector2 = Vector2.ZERO:
	set(value):
		camera_follow = value
		_update_process()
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

@export_group("왜곡")
## 물결로 출렁이는 폭(px). 0이면 끈다.
@export_range(0.0, 100.0, 0.5, "or_greater", "suffix:px") var wave_amplitude: float = 0.0:
	set(value):
		wave_amplitude = value
		_update_process()
		_apply_all()
## 물결 하나의 길이(px).
@export_range(10.0, 1000.0, 1.0, "or_greater", "suffix:px") var wave_length: float = 240.0:
	set(value):
		wave_length = maxf(value, 1.0)
		_apply_all()
## 초당 물결이 지나가는 횟수.
@export_range(-5.0, 5.0, 0.01, "or_less", "or_greater") var wave_speed: float = 0.5:
	set(value):
		wave_speed = value
		_update_process()
## 영역 가운데를 비트는 각도(도). 가장자리로 갈수록 약해진다. 양수 = 시계 방향.
@export_range(-720.0, 720.0, 1.0, "or_less", "or_greater", "suffix:°") var twirl: float = 0.0:
	set(value):
		twirl = value
		_apply_all()

@export_group("색")
@export var color_mode: ColorMode = ColorMode.TEXTURE:
	set(value):
		color_mode = value
		_apply_colors()
@export var gradient_start: Color = Color("5b8cff"):
	set(value):
		gradient_start = value
		_apply_colors()
@export var gradient_end: Color = Color("9b5cff"):
	set(value):
		gradient_end = value
		_apply_colors()
## 시작 색에서 끝 색으로 가는 방향(도). 0 = 왼쪽→오른쪽, 90 = 위→아래.
@export_range(-360.0, 360.0, 0.1, "or_less", "or_greater", "suffix:°") var gradient_angle: float = 90.0:
	set(value):
		gradient_angle = value
		_apply_colors()
## 무늬를 바탕보다 얼마나 밝게(+)·어둡게(-) 할지.
@export_range(-1.0, 1.0, 0.01) var pattern_shade: float = 0.25:
	set(value):
		pattern_shade = value
		_apply_colors()

var _offset: Vector2 = Vector2.ZERO
var _anim_angle: float = 0.0
var _wave_phase: float = 0.0


## 스크롤 누적 오프셋을 직접 지정한다(uv_rect.position에 더해진다).
func set_offset(offset: Vector2) -> void:
	_offset = offset
	_apply_all()


## 재생 상태는 그대로 두고 오프셋·각도만 처음으로 되돌린다.
func reset_offset() -> void:
	_reset_flow()
	_apply_all()


func advance(dt: float) -> void:
	_offset = (_offset + scroll_speed * dt).posmodv(Vector2.ONE + tile_gap)
	_anim_angle = fposmod(_anim_angle + rotation_speed * dt, 360.0)
	_wave_phase = fposmod(_wave_phase + wave_speed * dt, 1.0)
	_apply_flow()


func _needs_process() -> bool:
	return scroll_speed != Vector2.ZERO or rotation_speed != 0.0 \
			or camera_follow != Vector2.ZERO or (wave_amplitude != 0.0 and wave_speed != 0.0)


func _get_material() -> ShaderMaterial:
	return _MATERIAL


func _reset_flow() -> void:
	_offset = Vector2.ZERO
	_anim_angle = 0.0
	_wave_phase = 0.0


func _apply_all() -> void:
	_apply_flow()
	_apply_colors()


func _apply_flow() -> void:
	if _target == null:
		return
	var matrix := compute_uv_matrix(rotation + _anim_angle, _get_aspect())
	var origin := uv_rect.position + _offset + _get_camera_offset(matrix)
	_set_param(&"flow_matrix", matrix)
	_set_param(&"flow_st", Vector4(uv_rect.size.x, uv_rect.size.y, origin.x, origin.y))
	var size := _get_target_size().max(Vector2.ONE)
	var amplitude := Vector2.ONE * wave_amplitude / size
	var waves := size / wave_length
	_set_param(&"wave_param", Vector4(amplitude.x, amplitude.y, waves.x, waves.y))
	_set_param(&"warp_param", Vector4(_wave_phase * TAU, deg_to_rad(twirl), size.x / size.y, 0.0))
	_set_param(&"tile_param", Vector4(1.0 + tile_gap.x, 1.0 + tile_gap.y, 0.0, 0.0))


## 카메라 이동(px)을 회전·타일링을 거친 무늬 오프셋으로 바꾼다.
func _get_camera_offset(matrix: Vector4) -> Vector2:
	if camera_follow == Vector2.ZERO:
		return Vector2.ZERO
	var camera := _target.get_viewport().get_camera_2d()
	if camera == null:
		return Vector2.ZERO
	var moved := camera.get_screen_center_position() * camera_follow / _get_target_size().max(Vector2.ONE)
	var turned := Vector2(matrix.x * moved.x + matrix.y * moved.y, matrix.z * moved.x + matrix.w * moved.y)
	return (turned * uv_rect.size).posmodv(Vector2.ONE + tile_gap)


func _apply_colors() -> void:
	if _target == null:
		return
	_set_color_param(&"gradient_a", gradient_start)
	_set_color_param(&"gradient_b", gradient_end)
	# 각도와 상관없이 영역의 모서리에서 정확히 시작 색·끝 색이 되도록 길이를 맞춘다.
	var dir := Vector2.from_angle(deg_to_rad(gradient_angle))
	dir /= absf(dir.x) + absf(dir.y)
	_set_param(&"gradient_param", Vector4(dir.x, dir.y, pattern_shade, float(color_mode)))


## UV 회전 행렬 (m00, m01, m10, m11). 샘플 좌표를 반대로 돌려 화면의 무늬가 degrees만큼 시계 방향으로 돈다.
static func compute_uv_matrix(degrees: float, aspect: float) -> Vector4:
	var c := cos(deg_to_rad(degrees))
	var s := sin(deg_to_rad(degrees))
	return Vector4(c, s / aspect, -s * aspect, c)


func _get_aspect() -> float:
	if not aspect_compensation:
		return 1.0
	var size := _get_target_size()
	return maxf(0.001, size.x / size.y) if size.y > 0.0001 else 1.0
