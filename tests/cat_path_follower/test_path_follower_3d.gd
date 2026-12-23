extends SceneTree
## CatPathFollower3D / CatPathRibbon3D 로직 검증.
## 실행: godot --headless --path . -s tests/cat_path_follower/test_path_follower_3d.gd

const BELT := preload("res://demo/cat_path_follower/textures/belt.png")

var _failures: int = 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_test_move()
	_test_orientation()
	_test_shapes()
	_test_edit_tools()
	_test_loops_and_agents()
	_test_snapshots()
	_test_shared_curve()
	_test_preview()
	await _test_ribbon()
	print("실패 %d건" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _near(a: float, b: float, msg: String, tolerance: float = 0.01) -> void:
	_check(absf(a - b) <= tolerance, "%s (기대 %s, 실제 %s)" % [msg, b, a])


func _near_v(a: Vector3, b: Vector3, msg: String, tolerance: float = 0.02) -> void:
	_check(a.distance_to(b) <= tolerance, "%s (기대 %s, 실제 %s)" % [msg, b, a])


func _make(points: Array[Vector3], loop: bool = false) -> CatPathFollower3D:
	var path := CatPathFollower3D.new()
	path.play_on_ready = false
	path.duration = 1.0
	root.add_child(path)
	for p in points:
		path.add_point(p)
	path.is_loop = loop
	var body := Node3D.new()
	root.add_child(body)
	path.target = body
	return path


func _test_move() -> void:
	var path := _make([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(4, 0, 0), Vector3(4, 3, 0)])
	_near(path.get_path_length(), 7.0, "길이")
	path.set_progress(2.0 / 7.0)
	_near_v(path.target.position, Vector3(2, 0, 0), "간격이 달라도 등속")
	_near_v(path.get_direction_at(0.05), Vector3.RIGHT, "진행 방향")
	_near_v(path.get_direction_at(0.95), Vector3.UP, "위로 가는 구간")
	path.position = Vector3(0, 0, 5)
	path.rotation.y = PI / 2
	path.scale = Vector3.ONE * 2.0
	path.set_progress(1.0 / 7.0)
	_near_v(path.target.global_position, Vector3(0, 0, 3), "노드 변환을 따른다")
	var empty := CatPathFollower3D.new()
	root.add_child(empty)
	empty.advance(0.1)
	_check(empty.get_path_length() == 0.0 and not empty.is_loop, "빈 경로는 안전하다")


func _test_orientation() -> void:
	var path := _make([Vector3(0, 0, 0), Vector3(4, 4, 0)])
	path.follow_rotation = true
	path.target.scale = Vector3(1, 2, 3)
	var slope := Vector3(1, 1, 0).normalized()
	path.set_progress(0.5)
	_near_v(-path.target.basis.z.normalized(), slope, "앞(-Z)이 경사를 따른다")
	_near_v(path.target.scale, Vector3(1, 2, 3), "크기 유지")
	path.use_model_front = true
	path.set_progress(0.5)
	_near_v(path.target.basis.z.normalized(), slope, "use_model_front는 +Z가 앞")
	path.use_model_front = false
	path.keep_upright = true
	path.set_progress(0.5)
	_near_v(-path.target.basis.z.normalized(), Vector3.RIGHT, "keep_upright는 좌우로만")
	_near_v(path.target.basis.y.normalized(), Vector3.UP, "keep_upright는 세운 채")
	# 회전·확대된 부모 아래에서도 전역 방향이 맞는다
	var holder := Node3D.new()
	holder.position = Vector3(3, 1, -2)
	holder.rotation = Vector3(0.3, 0.8, -0.2)
	holder.scale = Vector3.ONE * 1.5
	root.add_child(holder)
	path.target.reparent(holder)
	path.keep_upright = false
	path.set_progress(0.5)
	_near_v(path.target.global_position, Vector3(2, 2, 0), "다른 부모 아래 위치")
	_near_v(-path.target.global_basis.z.normalized(), slope, "다른 부모 아래 방향")
	var flat := _make([Vector3(0, 0, 0), Vector3(4, 0, 0)])
	flat.follow_rotation = true
	flat.set_point_tilt(0, 90.0)
	flat.set_point_tilt(1, 90.0)
	flat.set_progress(0.5)
	_near(absf(flat.target.basis.y.normalized().z), 1.0, "기울기 90도면 옆으로 눕는다")
	_near_v(flat.get_up_at(0.5), flat.target.basis.y.normalized(), "get_up_at과 같다")


func _test_shapes() -> void:
	var path := _make([])
	path.set_circle(2.0, 4)
	_check(path.is_loop and path.curve.closed, "원형은 닫힌 경로")
	_near(path.get_path_length(), TAU * 2.0, "원둘레", 0.05)
	_near_v(path.get_point_at(0.0), Vector3(2, 0, 0), "원은 +X에서 시작")
	_near_v(path.get_point_at(0.25), Vector3(0, 0, 2), "위에서 볼 때 시계 방향", 0.05)
	_near_v(path.get_point_at(1.0), Vector3(2, 0, 0), "끝은 시작과 만난다")
	for i in 9:
		_near_v(path.get_up_at(i / 8.0), Vector3.UP, "평평한 원의 위쪽")
	var line := path.sample_polyline(0.1)
	_near_v(line[0], line[-1], "닫힌 꺾은선")
	path.set_star(5, 3.0, 1.0)
	_check(path.point_count == 10, "별 정점 수")
	_near_v(path.get_point_position_local(0), Vector3(0, 0, -3), "별은 앞쪽(-Z)부터")
	path.set_polygon(4, 1.0, 90.0)
	_near_v(path.get_point_position_local(0), Vector3(-1, 0, 0), "각도는 rotate_path와 같은 방향")


func _test_edit_tools() -> void:
	var path := _make([Vector3(0, 0, 0), Vector3(2, 0, 0), Vector3(2, 0, 2), Vector3(0, 0, 2)], true)
	path.rotate_path(90.0)
	_near_v(path.get_point_position_local(0), Vector3(0, 0, 2), "UP 축 회전")
	path.rotate_path(-90.0)
	path.rotate_path(90.0, PackedInt32Array(), Vector3.RIGHT)
	_near_v(path.get_point_position_local(0), Vector3(0, 1, 1), "RIGHT 축으로 세우기")
	path.rotate_path(-90.0, PackedInt32Array(), Vector3.RIGHT)
	path.scale_path(2.0)
	_near_v(path.get_point_position_local(0), Vector3(-1, 0, -1), "배율")
	path.expand_path(-sqrt(2.0))
	_near_v(path.get_point_position_local(0), Vector3(0, 0, 0), "축소")
	path.relax_path()
	_check(path.curve.get_point_out(0).length() > 0.1, "relax")
	path.insert_point(1, Vector3(9, 9, 9))
	path.remove_point(0)
	_near_v(path.get_point_global_position(0), Vector3(9, 9, 9), "삽입·삭제")
	path.is_loop = false
	_check(not path.curve.closed, "is_loop는 curve.closed와 같다")


func _test_loops_and_agents() -> void:
	var path := _make([Vector3(0, 0, 0), Vector3(1, 0, 0)])
	var events: Array[String] = []
	path.looped.connect(func() -> void: events.append("looped"))
	path.completed.connect(func() -> void: events.append("completed"))
	path.play()
	path.advance(1.25)
	_near(path.progress, 0.25, "RESTART")
	path.stop()
	path.loop_type = CatPathFollower3D.LoopType.NONE
	path.play()
	path.advance(2.0)
	_check(events == ["looped", "completed"] and not path.is_playing, "신호 %s" % [events])
	path.loop_type = CatPathFollower3D.LoopType.RESTART
	var a := Node3D.new()
	root.add_child(a)
	path.add_agent(a)
	path.advance(0.5)
	_near_v(a.position, Vector3(0.5, 0, 0), "에이전트")
	a.free()
	path.advance(0.1)
	_check(path.agent_count == 0 and not path.is_processing(), "해제된 에이전트 정리")


func _test_snapshots() -> void:
	var path := _make([Vector3(0, 0, 0), Vector3(2, 0, 0), Vector3(4, 0, 0), Vector3(6, 0, 0)])
	path.set_point_tilt(2, 40.0)
	path.save_as_snapshot("직선")
	path.set_circle(2.0, 4)
	path.save_as_snapshot("원")
	path.switch_to_snapshot(0, 1.0)
	path.advance(0.5)
	_check(path.is_morphing and path.is_loop, "모핑 중에는 닫힌 상태 유지")
	_near(rad_to_deg(path.curve.get_point_tilt(2)), 20.0, "기울기도 변한다")
	path.advance(0.6)
	_check(not path.is_morphing and not path.is_loop, "모핑이 끝나면 열린다")
	_near(path.get_path_length(), 6.0, "모핑 결과")
	path.switch_to_snapshot(1, 0.0)
	_check(path.is_loop, "즉시 전환도 닫힘을 가져온다")


func _test_shared_curve() -> void:
	var source := _make([Vector3(0, 0, 0), Vector3(1, 0, 0)])
	source.target = null
	source.is_loop = true
	var packed := PackedScene.new()
	packed.pack(source)
	var a: CatPathFollower3D = packed.instantiate()
	var b: CatPathFollower3D = packed.instantiate()
	root.add_child(a)
	root.add_child(b)
	_check(a.is_loop, "닫힘이 씬에 저장된다")
	a.set_circle(5.0)
	_check(b.point_count == 2, "다른 인스턴스는 그대로")


func _test_preview() -> void:
	var path := _make([Vector3(0, 0, 0), Vector3(1, 0, 0)])
	var before := Transform3D(Basis.from_euler(Vector3(0.1, 0.2, 0.3)), Vector3(-9, 3, 1))
	path.target.transform = before
	path.follow_rotation = true
	path.start_preview()
	path.advance(0.5)
	path.set_circle(1.0)
	path.stop_preview()
	_check(path.target.transform.is_equal_approx(before), "미리보기 뒤 target 복구")
	_check(path.point_count == 2 and not path.is_loop, "미리보기 뒤 경로 복구")


func _test_ribbon() -> void:
	var path := _make([])
	path.set_circle(3.0, 4)
	var ribbon := CatPathRibbon3D.new()
	ribbon.texture = BELT
	path.add_child(ribbon)
	await process_frame
	await process_frame
	_check(ribbon.mesh != null, "메시 생성")
	var tiles := path.get_path_length() / ribbon.effective_tile_length
	_near(tiles, roundf(tiles), "타일이 정수 개", 0.02)
	_near(ribbon.effective_tile_length, 1.5, "타일 길이는 텍스처 비율", 0.1)
	var arrays := ribbon.mesh.surface_get_arrays(0)
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for n in normals:
		if n.distance_to(Vector3.UP) > 0.01:
			_check(false, "평평한 띠의 법선은 위 %s" % n)
			break
	_near(vertices[0].length(), 3.5, "진행 방향 왼쪽(바깥)이 텍스처 위쪽", 0.02)
	_near(vertices[1].length(), 2.5, "안쪽", 0.02)
	ribbon._scroll = 0.0
	ribbon.advance(path.duration / roundf(tiles) * 0.5)
	_near(ribbon._scroll, 0.5, "한 바퀴에 duration")
	_check(ribbon._runtime_material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "불투명 텍스처")
	_check(CatPathRibbon3D._has_transparency(load("res://demo/cat_path_follower/textures/part_chainsaw_tooth.png")), "투명 텍스처 감지")
	var packed_image := (load("res://demo/cat_path_follower/textures/part_chainsaw_tooth.png") as Texture2D).get_image()
	packed_image.compress(Image.COMPRESS_BPTC)
	_check(packed_image.is_compressed() and CatPathRibbon3D._has_transparency(ImageTexture.create_from_image(packed_image)), "압축된 투명 텍스처 감지")
	path.is_loop = false
	_check(not ribbon.is_processing(), "열린 경로에서는 스크롤하지 않는다")
	var base := StandardMaterial3D.new()
	base.roughness = 0.2
	ribbon.base_material = base
	await process_frame
	await process_frame
	var used: StandardMaterial3D = ribbon.mesh.surface_get_material(0)
	_check(used != base and is_equal_approx(used.roughness, 0.2) and used.albedo_texture == BELT, "바탕 머티리얼은 복제해서 쓴다")
	ribbon.owner = path
	var packed := PackedScene.new()
	packed.pack(path)
	var names: Array[String] = []
	var state := packed.get_state()
	for n in state.get_node_count():
		for i in state.get_node_property_count(n):
			names.append(str(state.get_node_property_name(n, i)))
	_check("curve" in names and not "mesh" in names, "메시는 씬에 저장되지 않는다")
