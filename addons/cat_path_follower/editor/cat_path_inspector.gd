@tool
extends EditorInspectorPlugin
## CatPathFollower2D·3D 인스펙터 위쪽에 경로 도구·스냅샷·미리보기 버튼을 그린다. 경로 변경은 모두 Undo된다.

enum Shape { CIRCLE, POLYGON, STAR }

var undo: EditorUndoRedoManager

# 버튼을 누르면 인스펙터가 새로 그려지므로 입력값을 여기에 남겨 둔다.
var _values_2d: Dictionary = {
	"shape": Shape.CIRCLE, "count": 4.0, "radius": 200.0, "inner": 90.0, "round": 0.0,
	"expand": 20.0, "angle": 90.0, "scale": 1.2, "step": 1.0,
}
var _values_3d: Dictionary = {
	"shape": Shape.CIRCLE, "count": 4.0, "radius": 4.0, "inner": 2.0, "round": 0.0,
	"expand": 0.5, "angle": 90.0, "scale": 1.2, "step": 0.01,
}
var _values: Dictionary = _values_2d


func _can_handle(object: Object) -> bool:
	return object is CatPathFollower2D or object is CatPathFollower3D


func _parse_begin(object: Object) -> void:
	# 두 노드는 메서드 이름이 같지만 공통 부모가 없어 타입 없이 다룬다.
	var path: Node = object
	_values = _values_2d if path is CatPathFollower2D else _values_3d
	var box := VBoxContainer.new()
	add_custom_control(box)

	var preview := _row(box)
	_button(preview, "■ 미리보기 정지" if path.is_previewing else "▶ 미리보기", func() -> void:
		if path.is_previewing:
			path.stop_preview()
		else:
			path.start_preview()
		path.notify_property_list_changed())

	_add_shape_rows(box, path)

	var expand := _row(box)
	_spin(expand, "간격", "expand", _values["step"], 1000.0, _values["step"])
	_button(expand, "확대", _commit.bind(path, "경로 확대", func() -> void: path.expand_path(_values["expand"])))
	_button(expand, "축소", _commit.bind(path, "경로 축소", func() -> void: path.expand_path(-_values["expand"])))

	var turn := _row(box)
	_spin(turn, "각도", "angle", -360.0, 360.0, 0.1)
	_button(turn, "회전", _commit.bind(path, "경로 회전", func() -> void: path.rotate_path(_values["angle"])))
	_spin(turn, "배율", "scale", 0.01, 10.0, 0.01)
	_button(turn, "배율 적용", _commit.bind(path, "경로 배율", func() -> void: path.scale_path(_values["scale"])))

	_button(_row(box), "전체 부드럽게 (Relax)", _commit.bind(path, "경로 부드럽게", path.relax_path))

	_add_snapshot_rows(box, path)
	box.add_child(HSeparator.new())


func _add_shape_rows(box: VBoxContainer, path: Node) -> void:
	var row := _row(box)
	var shape := OptionButton.new()
	for item: String in ["원형", "다각형", "별"]:
		shape.add_item(item)
	shape.selected = _values["shape"]
	shape.item_selected.connect(func(index: int) -> void:
		_values["shape"] = index
		path.notify_property_list_changed())
	row.add_child(shape)
	_spin(row, "정점" if shape.selected != Shape.STAR else "꼭짓점", "count", 2.0 if shape.selected == Shape.STAR else 3.0, 64.0, 1.0)
	_spin(row, "반지름", "radius", _values["step"], 5000.0, _values["step"])
	var second := _row(box)
	match shape.selected:
		Shape.POLYGON: _spin(second, "둥글기", "round", 0.0, 1.0, 0.01)
		Shape.STAR: _spin(second, "안쪽 반지름", "inner", _values["step"], 5000.0, _values["step"])
	_button(second, "모양 생성", _commit.bind(path, "경로 모양 생성", _create_shape.bind(path)))


func _create_shape(path: Node) -> void:
	var count := int(_values["count"])
	match _values["shape"]:
		Shape.CIRCLE: path.set_circle(_values["radius"], count)
		Shape.POLYGON: path.set_polygon(count, _values["radius"], 0.0, _values["round"])
		Shape.STAR: path.set_star(count, _values["radius"], _values["inner"])


func _add_snapshot_rows(box: VBoxContainer, path: Node) -> void:
	var save := _row(box)
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "스냅샷 이름"
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.add_child(name_edit)
	_button(save, "스냅샷 저장", _commit.bind(path, "스냅샷 저장", func() -> void: path.save_as_snapshot(name_edit.text)))
	for i in path.snapshots.size():
		var snap: Resource = path.get_snapshot(i)
		if snap == null:
			continue
		var row := _row(box)
		var label := Label.new()
		label.text = "%d  %s" % [i, snap.snapshot_name]
		label.clip_text = true
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		_button(row, "적용", func() -> void:
			# 미리보기 중에는 모핑을 보여 주고, 정지하면 원래 경로로 돌아간다.
			if path.is_previewing:
				path.switch_to_snapshot(i)
			else:
				_commit(path, "스냅샷 적용", path.switch_to_snapshot.bind(i, 0.0)))
		_button(row, "갱신", _commit.bind(path, "스냅샷 갱신", path.overwrite_snapshot.bind(i)))
		_button(row, "삭제", _commit.bind(path, "스냅샷 삭제", path.remove_snapshot.bind(i)))


func _commit(path: Node, title: String, change: Callable) -> void:
	path.stop_preview()
	var before := _capture(path)
	# 배열을 제자리에서 고치면 앞선 Undo 기록에 들어 있는 배열까지 바뀐다.
	path.snapshots = path.snapshots.duplicate()
	change.call()
	var after := _capture(path)
	undo.create_action(title, UndoRedo.MERGE_DISABLE, path)
	# 내장 Path2D 편집기의 Undo 기록이 curve 객체를 가리키므로 객체를 바꾸지 않고 내용만 되돌린다.
	undo.add_do_property(path, "is_loop", after["is_loop"])
	undo.add_do_property(path, "snapshots", after["snapshots"])
	undo.add_do_method(path, "set_points", after["curve"])
	undo.add_do_method(path, "notify_property_list_changed")
	undo.add_undo_property(path, "is_loop", before["is_loop"])
	undo.add_undo_property(path, "snapshots", before["snapshots"])
	undo.add_undo_method(path, "set_points", before["curve"])
	undo.add_undo_method(path, "notify_property_list_changed")
	undo.commit_action()


func _capture(path: Node) -> Dictionary:
	return {
		"curve": path.curve.duplicate() if path.curve != null else ClassDB.instantiate("Curve2D" if path is CatPathFollower2D else "Curve3D"),
		"is_loop": path.is_loop,
		"snapshots": path.snapshots.duplicate(),
	}


func _row(box: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	box.add_child(row)
	return row


func _button(row: HBoxContainer, text: String, pressed: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(pressed)
	row.add_child(button)


func _spin(row: HBoxContainer, title: String, key: String, minimum: float, maximum: float, step: float) -> void:
	var label := Label.new()
	label.text = title
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.step = step
	spin.value = _values[key]
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var values := _values
	spin.value_changed.connect(func(value: float) -> void: values[key] = value)
	row.add_child(spin)
