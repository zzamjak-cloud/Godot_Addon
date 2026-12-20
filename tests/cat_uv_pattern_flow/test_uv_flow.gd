extends SceneTree
## CatUVPatternFlow / CatUVSheetGridFlow 로직 검증.
## 실행: godot --headless --path . -s tests/cat_uv_pattern_flow/test_uv_flow.gd

var _failures: int = 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_test_matrix()
	_test_pattern_flow()
	_test_process_toggle()
	_test_grid_flow()
	_test_warnings()
	_test_scene_clean()
	print("실패 %d건" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _near_v(a: Vector2, b: Vector2, msg: String) -> void:
	_check(a.distance_to(b) < 0.0001, "%s (기대 %s, 실제 %s)" % [msg, b, a])


func _make_rect() -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = PlaceholderTexture2D.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.size = Vector2(200, 100)
	root.add_child(rect)
	return rect


func _test_matrix() -> void:
	_check(CatUVPatternFlow.compute_uv_matrix(0.0, 2.0).is_equal_approx(Vector4(1, 0, 0, 1)), "0도는 단위 행렬")
	var m := CatUVPatternFlow.compute_uv_matrix(90.0, 2.0)
	_check(m.is_equal_approx(Vector4(0, 0.5, -2, 0)) or (m - Vector4(0, 0.5, -2, 0)).length() < 0.0001, "90도 비율 보정 %s" % m)


func _test_pattern_flow() -> void:
	var rect := _make_rect()
	var flow := CatUVPatternFlow.new()
	rect.add_child(flow)
	_check(flow.is_playing and flow.is_processing(), "자동 재생")
	_check(is_equal_approx(flow._get_aspect(), 2.0), "영역 비율")
	flow.scroll_speed = Vector2(0.75, -0.25)
	flow.rotation_speed = 200.0
	flow.advance(2.0)
	_near_v(flow._offset, Vector2(0.5, 0.5), "오프셋은 0~1로 되감긴다")
	_check(is_equal_approx(flow._anim_angle, 40.0), "각도는 360도로 되감긴다")
	flow.pause()
	_check(not flow.is_playing and not flow.is_processing(), "pause는 처리를 끈다")
	_near_v(flow._offset, Vector2(0.5, 0.5), "pause는 위치 유지")
	flow.play()
	flow.reset_offset()
	_check(flow.is_playing and flow._offset == Vector2.ZERO and flow._anim_angle == 0.0, "reset_offset은 재생 유지")
	flow.set_offset(Vector2(0.3, 0.6))
	_near_v(flow._offset, Vector2(0.3, 0.6), "set_offset")
	flow.stop()
	_check(not flow.is_playing and flow._offset == Vector2.ZERO, "stop은 처음으로")
	rect.free()


func _test_process_toggle() -> void:
	var rect := _make_rect()
	var flow := CatUVPatternFlow.new()
	flow.scroll_speed = Vector2.ZERO
	rect.add_child(flow)
	_check(flow.is_playing and not flow.is_processing(), "움직임이 없으면 처리하지 않는다")
	flow.rotation_speed = 10.0
	_check(flow.is_processing(), "속도를 주면 처리 시작")
	rect.remove_child(flow)
	_check(flow._target == null and not rect.item_rect_changed.is_connected(flow._on_target_rect_changed), "떼면 대상과 끊긴다")
	var idle := CatUVPatternFlow.new()
	idle.play_on_ready = false
	rect.add_child(idle)
	_check(not idle.is_playing and not idle.is_processing(), "play_on_ready = false")
	flow.free()
	rect.free()


func _test_grid_flow() -> void:
	var rect := _make_rect()
	var grid := CatUVSheetGridFlow.new()
	rect.add_child(grid)
	_check(grid.is_playing and grid.is_processing(), "그리드 자동 재생")
	grid.sheet_tiles = Vector2i(0, -2)
	grid.cell_gap = Vector2(-1.0, 2.0)
	grid.switch_duration = 0.0
	_check(grid.sheet_tiles == Vector2i.ONE, "시트 분할 최소 1")
	_near_v(grid.cell_gap, Vector2(0.0, 0.9), "간격 0~0.9")
	_check(is_equal_approx(grid.switch_duration, 0.05), "교체 주기 최소 0.05")
	grid.switch_duration = 0.5
	grid.scroll_speed = Vector2(1.0, -1.0)
	grid.advance(3.0)
	_near_v(grid._offset, Vector2(3.0, CatUVSheetGridFlow.OFFSET_WRAP - 3.0), "그리드 되감기")
	_check(is_equal_approx(grid._slot, 6.0), "슬롯 = 시간 / 주기")
	grid.stop()
	_check(grid._offset == Vector2.ZERO and grid._slot == 0.0 and not grid.is_playing, "그리드 stop")
	rect.free()


func _test_warnings() -> void:
	var rect := _make_rect()
	var flow := CatUVPatternFlow.new()
	rect.add_child(flow)
	_check(flow._get_configuration_warnings().is_empty(), "정상 구성은 경고 없음")
	rect.stretch_mode = TextureRect.STRETCH_TILE
	_check(flow._get_configuration_warnings().size() == 1, "Stretch Mode 경고")
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.add_child(CatUVSheetGridFlow.new())
	_check(flow._get_configuration_warnings().size() == 1, "중복 경고")
	rect.free()
	var plain := Node.new()
	root.add_child(plain)
	var orphan := CatUVPatternFlow.new()
	plain.add_child(orphan)
	orphan.advance(0.1)
	_check(orphan._get_configuration_warnings().size() == 1, "대상 아님 경고")
	plain.free()


func _test_scene_clean() -> void:
	var rect := _make_rect()
	var flow := CatUVPatternFlow.new()
	rect.add_child(flow)
	flow.owner = rect
	flow.advance(0.5)
	_check(rect.material == null, "대상 material 속성은 그대로")
	var packed := PackedScene.new()
	packed.pack(rect)
	var state := packed.get_state()
	for i in state.get_node_property_count(0):
		var prop := String(state.get_node_property_name(0, i))
		_check(prop != "material" and not prop.begins_with("instance_shader"), "씬에 저장되면 안 되는 속성: " + prop)
	rect.free()
