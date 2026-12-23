@tool
extends EditorNode3DGizmoPlugin
## CatPathFollower3D의 이벤트 지점을 뷰포트에 표시한다. 곡선 자체는 Path3D 기즈모가 그린다.


func _init() -> void:
	create_material("marker", Color(1.0, 0.7, 0.23), false, true)


func _get_gizmo_name() -> String:
	return "CatPathFollower3D"


func _has_gizmo(node: Node3D) -> bool:
	return node is CatPathFollower3D


func _redraw(gizmo: EditorNode3DGizmo) -> void:
	gizmo.clear()
	var path: CatPathFollower3D = gizmo.get_node_3d()
	var length := path.get_path_length()
	if length <= 0.0 or path.markers.is_empty():
		return
	var lines := PackedVector3Array()
	for marker: StringName in path.markers:
		var pose := path.curve.sample_baked_with_rotation(clampf(path.markers[marker], 0.0, 1.0) * length, false, true)
		var side := pose.basis.x * 0.4
		var up := pose.basis.y * 0.8
		# 경로를 가로지르는 문 모양
		lines.append_array([pose.origin - side, pose.origin - side + up, pose.origin - side + up, pose.origin + side + up, pose.origin + side + up, pose.origin + side, pose.origin + side, pose.origin - side])
	gizmo.add_lines(lines, get_material("marker", gizmo))
