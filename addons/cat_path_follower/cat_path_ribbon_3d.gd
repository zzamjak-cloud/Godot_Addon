@tool
@icon("icons/cat_path_ribbon_3d.svg")
class_name CatPathRibbon3D
extends MeshInstance3D
## 부모 CatPathFollower3D의 경로를 따라 텍스처를 타일로 이어 붙인 띠 메시를 만든다.
## 닫힌 경로에서는 컨베이어 벨트처럼 흐른다. mesh는 자동으로 만들어지며 씬에 저장되지 않는다.

## 뾰족한 모서리에서 띠가 바깥으로 길게 튀어나오지 않게 하는 한계(폭 대비).
const _MITER_LIMIT := 2.0

@export_group("모양")
@export var texture: Texture2D:
	set(v):
		texture = v
		_material_dirty = true
		_queue_rebuild()
## 거칠기·발광 등을 바꿀 바탕 머티리얼. 복제해서 쓰므로 원본은 바뀌지 않는다. 비우면 기본값.
@export var base_material: BaseMaterial3D:
	set(v):
		if base_material != null:
			base_material.changed.disconnect(_on_base_material_changed)
		base_material = v
		if base_material != null:
			base_material.changed.connect(_on_base_material_changed)
		_on_base_material_changed()
## 띠의 폭(m).
@export_range(0.01, 20.0, 0.01, "or_greater", "suffix:m") var width: float = 1.0:
	set(v):
		width = v
		_queue_rebuild()
## 타일 한 장의 길이(m). 0이면 폭에 맞춰 텍스처 비율을 유지한다. 닫힌 경로에서는 이음매가 맞게 조금 조정된다.
@export_range(0.0, 20.0, 0.01, "or_greater", "suffix:m") var tile_length: float = 0.0:
	set(v):
		tile_length = v
		_queue_rebuild()
## 진행 방향으로 텍스처를 뒤집는다(흐르는 방향은 그대로).
@export var flip_x: bool = false:
	set(v):
		flip_x = v
		_queue_rebuild()
## 폭 방향으로 텍스처를 뒤집는다.
@export var flip_y: bool = false:
	set(v):
		flip_y = v
		_queue_rebuild()
## 곡선을 나누는 간격(m). 작을수록 매끄럽고 정점이 늘어난다.
@export_range(0.02, 5.0, 0.01, "or_greater", "suffix:m") var sample_interval: float = 0.25:
	set(v):
		sample_interval = v
		_queue_rebuild()

@export_group("스크롤")
## 닫힌 경로에서 부모의 duration에 한 바퀴씩 진행 방향으로 흐른다.
@export var enable_scroll: bool = true:
	set(v):
		enable_scroll = v
		_update_process()
@export var invert_scroll: bool = false

## 마지막으로 만든 띠의 실제 타일 길이(m).
var effective_tile_length: float:
	get:
		return _effective_tile

var _follower: CatPathFollower3D
var _effective_tile: float = 0.0
var _tile_count: float = 0.0
var _scroll: float = 0.0
var _runtime_material: BaseMaterial3D
var _material_dirty: bool = true
var _rebuild_queued: bool = false


func _enter_tree() -> void:
	_follower = get_parent() as CatPathFollower3D
	if _follower != null:
		_follower.path_changed.connect(_on_path_changed)
	update_configuration_warnings()
	_update_process()
	_queue_rebuild()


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
	if _follower == null or not _follower.is_loop or _follower.duration <= 0.0 or _runtime_material == null:
		return
	_scroll = fposmod(_scroll + dt / _follower.duration * _tile_count * (-1.0 if invert_scroll else 1.0), 1.0)
	_runtime_material.uv1_offset.x = -_scroll


## 메시를 바로 다시 만든다. 보통은 바뀐 프레임 끝에 자동으로 불린다.
func rebuild() -> void:
	_rebuild_queued = false
	_tile_count = 0.0
	_effective_tile = 0.0
	mesh = null
	if _follower == null:
		return
	if _material_dirty:
		_build_material()
	var points := _follower.sample_polyline(sample_interval)
	var count := points.size()
	if count < 2:
		return

	var distances := PackedFloat32Array()
	distances.resize(count)
	for i in range(1, count):
		distances[i] = distances[i - 1] + points[i - 1].distance_to(points[i])
	var total := distances[-1]
	var tile := tile_length
	var tex := _runtime_material.albedo_texture
	if tile <= 0.0:
		tile = width * tex.get_width() / tex.get_height() if tex != null else width
	tile = maxf(tile, 0.01)
	var closed := _follower.is_loop
	if closed:
		tile = total / maxf(roundf(total / tile), 1.0)
	_effective_tile = tile
	_tile_count = total / tile

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	# 반복 텍스처에서 반대쪽 가장자리가 번지지 않게 반 텍셀 안쪽만 쓴다.
	var inset := 0.5 / tex.get_height() if tex != null else 0.0
	var top := 1.0 - inset if flip_y else inset
	var u_sign := -1.0 if flip_x else 1.0
	for i in count:
		var before := points[i] - points[i - 1] if i > 0 else Vector3.ZERO
		var after := points[i + 1] - points[i] if i < count - 1 else Vector3.ZERO
		if closed and i == 0:
			before = points[-1] - points[-2]
		elif closed and i == count - 1:
			after = points[1] - points[0]
		if before == Vector3.ZERO:
			before = after
		elif after == Vector3.ZERO:
			after = before
		var up := _follower.curve.sample_baked_up_vector(distances[i] / total * _follower.get_path_length(), true)
		var side := _miter(before.normalized(), after.normalized(), up)
		var forward := (before.normalized() + after.normalized()).normalized()
		var normal := side.cross(forward).normalized()
		if normal.dot(up) < 0.0:
			normal = -normal
		vertices.append(points[i] - side * width * 0.5)
		vertices.append(points[i] + side * width * 0.5)
		var u := distances[i] / tile
		uvs.append(Vector2(u * u_sign, top))
		uvs.append(Vector2(u * u_sign, 1.0 - top))
		for k in 2:
			normals.append(normal)
			tangents.append_array([forward.x * u_sign, forward.y * u_sign, forward.z * u_sign, u_sign * (-1.0 if flip_y else 1.0)])
	for i in count - 1:
		var v := i * 2
		indices.append_array([v, v + 2, v + 1, v + 2, v + 3, v + 1])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var strip := ArrayMesh.new()
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	strip.surface_set_material(0, _runtime_material)
	mesh = strip


## 진행 방향의 오른쪽을 가리키는 벡터. 모서리에서는 폭이 유지되게 늘린다.
static func _miter(before: Vector3, after: Vector3, up: Vector3) -> Vector3:
	var side_0 := before.cross(up).normalized()
	var side_1 := after.cross(up).normalized()
	var middle := (side_0 + side_1).normalized()
	if middle == Vector3.ZERO:
		return side_1
	return middle * minf(1.0 / maxf(middle.dot(side_1), 0.001), _MITER_LIMIT)


func _build_material() -> void:
	_material_dirty = false
	if base_material != null:
		_runtime_material = base_material.duplicate()
	else:
		_runtime_material = StandardMaterial3D.new()
		_runtime_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_runtime_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if _has_transparency(texture):
			_runtime_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	if texture != null:
		_runtime_material.albedo_texture = texture
	_runtime_material.texture_repeat = true
	_runtime_material.uv1_offset.x = -_scroll


static func _has_transparency(tex: Texture2D) -> bool:
	# 임포트한 텍스처의 has_alpha()는 항상 false라 이미지를 직접 검사한다(머티리얼을 만들 때 한 번).
	var image := tex.get_image() if tex != null else null
	if image == null:
		return false
	# BPTC·ASTC 압축 상태에서는 detect_alpha()가 투명을 찾지 못한다.
	if image.is_compressed():
		image.decompress()
	return image.detect_alpha() != Image.ALPHA_NONE


func _queue_rebuild() -> void:
	if _rebuild_queued or not is_inside_tree():
		return
	_rebuild_queued = true
	rebuild.call_deferred()
	if Engine.is_editor_hint():
		update_configuration_warnings()


func _update_process() -> void:
	var running := not Engine.is_editor_hint() or (_follower != null and _follower.is_previewing)
	set_process(enable_scroll and running and _follower != null and _follower.is_loop)


func _on_path_changed() -> void:
	_update_process()
	_queue_rebuild()


func _on_base_material_changed() -> void:
	_material_dirty = true
	_queue_rebuild()


func _validate_property(property: Dictionary) -> void:
	if property.name == "mesh":
		property.usage = PROPERTY_USAGE_NONE


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if not get_parent() is CatPathFollower3D:
		warnings.append("CatPathFollower3D의 자식으로 추가하세요.")
	if texture is AtlasTexture:
		warnings.append("AtlasTexture는 반복할 수 없습니다. 독립된 텍스처를 쓰세요.")
	elif texture == null and (base_material == null or base_material.albedo_texture == null):
		warnings.append("Texture가 비어 있습니다.")
	return warnings
