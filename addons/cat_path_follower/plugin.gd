@tool
extends EditorPlugin
## 에디터 전용: CatPathFollower2D·3D 인스펙터에 경로 도구 버튼을 추가한다.
## 런타임 노드는 class_name으로 등록되므로 플러그인을 끄더라도 동작한다.

var _inspector: EditorInspectorPlugin


func _enter_tree() -> void:
	_inspector = preload("editor/cat_path_inspector.gd").new()
	_inspector.undo = get_undo_redo()
	add_inspector_plugin(_inspector)


func _exit_tree() -> void:
	remove_inspector_plugin(_inspector)
