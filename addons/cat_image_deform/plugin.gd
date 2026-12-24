@tool
extends EditorPlugin
## 에디터 전용: 2D 뷰포트의 핀 편집과 인스펙터의 핀 도구를 추가한다.
## 런타임 노드는 class_name으로 등록되므로 플러그인을 끄더라도 동작한다.

const PinEditor := preload("editor/cat_pin_editor.gd")

var _editor: PinEditor
var _inspector: EditorInspectorPlugin


func _enter_tree() -> void:
	_editor = PinEditor.new()
	_editor.undo = get_undo_redo()
	_editor.overlay_changed.connect(update_overlays)
	_inspector = preload("editor/cat_pin_inspector.gd").new()
	_inspector.editor = _editor
	add_inspector_plugin(_inspector)


func _exit_tree() -> void:
	remove_inspector_plugin(_inspector)


func _handles(object: Object) -> bool:
	return PinEditor.find_host(object) != null


func _edit(object: Object) -> void:
	_editor.edit(object)


func _make_visible(visible: bool) -> void:
	_editor.active = visible
	update_overlays()


func _forward_canvas_gui_input(event: InputEvent) -> bool:
	return _editor.handle_input(event)


func _forward_canvas_draw_over_viewport(overlay: Control) -> void:
	_editor.draw_overlay(overlay)
