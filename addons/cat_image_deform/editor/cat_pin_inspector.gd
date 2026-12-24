@tool
extends EditorInspectorPlugin
## 변형 노드 인스펙터 위쪽에 핀 편집 버튼, 핀 목록, 모바일 권장 범위 경고를 그린다.

const PinEditor := preload("cat_pin_editor.gd")
const PRESET_FOLDER := "res://addons/cat_image_deform/presets"


class RadiusSlider extends EditorSpinSlider:
	var pin: CatDeformPin

	func refresh() -> void:
		if is_instance_valid(pin):
			set_value_no_signal(pin.radius)


var editor: PinEditor


func _can_handle(object: Object) -> bool:
	return object is CatSpriteDeformMesh or object is CatImageDeformMesh


func _parse_begin(object: Object) -> void:
	var host: CanvasItem = object
	editor.edit(host)
	var box := VBoxContainer.new()
	add_custom_control(box)

	var toggle := Button.new()
	toggle.toggle_mode = true
	toggle.button_pressed = editor.edit_mode
	toggle.text = "핀 편집 모드 종료" if editor.edit_mode else "핀 편집 모드"
	toggle.toggled.connect(func(on: bool) -> void:
		editor.edit_mode = on
		toggle.text = "핀 편집 모드 종료" if on else "핀 편집 모드")
	box.add_child(toggle)

	var add := _row(box)
	_button(add, "중앙에 핀 추가", func() -> void: editor.add_pins([host.get_local_rect().get_center()]))
	_button(add, "4코너 핀 배치", func() -> void: editor.add_pins(host.get_corners()))
	_button(_row(box), "재바인드 (현재 위치를 기본 자세로)", editor.rebind_pins)
	var preview := CheckButton.new()
	preview.text = "모션 미리보기"
	preview.button_pressed = host.motion_preview
	preview.toggled.connect(func(on: bool) -> void: host.motion_preview = on)
	box.add_child(preview)

	var pins: Array[CatDeformPin] = host.get_pins()
	if host.subdivision_x * host.subdivision_y > 64:
		_warn(box, "분할이 많습니다(%d×%d). 모바일은 8×8 이하를 권장합니다." % [host.subdivision_x, host.subdivision_y])
	if pins.size() > 8:
		_warn(box, "핀이 많습니다(%d개). 3~8개를 권장합니다." % pins.size())

	var rect: Rect2 = host.get_local_rect()
	var longest := maxf(rect.size.x, rect.size.y)
	for pin in pins:
		var row := _row(box)
		var slider := RadiusSlider.new()
		slider.pin = pin
		slider.label = "%s 반경" % pin.name
		slider.min_value = longest * 0.02
		slider.max_value = longest * 1.5
		slider.step = 0.1
		slider.allow_greater = true
		slider.allow_lesser = true
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.refresh()
		slider.value_changed.connect(func(value: float) -> void: editor.set_radius(pin, value))
		editor.undo.version_changed.connect(slider.refresh)
		row.add_child(slider)
		_button(row, "선택", editor.select_pin.bind(pin), false)
		_button(row, "삭제", editor.remove_pin.bind(pin), false)
		_add_motion_row(box, pin)
	box.add_child(HSeparator.new())


func _add_motion_row(box: VBoxContainer, pin: CatDeformPin) -> void:
	var row := _row(box)
	var menu := OptionButton.new()
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.add_item("모션 없음")
	var paths := PackedStringArray([""])
	for file in ResourceLoader.list_directory(PRESET_FOLDER):
		if file.ends_with(".tres"):
			menu.add_item(file.get_basename())
			paths.append(PRESET_FOLDER.path_join(file))
	var refresh := func() -> void:
		if not is_instance_valid(pin) or not is_instance_valid(menu):
			return
		var index := 0 if pin.motion_preset == null else paths.find(pin.motion_preset.resource_path)
		# 직접 만든 프리셋은 목록에 없으므로 선택 없음으로 보인다.
		menu.select(index)
	refresh.call()
	menu.item_selected.connect(func(index: int) -> void:
		editor.set_pin_property(pin, &"motion_preset", load(paths[index]) if index > 0 else null))
	row.add_child(menu)
	var spring := CheckBox.new()
	spring.text = "스프링"
	spring.button_pressed = pin.spring_enabled
	spring.toggled.connect(func(on: bool) -> void: editor.set_pin_property(pin, &"spring_enabled", on))
	row.add_child(spring)
	var sync := func() -> void:
		refresh.call()
		if is_instance_valid(pin) and is_instance_valid(spring):
			spring.set_pressed_no_signal(pin.spring_enabled)
	editor.undo.version_changed.connect(sync)
	row.tree_exited.connect(func() -> void:
		if editor.undo.version_changed.is_connected(sync):
			editor.undo.version_changed.disconnect(sync))


func _row(box: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	box.add_child(row)
	return row


func _button(row: HBoxContainer, text: String, pressed: Callable, expand: bool = true) -> void:
	var button := Button.new()
	button.text = text
	if expand:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(pressed)
	row.add_child(button)


func _warn(box: VBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override(&"font_color", Color(1.0, 0.8, 0.35))
	box.add_child(label)
