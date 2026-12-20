@tool
@abstract
class_name CatUVFlowBase
extends Node
## UV 흐름 노드의 공통 베이스. 부모(TextureRect·Sprite2D)에 공유 머티리얼을 입히고 재생 상태를 관리한다.
## 머티리얼과 값은 RenderingServer로 직접 넣어, 부모의 material 속성과 씬 파일을 바꾸지 않는다.

@export_group("재생")
## 트리에 들어올 때마다 처음부터 자동 재생한다(에디터에서는 재생하지 않음).
@export var play_on_ready: bool = true

@export_group("Editor Preview")
@export_tool_button("미리보기 재생") var _preview_play: Callable = play
@export_tool_button("미리보기 정지") var _preview_stop: Callable = stop

var is_playing: bool:
	get:
		return _is_playing

var _target: CanvasItem
var _is_playing: bool = false


@abstract func _get_material() -> ShaderMaterial
@abstract func _reset_flow() -> void
## 설정값과 흐름 상태를 대상에 모두 반영한다.
@abstract func _apply_all() -> void
## dt초만큼 흐름을 진행시킨다.
@abstract func advance(dt: float) -> void


func _needs_process() -> bool:
	return true


func play() -> void:
	_is_playing = true
	_update_process()


## 위치를 유지한 채 멈춘다.
func pause() -> void:
	_is_playing = false
	_update_process()


## 멈추고 흐름을 처음으로 되돌린다.
func stop() -> void:
	pause()
	_reset_flow()
	_apply_all()


func _enter_tree() -> void:
	var parent := get_parent()
	if parent is TextureRect or parent is Sprite2D:
		_target = parent
		var item := _target.get_canvas_item()
		RenderingServer.canvas_item_set_use_parent_material(item, false)
		RenderingServer.canvas_item_set_material(item, _get_material().get_rid())
		_target.item_rect_changed.connect(_on_target_rect_changed)
	_reset_flow()
	_apply_all()
	_is_playing = play_on_ready and not Engine.is_editor_hint()
	_update_process()
	update_configuration_warnings()


func _ready() -> void:
	# _process를 재정의한 노드는 엔진이 _ready 직전에 처리를 켜므로 다시 맞춘다.
	_update_process()


func _exit_tree() -> void:
	pause()
	if _target == null:
		return
	_target.item_rect_changed.disconnect(_on_target_rect_changed)
	var item := _target.get_canvas_item()
	var original := _target.material
	RenderingServer.canvas_item_set_material(item, original.get_rid() if original != null else RID())
	RenderingServer.canvas_item_set_use_parent_material(item, _target.use_parent_material)
	_target = null


func _process(delta: float) -> void:
	advance(delta)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	var parent := get_parent()
	if not (parent is TextureRect or parent is Sprite2D):
		warnings.append("TextureRect 또는 Sprite2D의 자식으로 추가하세요.")
		return warnings
	if parent.texture == null:
		warnings.append("부모의 Texture가 비어 있습니다.")
	if parent is TextureRect and parent.stretch_mode != TextureRect.STRETCH_SCALE:
		warnings.append("TextureRect의 Stretch Mode는 Scale이어야 영역 전체에 패턴이 채워집니다.")
	for sibling in parent.get_children():
		if sibling != self and sibling is CatUVFlowBase:
			warnings.append("부모 하나에는 UV 흐름 노드를 하나만 붙일 수 있습니다.")
			break
	return warnings


func _on_target_rect_changed() -> void:
	_apply_all()
	if Engine.is_editor_hint():
		update_configuration_warnings()


func _update_process() -> void:
	set_process(_is_playing and _needs_process())


func _set_param(param: StringName, value: Vector4) -> void:
	RenderingServer.canvas_item_set_instance_shader_parameter(_target.get_canvas_item(), param, value)
