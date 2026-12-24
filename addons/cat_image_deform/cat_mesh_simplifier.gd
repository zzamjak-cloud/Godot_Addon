extends RefCounted
## 촘촘한 격자에서 없어도 움직임이 거의 같은 정점을 지운다(모서리 접기).
## 변형 오차를 원래 격자의 모든 정점에서 재므로, 핀 둘레처럼 급하게 휘는 곳은 촘촘하게 남는다.

# 너무 가늘어진 삼각형은 만들지 않는다: 넓이의 2배 / 가장 긴 변의 제곱
const _MIN_SHAPE := 0.12
const _INSIDE := -0.0005


## moves[자세][정점]은 시험 자세에서 정점이 움직인 양. 남은 삼각형(원래 정점 번호)을 돌려준다. 오차는 tolerance(px)를 넘지 않는다.
static func simplify(base: PackedVector2Array, indices: PackedInt32Array, moves: Array[PackedVector2Array], tolerance: float) -> PackedInt32Array:
	var triangles: Dictionary[int, PackedInt32Array] = {}
	# 삼각형마다 그 안에 놓인 원래 정점. 오차를 잴 자리다.
	var inside: Dictionary[int, PackedInt32Array] = {}
	var rings: Array[Dictionary] = []
	for i in base.size():
		rings.append({})
	@warning_ignore("integer_division")
	for t in indices.size() / 3:
		triangles[t] = indices.slice(t * 3, t * 3 + 3)
		inside[t] = PackedInt32Array()
		for vertex in triangles[t]:
			rings[vertex][t] = true
	var side := signf(_area(base, triangles[0]))
	# 오차가 작은 정점부터 지워야 전체가 고르게 줄어든다.
	for limit: float in [tolerance * 0.25, tolerance * 0.5, tolerance]:
		var changed := true
		while changed:
			changed = false
			for vertex in base.size():
				if not rings[vertex].is_empty() and _collapse(vertex, base, moves, triangles, inside, rings, side, limit):
					changed = true
	var result := PackedInt32Array()
	for t in triangles:
		result.append_array(triangles[t])
	return result


## 정점 하나를 오차가 가장 작은 이웃으로 합친다.
static func _collapse(vertex: int, base: PackedVector2Array, moves: Array[PackedVector2Array], triangles: Dictionary[int, PackedInt32Array], inside: Dictionary[int, PackedInt32Array], rings: Array[Dictionary], side: float, limit: float) -> bool:
	var ring: Array = rings[vertex].keys()
	var shared := {}
	for t: int in ring:
		for other in triangles[t]:
			if other != vertex:
				shared[other] = shared.get(other, 0) + 1
	var border: Array = []
	for other: int in shared:
		if shared[other] == 1:
			border.append(other)
	var targets: Array = shared.keys()
	if not border.is_empty():
		# 윤곽의 정점은 곧은 변 위에 있을 때만 지워서 메시가 덮는 영역을 그대로 둔다.
		if border.size() != 2 or absf((base[border[0]] - base[vertex]).cross(base[border[1]] - base[vertex])) > 0.01:
			return false
		targets = border
	var held := PackedInt32Array([vertex])
	for t: int in ring:
		held.append_array(inside[t])
	var best := limit
	var best_triangles: Array[PackedInt32Array] = []
	var best_inside: Array[PackedInt32Array] = []
	for target: int in targets:
		var made: Array[PackedInt32Array] = []
		for t: int in ring:
			var triangle := triangles[t].duplicate()
			if target in triangle:
				continue
			triangle[triangle.find(vertex)] = target
			if _area(base, triangle) * side < _longest_squared(base, triangle) * _MIN_SHAPE:
				made.clear()
				break
			made.append(triangle)
		if made.is_empty():
			continue
		var placed: Array[PackedInt32Array] = []
		for triangle in made:
			placed.append(PackedInt32Array())
		var error := 0.0
		for point in held:
			var found := false
			for m in made.size():
				var a := made[m][0]
				var b := made[m][1]
				var c := made[m][2]
				var share := _barycentric(base[point], base[a], base[b], base[c])
				if share.x < _INSIDE or share.y < _INSIDE or share.z < _INSIDE:
					continue
				found = true
				placed[m].append(point)
				for move in moves:
					error = maxf(error, (move[a] * share.x + move[b] * share.y + move[c] * share.z).distance_to(move[point]))
				break
			if not found:
				error = INF
			if error >= best:
				break
		if error < best:
			best = error
			best_triangles = made
			best_inside = placed
	if best_triangles.is_empty():
		return false
	for t: int in ring:
		for other in triangles[t]:
			rings[other].erase(t)
		triangles.erase(t)
		inside.erase(t)
	for m in best_triangles.size():
		var t: int = ring[m]
		triangles[t] = best_triangles[m]
		inside[t] = best_inside[m]
		for other in best_triangles[m]:
			rings[other][t] = true
	return true


static func _area(base: PackedVector2Array, triangle: PackedInt32Array) -> float:
	var from := base[triangle[0]]
	return (base[triangle[1]] - from).cross(base[triangle[2]] - from)


static func _longest_squared(base: PackedVector2Array, triangle: PackedInt32Array) -> float:
	var a := base[triangle[0]]
	var b := base[triangle[1]]
	var c := base[triangle[2]]
	return maxf(a.distance_squared_to(b), maxf(b.distance_squared_to(c), c.distance_squared_to(a)))


static func _barycentric(at: Vector2, a: Vector2, b: Vector2, c: Vector2) -> Vector3:
	var area := (b - a).cross(c - a)
	var x := (b - at).cross(c - at) / area
	var y := (c - at).cross(a - at) / area
	return Vector3(x, y, 1.0 - x - y)
