@tool
extends RefCounted
## Curve2D와 Curve3D에 똑같이 적용하는 정점 연산. 두 클래스에 공통 부모가 없어 곡선과 벡터는 타입 없이 받는다.


static func copy_points(from: Resource, to: Resource) -> void:
	to.clear_points()
	for i: int in from.point_count:
		to.add_point(from.get_point_position(i), from.get_point_in(i), from.get_point_out(i))
		if to is Curve3D:
			to.set_point_tilt(i, from.get_point_tilt(i))
	if to is Curve3D:
		to.closed = from.closed


static func lerp_points(from: Resource, to: Resource, weight: float, out: Resource) -> void:
	for i: int in out.point_count:
		out.set_point_position(i, from.get_point_position(i).lerp(to.get_point_position(i), weight))
		out.set_point_in(i, from.get_point_in(i).lerp(to.get_point_in(i), weight))
		out.set_point_out(i, from.get_point_out(i).lerp(to.get_point_out(i), weight))
		if out is Curve3D:
			out.set_point_tilt(i, lerpf(from.get_point_tilt(i), to.get_point_tilt(i), weight))


static func expand(curve: Resource, amount: float) -> void:
	if curve.point_count == 0:
		return
	var center: Variant = _centroid(curve, _valid_indices(curve, PackedInt32Array()))
	for i: int in curve.point_count:
		var p: Variant = curve.get_point_position(i)
		curve.set_point_position(i, p + (p - center).normalized() * amount)


## xform은 Transform2D 또는 Basis. indices를 비우면 전체.
static func transform(curve: Resource, xform: Variant, indices: PackedInt32Array) -> void:
	var list := _valid_indices(curve, indices)
	if list.is_empty():
		return
	var center: Variant = _centroid(curve, list)
	for i in list:
		curve.set_point_position(i, center + xform * (curve.get_point_position(i) - center))
		curve.set_point_in(i, xform * curve.get_point_in(i))
		curve.set_point_out(i, xform * curve.get_point_out(i))


## 이웃 정점 방향에 맞춰 핸들을 놓는다. 길이는 각 구간의 1/3.
static func relax(curve: Resource, i: int, is_loop: bool) -> void:
	var count: int = curve.point_count
	if count < 2:
		return
	var p: Variant = curve.get_point_position(i)
	var prev: Variant = curve.get_point_position(posmod(i - 1, count))
	var next: Variant = curve.get_point_position((i + 1) % count)
	if not is_loop and i == 0:
		curve.set_point_out(i, (next - p) / 3.0)
		curve.set_point_in(i, (p - next) / 3.0)
	elif not is_loop and i == count - 1:
		curve.set_point_in(i, (prev - p) / 3.0)
		curve.set_point_out(i, (p - prev) / 3.0)
	else:
		var tangent: Variant = (next - prev).normalized()
		curve.set_point_out(i, tangent * p.distance_to(next) / 3.0)
		curve.set_point_in(i, -tangent * p.distance_to(prev) / 3.0)


## 평면 위 고리 모양의 정점을 [위치, 들어오는 핸들, 나가는 핸들]로 돌려준다. 각도 0은 위쪽(-y)이고 시계 방향으로 돈다.
static func ring(radii: PackedFloat32Array, angle_degrees: float, roundness: float) -> Array[PackedVector2Array]:
	var count := radii.size()
	var positions := PackedVector2Array()
	for i in count:
		positions.append(Vector2.from_angle(TAU * i / count + deg_to_rad(angle_degrees) - PI * 0.5) * radii[i])
	var points: Array[PackedVector2Array] = []
	for i in count:
		var p := positions[i]
		# 원을 3차 베지어로 근사하는 핸들 길이: R * 4/3 * tan(π / 2N)
		var round_out := p.orthogonal() * (-4.0 / 3.0 * tan(PI / (2.0 * count)))
		var sharp_in := (positions[(i - 1 + count) % count] - p) / 3.0
		var sharp_out := (positions[(i + 1) % count] - p) / 3.0
		points.append(PackedVector2Array([p, sharp_in.lerp(-round_out, roundness), sharp_out.lerp(round_out, roundness)]))
	return points


static func polygon_radii(sides: int, radius: float) -> PackedFloat32Array:
	var radii := PackedFloat32Array()
	radii.resize(maxi(3, sides))
	radii.fill(radius)
	return radii


static func star_radii(points: int, outer_radius: float, inner_radius: float) -> PackedFloat32Array:
	var radii := PackedFloat32Array()
	for i in maxi(2, points):
		radii.append(outer_radius)
		radii.append(inner_radius)
	return radii


## 곡선을 interval 이하 간격의 꺾은선으로 바꾼다. closed면 마지막 정점에서 첫 정점까지 잇는다.
static func polyline(curve: Resource, closed: bool, interval: float) -> Array:
	var count: int = curve.point_count
	var points := [curve.get_point_position(0)]
	for i in (count if closed else count - 1):
		var n := (i + 1) % count
		var p0: Variant = curve.get_point_position(i)
		var p3: Variant = curve.get_point_position(n)
		var p1: Variant = p0 + curve.get_point_out(i)
		var p2: Variant = p3 + curve.get_point_in(n)
		var chord := 0.0
		var prev: Variant = p0
		for k in range(1, 9):
			var p: Variant = p0.bezier_interpolate(p1, p2, p3, k / 8.0)
			chord += prev.distance_to(p)
			prev = p
		var steps := clampi(ceili(chord / interval), 1, 1024)
		for k in range(1, steps + 1):
			var p: Variant = p0.bezier_interpolate(p1, p2, p3, k / float(steps))
			if not p.is_equal_approx(points[-1]):
				points.append(p)
	return points


static func _valid_indices(curve: Resource, indices: PackedInt32Array) -> PackedInt32Array:
	if indices.is_empty():
		return PackedInt32Array(range(curve.point_count))
	var list := PackedInt32Array()
	for i in indices:
		if i >= 0 and i < curve.point_count:
			list.append(i)
	return list


static func _centroid(curve: Resource, indices: PackedInt32Array) -> Variant:
	var sum: Variant = curve.get_point_position(indices[0])
	for k in range(1, indices.size()):
		sum += curve.get_point_position(indices[k])
	return sum / indices.size()
