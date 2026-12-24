extends RefCounted
## 텍스처의 불투명 영역 정보. 격자를 그림에 맞추고, 핀에서 그림을 따라 잰 거리를 구하는 데 쓴다.
## 텍스처를 읽는 비용이 크므로 텍스처마다 한 번만 읽어 공유한다(스프라이트 시트의 모든 프레임이 함께 쓴다).

const _ALPHA_THRESHOLD := 0.03
# 빈 칸을 가로지르는 길이에 붙이는 배율. 꼬리와 몸처럼 떨어진 부위가 서로 끌려가지 않게 한다.
const _GAP_COST := 7.0
const _CACHE_LIMIT := 64
const _NEIGHBORS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]

static var _cache: Dictionary = {}
## 텍스처에서 이미지를 읽은 횟수(테스트용).
static var read_count: int = 0

# 불투명 = 255, 투명 = 0
var _solid: Image


## 읽을 수 없는 텍스처면 null.
static func get_mask(texture: Texture2D) -> RefCounted:
	# 실행 중에 내용이 바뀌는 텍스처(ViewportTexture 등)는 윤곽을 고정할 수 없다.
	if not (texture is CompressedTexture2D or texture is ImageTexture or texture is PortableCompressedTexture2D):
		return null
	var key := texture.get_rid()
	if not _cache.has(key):
		if _cache.size() >= _CACHE_LIMIT:
			_cache.clear()
		_cache[key] = _create(texture)
		if not texture.changed.is_connected(_forget):
			texture.changed.connect(_forget)
	return _cache[key]


static func _forget() -> void:
	_cache.clear()


static func _create(texture: Texture2D) -> RefCounted:
	read_count += 1
	var image := texture.get_image()
	if image == null or image.is_empty():
		return null
	if image.is_compressed() and image.decompress() != OK:
		return null
	image.clear_mipmaps()
	var bitmap := BitMap.new()
	bitmap.create_from_image_alpha(image, _ALPHA_THRESHOLD)
	var mask: RefCounted = new()
	mask._solid = bitmap.convert_to_image()
	return mask


## source 안에서 불투명한 부분을 둘러싸는 영역(텍스처 px). 전부 투명하면 빈 영역.
func get_used(source: Rect2) -> Rect2:
	var from := Vector2i(source.position.floor())
	var area := Rect2i(from, Vector2i(source.end.ceil()) - from).intersection(Rect2i(Vector2i.ZERO, _solid.get_size()))
	if not area.has_area() or not _has_solid(area):
		return Rect2()
	var left := area.position.x
	while not _has_solid(Rect2i(left, area.position.y, 1, area.size.y)):
		left += 1
	var right := area.end.x
	while not _has_solid(Rect2i(right - 1, area.position.y, 1, area.size.y)):
		right -= 1
	var top := area.position.y
	while not _has_solid(Rect2i(area.position.x, top, area.size.x, 1)):
		top += 1
	var bottom := area.end.y
	while not _has_solid(Rect2i(area.position.x, bottom - 1, area.size.x, 1)):
		bottom -= 1
	# 가장자리가 필터링으로 번지는 만큼 1px 여유를 둔다.
	return Rect2(left, top, right - left, bottom - top).grow(1.0).intersection(source)


func _has_solid(area: Rect2i) -> bool:
	return _solid.get_region(area).get_data().find(255) >= 0


## 격자의 칸마다 그림이 있으면 1. area는 격자가 덮는 텍스처 영역.
func get_solid_cells(area: Rect2, sub_x: int, sub_y: int) -> PackedByteArray:
	var cells := PackedByteArray()
	cells.resize(sub_x * sub_y)
	var bounds := Rect2i(Vector2i.ZERO, _solid.get_size())
	var cell_size := area.size / Vector2(sub_x, sub_y)
	for y in sub_y:
		for x in sub_x:
			var cell := Rect2(area.position + cell_size * Vector2(x, y), cell_size).grow(1.0)
			var from := Vector2i(cell.position.floor())
			var part := Rect2i(from, Vector2i(cell.end.ceil()) - from).intersection(bounds)
			cells[y * sub_x + x] = 1 if part.has_area() and _has_solid(part) else 0
	return cells


## 격자 정점마다, 그림이 있는 칸(cells)을 따라 간 거리가 직선 거리보다 얼마나 더 먼지(1 = 막힘 없음). starts는 핀의 격자 좌표(칸 단위).
static func get_detours(cells: PackedByteArray, cell_size: Vector2, sub_x: int, sub_y: int, starts: PackedVector2Array) -> Array[PackedFloat32Array]:
	var cols := sub_x + 1
	var count := cols * (sub_y + 1)
	var steps := PackedFloat32Array([cell_size.x, cell_size.y, cell_size.length(), cell_size.length()])
	# 정점마다 네 방향(오른쪽, 아래, 오른쪽 아래, 왼쪽 아래)으로 가는 비용
	var costs := PackedFloat32Array()
	costs.resize(count * 4)
	for i in count:
		@warning_ignore("integer_division")
		var at := Vector2i(i % cols, i / cols)
		for k in 4:
			var to := at + _NEIGHBORS[k]
			if to.x < 0 or to.x > sub_x or to.y > sub_y:
				costs[i * 4 + k] = INF
			else:
				# 이 변이 닿는 칸 중 하나라도 그림이 있으면 메시 안이다. 픽셀로 판단하면 윤곽에서 값이 끊겨 그림이 찢어진다.
				var solid := _is_solid(cells, sub_x, sub_y, at.x + mini(_NEIGHBORS[k].x, 0), at.y)
				if k == 0:
					solid = solid or _is_solid(cells, sub_x, sub_y, at.x, at.y - 1)
				elif k == 1:
					solid = solid or _is_solid(cells, sub_x, sub_y, at.x - 1, at.y)
				costs[i * 4 + k] = steps[k] * (1.0 if solid else _GAP_COST)
	var links := PackedInt32Array([1, cols, cols + 1, cols - 1])
	var result: Array[PackedFloat32Array] = []
	for start in starts:
		var distance := PackedFloat32Array()
		distance.resize(count)
		distance.fill(INF)
		var corner := Vector2i(start.floor()).clamp(Vector2i.ZERO, Vector2i(sub_x - 1, sub_y - 1))
		for k: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i.ONE]:
			var to := corner + k
			distance[to.y * cols + to.x] = _grid_length(Vector2(to) - start, cell_size)
		# 앞뒤로 번갈아 훑으며 더 짧은 길이 없을 때까지 줄인다.
		var changed := true
		while changed:
			changed = false
			for i in count:
				var here := distance[i]
				for k in 4:
					var cost := costs[i * 4 + k]
					if cost != INF and here + cost < distance[i + links[k]] - 0.001:
						distance[i + links[k]] = here + cost
						changed = true
			for i in range(count - 1, -1, -1):
				for k in 4:
					var cost := costs[i * 4 + k]
					if cost != INF and distance[i + links[k]] + cost < distance[i] - 0.001:
						distance[i] = distance[i + links[k]] + cost
						changed = true
		var detour := PackedFloat32Array()
		detour.resize(count)
		for i in count:
			@warning_ignore("integer_division")
			var direct := _grid_length(Vector2(i % cols, i / cols) - start, cell_size)
			# 격자를 따라 재면 막힘이 없어도 조금 길어지므로 그만큼은 무시한다.
			detour[i] = 1.0 + maxf(distance[i] / maxf(direct, 0.001) - 1.15, 0.0)
		result.append(detour)
	return result


static func _is_solid(cells: PackedByteArray, sub_x: int, sub_y: int, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < sub_x and y < sub_y and cells[y * sub_x + x] == 1


static func _grid_length(cells: Vector2, cell_size: Vector2) -> float:
	var a := cells.abs()
	var diagonal := minf(a.x, a.y)
	return diagonal * cell_size.length() + (a.x - diagonal) * cell_size.x + (a.y - diagonal) * cell_size.y
