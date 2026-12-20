@tool
@abstract
class_name CatUVEffectBase
extends Node
## 부모(TextureRect·Sprite2D)에 공유 머티리얼을 입히고 떼는 공통 베이스.
## 머티리얼과 값은 RenderingServer로 직접 넣어, 부모의 material 속성과 씬 파일을 바꾸지 않는다.

var _target: CanvasItem


@abstract func _get_material() -> ShaderMaterial
## 설정값과 현재 상태를 대상에 모두 반영한다.
@abstract func _apply_all() -> void


func _enter_tree() -> void:
	var parent := get_parent()
	if parent is TextureRect or parent is Sprite2D:
		_target = parent
		var item := _target.get_canvas_item()
		RenderingServer.canvas_item_set_use_parent_material(item, false)
		RenderingServer.canvas_item_set_material(item, _get_material().get_rid())
		_target.item_rect_changed.connect(_on_target_rect_changed)
	update_configuration_warnings()


func _exit_tree() -> void:
	if _target == null:
		return
	_target.item_rect_changed.disconnect(_on_target_rect_changed)
	var item := _target.get_canvas_item()
	var original := _target.material
	RenderingServer.canvas_item_set_material(item, original.get_rid() if original != null else RID())
	RenderingServer.canvas_item_set_use_parent_material(item, _target.use_parent_material)
	_target = null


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
		if sibling != self and sibling is CatUVEffectBase:
			warnings.append("부모 하나에는 CAT UV 노드를 하나만 붙일 수 있습니다.")
			break
	return warnings


func _on_target_rect_changed() -> void:
	_apply_all()
	if Engine.is_editor_hint():
		update_configuration_warnings()


func _get_target_size() -> Vector2:
	return _target.size if _target is TextureRect else _target.get_rect().size


func _set_param(param: StringName, value: Vector4) -> void:
	RenderingServer.canvas_item_set_instance_shader_parameter(_target.get_canvas_item(), param, value)


func _set_color_param(param: StringName, color: Color) -> void:
	# 2D HDR에서는 텍스처만 선형으로 변환되므로 색 값은 직접 맞춘다.
	var c := color.srgb_to_linear() if get_viewport().use_hdr_2d else color
	_set_param(param, Vector4(c.r, c.g, c.b, c.a))
