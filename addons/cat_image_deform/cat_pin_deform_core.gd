class_name CatPinDeformCore
extends RefCounted
## CatSpriteDeformMesh·CatImageDeformMesh 공용 계산: 격자, 핀 가중치, 모션·스프링, 변형, 그리기.
## 가중치는 핀 구성이나 그릴 영역이 바뀔 때만 계산하고, 핀이 움직일 때는 메시의 정점 버퍼만 제자리에서 갱신한다.

enum Mode {
	SMOOTH,  ## 반경 안의 정점을 거리에 따라 끌어당긴다. 가볍고 출렁이는 느낌에 맞다.
	RIGID,  ## 모양을 최대한 유지하며 그림 전체가 핀을 따라간다(강체 MLS). 크게 당길 때 덜 찌그러진다.
}

const AlphaMask := preload("cat_alpha_mask.gd")
const Simplifier := preload("cat_mesh_simplifier.gd")
# 메시를 줄일 때 허용하는 움직임 오차(그림의 긴 변 기준)
const _SIMPLIFY_TOLERANCE := 0.005
const _BIND_CACHE_LIMIT := 64
const _MESH_FLAGS := Mesh.ARRAY_FLAG_USE_2D_VERTICES | Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE

# 같은 그림·같은 핀 구성은 가중치를 한 번만 계산해 함께 쓴다.
static var _bind_cache: Dictionary = {}


class Binding:
	# 격자가 덮는 영역(노드 로컬 좌표)
	var rect := Rect2()
	var base := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	# 핀마다 영향을 받는 정점 번호와 가중치
	var pin_vertices: Array[PackedInt32Array] = []
	var pin_weights: Array[PackedFloat32Array] = []
	# 강체 MLS에서 미리 곱해 둔 계수. 정점 = 정규화(Σ 핀.x*turn_x + 핀.y*turn_y) * arm + Σ 핀*blend
	var blend: Array[PackedFloat32Array] = []
	var turn_x: Array[PackedVector2Array] = []
	var turn_y: Array[PackedVector2Array] = []
	var arm := PackedFloat32Array()
	# 메시 선을 그릴 정점 번호 쌍(에디터·데모용)
	var edges := PackedInt32Array()


	func get_edges() -> PackedInt32Array:
		if edges.is_empty():
			var seen := {}
			for t in range(0, indices.size(), 3):
				for k in 3:
					var a := indices[t + k]
					var b := indices[t + (k + 1) % 3]
					var key := Vector2i(mini(a, b), maxi(a, b))
					if not seen.has(key):
						seen[key] = true
						edges.append(a)
						edges.append(b)
		return edges


var pins: Array[CatDeformPin] = []
## 변형된 정점(노드 로컬 좌표). 마지막으로 그린 상태.
var points := PackedVector2Array()
var binding: Binding
## 가중치를 요청한 횟수. 핀 이동만으로 늘지 않아야 한다(테스트용).
var bind_count: int = 0
## 에디터에서 핀을 끄는 동안에는 매 프레임 메시를 줄이지 않는다.
var hold_simplify: bool = false

var _host: CanvasItem
var _dirty: bool = true
var _queued: bool = false
var _drawn: bool = false
var _mesh: ArrayMesh
var _mesh_binding: Binding
var _bind_key: Array = []
var _mode: Mode = Mode.SMOOTH
var _elapsed: float = 0.0
# 모션과 스프링을 더한 핀의 최종 위치와 회전·크기
var _pose_positions := PackedVector2Array()
var _pose_bases: Array[Transform2D] = []
var _directions := PackedVector2Array()


func _init(host: CanvasItem) -> void:
	_host = host
	_host.child_order_changed.connect(_on_children_changed)


func _on_children_changed() -> void:
	mark_dirty()
	_host.update_motion_state()


func mark_dirty() -> void:
	_dirty = true
	_host.queue_redraw()


## 이번 프레임 끝에 한 번만 변형한다. 한 프레임에 여러 번 불러도 된다.
func queue_deform(delta: float = 0.0) -> void:
	_elapsed += delta
	if not _queued:
		_queued = true
		_flush.call_deferred()


func _flush() -> void:
	_queued = false
	# 다시 그릴 예정이거나 보이지 않으면 _draw()가 변형까지 맡는다.
	if _drawn and not _dirty and is_instance_valid(_host) and _host.is_visible_in_tree():
		if _update_pose():
			_deform()


func collect_pins() -> Array[CatDeformPin]:
	var found: Array[CatDeformPin] = []
	for child in _host.get_children():
		if child is CatDeformPin:
			found.append(child)
	return found


func needs_process() -> bool:
	for pin in collect_pins():
		if pin.motion_preset != null or pin.spring_enabled:
			return true
	return false


func reset_springs() -> void:
	for pin in collect_pins():
		pin._spring_ready = false


## 핀 노드를 만든다. 트리에 붙이지는 않는다. radius가 0 이하면 짧은 변의 1/3.
func create_pin(rect: Rect2, at: Vector2, radius: float) -> CatDeformPin:
	var pin := CatDeformPin.new()
	var n := collect_pins().size()
	while _host.has_node("Pin_%d" % n):
		n += 1
	pin.name = "Pin_%d" % n
	pin.position = at
	pin.rest_position = at
	pin.radius = radius if radius > 0.0 else minf(rect.size.x, rect.size.y) / 3.0
	return pin


## 핀이 있으면 노드의 기본 그리기를 지우고 변형된 메시를 그린 뒤 true. _draw()에서만 호출한다.
## dest는 이미지가 놓일 영역, source는 텍스처 안의 영역(px).
func draw(texture: Texture2D, dest: Rect2, source: Rect2, flip_h: bool, flip_v: bool) -> bool:
	if _dirty:
		pins = collect_pins()
	_drawn = false
	if pins.is_empty() or not dest.has_area() or not source.has_area():
		return false
	# AtlasTexture의 여백은 아틀라스에 없는 투명 영역이므로 격자를 실제 그림 영역으로 줄인다.
	var full := source
	while texture is AtlasTexture and texture.atlas != null:
		var region: Rect2 = texture.region
		if region.size.x == 0.0:
			region.size.x = texture.atlas.get_width()
		if region.size.y == 0.0:
			region.size.y = texture.atlas.get_height()
		var shift: Vector2 = region.position - texture.margin.position
		full.position += shift
		source.position += shift
		source = source.intersection(region)
		texture = texture.atlas
	if not source.has_area():
		return false
	var mask: AlphaMask = AlphaMask.get_mask(texture) if _host.fit_to_alpha else null
	_mode = _host.deform_mode
	var simplify: bool = _host.simplify_mesh and not hold_simplify
	var key := [simplify, texture.get_rid(), dest, full, source, flip_h, flip_v, _host.subdivision_x, _host.subdivision_y, _host.falloff_power, _mode, mask.get_instance_id() if mask != null else 0]
	for pin in pins:
		key.append(pin.rest_position)
		key.append(pin.radius)
	if _dirty or key != _bind_key:
		_bind_key = key
		_dirty = false
		bind_count += 1
		if not _bind_cache.has(key):
			if _bind_cache.size() >= _BIND_CACHE_LIMIT:
				_bind_cache.clear()
			_bind_cache[key] = _bind(dest, full, source, texture.get_size(), flip_h, flip_v, mask)
			if simplify:
				_simplify(_bind_cache[key])
		binding = _bind_cache[key]
	if _mesh_binding != binding:
		_create_mesh()
	var item := _host.get_canvas_item()
	RenderingServer.canvas_item_clear(item)
	RenderingServer.canvas_item_add_mesh(item, _mesh.get_rid(), Transform2D(), Color.WHITE, texture.get_rid())
	_drawn = true
	_update_pose()
	_deform()
	return true


func _create_mesh() -> void:
	_mesh_binding = binding
	_mesh = ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = binding.base
	arrays[Mesh.ARRAY_TEX_UV] = binding.uvs
	arrays[Mesh.ARRAY_INDEX] = binding.indices
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, _MESH_FLAGS)


## dest에는 full 영역이 놓이고, 그중 그림이 있는 source만 격자로 덮는다.
func _bind(dest: Rect2, full: Rect2, source: Rect2, texture_size: Vector2, flip_h: bool, flip_v: bool, mask: AlphaMask) -> Binding:
	var sub_x: int = _host.subdivision_x
	var sub_y: int = _host.subdivision_y
	if mask != null:
		var used_area := mask.get_used(source)
		if used_area.has_area():
			source = used_area
		else:
			mask = null
	var part := Rect2((source.position - full.position) / full.size, source.size / full.size)
	if flip_h:
		part.position.x = 1.0 - part.end.x
	if flip_v:
		part.position.y = 1.0 - part.end.y
	dest = Rect2(dest.position + part.position * dest.size, part.size * dest.size)
	var result := Binding.new()
	result.rect = dest
	var grid := build_grid(dest, sub_x, sub_y)
	var grid_uvs := build_grid(Rect2(source.position / texture_size, source.size / texture_size), sub_x, sub_y)
	var triangles := build_triangles(sub_x, sub_y)
	var detours: Array[PackedFloat32Array] = []
	if mask != null:
		var starts := PackedVector2Array()
		for pin in pins:
			var at := (pin.rest_position - dest.position) / dest.size
			if flip_h:
				at.x = 1.0 - at.x
			if flip_v:
				at.y = 1.0 - at.y
			starts.append(at.clamp(Vector2.ZERO, Vector2.ONE) * Vector2(sub_x, sub_y))
		var cells := mask.get_solid_cells(source, sub_x, sub_y)
		detours = AlphaMask.get_detours(cells, source.size / Vector2(sub_x, sub_y), sub_x, sub_y, starts)
		var kept := PackedInt32Array()
		for cell in cells.size():
			if cells[cell] == 1:
				kept.append_array(triangles.slice(cell * 6, cell * 6 + 6))
		triangles = kept
	# 쓰이는 정점만 남긴다.
	var remap := PackedInt32Array()
	remap.resize(grid.size())
	for vertex in triangles:
		remap[vertex] = 1
	var used := PackedInt32Array()
	for vertex in grid.size():
		if remap[vertex] == 1:
			remap[vertex] = used.size()
			used.append(vertex)
	for t in triangles.size():
		triangles[t] = remap[triangles[t]]
	result.indices = triangles
	# distances[핀][정점]: 그림을 따라 잰 거리
	var distances: Array[PackedFloat32Array] = []
	for p in pins.size():
		distances.append(PackedFloat32Array())
		distances[p].resize(used.size())
	for i in used.size():
		var vertex := used[i]
		var uv := grid_uvs[vertex]
		# 그림과 이웃 정보는 텍스처 기준이므로 뒤집을 때는 놓일 자리만 바꾼다.
		var at := grid[vertex]
		if flip_h:
			at.x = dest.position.x + dest.end.x - at.x
		if flip_v:
			at.y = dest.position.y + dest.end.y - at.y
		result.base.append(at)
		result.uvs.append(uv)
		for p in pins.size():
			var distance := at.distance_to(pins[p].rest_position)
			distances[p][i] = distance * detours[p][vertex] if mask != null else distance
	var weights := compute_weights(distances, pins, _host.falloff_power)
	for p in pins.size():
		var pin_vertices := PackedInt32Array()
		var pin_weights := PackedFloat32Array()
		for i in used.size():
			if weights[p][i] > 0.0:
				pin_vertices.append(i)
				pin_weights.append(weights[p][i])
		result.pin_vertices.append(pin_vertices)
		result.pin_weights.append(pin_weights)
	if _mode == Mode.RIGID:
		_bind_rigid(result, distances, _host.falloff_power)
	return result


## 강체 MLS(Schaefer 2006)에서 핀의 현재 위치와 무관한 부분을 미리 계산한다.
## Σ w·p̂ = 0 이라서 회전 항을 현재 핀 위치에 대한 선형식으로 펼칠 수 있다.
func _bind_rigid(result: Binding, distances: Array[PackedFloat32Array], falloff: float) -> void:
	var count := result.base.size()
	result.arm.resize(count)
	for p in pins.size():
		result.blend.append(PackedFloat32Array())
		result.blend[p].resize(count)
		result.turn_x.append(PackedVector2Array())
		result.turn_x[p].resize(count)
		result.turn_y.append(PackedVector2Array())
		result.turn_y[p].resize(count)
	for i in count:
		var sum := 0.0
		var center := Vector2.ZERO
		for p in pins.size():
			var w := pow(maxf(distances[p][i], 0.5), -falloff)
			result.blend[p][i] = w
			sum += w
			center += pins[p].rest_position * w
		center /= sum
		var arm := result.base[i] - center
		result.arm[i] = arm.length()
		for p in pins.size():
			var w := result.blend[p][i] / sum
			result.blend[p][i] = w
			var from := (pins[p].rest_position - center) * w
			# 복소수로 conj(from) * arm. 여기에 현재 핀 위치를 곱하면 회전된 방향이 된다.
			var turn := Vector2(from.dot(arm), from.cross(arm))
			result.turn_x[p][i] = turn
			result.turn_y[p][i] = Vector2(-turn.y, turn.x)


## 핀을 하나씩 옮기고 돌려 본 움직임이 거의 같게 유지되는 만큼 정점을 줄인다.
func _simplify(result: Binding) -> void:
	binding = result
	_pose_positions.resize(pins.size())
	_pose_bases.resize(pins.size())
	var moves: Array[PackedVector2Array] = []
	for p in pins.size():
		for test in 3:
			for q in pins.size():
				_pose_positions[q] = pins[q].rest_position
				_pose_bases[q] = Transform2D.IDENTITY
			if test == 2:
				_pose_bases[p] = Transform2D(deg_to_rad(20.0), Vector2.ZERO)
			else:
				_pose_positions[p][test] += pins[p].radius * 0.4
			_move_points()
			var move := points.duplicate()
			for i in move.size():
				move[i] -= result.base[i]
			moves.append(move)
	var triangles := Simplifier.simplify(result.base, result.indices, moves, maxf(result.rect.size.x, result.rect.size.y) * _SIMPLIFY_TOLERANCE)
	var remap := PackedInt32Array()
	remap.resize(result.base.size())
	remap.fill(-1)
	for vertex in triangles:
		remap[vertex] = 0
	var used := PackedInt32Array()
	for vertex in remap.size():
		if remap[vertex] == 0:
			remap[vertex] = used.size()
			used.append(vertex)
	for t in triangles.size():
		triangles[t] = remap[triangles[t]]
	result.indices = triangles
	result.base = _pick_points(result.base, used)
	result.uvs = _pick_points(result.uvs, used)
	for p in pins.size():
		var pin_vertices := PackedInt32Array()
		var pin_weights := PackedFloat32Array()
		for k in result.pin_vertices[p].size():
			var vertex := remap[result.pin_vertices[p][k]]
			if vertex >= 0:
				pin_vertices.append(vertex)
				pin_weights.append(result.pin_weights[p][k])
		result.pin_vertices[p] = pin_vertices
		result.pin_weights[p] = pin_weights
	if _mode == Mode.RIGID:
		result.arm = _pick_floats(result.arm, used)
		for p in pins.size():
			result.blend[p] = _pick_floats(result.blend[p], used)
			result.turn_x[p] = _pick_points(result.turn_x[p], used)
			result.turn_y[p] = _pick_points(result.turn_y[p], used)


static func _pick_points(from: PackedVector2Array, used: PackedInt32Array) -> PackedVector2Array:
	var picked := PackedVector2Array()
	for i in used:
		picked.append(from[i])
	return picked


static func _pick_floats(from: PackedFloat32Array, used: PackedInt32Array) -> PackedFloat32Array:
	var picked := PackedFloat32Array()
	for i in used:
		picked.append(from[i])
	return picked


## 핀마다 최종 위치와 회전·크기를 구한다. 이전과 달라진 핀이 있으면 true.
func _update_pose() -> bool:
	var delta := _elapsed
	_elapsed = 0.0
	if _pose_positions.size() != pins.size():
		_pose_positions.resize(pins.size())
		_pose_bases.resize(pins.size())
	var running: bool = _host.is_motion_running()
	var time: float = _host.motion_time
	var to_world := Transform2D()
	var world_ready := false
	var changed := false
	for p in pins.size():
		var pin := pins[p]
		var at := pin.position
		var basis := pin.transform
		basis.origin = Vector2.ZERO
		if running:
			var preset := pin.motion_preset
			if preset != null:
				var wave := sin((time / preset.period - pin.motion_delay) * TAU) * pin.motion_strength
				var side := -1.0 if pin.motion_mirror else 1.0
				at += preset.offset * Vector2(side, 1.0) * (wave * pin.radius)
				if preset.rotation != 0.0 or preset.scale != Vector2.ZERO:
					basis = Transform2D(deg_to_rad(preset.rotation) * wave * side, Vector2.ONE + preset.scale * wave, 0.0, Vector2.ZERO) * basis
			if pin.spring_enabled:
				if not world_ready:
					world_ready = true
					to_world = _host.get_global_transform()
				at = _step_spring(pin, at, to_world, delta)
		if at != _pose_positions[p] or basis != _pose_bases[p]:
			changed = true
			_pose_positions[p] = at
			_pose_bases[p] = basis
	return changed


func _step_spring(pin: CatDeformPin, target: Vector2, to_world: Transform2D, delta: float) -> Vector2:
	# 크기가 0인 동안(등장 연출의 시작)은 월드 좌표를 되돌릴 수 없다.
	if is_zero_approx(to_world.determinant()):
		pin._spring_ready = false
		return target
	var goal := to_world * target
	if not pin._spring_ready:
		pin._spring_ready = true
		pin._spring_position = goal
		pin._spring_velocity = Vector2.ZERO
		return target
	var omega := TAU * pin.spring_frequency
	# 프레임이 길어도 발산하지 않게 나눠 계산한다.
	var steps := clampi(ceili(delta * omega / 0.4), 1, 16)
	var dt := minf(delta, 0.1) / steps
	for i in steps:
		pin._spring_velocity += ((goal - pin._spring_position) * omega * omega - pin._spring_velocity * 2.0 * pin.spring_damping * omega) * dt
		pin._spring_position += pin._spring_velocity * dt
	# 거의 멈췄으면 딱 맞춰서 더 계산하지 않게 한다.
	if pin._spring_position.distance_squared_to(goal) < 0.0004 and pin._spring_velocity.length_squared() < 0.01:
		pin._spring_position = goal
		pin._spring_velocity = Vector2.ZERO
		return target
	var at := to_world.affine_inverse() * pin._spring_position
	# 순간 이동해도 그림이 뒤집히지 않도록 반경의 80%까지만 벌어진다.
	var limit := pin.radius * 0.8
	if at.distance_to(target) > limit:
		at = target + (at - target).limit_length(limit)
		pin._spring_position = to_world * at
	return at


func _deform() -> void:
	var reach := _move_points()
	_mesh.surface_update_vertex_region(0, 0, points.to_byte_array())
	_host.apply_bounds(binding.rect.grow(reach + 1.0))


## 현재 자세로 points를 계산하고, 정점이 움직일 수 있는 최대 거리를 돌려준다.
func _move_points() -> float:
	var reach := 0.0
	if _mode == Mode.RIGID:
		reach = _deform_rigid()
	else:
		points = binding.base.duplicate()
	for p in pins.size():
		var pin_vertices := binding.pin_vertices[p]
		var pin_weights := binding.pin_weights[p]
		var rest := pins[p].rest_position
		var at := _pose_positions[p]
		var basis := _pose_bases[p]
		var turned := not basis.is_equal_approx(Transform2D.IDENTITY)
		if _mode == Mode.RIGID:
			if turned:
				for k in pin_vertices.size():
					var arm := points[pin_vertices[k]] - at
					points[pin_vertices[k]] += (basis * arm - arm) * pin_weights[k]
		elif turned:
			for k in pin_vertices.size():
				var vertex := binding.base[pin_vertices[k]]
				points[pin_vertices[k]] += (at + basis * (vertex - rest) - vertex) * pin_weights[k]
		else:
			var move := at - rest
			if move == Vector2.ZERO:
				continue
			for k in pin_vertices.size():
				points[pin_vertices[k]] += move * pin_weights[k]
		if turned:
			reach += pins[p].radius * maxf(basis.x.length(), basis.y.length()) + pins[p].radius
		reach += at.distance_to(rest)
	return reach


func _deform_rigid() -> float:
	var count := binding.base.size()
	_directions.resize(count)
	_directions.fill(Vector2.ZERO)
	points.resize(count)
	points.fill(Vector2.ZERO)
	for p in pins.size():
		var at := _pose_positions[p]
		var blend := binding.blend[p]
		var turn_x := binding.turn_x[p]
		var turn_y := binding.turn_y[p]
		for i in count:
			points[i] += at * blend[i]
			_directions[i] += turn_x[i] * at.x + turn_y[i] * at.y
	var reach := 0.0
	for i in count:
		var direction := _directions[i]
		# 핀이 하나면 회전을 정할 수 없으므로 그대로 옮긴다.
		if direction.length_squared() > 0.000001:
			points[i] += direction.normalized() * binding.arm[i]
		else:
			points[i] += binding.base[i] - _rest_center(i)
		reach = maxf(reach, points[i].distance_squared_to(binding.base[i]))
	return sqrt(reach)


func _rest_center(vertex: int) -> Vector2:
	var center := Vector2.ZERO
	for p in pins.size():
		center += pins[p].rest_position * binding.blend[p][vertex]
	return center


## (sub_x + 1) × (sub_y + 1)개의 격자점. 왼쪽 위부터 가로 방향으로 채운다.
static func build_grid(rect: Rect2, sub_x: int, sub_y: int) -> PackedVector2Array:
	var grid := PackedVector2Array()
	grid.resize((sub_x + 1) * (sub_y + 1))
	var i := 0
	for y in sub_y + 1:
		for x in sub_x + 1:
			grid[i] = rect.position + rect.size * Vector2(x / float(sub_x), y / float(sub_y))
			i += 1
	return grid


static func build_triangles(sub_x: int, sub_y: int) -> PackedInt32Array:
	var triangles := PackedInt32Array()
	triangles.resize(sub_x * sub_y * 6)
	var cols := sub_x + 1
	var t := 0
	for y in sub_y:
		for x in sub_x:
			var i := y * cols + x
			for corner: int in [i, i + cols, i + 1, i + 1, i + cols, i + cols + 1]:
				triangles[t] = corner
				t += 1
	return triangles


## [핀][정점] 가중치. w = (1 - 거리/반경)^falloff.
## 합이 1을 넘을 때만 정규화한다. 1 미만을 그대로 두어야 반경 경계에서 변형이 0으로 줄어든다.
static func compute_weights(distances: Array[PackedFloat32Array], pin_list: Array[CatDeformPin], falloff: float) -> Array[PackedFloat32Array]:
	var weights: Array[PackedFloat32Array] = []
	for p in pin_list.size():
		weights.append(PackedFloat32Array())
		weights[p].resize(distances[p].size())
	for i in distances[0].size():
		var sum := 0.0
		for p in pin_list.size():
			var ratio := distances[p][i] / pin_list[p].radius
			if ratio < 1.0:
				weights[p][i] = pow(1.0 - ratio, falloff)
				sum += weights[p][i]
		if sum > 1.0:
			for p in pin_list.size():
				weights[p][i] /= sum
	return weights
