@tool
@icon("icons/cat_path_follower_2d.svg")
class_name CatPathFollower2D
extends Path2D
## 베지어 경로를 따라 target과 에이전트를 등속으로 움직인다. 경로는 실행 중에 자유롭게 바꿀 수 있다.
## 노드 자신은 움직이지 않으며, 정점은 이 노드의 로컬 좌표로 저장된다(노드를 옮기면 경로도 함께 이동).

## 한 바퀴를 마칠 때마다(YOYO는 방향이 바뀔 때마다) 보낸다.
signal looped
## LoopType.NONE에서 경로 끝에 도달하면 보낸다.
signal completed
## 경로 모양이나 is_loop가 바뀌면 보낸다.
signal path_changed
## target이나 에이전트가 markers의 지점을 지날 때 보낸다.
signal marker_reached(marker_name: StringName, node: CanvasItem)

const _Motion := preload("cat_path_motion.gd")
const _Ops := preload("cat_path_ops.gd")
## NONE = 끝에서 멈춤, RESTART = 처음부터 다시, YOYO = 되돌아옴
const LoopType := _Motion.LoopType
## 이보다 가까운 첫 점·끝 점은 이미 닫힌 경로로 본다.
const _CLOSED_EPSILON := 0.01

@export_group("경로")
## 마지막 정점에서 첫 정점으로 이어 닫힌 경로로 만든다.
@export var is_loop: bool = false:
	set(v):
		if is_loop == v:
			return
		is_loop = v
		mark_dirty()

@export_group("이동")
## 경로를 따라 움직일 노드(Node2D 또는 Control). Control은 중심이 경로 위에 놓인다.
@export var target: CanvasItem
## 경로 전체를 이동하는 시간(초).
@export_range(0.01, 60.0, 0.01, "or_greater", "suffix:s") var duration: float = 5.0
## 이동 속도(노드 로컬 px/s). 0보다 크면 duration 대신 쓰며, 경로 길이가 바뀌어도 속도가 같다.
@export_range(0.0, 2000.0, 1.0, "or_greater", "suffix:px/s") var speed: float = 0.0
## 시간(0~1)에 따른 위치 비율. 비워 두면 등속.
@export var movement_curve: Curve
## 시작 위치(0~1).
@export_range(0.0, 1.0, 0.001) var start_offset: float = 0.0
## 진행 방향으로 회전한다(에이전트 포함).
@export var follow_rotation: bool = false
@export var loop_type: _Motion.LoopType = LoopType.RESTART
## 준비되면 자동으로 이동을 시작한다(에디터에서는 재생하지 않음).
@export var play_on_ready: bool = true

@export_group("이벤트 지점")
## 지점 이름과 경로 위 위치(길이 비율 0~1). 지나갈 때 marker_reached 신호를 보낸다.
@export var markers: Dictionary[StringName, float] = {}:
	set(v):
		markers = v
		queue_redraw()

@export_group("스냅샷")
@export var snapshots: Array[CatPathSnapshot2D] = []
## 스냅샷을 바꿀 때 모양이 변하는 시간(초). 0이면 즉시.
@export_range(0.0, 10.0, 0.01, "or_greater", "suffix:s") var morphing_duration: float = 0.5

## 경로 위 현재 위치(0~1).
var progress: float:
	get:
		return _progress
var is_playing: bool:
	get:
		return _is_playing
## 스냅샷 모양으로 변하는 중인지.
var is_morphing: bool:
	get:
		return _morph_to != null
## 마지막으로 적용한 스냅샷(-1 = 없음).
var current_snapshot_index: int:
	get:
		return _snapshot_index
var point_count: int:
	get:
		return curve.point_count if curve != null else 0
var agent_count: int:
	get:
		return _motion.agents.size()

var _progress: float = 0.0
var _is_playing: bool = false
var _motion := _Motion.new()
var _snapshot_index: int = -1

var _watched_curve: Curve2D
var _curve_owned: bool = false
var _batching: bool = false
var _dirty: bool = true
# 위치 계산용 곡선. 닫힌 경로면 첫 점을 끝에 덧붙인 사본, 아니면 curve 그대로다.
var _eval: Curve2D
var _length: float = 0.0

var _morph_from: Curve2D
var _morph_to: Curve2D
var _morph_loop: bool = false
var _morph_time: float = 0.0
var _morph_duration: float = 0.0

var _preview_backup: Dictionary = {}


func _enter_tree() -> void:
	if Engine.is_editor_hint() and curve == null:
		curve = Curve2D.new()
		curve.add_point(Vector2.ZERO)
		curve.add_point(Vector2(500.0, 0.0))
	_watch_curve()


func _ready() -> void:
	if not Engine.is_editor_hint():
		# 씬 인스턴스와 duplicate()한 노드는 Curve2D와 스냅샷 목록을 공유할 수 있으므로 자기 것으로 나눈다.
		snapshots = snapshots.duplicate()
		markers = markers.duplicate()
		if curve != null:
			curve = curve.duplicate()
			_watch_curve()
			_curve_owned = true
	_is_playing = play_on_ready and not Engine.is_editor_hint()
	if _is_playing:
		update_position()
	_update_process()


func _exit_tree() -> void:
	stop_preview()


func _notification(what: int) -> void:
	# 미리보기로 옮겨진 대상이 씬 파일에 저장되지 않게 한다.
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		stop_preview()


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	# 인스펙터에서 curve를 통째로 바꾸면 신호가 없으므로 다시 그릴 때 확인한다.
	_watch_curve()
	# 닫는 구간은 내장 Path2D가 그리지 않는다.
	if is_loop and point_count >= 2:
		var points := PackedVector2Array()
		for i in 25:
			points.append(_segment_point(curve, curve.point_count - 1, 0, i / 24.0))
		draw_polyline(points, Color(0.55, 0.93, 0.6, 0.9), 2.0, true)
	if not markers.is_empty() and _refresh():
		for marker: StringName in markers:
			var at := _eval.sample_baked(clampf(markers[marker], 0.0, 1.0) * _length)
			draw_circle(at, 7.0, Color(1.0, 0.7, 0.23))
			draw_string(ThemeDB.fallback_font, at + Vector2(12.0, -8.0), marker, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.7, 0.23))


#region 이동

func play() -> void:
	_is_playing = true
	_update_process()


## 위치를 유지한 채 멈춘다.
func pause() -> void:
	_is_playing = false
	_update_process()


## 멈추고 시작 위치로 되돌린다.
func stop() -> void:
	pause()
	_motion.reset()
	update_position()


## 진행 시간을 직접 지정한다(0~1). movement_curve와 start_offset이 적용되기 전 값이다.
func set_progress(t: float) -> void:
	_motion.time = clampf(t, 0.0, 1.0)
	update_position()


## dt초만큼 모핑·에이전트·target을 진행시킨다.
func advance(dt: float) -> void:
	if _morph_to != null:
		_advance_morph(dt)
	_advance_agents(dt)
	if _is_playing and point_count >= 2:
		_advance_self(dt)
	_update_process()


## 현재 진행도에 맞춰 target을 배치한다.
func update_position() -> void:
	_progress = _to_progress(_motion.time)
	if is_instance_valid(target):
		_place(target, _progress)


## 경로를 한 번 지나는 시간(초). speed가 0이면 duration과 같다.
func get_lap_time() -> float:
	if speed > 0.0 and _refresh():
		return maxf(_length / speed, 0.0001)
	return maxf(duration, 0.0001)


func _advance_self(dt: float) -> void:
	var lap := get_lap_time()
	var crossed := _Motion.NO_MARKERS
	if not markers.is_empty():
		var from := _motion.elapsed
		crossed = _Motion.find_crossed(markers, from, from + dt / lap, _motion.get_travel_loop_type(loop_type), movement_curve, start_offset, is_loop)
	var event := _motion.step(dt, lap, loop_type)
	if event == _Motion.Event.COMPLETED:
		_is_playing = false
	update_position()
	for marker in crossed:
		marker_reached.emit(marker, target if is_instance_valid(target) else null)
	if event == _Motion.Event.LOOPED:
		looped.emit()
	elif event == _Motion.Event.COMPLETED:
		completed.emit()


func _to_progress(t: float) -> float:
	return _Motion.to_progress(t, movement_curve, start_offset, is_loop)


func _place(node: CanvasItem, t: float) -> void:
	if not is_inside_tree() or not _refresh():
		return
	var parent := node.get_parent() as CanvasItem
	var to_parent := global_transform
	if parent != null and not node.top_level:
		to_parent = parent.get_global_transform().affine_inverse() * to_parent
	var pose := to_parent * _eval.sample_baked_with_rotation(t * _length)
	if node is Node2D:
		var node_2d: Node2D = node
		node_2d.position = pose.origin
		if follow_rotation:
			node_2d.rotation = pose.x.angle()
	elif node is Control:
		var control: Control = node
		if follow_rotation:
			control.rotation = pose.x.angle()
		control.position += pose.origin - control.get_transform() * (control.size * 0.5)


func _update_process() -> void:
	set_process(_is_playing or _morph_to != null or not _motion.agents.is_empty())

#endregion

#region 이벤트 지점

## 지점을 추가하거나 옮긴다. path_position은 경로 길이의 비율(0~1)이다.
func set_marker(marker_name: StringName, path_position: float) -> void:
	markers[marker_name] = clampf(path_position, 0.0, 1.0)
	queue_redraw()


func remove_marker(marker_name: StringName) -> void:
	markers.erase(marker_name)
	queue_redraw()

#endregion

#region 에이전트

## 노드를 등록해 지금부터 독립된 시간으로 경로를 따라가게 한다. 이미 있으면 다시 시작한다.
## start는 출발할 진행 시간(0~1)으로, set_progress()와 기준이 같다.
func add_agent(node: CanvasItem, start: float = 0.0) -> void:
	if node == null:
		push_warning("[CatPathFollower2D] add_agent에 null이 전달되었습니다.")
		return
	_start_agent(node, clampf(start, 0.0, 1.0))


## 여러 노드를 간격을 두고 한 줄로 등록한다. 첫 노드가 맨 앞이다.
## spacing은 노드 사이 거리(로컬 px). 0이면 경로 전체에 고르게 나눈다.
## 열린 경로에서는 뒤쪽 노드가 출발점에서 기다렸다가 차례로 나간다.
# 배열에 타입을 붙이면 Array[Node2D]나 get_children()의 결과를 그대로 넘길 수 없다.
func add_agents(nodes: Array, spacing: float = 0.0) -> void:
	var count := nodes.size()
	var length := get_path_length()
	for i in count:
		if spacing <= 0.0 or length <= 0.0:
			_start_agent(nodes[i], float(count - 1 - i) / count)
			continue
		var elapsed := -i * spacing / length
		if is_loop and loop_type == LoopType.RESTART:
			elapsed = fposmod(elapsed, 1.0)
		_start_agent(nodes[i], elapsed)


func _start_agent(node: CanvasItem, elapsed: float) -> void:
	var agent := _motion.add_agent(node, elapsed)
	agent.progress = _to_progress(_Motion.step_agent(agent, 0.0, 1.0, loop_type))
	_place(node, agent.progress)
	_update_process()


func remove_agent(node: CanvasItem) -> void:
	_motion.agents.erase(_motion.find_agent(node))
	_update_process()


func clear_agents() -> void:
	_motion.agents.clear()
	_update_process()


## 에이전트의 경로 위 위치(0~1). 등록되지 않았으면 -1.
func get_agent_progress(node: CanvasItem) -> float:
	var agent := _motion.find_agent(node)
	return agent.progress if agent != null else -1.0


func _advance_agents(dt: float) -> void:
	_motion.prune_agents()
	if _motion.agents.is_empty():
		return
	var lap := get_lap_time()
	# 신호를 받은 쪽이 에이전트를 추가·제거할 수 있으므로 모두 옮긴 뒤에 알린다.
	var reached: Variant = null
	for agent in _motion.agents:
		var from := agent.elapsed
		agent.progress = _to_progress(_Motion.step_agent(agent, dt, lap, loop_type))
		_place(agent.node, agent.progress)
		if not markers.is_empty():
			for marker in _Motion.find_crossed(markers, from, agent.elapsed, loop_type, movement_curve, start_offset, is_loop):
				if reached == null:
					reached = []
				reached.append([marker, agent.node])
	if reached == null:
		return
	for item: Array in reached:
		if is_instance_valid(item[1]):
			marker_reached.emit(item[0], item[1])

#endregion

#region 경로 조회

## 경로 위 전역 좌표. t는 경로 길이의 비율(0~1)이다.
func get_point_at(t: float) -> Vector2:
	if not _refresh():
		return global_position
	return global_transform * _eval.sample_baked(clampf(t, 0.0, 1.0) * _length)


## 경로 위 진행 방향(전역, 길이 1).
func get_direction_at(t: float) -> Vector2:
	if not _refresh():
		return Vector2.RIGHT
	var pose := _eval.sample_baked_with_rotation(clampf(t, 0.0, 1.0) * _length)
	return global_transform.basis_xform(pose.x).normalized()


## 경로 전체 길이(로컬 px).
func get_path_length() -> float:
	return _length if _refresh() else 0.0


func get_point_global_position(index: int) -> Vector2:
	return global_transform * get_point_position_local(index)


func get_point_position_local(index: int) -> Vector2:
	return curve.get_point_position(index) if _has_point(index) else Vector2.ZERO


## 경로를 일정 간격 이하의 꺾은선으로 바꾼다(로컬 좌표, 정점 포함). 닫힌 경로면 끝 점이 첫 점과 같다.
func sample_polyline(interval: float) -> PackedVector2Array:
	if not _refresh():
		return PackedVector2Array()
	return PackedVector2Array(_Ops.polyline(_eval, false, maxf(interval, 1.0)))

#endregion

#region 정점 편집

## 다른 곡선의 정점을 복사해 경로를 통째로 바꾼다(로컬 좌표).
func set_points(source: Curve2D) -> void:
	if source == null:
		push_warning("[CatPathFollower2D] set_points에 null이 전달되었습니다.")
		return
	_edit(func(c: Curve2D) -> void: _Ops.copy_points(source, c))


## 경로 끝에 정점을 더한다(전역 좌표). 핸들은 0이므로 곡선으로 만들려면 relax_path()를 부른다.
func add_point(global_point: Vector2) -> void:
	insert_point(point_count, global_point)


func insert_point(index: int, global_point: Vector2) -> void:
	var at := clampi(index, 0, point_count)
	_edit(func(c: Curve2D) -> void: c.add_point(to_local(global_point), Vector2.ZERO, Vector2.ZERO, at))


func remove_point(index: int) -> void:
	if _has_point(index):
		_edit(func(c: Curve2D) -> void: c.remove_point(index))


func clear_points() -> void:
	_edit(func(c: Curve2D) -> void: c.clear_points())


## 정점을 옮긴다(전역 좌표). 핸들은 함께 따라온다.
func set_point_position(index: int, global_point: Vector2) -> void:
	if _has_point(index):
		_edit(func(c: Curve2D) -> void: c.set_point_position(index, to_local(global_point)))


## 정점의 핸들을 지정한다(정점 기준 상대 좌표).
func set_point_handles(index: int, handle_in: Vector2, handle_out: Vector2) -> void:
	if _has_point(index):
		_edit(func(c: Curve2D) -> void:
			c.set_point_in(index, handle_in)
			c.set_point_out(index, handle_out))


func _has_point(index: int) -> bool:
	return index >= 0 and index < point_count

#endregion

#region 경로 도구

## 원형 경로를 만든다. 중심은 노드 원점이고 오른쪽에서 시작해 시계 방향으로 돈다.
func set_circle(radius: float, segments: int = 4) -> void:
	set_polygon(segments, radius, 90.0, 1.0)


## 정다각형 경로를 만든다. angle_degrees가 0이면 위쪽 꼭짓점에서 시작한다. corner_roundness 1은 원.
func set_polygon(sides: int, radius: float, angle_degrees: float = 0.0, corner_roundness: float = 0.0) -> void:
	_set_ring(_Ops.ring(_Ops.polygon_radii(sides, radius), angle_degrees, clampf(corner_roundness, 0.0, 1.0)))


## 별 모양 경로를 만든다. points는 뾰족한 끝의 수.
func set_star(points: int, outer_radius: float, inner_radius: float, angle_degrees: float = 0.0) -> void:
	_set_ring(_Ops.ring(_Ops.star_radii(points, outer_radius, inner_radius), angle_degrees, 0.0))


## 무게중심에서 정점을 amount(px)만큼 밀어낸다. 음수면 줄어든다.
func expand_path(amount: float) -> void:
	_edit(func(c: Curve2D) -> void: _Ops.expand(c, amount))


## 무게중심을 기준으로 돌린다(양수 = 시계 방향). indices를 비우면 전체.
func rotate_path(angle_degrees: float, indices: PackedInt32Array = PackedInt32Array()) -> void:
	_edit(func(c: Curve2D) -> void: _Ops.transform(c, Transform2D(deg_to_rad(angle_degrees), Vector2.ZERO), indices))


## 무게중심을 기준으로 배율을 바꾼다. indices를 비우면 전체.
func scale_path(factor: float, indices: PackedInt32Array = PackedInt32Array()) -> void:
	_edit(func(c: Curve2D) -> void: _Ops.transform(c, Transform2D().scaled(Vector2(factor, factor)), indices))


## 모든 핸들을 이웃 정점에 맞춰 부드러운 곡선으로 만든다.
func relax_path() -> void:
	_edit(func(c: Curve2D) -> void:
		for i in c.point_count:
			_Ops.relax(c, i, is_loop))


func relax_point(index: int) -> void:
	if _has_point(index):
		_edit(func(c: Curve2D) -> void: _Ops.relax(c, index, is_loop))


func _set_ring(points: Array[PackedVector2Array]) -> void:
	_edit(func(c: Curve2D) -> void:
		c.clear_points()
		for p in points:
			c.add_point(p[0], p[1], p[2])
		is_loop = true)

#endregion

#region 스냅샷

## 현재 경로를 스냅샷으로 저장한다. 이름을 비우면 "Snapshot N".
func save_as_snapshot(snapshot_name: String = "") -> void:
	if snapshot_name.is_empty():
		snapshot_name = "Snapshot %d" % (snapshots.size() + 1)
	snapshots.append(_make_snapshot(snapshot_name))


## 스냅샷으로 바꾼다. 정점 수가 같으면 morph_time초 동안 변하고, 다르거나 0이면 즉시 바뀐다.
## morph_time을 생략하면 morphing_duration을 쓴다.
func switch_to_snapshot(index: int, morph_time: float = -1.0) -> void:
	var snap := get_snapshot(index)
	if snap == null or snap.curve == null:
		push_warning("[CatPathFollower2D] 스냅샷 %d이(가) 없습니다." % index)
		return
	var time := morphing_duration if morph_time < 0.0 else morph_time
	_snapshot_index = index
	if time > 0.0 and point_count >= 2 and snap.curve.point_count == point_count:
		_morph_from = curve.duplicate()
		_morph_to = snap.curve.duplicate()
		_morph_loop = snap.is_loop
		_morph_time = 0.0
		_morph_duration = time
		_update_process()
		return
	_edit(func(c: Curve2D) -> void:
		_Ops.copy_points(snap.curve, c)
		is_loop = snap.is_loop)


## 현재 경로로 스냅샷을 덮어쓴다(이름 유지).
func overwrite_snapshot(index: int) -> void:
	var snap := get_snapshot(index)
	if snap == null or point_count < 2:
		push_warning("[CatPathFollower2D] 스냅샷 %d을(를) 갱신할 수 없습니다." % index)
		return
	snapshots[index] = _make_snapshot(snap.snapshot_name)


func remove_snapshot(index: int) -> void:
	if get_snapshot(index) == null:
		return
	snapshots.remove_at(index)
	_snapshot_index = mini(_snapshot_index, snapshots.size() - 1)


func get_snapshot(index: int) -> CatPathSnapshot2D:
	return snapshots[index] if index >= 0 and index < snapshots.size() else null


func _make_snapshot(snapshot_name: String) -> CatPathSnapshot2D:
	var snap := CatPathSnapshot2D.new()
	snap.snapshot_name = snapshot_name
	snap.curve = curve.duplicate() if curve != null else Curve2D.new()
	snap.is_loop = is_loop
	return snap


func _advance_morph(dt: float) -> void:
	_morph_time += dt
	var w := clampf(_morph_time / _morph_duration, 0.0, 1.0)
	var from := _morph_from
	var to := _morph_to
	var done := w >= 1.0
	_edit(func(c: Curve2D) -> void:
		_Ops.lerp_points(from, to, w, c)
		if done:
			is_loop = _morph_loop)
	# _edit은 진행 중인 모핑을 취소하므로 끝나지 않았으면 되살린다.
	if not done:
		_morph_from = from
		_morph_to = to

#endregion

#region 에디터 미리보기

var is_previewing: bool:
	get:
		return not _preview_backup.is_empty()


## 에디터에서 이동을 미리 본다. stop_preview()나 씬 저장 때 경로와 target이 원래대로 돌아간다.
func start_preview() -> void:
	stop_preview()
	_preview_backup = {
		"curve": curve.duplicate() if curve != null else Curve2D.new(),
		"is_loop": is_loop,
		"snapshot": _snapshot_index,
		"target": target,
	}
	if target is Node2D or target is Control:
		_preview_backup["position"] = target.position
		_preview_backup["rotation"] = target.rotation
	_motion.reset()
	play()
	# 리본이 스크롤을 켜도록 알린다.
	path_changed.emit()


func stop_preview() -> void:
	if not is_previewing:
		return
	var backup := _preview_backup
	_preview_backup = {}
	pause()
	_motion.reset()
	_progress = 0.0
	_edit(func(c: Curve2D) -> void:
		_Ops.copy_points(backup["curve"], c)
		is_loop = backup["is_loop"])
	_snapshot_index = backup["snapshot"]
	_update_process()
	if backup.has("position") and is_instance_valid(backup["target"]):
		backup["target"].position = backup["position"]
		backup["target"].rotation = backup["rotation"]

#endregion

#region 내부

## curve를 코드로 통째로 바꾼 뒤 멈춰 있는 리본까지 바로 갱신하려면 부른다.
func mark_dirty() -> void:
	_dirty = true
	if _batching:
		return
	queue_redraw()
	path_changed.emit()


## 정점 변경을 한 번의 path_changed로 묶고, 진행 중인 모핑은 취소한다.
func _edit(change: Callable) -> void:
	_morph_from = null
	_morph_to = null
	_watch_curve()
	_batching = true
	if curve == null:
		curve = Curve2D.new()
		_curve_owned = true
	elif not _curve_owned and not Engine.is_editor_hint():
		# 밖에서 넣은 곡선은 다른 노드도 쓸 수 있으므로 복제해서 고친다.
		curve = curve.duplicate()
		_curve_owned = true
	_watch_curve()
	change.call(curve)
	_batching = false
	mark_dirty()


func _watch_curve() -> void:
	if _watched_curve == curve:
		return
	if _watched_curve != null:
		_watched_curve.changed.disconnect(mark_dirty)
		# 밖에서 넣은 곡선은 다른 노드와 공유 중일 수 있다.
		if not _batching:
			_curve_owned = false
	_watched_curve = curve
	if curve != null:
		curve.changed.connect(mark_dirty)
	mark_dirty()


## 계산용 곡선을 최신으로 맞춘다. 경로로 쓸 수 없으면 false.
func _refresh() -> bool:
	if _watched_curve != curve:
		_watch_curve()
	if not _dirty:
		return _length > 0.0
	_dirty = false
	_length = 0.0
	if point_count < 2:
		return false
	_eval = curve
	var first := curve.get_point_position(0)
	if is_loop and first.distance_to(curve.get_point_position(point_count - 1)) > _CLOSED_EPSILON:
		_eval = curve.duplicate()
		_eval.add_point(first, curve.get_point_in(0))
	_length = _eval.get_baked_length()
	return _length > 0.0


static func _segment_point(c: Curve2D, a: int, b: int, t: float) -> Vector2:
	var p0 := c.get_point_position(a)
	var p3 := c.get_point_position(b)
	return p0.bezier_interpolate(p0 + c.get_point_out(a), p3 + c.get_point_in(b), p3, t)

#endregion
