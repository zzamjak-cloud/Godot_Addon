@tool
@icon("icons/cat_path_ribbon_2d.svg")
class_name CatPathRibbon2D
extends Node2D
## 부모 CatPathFollower2D의 경로를 따라 텍스처를 타일로 이어 붙인 띠를 그린다.
## 닫힌 경로에서는 컨베이어 벨트처럼 흐른다. 색은 modulate·self_modulate로 바꾼다.

const _MATERIAL: ShaderMaterial = preload("shaders/cat_path_ribbon_2d.tres")
## 뾰족한 모서리에서 띠가 바깥으로 길게 튀어나오지 않게 하는 한계(폭 대비).
const _MITER_LIMIT := 2.0

@export_group("모양")
@export var texture: Texture2D:
	set(v):
		if texture == v:
			return
		if texture != null:
			texture.changed.disconnect(queue_redraw)
		texture = v
		if texture != null:
			texture.changed.connect(queue_redraw)
		update_configuration_warnings()
		queue_redraw()
## 띠 두께(px). 0이면 텍스처 높이.
@export_range(0.0, 500.0, 0.5, "or_greater", "suffix:px") var width: float = 0.0:
	set(v):
		width = v
		queue_redraw()
## 타일 한 장의 길이(px). 0이면 두께에 맞춰 텍스처 비율을 유지한다. 닫힌 경로에서는 이음매가 맞게 조금 조정된다.
@export_range(0.0, 500.0, 0.5, "or_greater", "suffix:px") var tile_length: float = 0.0:
	set(v):
		tile_length = v
		queue_redraw()
## 진행 방향으로 텍스처를 뒤집는다(흐르는 방향은 그대로).
@export var flip_x: bool = false:
	set(v):
		flip_x = v
		queue_redraw()
## 두께 방향으로 텍스처를 뒤집는다.
@export var flip_y: bool = false:
	set(v):
		flip_y = v
		queue_redraw()
## 곡선을 나누는 간격(px). 작을수록 매끄럽고 정점이 늘어난다.
@export_range(2.0, 100.0, 0.5, "or_greater", "suffix:px") var sample_interval: float = 10.0:
	set(v):
		sample_interval = v
		queue_redraw()

@export_group("스크롤")
## 닫힌 경로에서 부모의 duration에 한 바퀴씩 진행 방향으로 흐른다.
@export var enable_scroll: bool = true:
	set(v):
		enable_scroll = v
		_update_process()
@export var invert_scroll: bool = false

## 마지막으로 그린 띠의 실제 타일 길이(px).
var effective_tile_length: float:
	get:
		return _effective_tile

var _follower: CatPathFollower2D
var _effective_tile: float = 0.0
var _tile_count: float = 0.0
var _scroll: float = 0.0


func _init() -> void:
	material = _MATERIAL
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _enter_tree() -> void:
	_follower = get_parent() as CatPathFollower2D
	if _follower != null:
		_follower.path_changed.connect(_on_path_changed)
	update_configuration_warnings()
	_update_process()
	queue_redraw()


func _ready() -> void:
	_update_process()


func _exit_tree() -> void:
	if _follower != null:
		_follower.path_changed.disconnect(_on_path_changed)
		_follower = null


func _process(delta: float) -> void:
	advance(delta)


## dt초만큼 띠를 흘린다. 닫힌 경로에서만 움직인다.
func advance(dt: float) -> void:
	if _follower == null or not _follower.is_loop or _follower.duration <= 0.0:
		return
	_scroll = fposmod(_scroll + dt / _follower.duration * _tile_count * (-1.0 if invert_scroll else 1.0), 1.0)
	RenderingServer.canvas_item_set_instance_shader_parameter(get_canvas_item(), &"ribbon_scroll", _scroll)


func _draw() -> void:
	_tile_count = 0.0
	_effective_tile = 0.0
	if _follower == null or texture == null:
		return
	var points := _follower.sample_polyline(sample_interval)
	var count := points.size()
	if count < 2:
		return

	var tex_size := texture.get_size()
	var band := width if width > 0.0 else tex_size.y
	var tile := maxf(tile_length if tile_length > 0.0 else tex_size.x * band / tex_size.y, 1.0)
	var distances := PackedFloat32Array()
	distances.resize(count)
	for i in range(1, count):
		distances[i] = distances[i - 1] + points[i - 1].distance_to(points[i])
	var total := distances[-1]
	var closed := _follower.is_loop
	if closed:
		tile = total / maxf(roundf(total / tile), 1.0)
	_effective_tile = tile
	_tile_count = total / tile

	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	vertices.resize(count * 2)
	uvs.resize(count * 2)
	indices.resize((count - 1) * 6)
	var top := 1.0 if flip_y else 0.0
	for i in count:
		var side := _miter(points, i, closed) * band * 0.5
		vertices[i * 2] = points[i] + side
		vertices[i * 2 + 1] = points[i] - side
		var u := distances[i] / tile
		uvs[i * 2] = Vector2(u, top)
		uvs[i * 2 + 1] = Vector2(u, 1.0 - top)
	for i in count - 1:
		var v := i * 2
		var k := i * 6
		indices[k] = v
		indices[k + 1] = v + 2
		indices[k + 2] = v + 1
		indices[k + 3] = v + 2
		indices[k + 4] = v + 3
		indices[k + 5] = v + 1

	var item := get_canvas_item()
	RenderingServer.canvas_item_set_instance_shader_parameter(item, &"ribbon_region", _get_region())
	# 띠가 스스로 겹칠 수 있어 삼각분할을 하는 draw_polygon 대신 인덱스를 직접 넣는다.
	RenderingServer.canvas_item_add_triangle_array(item, indices, vertices, PackedColorArray([Color.WHITE]), uvs,
			PackedInt32Array(), PackedFloat32Array(), texture.get_rid())


## 진행 방향의 왼쪽(오른쪽으로 갈 때 위)을 가리키는 벡터. 모서리에서는 두께가 유지되게 늘린다.
func _miter(points: PackedVector2Array, i: int, closed: bool) -> Vector2:
	var last := points.size() - 1
	var before := points[i] - points[i - 1] if i > 0 else Vector2.ZERO
	var after := points[i + 1] - points[i] if i < last else Vector2.ZERO
	if closed and i == 0:
		before = points[last] - points[last - 1]
	elif closed and i == last:
		after = points[1] - points[0]
	if before == Vector2.ZERO:
		before = after
	elif after == Vector2.ZERO:
		after = before
	var n0 := before.normalized().orthogonal()
	var n1 := after.normalized().orthogonal()
	var middle := (n0 + n1).normalized()
	if middle == Vector2.ZERO:
		return n1
	return middle * minf(1.0 / maxf(middle.dot(n1), 0.001), _MITER_LIMIT)


## AtlasTexture면 아틀라스 안의 영역(UV), 아니면 0.
func _get_region() -> Vector4:
	var atlas_texture := texture as AtlasTexture
	if atlas_texture == null or atlas_texture.atlas == null:
		return Vector4.ZERO
	var region := atlas_texture.region
	var full := atlas_texture.atlas.get_size()
	var region_size := texture.get_size()
	return Vector4(region.position.x / full.x, region.position.y / full.y, region_size.x / full.x, region_size.y / full.y)


func _update_process() -> void:
	var running := not Engine.is_editor_hint() or (_follower != null and _follower.is_previewing)
	set_process(enable_scroll and running and _follower != null and _follower.is_loop)


func _on_path_changed() -> void:
	_update_process()
	queue_redraw()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if not get_parent() is CatPathFollower2D:
		warnings.append("CatPathFollower2D의 자식으로 추가하세요.")
	if texture == null:
		warnings.append("Texture가 비어 있습니다.")
	return warnings
