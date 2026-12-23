extends SceneTree
## CatPathFollower2D / CatPathRibbon2D 로직 검증.
## 실행: godot --headless --path . -s tests/cat_path_follower/test_path_follower_2d.gd

var _failures: int = 0
var _events: Array[String] = []


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_test_constant_speed()
	_test_loop_types()
	_test_transform_and_control()
	_test_shapes()
	_test_edit_tools()
	_test_agents()
	_test_snapshots()
	_test_shared_curve()
	_test_process_toggle()
	await _test_ribbon()
	_test_preview()
	_test_speed()
	_test_agent_spacing()
	_test_markers()
	_test_marker_counts()
	print("실패 %d건" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _near(a: float, b: float, msg: String, tolerance: float = 0.01) -> void:
	_check(absf(a - b) <= tolerance, "%s (기대 %s, 실제 %s)" % [msg, b, a])


func _near_v(a: Vector2, b: Vector2, msg: String, tolerance: float = 0.05) -> void:
	_check(a.distance_to(b) <= tolerance, "%s (기대 %s, 실제 %s)" % [msg, b, a])


func _make(points: Array[Vector2], loop: bool = false) -> CatPathFollower2D:
	var path := CatPathFollower2D.new()
	path.play_on_ready = false
	path.duration = 1.0
	root.add_child(path)
	for p in points:
		path.add_point(p)
	path.is_loop = loop
	var body := Node2D.new()
	root.add_child(body)
	path.target = body
	return path


func _test_constant_speed() -> void:
	# 핸들이 0이고 간격이 다른 정점에서도 같은 속도로 간다.
	var path := _make([Vector2(0, 0), Vector2(100, 0), Vector2(400, 0)])
	_near(path.get_path_length(), 400.0, "길이")
	_near_v(path.get_point_at(0.5), Vector2(200, 0), "등속 절반 위치")
	_near_v(path.get_direction_at(0.0), Vector2.RIGHT, "시작 방향")
	_near_v(path.get_direction_at(0.25), Vector2.RIGHT, "정점 위 방향")
	path.add_point(Vector2(400, 200))
	_near_v(path.get_direction_at(1.0), Vector2.DOWN, "끝 방향")
	path.set_progress(0.25)
	_near_v(path.target.position, Vector2(150, 0), "set_progress")
	path.start_offset = 0.5
	path.set_progress(0.75)
	_near(path.progress, 1.0, "열린 경로는 오프셋이 끝에서 멈춘다")
	var ease := Curve.new()
	ease.add_point(Vector2(0, 1))
	ease.add_point(Vector2(1, 0))
	path.start_offset = 0.0
	path.movement_curve = ease
	path.set_progress(0.0)
	_near(path.progress, 1.0, "movement_curve 적용")
	var empty := CatPathFollower2D.new()
	root.add_child(empty)
	empty.advance(0.1)
	_check(empty.get_point_at(0.5) == Vector2.ZERO and empty.get_path_length() == 0.0, "빈 경로는 안전하다")
	empty.add_point(Vector2(5, 5))
	empty.add_point(Vector2(5, 5))
	empty.advance(0.1)
	_check(empty.get_path_length() == 0.0, "길이 0 경로는 안전하다")


func _test_loop_types() -> void:
	var path := _make([Vector2(0, 0), Vector2(100, 0)])
	path.looped.connect(func() -> void: _events.append("looped"))
	path.completed.connect(func() -> void: _events.append("completed"))
	path.play()
	path.advance(1.25)
	_near(path.progress, 0.25, "RESTART는 넘친 시간을 이어 간다")
	_check(_events == ["looped"], "RESTART 신호 %s" % [_events])
	path.stop()
	_check(not path.is_playing and path.target.position == Vector2.ZERO, "stop은 처음으로")
	_events.clear()
	path.loop_type = CatPathFollower2D.LoopType.YOYO
	path.play()
	path.advance(1.25)
	_near(path.progress, 0.75, "YOYO 되돌아오기")
	path.advance(1.0)
	_near(path.progress, 0.25, "YOYO 다시 앞으로")
	_check(_events == ["looped", "looped"], "YOYO 신호 %s" % [_events])
	path.stop()
	_events.clear()
	path.loop_type = CatPathFollower2D.LoopType.NONE
	path.play()
	path.advance(1.5)
	_check(path.progress == 1.0 and not path.is_playing and _events == ["completed"], "NONE 완료")


func _test_transform_and_control() -> void:
	var path := _make([Vector2(0, 0), Vector2(0, 100)])
	path.position = Vector2(50, 20)
	path.scale = Vector2(2, 2)
	path.follow_rotation = true
	path.set_progress(0.5)
	_near_v(path.target.global_position, Vector2(50, 120), "노드 변환을 따른다")
	_near(path.target.rotation, PI / 2, "진행 방향 회전")

	var holder := Node2D.new()
	holder.position = Vector2(-30, 40)
	holder.rotation = 0.7
	root.add_child(holder)
	var control := Control.new()
	control.size = Vector2(40, 20)
	control.pivot_offset = Vector2(3, 5)
	control.scale = Vector2(1.5, 1.5)
	holder.add_child(control)
	path.target = control
	path.set_progress(0.5)
	_near_v(control.get_global_transform() * (control.size * 0.5), Vector2(50, 120), "Control 중심이 경로 위에 놓인다")
	_near(control.get_global_transform().get_rotation(), PI / 2, "다른 부모 아래에서도 전역 방향")


func _test_shapes() -> void:
	var path := _make([])
	path.set_circle(100.0, 4)
	_check(path.is_loop and path.point_count == 4, "원형은 닫힌 경로")
	_near(path.get_path_length(), TAU * 100.0, "원둘레", 1.0)
	_near_v(path.get_point_at(0.0), Vector2(100, 0), "원은 오른쪽에서 시작", 0.1)
	_near_v(path.get_point_at(0.25), Vector2(0, 100), "원은 시계 방향", 0.5)
	path.set_polygon(4, 100.0)
	_near_v(path.get_point_position_local(0), Vector2(0, -100), "다각형은 위쪽부터")
	_near(path.get_path_length(), 400.0 * sqrt(2.0), "사각형 둘레", 0.1)
	path.set_star(5, 100.0, 40.0)
	_check(path.point_count == 10, "별 정점 수")
	_near(path.get_point_position_local(1).length(), 40.0, "별 안쪽 반지름")
	# 편집기의 곡선 닫기처럼 끝 점이 첫 점과 겹쳐도 길이 0 구간이 생기지 않는다.
	var closed := _make([Vector2(0, 0), Vector2(100, 0), Vector2(100, 100), Vector2(0, 0)], true)
	_near(closed.get_path_length(), 200.0 + 100.0 * sqrt(2.0), "이미 닫힌 경로")


func _test_edit_tools() -> void:
	var path := _make([Vector2(0, 0), Vector2(100, 0), Vector2(100, 100), Vector2(0, 100)], true)
	path.rotate_path(90.0)
	_near_v(path.get_point_position_local(0), Vector2(100, 0), "회전은 시계 방향")
	path.rotate_path(-90.0)
	path.scale_path(2.0)
	_near_v(path.get_point_position_local(0), Vector2(-50, -50), "배율")
	path.scale_path(0.5)
	path.expand_path(sqrt(2.0) * 10.0)
	_near_v(path.get_point_position_local(0), Vector2(-10, -10), "확대")
	path.expand_path(-sqrt(2.0) * 10.0)
	path.scale_path(0.0, PackedInt32Array([0, 1]))
	_near_v(path.get_point_position_local(0), Vector2(50, 0), "일부 정점만")
	_near_v(path.get_point_position_local(2), Vector2(100, 100), "나머지는 그대로")
	path.set_circle(100.0, 8)
	var before := path.curve.get_point_out(3)
	path.set_point_handles(3, Vector2.ZERO, Vector2.ZERO)
	path.relax_point(3)
	_check(path.curve.get_point_out(3).normalized().dot(before.normalized()) > 0.999, "relax 접선 방향")
	path.relax_path()
	path.set_point_position(0, Vector2(300, 0))
	_near_v(path.get_point_global_position(0), Vector2(300, 0), "정점 옮기기")
	path.insert_point(1, Vector2(7, 7))
	path.remove_point(0)
	_near_v(path.get_point_position_local(0), Vector2(7, 7), "삽입·삭제")
	path.clear_points()
	_check(path.point_count == 0, "clear_points")


func _test_agents() -> void:
	var path := _make([Vector2(0, 0), Vector2(100, 0)])
	var a := Node2D.new()
	var b := Node2D.new()
	root.add_child(a)
	root.add_child(b)
	path.add_agent(a)
	path.advance(0.5)
	path.add_agent(b)
	path.advance(0.25)
	_near(path.get_agent_progress(a), 0.75, "에이전트 a")
	_near(path.get_agent_progress(b), 0.25, "에이전트 b는 독립된 시간")
	_near_v(a.position, Vector2(75, 0), "에이전트 위치")
	path.remove_agent(b)
	_check(path.get_agent_progress(b) == -1.0, "제거된 에이전트")
	path.remove_agent(b)
	a.free()
	path.advance(0.1)
	_check(path.agent_count == 0 and not path.is_processing(), "해제된 에이전트 정리")


func _test_snapshots() -> void:
	var path := _make([])
	path.set_polygon(4, 100.0)
	path.save_as_snapshot("사각형")
	path.set_circle(100.0, 4)
	path.rotate_path(-90.0)
	path.save_as_snapshot()
	path.set_star(5, 100.0, 40.0)
	path.save_as_snapshot("별")
	_check(path.get_snapshot(1).snapshot_name == "Snapshot 2", "자동 이름")
	path.switch_to_snapshot(0, 1.0)
	_check(path.point_count == 4 and not path.is_morphing, "정점 수가 다르면 즉시")
	path.switch_to_snapshot(1, 1.0)
	_check(path.is_morphing and path.is_processing(), "모핑 시작")
	var start_length := path.get_path_length()
	path.advance(0.5)
	var middle := path.get_path_length()
	_check(path.is_morphing and middle > start_length and middle < TAU * 100.0, "모핑 중간")
	path.advance(0.6)
	_check(not path.is_morphing and path.current_snapshot_index == 1, "모핑 끝")
	_near(path.get_path_length(), TAU * 100.0, "모핑 결과", 1.0)
	path.switch_to_snapshot(0, 1.0)
	path.advance(0.2)
	path.add_point(Vector2.ZERO)
	path.advance(0.2)
	_check(not path.is_morphing and path.point_count == 5, "모핑 중 편집하면 모핑 취소")
	path.overwrite_snapshot(0)
	_check(path.get_snapshot(0).curve.point_count == 5 and path.get_snapshot(0).snapshot_name == "사각형", "덮어쓰기")
	path.remove_snapshot(2)
	_check(path.snapshots.size() == 2 and path.get_snapshot(2) == null, "삭제")


func _test_shared_curve() -> void:
	var source := _make([Vector2(0, 0), Vector2(100, 0)])
	source.target = null
	source.save_as_snapshot("처음")
	var packed := PackedScene.new()
	packed.pack(source)
	var a: CatPathFollower2D = packed.instantiate()
	var b: CatPathFollower2D = packed.instantiate()
	_check(a.curve == b.curve, "전제: 인스턴스는 곡선을 공유한다")
	root.add_child(a)
	root.add_child(b)
	a.set_circle(50.0)
	_check(b.point_count == 2, "한 인스턴스를 바꿔도 다른 인스턴스는 그대로")
	a.save_as_snapshot()
	_check(a.snapshots.size() == 2 and b.snapshots.size() == 1, "스냅샷 목록도 따로")
	var copy: CatPathFollower2D = a.duplicate()
	root.add_child(copy)
	a.set_star(5, 50.0, 20.0)
	a.remove_snapshot(0)
	_check(copy.point_count == 4 and copy.snapshots.size() == 2, "duplicate()한 노드도 따로")
	# 자기 것이 된 뒤에도 밖에서 넣은 곡선은 고치지 않는다.
	var shared := Curve2D.new()
	shared.add_point(Vector2.ZERO)
	a.curve = shared
	a.add_point(Vector2(10, 0))
	_check(shared.point_count == 1 and a.point_count == 2, "밖에서 넣은 곡선은 복제해서 고친다")


func _test_process_toggle() -> void:
	var path := _make([Vector2(0, 0), Vector2(100, 0)])
	_check(not path.is_processing(), "멈추면 _process가 꺼진다")
	path.play()
	_check(path.is_processing(), "재생하면 켜진다")
	path.pause()
	_check(not path.is_processing(), "pause")


func _test_ribbon() -> void:
	var path := _make([])
	path.set_circle(100.0, 4)
	var ribbon := CatPathRibbon2D.new()
	ribbon.texture = load("res://demo/cat_path_follower/textures/part_chainsaw_body.png")
	path.add_child(ribbon)
	await process_frame
	await process_frame
	var tiles := path.get_path_length() / ribbon.effective_tile_length
	_near(tiles, roundf(tiles), "닫힌 경로는 타일이 정수 개", 0.02)
	_near(ribbon.effective_tile_length, 85.0, "타일 길이는 텍스처 비율", 8.0)
	_check(ribbon.is_processing(), "닫힌 경로에서 스크롤")
	ribbon._scroll = 0.0
	ribbon.advance(path.duration / roundf(tiles) * 0.5)
	_near(ribbon._scroll, 0.5, "한 바퀴에 duration")
	path.is_loop = false
	_check(not ribbon.is_processing(), "열린 경로에서는 스크롤하지 않는다")
	# 오른쪽으로 갈 때 띠의 왼쪽(위)이 텍스처의 위쪽이다.
	var line := PackedVector2Array([Vector2.ZERO, Vector2(10, 0), Vector2(10, 10)])
	_near_v(ribbon._miter(line, 0, false), Vector2.UP, "띠의 위쪽")
	_near_v(ribbon._miter(line, 1, false), Vector2(1, -1), "직각 모서리는 두께를 유지")
	path.set_star(5, 100.0, 40.0)
	var poly := path.sample_polyline(10.0)
	_near_v(poly[0], poly[-1], "닫힌 꺾은선")


func _test_preview() -> void:
	var path := _make([Vector2(0, 0), Vector2(100, 0)])
	path.target.position = Vector2(-9, 3)
	path.start_preview()
	path.advance(0.5)
	path.set_circle(10.0)
	_near(path.progress, 0.5, "미리보기 진행")
	path.stop_preview()
	_near_v(path.target.position, Vector2(-9, 3), "미리보기 뒤 target 복구")
	_check(path.point_count == 2 and not path.is_loop and not path.is_processing(), "미리보기 뒤 경로 복구")


func _line(length: float, loop: bool = false) -> CatPathFollower2D:
	var path := CatPathFollower2D.new()
	path.play_on_ready = false
	path.duration = 1.0
	root.add_child(path)
	path.add_point(Vector2(0, 0))
	path.add_point(Vector2(length, 0))
	path.is_loop = loop
	return path


func _nodes(count: int) -> Array[CanvasItem]:
	var list: Array[CanvasItem] = []
	for i in count:
		var node := Node2D.new()
		root.add_child(node)
		list.append(node)
	return list


func _test_speed() -> void:
	var path := _line(100.0)
	_near(path.get_lap_time(), 1.0, "speed 0이면 duration")
	path.target = _nodes(1)[0]
	path.speed = 20.0
	_near(path.get_lap_time(), 5.0, "speed로 한 바퀴 시간")
	path.play()
	path.advance(1.0)
	_near(path.target.position.x, 20.0, "1초에 speed만큼")
	path.stop()
	path.scale_path(2.0)
	path.play()
	path.advance(1.0)
	_near(path.progress * path.get_path_length(), 20.0, "길이가 바뀌어도 같은 속도")


func _test_agent_spacing() -> void:
	var path := _line(100.0)
	var solo := _nodes(1)[0]
	path.add_agent(solo, 0.25)
	_near(solo.position.x, 25.0, "시작 위치")
	path.advance(0.25)
	_near(solo.position.x, 50.0, "시작 위치에서 이어서 이동")
	path.clear_agents()
	var even := _nodes(4)
	var holder := Node.new()
	root.add_child(holder)
	for node in even:
		node.reparent(holder)
	path.add_agents(holder.get_children())
	for i in 4:
		_near(even[i].position.x, 75.0 - 25.0 * i, "고르게 배치 %d" % i)
	path.clear_agents()
	var train := _nodes(3)
	path.add_agents(train, 10.0)
	_near(train[2].position.x, 0.0, "열린 경로는 출발점에서 대기")
	path.advance(0.15)
	_near(train[0].position.x, 15.0, "맨 앞")
	_near(train[1].position.x, 5.0, "간격 유지")
	_near(train[2].position.x, 0.0, "아직 대기")
	path.advance(0.35)
	_near(train[0].position.x - train[2].position.x, 20.0, "모두 출발한 뒤 간격")
	path.clear_agents()
	path.is_loop = true
	path.add_agents(train, 10.0)
	_near(path.get_agent_progress(train[1]), 0.95, "닫힌 경로는 뒤로 이어 배치")
	var empty := CatPathFollower2D.new()
	root.add_child(empty)
	empty.add_agents(_nodes(2), 10.0)
	_check(empty.agent_count == 2, "빈 경로도 안전하다")


func _test_markers() -> void:
	var path := _line(100.0)
	var node := _nodes(1)[0]
	path.target = node
	path.markers = {&"c": 1.0, &"b": 0.5, &"a": 0.2}
	var log: Array[String] = []
	path.marker_reached.connect(func(marker: StringName, who: CanvasItem) -> void: log.append(marker if who == node else "?"))
	path.completed.connect(func() -> void: log.append("done"))
	path.play()
	path.advance(0.1)
	_check(log.is_empty(), "아직 지나지 않음")
	path.advance(0.1)
	path.advance(0.0)
	path.advance(0.01)
	_check(log == ["a"], "한 번만 알림 %s" % [log])
	log.clear()
	path.advance(0.5)
	path.advance(0.5)
	_check(log == ["b", "c", "a"], "바퀴 넘김 %s" % [log])
	path.stop()
	log.clear()
	path.advance(1.0)
	_check(log.is_empty(), "멈춰 있으면 알리지 않음")
	path.loop_type = CatPathFollower2D.LoopType.NONE
	path.play()
	path.advance(5.0)
	_check(log == ["a", "b", "c", "done"], "지나간 순서대로, 완료보다 먼저 %s" % [log])
	path.stop()
	log.clear()
	path.loop_type = CatPathFollower2D.LoopType.YOYO
	path.play()
	for i in 20:
		path.advance(0.0999)
	_check(log == ["a", "b", "c", "b", "a"], "왕복 %s" % [log])
	path.stop()
	log.clear()
	path.loop_type = CatPathFollower2D.LoopType.RESTART
	path.is_loop = true
	path.start_offset = 0.9
	path.markers = {&"zero": 0.0, &"b": 0.5}
	path.play()
	for i in 20:
		path.advance(0.1)
	_check(log == ["zero", "b", "zero", "b"], "닫힌 경로의 이음매 %s" % [log])
	path.pause()
	path.start_offset = 0.0
	log.clear()
	var agents := _nodes(2)
	var seen: Array = []
	path.marker_reached.connect(func(marker: StringName, who: CanvasItem) -> void:
		seen.append([marker, agents.find(who)])
		path.remove_agent(who))
	path.add_agents(agents, path.get_path_length() * 0.1)
	path.advance(0.45)
	path.advance(0.2)
	_check(seen.has([&"b", 0]) and path.agent_count == 0, "신호 안에서 에이전트 제거 %s" % [seen])
	path.set_marker(&"new", 0.3)
	path.remove_marker(&"b")
	_check(path.markers.has(&"new") and not path.markers.has(&"b"), "지점 추가·삭제")


## 지점마다 바퀴당 정확히 한 번 알리는지 무작위 값으로 센다. 지점이 출발 위치와 같은 경우를 절반 넣는다.
func _test_marker_counts() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var bad := 0
	for run in 400:
		var path := _line(100.0, true)
		var yoyo := run % 2 == 1
		path.loop_type = CatPathFollower2D.LoopType.YOYO if yoyo else CatPathFollower2D.LoopType.RESTART
		path.start_offset = random.randf() if run % 3 else random.randi_range(0, 10) / 10.0
		path.markers = {&"m": path.start_offset if run % 4 < 2 else random.randf()}
		path.target = _nodes(1)[0]
		var agent := _nodes(1)[0]
		path.add_agent(agent)
		var counts := {path.target: 0, agent: 0}
		path.marker_reached.connect(func(_marker: StringName, who: CanvasItem) -> void: counts[who] += 1)
		path.play()
		var dt := random.randf_range(0.003, 0.3) if run % 5 else 0.1
		var steps := ceili(6.0 / dt)
		for i in steps:
			path.advance(dt)
		# 바퀴 끝에 걸친 마지막 한 번은 반올림에 따라 들어갈 수도 있다.
		var total := steps * dt
		var m := fposmod(path.markers[&"m"] - path.start_offset, 1.0)
		var expected := 0
		var loose := 0
		for lap in ceili(total) + 1:
			var at := lap + (1.0 - m if yoyo and lap % 2 == 1 else m)
			if m == 0.0:
				at = lap + 1.0
			if at < total - 0.0001:
				expected += 1
			elif at < total + 0.0001:
				loose += 1
		for who: Variant in counts:
			if counts[who] < expected or counts[who] > expected + loose:
				bad += 1
				if bad <= 3:
					printerr("run %d yoyo %s offset %s m %s dt %s: %d (기대 %d)" % [run, yoyo, path.start_offset, m, dt, counts[who], expected])
		path.target.free()
		agent.free()
		path.free()
	_check(bad == 0, "지점 신호 횟수가 다른 경우 %d건" % bad)
