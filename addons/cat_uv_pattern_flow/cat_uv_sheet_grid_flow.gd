@tool
@icon("res://addons/cat_uv_pattern_flow/icons/cat_uv_sheet_grid_flow.svg")
class_name CatUVSheetGridFlow
extends CatUVFlowBase
## 부모(TextureRect·Sprite2D)의 스프라이트 시트를 그리드 셀로 깔고,
## 셀마다 다른 시점에 프레임을 무작위로 바꾸면서 그리드 전체를 무한 스크롤한다.

# 셰이더 해시가 셀을 289, 슬롯을 263 주기로 반복하므로 그 배수에서 되감아야 화면이 튀지 않는다.
const OFFSET_WRAP := 289.0 * 7.0
const SLOT_WRAP := 263.0 * 8.0

const _MATERIAL: ShaderMaterial = preload("res://addons/cat_uv_pattern_flow/shaders/cat_uv_sheet_grid_flow.tres")

@export_group("스프라이트 시트")
## 시트 분할 수(가로×세로). 3×3이면 9프레임.
@export var sheet_tiles: Vector2i = Vector2i(3, 3):
	set(value):
		sheet_tiles = value.maxi(1)
		_apply_all()
## 프레임 가장자리를 안쪽으로 줄이는 비율. 옆 프레임이 새어 나오는 것을 막는다.
@export_range(0.0, 0.05, 0.001) var frame_inset: float = 0.005:
	set(value):
		frame_inset = clampf(value, 0.0, 0.05)
		_apply_all()

@export_group("그리드")
## 영역 안에 반복할 셀 수(가로×세로).
@export var grid_count: Vector2 = Vector2(4.0, 4.0):
	set(value):
		grid_count = value
		_apply_all()
## 셀 크기 대비 간격(0~0.9). 간격은 투명하다.
@export var cell_gap: Vector2 = Vector2(0.1, 0.1):
	set(value):
		cell_gap = value.clampf(0.0, 0.9)
		_apply_all()

@export_group("애니메이션")
## 초당 이동하는 셀 수. 양수면 그리드가 왼쪽(x)·위쪽(y)으로 흐른다.
@export var scroll_speed: Vector2 = Vector2(0.5, 0.0)
## 프레임 교체 주기(초).
@export_range(0.05, 10.0, 0.01, "or_greater", "suffix:s") var switch_duration: float = 0.5:
	set(value):
		switch_duration = maxf(0.05, value)

var _offset: Vector2 = Vector2.ZERO
var _slot: float = 0.0


func advance(dt: float) -> void:
	_offset = (_offset + scroll_speed * dt).posmod(OFFSET_WRAP)
	_slot = fposmod(_slot + dt / switch_duration, SLOT_WRAP)
	_apply_flow()


func _get_material() -> ShaderMaterial:
	return _MATERIAL


func _reset_flow() -> void:
	_offset = Vector2.ZERO
	_slot = 0.0


func _apply_all() -> void:
	if _target == null:
		return
	_set_param(&"sheet_grid", Vector4(sheet_tiles.x, sheet_tiles.y, grid_count.x, grid_count.y))
	_set_param(&"cell_gap_inset", Vector4(cell_gap.x, cell_gap.y, frame_inset, 0.0))
	_apply_flow()


func _apply_flow() -> void:
	if _target != null:
		_set_param(&"flow_state", Vector4(_offset.x, _offset.y, _slot, 0.0))
