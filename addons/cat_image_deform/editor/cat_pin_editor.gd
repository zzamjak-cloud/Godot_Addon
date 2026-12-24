@tool
extends RefCounted
## 2D 뷰포트의 핀 편집 상태와 조작. 핀 변경은 모두 Undo된다.
## 편집 모드: 클릭 = 추가, 드래그 = 기본 자세와 함께 이동, Ctrl(Cmd)+클릭 = 삭제.
## 일반 모드: 핀을 끌면 이미지가 변형되고, 키를 찍을 수 있도록 그 핀이 선택된다.

signal overlay_changed

const PIN_COLOR := Color(0.25, 0.85, 1.0)
const DELETE_COLOR := Color(1.0, 0.35, 0.3)
const RADIUS_COLOR := Color(0.25, 0.85, 1.0, 0.35)
const WIRE_COLOR := Color(1.0, 1.0, 1.0, 0.18)
const PIN_SIZE := 6.0
const GRAB_DISTANCE := 12.0

var undo: EditorUndoRedoManager
var active: bool = false
## CatSpriteDeformMesh 또는 CatImageDeformMesh. 메서드 이름은 같지만 공통 부모가 없어 타입 없이 다룬다.
var host: CanvasItem
var edit_mode: bool = false:
	set(value):
		edit_mode = value
		overlay_changed.emit()

var _drag_pin: CatDeformPin
var _drag_position: Vector2
var _drag_rest: Vector2
var _drag_offset: Vector2
var _mouse: Vector2


## 변형 노드면 자신을, 핀이면 부모 변형 노드를 돌려준다.
static func find_host(object: Object) -> CanvasItem:
	if object is CatDeformPin:
		object = object.get_parent()
	if object is CatSpriteDeformMesh or object is CatImageDeformMesh:
		return object
	return null


func edit(object: Object) -> void:
	var next := find_host(object)
	# 핀과 변형 노드를 오가며 선택할 때 편집 모드가 풀리지 않게 한다.
	if next == null or next == host:
		return
	if is_instance_valid(host):
		host.motion_preview = false
	host = next
	_drag_pin = null
	edit_mode = false


func handle_input(event: InputEvent) -> bool:
	if not _is_ready():
		return false
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			return _press(button)
		return _release()
	var motion := event as InputEventMouseMotion
	if motion != null:
		_mouse = motion.position
		if _drag_pin != null:
			var at := _to_local(motion.position) + _drag_offset
			_drag_pin.position = at
			if edit_mode:
				host._core.hold_simplify = true
				_drag_pin.rest_position = at
		if edit_mode or _drag_pin != null:
			overlay_changed.emit()
		return _drag_pin != null
	return false


func _press(button: InputEventMouseButton) -> bool:
	if Input.is_key_pressed(KEY_SPACE):
		return false
	var pin := _pick(button.position)
	if edit_mode and button.is_command_or_control_pressed():
		if pin != null:
			remove_pin(pin)
		return true
	if pin != null:
		_drag_pin = pin
		_drag_position = pin.position
		_drag_rest = pin.rest_position
		_drag_offset = pin.position - _to_local(button.position)
		return true
	if edit_mode:
		var at := _to_local(button.position)
		if host.get_local_rect().has_point(at):
			add_pins([at])
	return edit_mode


func _release() -> bool:
	if _drag_pin == null:
		return edit_mode
	var pin := _drag_pin
	_drag_pin = null
	if host._core.hold_simplify:
		host._core.hold_simplify = false
		host.mark_bind_dirty()
	if pin.position != _drag_position:
		undo.create_action("핀 이동", UndoRedo.MERGE_DISABLE, host)
		undo.add_do_property(pin, "position", pin.position)
		undo.add_do_property(pin, "rest_position", pin.rest_position)
		undo.add_undo_property(pin, "position", _drag_position)
		undo.add_undo_property(pin, "rest_position", _drag_rest)
		_commit()
	if not edit_mode:
		select_pin(pin)
	return true


func select_pin(pin: CatDeformPin) -> void:
	var selection := EditorInterface.get_selection()
	selection.clear()
	selection.add_node(pin)


func add_pins(positions: PackedVector2Array) -> void:
	undo.create_action("핀 추가", UndoRedo.MERGE_DISABLE, host)
	var used: Array[String] = []
	for at in positions:
		var pin: CatDeformPin = host.create_pin(at)
		# 아직 트리에 붙지 않은 핀끼리 이름이 겹치지 않게 한다.
		var index := pin.name.trim_prefix("Pin_").to_int()
		while "Pin_%d" % index in used or host.has_node("Pin_%d" % index):
			index += 1
		pin.name = "Pin_%d" % index
		used.append(String(pin.name))
		undo.add_do_method(host, "add_child", pin, true)
		undo.add_do_property(pin, "owner", EditorInterface.get_edited_scene_root())
		undo.add_do_reference(pin)
		undo.add_undo_method(host, "remove_child", pin)
	_commit()


func remove_pin(pin: CatDeformPin) -> void:
	undo.create_action("핀 삭제", UndoRedo.MERGE_DISABLE, host)
	undo.add_do_method(host, "remove_child", pin)
	undo.add_undo_method(host, "add_child", pin, true)
	undo.add_undo_method(host, "move_child", pin, pin.get_index())
	undo.add_undo_property(pin, "owner", pin.owner)
	undo.add_undo_reference(pin)
	_commit()


func rebind_pins() -> void:
	undo.create_action("핀 재바인드", UndoRedo.MERGE_DISABLE, host)
	for pin: CatDeformPin in host.get_pins():
		undo.add_do_property(pin, "rest_position", pin.position)
		undo.add_undo_property(pin, "rest_position", pin.rest_position)
		undo.add_do_property(pin, "rotation", 0.0)
		undo.add_undo_property(pin, "rotation", pin.rotation)
		undo.add_do_property(pin, "scale", Vector2.ONE)
		undo.add_undo_property(pin, "scale", pin.scale)
	_commit()


func set_pin_property(pin: CatDeformPin, property: StringName, value: Variant) -> void:
	undo.create_action("핀 %s 변경" % property, UndoRedo.MERGE_DISABLE, host)
	undo.add_do_property(pin, property, value)
	undo.add_undo_property(pin, property, pin.get(property))
	undo.commit_action()


func set_radius(pin: CatDeformPin, radius: float) -> void:
	undo.create_action("핀 반경 변경", UndoRedo.MERGE_ENDS, host)
	undo.add_do_property(pin, "radius", radius)
	undo.add_undo_property(pin, "radius", pin.radius)
	undo.commit_action()
	overlay_changed.emit()


func _commit() -> void:
	undo.add_do_method(host, "notify_property_list_changed")
	undo.add_undo_method(host, "notify_property_list_changed")
	undo.commit_action()
	overlay_changed.emit()


func draw_overlay(overlay: Control) -> void:
	if not _is_ready():
		return
	var to_view := _view_transform()
	var deleting := edit_mode and Input.is_key_pressed(KEY_CTRL if OS.get_name() != "macOS" else KEY_META)
	if edit_mode:
		_draw_wireframe(overlay, to_view)
	var font := overlay.get_theme_default_font()
	var ui := EditorInterface.get_editor_scale()
	var label_offset := Vector2(10, -8) * ui
	var label_size := int(13 * ui)
	for pin: CatDeformPin in host.get_pins():
		var at := to_view * pin.position
		if edit_mode:
			_draw_radius(overlay, to_view, pin.rest_position, pin.radius)
		overlay.draw_circle(at, (PIN_SIZE + 1.5) * ui, Color.BLACK)
		overlay.draw_circle(at, PIN_SIZE * ui, DELETE_COLOR if deleting else PIN_COLOR)
		overlay.draw_string_outline(font, at + label_offset, pin.name, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, int(4 * ui), Color.BLACK)
		overlay.draw_string(font, at + label_offset, pin.name, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size)
	if not edit_mode:
		return
	var rect: Rect2 = host.get_local_rect()
	var mouse_local := _to_local(_mouse)
	if _drag_pin == null and not deleting and _pick(_mouse) == null and rect.has_point(mouse_local):
		_draw_radius(overlay, to_view, mouse_local, minf(rect.size.x, rect.size.y) / 3.0)
		overlay.draw_circle(_mouse, PIN_SIZE * ui, Color(PIN_COLOR, 0.5))
	var help := "핀 편집 모드 — 클릭: 추가 | 드래그: 이동 | Ctrl(Cmd)+클릭: 삭제"
	overlay.draw_string_outline(font, Vector2(40, 75) * ui, help, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * ui), int(5 * ui), Color.BLACK)
	overlay.draw_string(font, Vector2(40, 75) * ui, help, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * ui), PIN_COLOR)


func _draw_wireframe(overlay: Control, to_view: Transform2D) -> void:
	var binding: CatPinDeformCore.Binding = host._core.binding
	if binding == null or host.get_pins().is_empty():
		return
	# 그림에 맞춰 남은 칸만 그린다.
	var lines := PackedVector2Array()
	for vertex in binding.get_edges():
		lines.append(to_view * binding.base[vertex])
	overlay.draw_multiline(lines, WIRE_COLOR)


func _draw_radius(overlay: Control, to_view: Transform2D, center: Vector2, radius: float) -> void:
	var circle := PackedVector2Array()
	for i in 49:
		circle.append(to_view * (center + Vector2.from_angle(TAU * i / 48.0) * radius))
	overlay.draw_polyline(circle, RADIUS_COLOR, 1.5 * EditorInterface.get_editor_scale(), true)


func _pick(at: Vector2) -> CatDeformPin:
	var to_view := _view_transform()
	var nearest: CatDeformPin = null
	var best := GRAB_DISTANCE * EditorInterface.get_editor_scale()
	for pin: CatDeformPin in host.get_pins():
		var distance := at.distance_to(to_view * pin.position)
		if distance < best:
			best = distance
			nearest = pin
	return nearest


func _view_transform() -> Transform2D:
	return host.get_viewport_transform() * host.get_global_transform()


func _to_local(at: Vector2) -> Vector2:
	return _view_transform().affine_inverse() * at


func _is_ready() -> bool:
	return active and is_instance_valid(host) and host.is_inside_tree()
