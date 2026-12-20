@tool
@icon("res://addons/cat_uv_pattern_flow/icons/cat_uv_pattern_transition.svg")
class_name CatUVPatternTransition
extends CatUVEffectBase
## 부모(TextureRect·Sprite2D)의 텍스처 모양을 칸마다 키워 영역을 덮고(play_in), 다시 줄여 걷는다(play_out).
## 모양은 텍스처의 알파만 쓴다. 걷힌 상태에서는 부모를 그리지 않는다.

## play_in()이 끝나 영역이 완전히 덮였을 때.
signal covered
## play_out()이 끝나 완전히 걷혔을 때.
signal uncovered

enum Order {
	SWEEP,  ## sweep_angle 방향으로 번진다.
	CENTER,  ## 가운데에서 바깥으로 번진다.
}

const _MATERIAL: ShaderMaterial = preload("res://addons/cat_uv_pattern_flow/shaders/cat_uv_pattern_transition.tres")

@export_group("모양")
## 덮는 색.
@export var color: Color = Color("1b2033"):
	set(value):
		color = value
		_apply_all()
## 모양 한 칸의 크기(px).
@export_range(8.0, 512.0, 1.0, "or_greater", "suffix:px") var cell_size: float = 120.0:
	set(value):
		cell_size = maxf(value, 1.0)
		_apply_all()
## 다 커졌을 때 모양의 크기(칸 대비). 원은 1.5면 빈틈이 없고, 별처럼 파인 모양은 더 커야 한다.
@export_range(1.5, 6.0, 0.1) var max_scale: float = 3.0:
	set(value):
		max_scale = value
		_apply_all()

@export_group("진행")
## 덮거나 걷는 데 걸리는 시간(초).
@export_range(0.05, 5.0, 0.05, "or_greater", "suffix:s") var duration: float = 0.6:
	set(value):
		duration = maxf(value, 0.01)
@export var order: Order = Order.SWEEP:
	set(value):
		order = value
		_apply_all()
## 번지는 방향(도). 0 = 왼쪽→오른쪽, 90 = 위→아래.
@export_range(-360.0, 360.0, 0.1, "or_less", "or_greater", "suffix:°") var sweep_angle: float = 0.0:
	set(value):
		sweep_angle = value
		_apply_all()
## 칸마다 시작이 벌어지는 정도. 0이면 모두 동시에 커진다.
@export_range(0.0, 0.9, 0.01) var spread: float = 0.5:
	set(value):
		spread = clampf(value, 0.0, 0.9)
		_apply_all()

@export_group("Editor Preview")
@export_tool_button("덮기") var _preview_in: Callable = play_in
@export_tool_button("걷기") var _preview_out: Callable = play_out

var is_playing: bool:
	get:
		return _is_playing

var _is_playing: bool = false
var _leaving: bool = true
var _progress: float = 1.0


## 영역을 덮는다. 끝나면 covered를 보낸다.
func play_in() -> void:
	_start(false)


## 덮인 영역을 걷는다. 끝나면 uncovered를 보낸다.
func play_out() -> void:
	_start(true)


## 재생 없이 덮인 상태로 만든다(새 씬을 덮인 채로 시작할 때).
func set_covered(is_covered: bool) -> void:
	_set_state(not is_covered, 1.0, false)


## dt초만큼 진행시킨다.
func advance(dt: float) -> void:
	if not _is_playing:
		return
	_set_state(_leaving, minf(_progress + dt / duration, 1.0), _progress + dt / duration < 1.0)
	if not _is_playing:
		if _leaving:
			uncovered.emit()
		else:
			covered.emit()


func _enter_tree() -> void:
	super()
	_set_state(_leaving, _progress, _is_playing)


func _ready() -> void:
	# _process를 재정의한 노드는 엔진이 _ready 직전에 처리를 켜므로 다시 맞춘다.
	set_process(_is_playing)


func _exit_tree() -> void:
	if _target != null:
		RenderingServer.canvas_item_set_visible(_target.get_canvas_item(), _target.visible)
	super()


func _process(delta: float) -> void:
	advance(delta)


func _start(leaving: bool) -> void:
	_set_state(leaving, 0.0, true)


func _set_state(leaving: bool, progress: float, playing: bool) -> void:
	_leaving = leaving
	_progress = progress
	_is_playing = playing
	set_process(playing)
	_apply_all()


func _get_material() -> ShaderMaterial:
	return _MATERIAL


func _apply_all() -> void:
	if _target == null:
		return
	var is_clear := _leaving and _progress >= 1.0
	# 전체 화면 크기의 투명한 사각형을 계속 그리지 않게 한다. visible 속성은 건드리지 않는다.
	RenderingServer.canvas_item_set_visible(_target.get_canvas_item(), _target.visible and not is_clear)
	var cells := (_get_target_size() / cell_size).max(Vector2.ONE * 0.01)
	_set_color_param(&"cover_color", color)
	_set_param(&"cell_param", Vector4(cells.x, cells.y, max_scale, spread))
	var dir := Vector2.ZERO
	if order == Order.SWEEP:
		dir = Vector2.from_angle(deg_to_rad(sweep_angle))
		dir /= absf(dir.x) + absf(dir.y)
	_set_param(&"wave_param", Vector4(dir.x, dir.y, _progress, float(_leaving)))
