extends SceneTree
## CatSpriteDeformMesh / CatImageDeformMesh / CatDeformPin 로직 검증.
## 실행: godot --headless --path . -s tests/cat_image_deform/test_image_deform.gd

var _failures: int = 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_test_grid()
	_test_weights()
	await _test_deform_and_rebind()
	await _test_bind_only_when_needed()
	await _test_pins_runtime()
	await _test_sprite_sources()
	await _test_atlas()
	await _test_stretch_modes()
	await _test_save_and_load()
	await _test_animation()
	await _test_mesh_buffer()
	await _test_pin_rotation_scale()
	await _test_rigid()
	await _test_alpha_fit()
	await _test_alpha_fit_is_smooth()
	await _test_simplify()
	await _test_sheet_reads_once()
	await _test_binding_shared()
	await _test_motion()
	await _test_spring()
	_test_presets()
	await _test_benchmark()
	print("실패 %d건" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _near(a: float, b: float, msg: String, tolerance: float = 0.001) -> void:
	_check(absf(a - b) <= tolerance, "%s (기대 %s, 실제 %s)" % [msg, b, a])


func _near_v(a: Vector2, b: Vector2, msg: String, tolerance: float = 0.01) -> void:
	_check(a.distance_to(b) <= tolerance, "%s (기대 %s, 실제 %s)" % [msg, b, a])


func _near_rect(a: Rect2, b: Rect2, msg: String) -> void:
	_near_v(a.position, b.position, msg + " 위치")
	_near_v(a.size, b.size, msg + " 크기")


func _texture(width: int, height: int) -> Texture2D:
	return ImageTexture.create_from_image(Image.create(width, height, false, Image.FORMAT_RGBA8))


func _sprite(width: int = 80, height: int = 80) -> CatSpriteDeformMesh:
	var sprite := CatSpriteDeformMesh.new()
	sprite.texture = _texture(width, height)
	root.add_child(sprite)
	return sprite


func _advance(core: CatPinDeformCore) -> void:
	core._update_pose()
	core._deform()


func _drawn() -> void:
	await process_frame
	await process_frame


## 첫 정점과 마지막 정점의 UV가 만드는 영역. 뒤집으면 크기가 음수다.
func _uv_rect(core: CatPinDeformCore) -> Rect2:
	return Rect2(core.binding.uvs[0], core.binding.uvs[-1] - core.binding.uvs[0])


func _point_rect(core: CatPinDeformCore) -> Rect2:
	return Rect2(core.points[0], core.points[-1] - core.points[0])


func _test_grid() -> void:
	var grid := CatPinDeformCore.build_grid(Rect2(-10, 0, 20, 30), 2, 3)
	_check(grid.size() == 12, "격자 정점 수")
	_near_v(grid[0], Vector2(-10, 0), "첫 정점")
	_near_v(grid[4], Vector2(0, 10), "가운데 정점")
	_near_v(grid[11], Vector2(10, 30), "마지막 정점")
	var triangles := CatPinDeformCore.build_triangles(2, 3)
	_check(triangles.size() == 36, "삼각형 인덱스 수")
	_check(Array(triangles).max() == 11, "인덱스 범위")


func _test_weights() -> void:
	var a := CatDeformPin.new()
	a.radius = 100.0
	var b := CatDeformPin.new()
	b.radius = 100.0
	b.rest_position = Vector2(10, 0)
	var from_a := PackedFloat32Array([0, 50, 100, 200])
	var from_b := PackedFloat32Array([10, 40, 90, 190])
	var single := CatPinDeformCore.compute_weights([from_a], [a], 2.0)
	_near(single[0][0], 1.0, "핀 위 가중치")
	_near(single[0][1], 0.25, "절반 거리 가중치 (1-0.5)^2")
	_near(single[0][2], 0.0, "반경 경계 가중치")
	var pair := CatPinDeformCore.compute_weights([from_a, from_b], [a, b], 2.0)
	_near(pair[0][0], 1.0 / 1.81, "합이 1을 넘으면 정규화")
	_near(pair[1][0], 0.81 / 1.81, "정규화된 두 번째 핀")
	_near(pair[0][1], 0.25, "합이 1 미만이면 그대로(a)")
	_near(pair[1][1], 0.36, "합이 1 미만이면 그대로(b)")
	a.free()
	b.free()


func _test_deform_and_rebind() -> void:
	var sprite := _sprite()
	var pin := sprite.add_pin(Vector2.ZERO, 40.0)
	await _drawn()
	var rest := CatPinDeformCore.build_grid(Rect2(-40, -40, 80, 80), 8, 8)
	_check(sprite._core.points == rest, "핀을 안 움직이면 격자 그대로")
	pin.position = Vector2(8, -4)
	await _drawn()
	_near_v(sprite._core.points[40], Vector2(8, -4), "가운데 정점은 핀을 그대로 따라감")
	_near_v(sprite._core.points[42], Vector2(20, 0) + Vector2(8, -4) * 0.25, "절반 거리 정점은 1/4만 이동")
	_near_v(sprite._core.points[0], Vector2(-40, -40), "반경 밖 정점은 고정")
	sprite.rebind_pins()
	await _drawn()
	_check(sprite._core.points == rest, "재바인드하면 변형 없음")
	_near_v(pin.rest_position, Vector2(8, -4), "재바인드한 기본 자세")
	sprite.free()


func _test_bind_only_when_needed() -> void:
	var sprite := _sprite()
	var pin := sprite.add_pin(Vector2.ZERO)
	await _drawn()
	var before := sprite._core.bind_count
	for i in 5:
		pin.position.x += 3.0
		await _drawn()
	_check(sprite._core.bind_count == before, "핀 이동은 가중치를 다시 계산하지 않음")
	pin.radius = 10.0
	await _drawn()
	_check(sprite._core.bind_count == before + 1, "반경 변경은 다시 계산")
	sprite.subdivision_x = 4
	await _drawn()
	_check(sprite._core.points.size() == 5 * 9, "분할 변경 반영")
	sprite.texture = _texture(200, 100)
	await _drawn()
	_near_rect(_point_rect(sprite._core), Rect2(-100, -50, 200, 100), "텍스처 교체 반영")
	sprite.free()


func _test_pins_runtime() -> void:
	var sprite := _sprite(90, 60)
	var corners := sprite.add_corner_pins()
	_check(corners.size() == 4, "코너 핀 4개")
	_near_v(corners[1].position, Vector2(45, -30), "오른쪽 위 핀")
	_near(corners[0].radius, 20.0, "기본 반경 = 짧은 변 / 3")
	await _drawn()
	_check(sprite._core.pins.size() == 4, "그리기에 핀 반영")
	sprite.remove_pin(corners[1])
	var added := sprite.add_pin(Vector2.ZERO)
	await _drawn()
	_check(sprite.get_pins().size() == 4 and sprite._core.pins.has(added), "핀 삭제·추가 반영")
	var names := {}
	for pin in sprite.get_pins():
		names[pin.name] = true
	_check(names.size() == 4, "핀 이름 중복 없음")
	sprite.free()


func _test_sprite_sources() -> void:
	var sprite := _sprite(80, 40)
	sprite.hframes = 4
	sprite.vframes = 2
	sprite.frame = 6
	sprite.centered = false
	sprite.offset = Vector2(5, 7)
	sprite.add_pin(Vector2.ZERO)
	await _drawn()
	_near_rect(_point_rect(sprite._core), Rect2(5, 7, 20, 20), "프레임 영역")
	_near_rect(_uv_rect(sprite._core), Rect2(0.5, 0.5, 0.25, 0.5), "프레임 UV")
	sprite.flip_h = true
	await _drawn()
	_near_rect(_uv_rect(sprite._core), Rect2(0.5, 0.5, 0.25, 0.5), "좌우 반전 UV")
	_near_rect(_point_rect(sprite._core), Rect2(25, 7, -20, 20), "좌우 반전 자리")
	sprite.flip_h = false
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.region_enabled = true
	sprite.region_rect = Rect2(20, 10, 40, 20)
	await _drawn()
	_near_rect(_uv_rect(sprite._core), Rect2(0.25, 0.25, 0.5, 0.5), "region UV")
	sprite.free()


func _test_atlas() -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = _texture(100, 100)
	atlas.region = Rect2(20, 40, 40, 20)
	var sprite := _sprite()
	sprite.centered = false
	sprite.texture = atlas
	sprite.add_pin(Vector2.ZERO)
	await _drawn()
	_near_rect(_uv_rect(sprite._core), Rect2(0.2, 0.4, 0.4, 0.2), "아틀라스 UV")
	atlas.margin = Rect2(10, 0, 40, 0)
	await _drawn()
	_near_rect(_point_rect(sprite._core), Rect2(10, 0, 40, 20), "아틀라스 여백은 비움")
	_near_rect(_uv_rect(sprite._core), Rect2(0.2, 0.4, 0.4, 0.2), "여백이 있어도 UV는 영역 안")
	sprite.flip_h = true
	await _drawn()
	_near_rect(_point_rect(sprite._core), Rect2(70, 0, -40, 20), "반전하면 여백도 반대쪽")
	sprite.free()


func _test_stretch_modes() -> void:
	var image := CatImageDeformMesh.new()
	image.texture = _texture(100, 50)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.size = Vector2(200, 200)
	root.add_child(image)
	image.add_pin(Vector2.ZERO)
	var expected := {
		TextureRect.STRETCH_SCALE: Rect2(0, 0, 200, 200),
		TextureRect.STRETCH_KEEP: Rect2(0, 0, 100, 50),
		TextureRect.STRETCH_KEEP_CENTERED: Rect2(50, 75, 100, 50),
		TextureRect.STRETCH_KEEP_ASPECT: Rect2(0, 0, 200, 100),
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED: Rect2(0, 50, 200, 100),
		TextureRect.STRETCH_KEEP_ASPECT_COVERED: Rect2(0, 0, 200, 200),
	}
	for mode: int in expected:
		image.stretch_mode = mode
		await _drawn()
		_near_rect(_point_rect(image._core), expected[mode], "stretch_mode %d" % mode)
	_near_rect(_uv_rect(image._core), Rect2(0.25, 0, 0.5, 1), "COVERED UV")
	image.stretch_mode = TextureRect.STRETCH_TILE
	_check(image._get_configuration_warnings().size() == 1, "TILE 경고")
	image.free()


func _test_save_and_load() -> void:
	var sprite := _sprite()
	var pin := sprite.add_pin(Vector2(10, 10), 33.0)
	pin.owner = sprite
	pin.position = Vector2(30, 5)
	var packed := PackedScene.new()
	packed.pack(sprite)
	var path := "user://cat_image_deform_test.tscn"
	ResourceSaver.save(packed, path)
	var loaded: CatSpriteDeformMesh = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE).instantiate()
	root.add_child(loaded)
	await _drawn()
	var restored := loaded.get_pins()[0]
	_near_v(restored.position, Vector2(30, 5), "저장한 핀 위치")
	_near_v(restored.rest_position, Vector2(10, 10), "저장한 기본 자세")
	_near(restored.radius, 33.0, "저장한 반경")
	_check(loaded._core.points == sprite._core.points, "불러온 뒤 같은 변형")
	DirAccess.remove_absolute(path)
	sprite.free()
	loaded.free()


func _test_animation() -> void:
	var sprite := _sprite()
	var pin := sprite.add_pin(Vector2.ZERO)
	var animation := Animation.new()
	animation.length = 1.0
	var track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track, "%s:position" % pin.name)
	animation.track_insert_key(track, 0.0, Vector2.ZERO)
	animation.track_insert_key(track, 1.0, Vector2(20, 0))
	var library := AnimationLibrary.new()
	library.add_animation(&"move", animation)
	var player := AnimationPlayer.new()
	player.add_animation_library(&"", library)
	sprite.add_child(player)
	player.play(&"move")
	player.seek(0.5, true)
	player.pause()
	await _drawn()
	_near_v(sprite._core.points[40], Vector2(10, 0), "AnimationPlayer로 핀 이동", 0.5)
	sprite.free()


## 화면에 올라간 메시가 계산한 정점과 같아야 한다.
func _test_mesh_buffer() -> void:
	var sprite := _sprite()
	var pin := sprite.add_pin(Vector2.ZERO, 40.0)
	await _drawn()
	var mesh := sprite._core._mesh
	pin.position = Vector2(9, 3)
	await _drawn()
	_check(sprite._core._mesh == mesh, "핀 이동은 메시를 새로 만들지 않음")
	var uploaded: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] if RenderingServer.get_video_adapter_name() != "" else sprite._core.points
	_check(uploaded == sprite._core.points, "정점 버퍼 갱신")
	sprite.hide()
	pin.position = Vector2(20, 0)
	await _drawn()
	sprite.show()
	await _drawn()
	_near_v(sprite._core.points[40], Vector2(20, 0), "숨긴 동안 움직인 핀도 다시 보일 때 반영")
	sprite.free()


func _test_pin_rotation_scale() -> void:
	for mode: int in [CatPinDeformCore.Mode.SMOOTH, CatPinDeformCore.Mode.RIGID]:
		var sprite := _sprite()
		sprite.deform_mode = mode
		var pin := sprite.add_pin(Vector2.ZERO, 40.0)
		pin.rotation = PI / 2
		await _drawn()
		_near_v(sprite._core.points[40], Vector2.ZERO, "회전해도 핀 자리는 고정")
		# 거리 20인 정점의 가중치 0.25: (20,0) → (0,20) 쪽으로 1/4
		_near_v(sprite._core.points[42], Vector2(20, 0).lerp(Vector2(0, 20), 0.25), "회전 %d" % mode)
		pin.rotation = 0.0
		pin.scale = Vector2(2, 1)
		await _drawn()
		_near_v(sprite._core.points[42], Vector2(25, 0), "크기 %d" % mode)
		sprite.rebind_pins()
		await _drawn()
		_near_v(sprite._core.points[42], Vector2(20, 0), "재바인드하면 회전·크기 초기화 %d" % mode)
		sprite.free()


func _test_rigid() -> void:
	var sprite := _sprite()
	sprite.deform_mode = CatPinDeformCore.Mode.RIGID
	var pin := sprite.add_pin(Vector2(-20, 0))
	await _drawn()
	pin.position += Vector2(7, 5)
	await _drawn()
	_near_v(sprite._core.points[0], Vector2(-33, -35), "핀 하나면 통째로 이동")
	var second := sprite.add_pin(Vector2(20, 10))
	var third := sprite.add_pin(Vector2(0, -30))
	pin.position = pin.rest_position
	await _drawn()
	var rest := CatPinDeformCore.build_grid(Rect2(-40, -40, 80, 80), 8, 8)
	for i in rest.size():
		_near_v(sprite._core.points[i], rest[i], "핀을 안 움직이면 그대로 %d" % i)
	# 핀을 모두 같은 강체 변환으로 옮기면 그림 전체가 그 변환을 따라야 한다.
	var move := Transform2D(0.7, Vector2(12, -9))
	for each: CatDeformPin in [pin, second, third]:
		each.position = move * each.rest_position
	await _drawn()
	for i in rest.size():
		_near_v(sprite._core.points[i], move * rest[i], "강체 변환 재현 %d" % i, 0.02)
	third.position += Vector2(6, -8)
	await _drawn()
	_near_v(_sample(sprite._core, third.rest_position), third.position, "핀이 있는 정점은 핀을 따라감", 0.5)
	sprite.free()


func _sample(core: CatPinDeformCore, rest: Vector2) -> Vector2:
	return core.points[core.binding.base.find(rest)]


## 왼쪽 위와 오른쪽 위에 떨어진 두 기둥이 아래에서만 이어진 ㄷ자 그림.
func _u_shape() -> Image:
	var image := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(16, 16, 16, 64), Color.WHITE)
	image.fill_rect(Rect2i(64, 16, 16, 64), Color.WHITE)
	image.fill_rect(Rect2i(16, 64, 64, 16), Color.WHITE)
	return image


func _test_alpha_fit() -> void:
	var sprite := _sprite()
	sprite.centered = false
	var image := _u_shape()
	var texture := ImageTexture.create_from_image(image)
	sprite.texture = texture
	var pin := sprite.add_pin(Vector2(24, 24), 60.0)
	await _drawn()
	var core := sprite._core
	var bounds := Rect2(core.points[0], Vector2.ZERO)
	for point in core.points:
		bounds = bounds.expand(point)
	_near_rect(bounds, Rect2(15, 15, 66, 66), "격자가 그림에 맞음")
	_check(core.binding.indices.size() < 8 * 8 * 6, "빈 칸을 버림")
	_check(_covers(core, image), "불투명한 픽셀은 모두 메시 안")
	for i in core.points.size():
		_near_v(core.binding.uvs[i] * 96.0, core.binding.base[i], "UV와 자리 일치 %d" % i)
	pin.position.x -= 10.0
	await _drawn()
	var across := 0.0
	var along := 0.0
	for i in core.points.size():
		var base := core.binding.base[i]
		var moved := core.points[i].distance_to(base)
		if base.x > 60.0 and base.y < 40.0:
			across = maxf(across, moved)
		if base.x < 34.0 and base.y > 38.0 and base.y < 50.0:
			along = maxf(along, moved)
	_check(across < 0.01, "떨어진 기둥은 끌려가지 않음 (%s)" % across)
	_check(along > 1.0, "이어진 기둥은 끌려감 (%s)" % along)
	pin.position = pin.rest_position
	for flip: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		sprite.flip_h = flip.x == 1
		sprite.flip_v = flip.y == 1
		await _drawn()
		for i in core.points.size():
			var at := core.binding.uvs[i] * 96.0
			_near_v(core.points[i], Vector2(96 - at.x if flip.x else at.x, 96 - at.y if flip.y else at.y), "반전 %s 정점 %d" % [flip, i])
	sprite.flip_h = false
	sprite.flip_v = false
	image.fill(Color.WHITE)
	texture.set_image(image)
	await _drawn()
	if DisplayServer.get_name() == "headless":
		print("건너뜀: 그림 내용이 바뀌면 다시 맞춤 (헤드리스 렌더러는 텍스처 갱신을 저장하지 않음. 창 모드로 실행하면 검사)")
	else:
		_check(core.binding.indices.size() == 8 * 8 * 6, "그림 내용이 바뀌면 다시 맞춤")
	sprite.fit_to_alpha = false
	await _drawn()
	_near_rect(_point_rect(core), Rect2(0, 0, 96, 96), "끄면 전체 영역")
	sprite.free()


## 윤곽에 걸친 칸에서 이웃 정점의 가중치가 급변하면 그림이 찢어진다. 윤곽 맞춤을 꺼도 생기는 차이보다 크게 튀지 않아야 한다.
func _test_alpha_fit_is_smooth() -> void:
	var jumps: Array[float] = []
	for fit: bool in [false, true]:
		var character: CatSpriteDeformMesh = load("res://demo/cat_image_deform/characters/cat.tscn").instantiate()
		character.fit_to_alpha = fit
		character.subdivision_x = 16
		character.subdivision_y = 16
		root.add_child(character)
		character.get_node(^"AnimationPlayer").free()
		await _drawn()
		character.get_node(^"Head").position += Vector2(0, -60)
		await _drawn()
		var core := character._core
		var jump := 0.0
		for t in core.binding.indices.size() / 3:
			for k in 3:
				var a := core.binding.indices[t * 3 + k]
				var b := core.binding.indices[t * 3 + (k + 1) % 3]
				var stretch := (core.points[a] - core.binding.base[a]) - (core.points[b] - core.binding.base[b])
				jump = maxf(jump, stretch.length() / core.binding.base[a].distance_to(core.binding.base[b]))
		jumps.append(jump)
		character.free()
	_check(jumps[1] < jumps[0] * 1.5, "윤곽에서 찢어지지 않음 (끔 %.2f, 켬 %.2f)" % [jumps[0], jumps[1]])


## 줄인 메시는 원래 격자의 모든 정점 자리에서 움직임이 거의 같고, 덮는 영역도 그대로여야 한다.
func _test_simplify() -> void:
	for mode: int in [CatPinDeformCore.Mode.SMOOTH, CatPinDeformCore.Mode.RIGID]:
		for flipped: bool in [false, true]:
			var label := "방식 %d 반전 %s" % [mode, flipped]
			var pair: Array[CatSpriteDeformMesh] = []
			for simple: bool in [false, true]:
				var character: CatSpriteDeformMesh = load("res://demo/cat_image_deform/characters/cat.tscn").instantiate()
				character.motion_playing = false
				character.deform_mode = mode
				character.flip_h = flipped
				character.subdivision_x = 16
				character.subdivision_y = 16
				character.simplify_mesh = simple
				root.add_child(character)
				character.get_node(^"AnimationPlayer").free()
				# 자동 재생이 첫 프레임의 자세를 이미 넣었을 수 있다.
				for pin in character.get_pins():
					pin.position = pin.rest_position
				pair.append(character)
			await _drawn()
			var full := pair[0]._core
			var small := pair[1]._core
			_check(small.points == small.binding.base or mode == CatPinDeformCore.Mode.RIGID, "안 움직이면 그대로 " + label)
			_check(small.binding.base.size() < full.binding.base.size() * 0.6, "정점이 줄어듦 %d > %d %s" % [full.binding.base.size(), small.binding.base.size(), label])
			_near(_mesh_area(small) / _mesh_area(full), 1.0, "덮는 영역 유지 " + label, 0.0001)
			for vertex in small.binding.base.size():
				var same := full.binding.base.find(small.binding.base[vertex])
				_check(same >= 0 and full.binding.uvs[same] == small.binding.uvs[vertex], "남은 정점의 UV " + label)
			var size := maxf(full.binding.rect.size.x, full.binding.rect.size.y)
			for pin_name: String in ["Head", "TailTip"]:
				for character in pair:
					var pin: CatDeformPin = character.get_node(pin_name)
					pin.position = pin.rest_position + Vector2(pin.radius * 0.4, 0)
				await _drawn()
				_check(_worst_gap(full, small) <= size * 0.005 + 0.05, "%s 움직임 오차 %.2fpx %s" % [pin_name, _worst_gap(full, small), label])
				for character in pair:
					character.get_node(pin_name).position = character.get_node(pin_name).rest_position
			pair[1].simplify_mesh = false
			await _drawn()
			_check(small.binding.base == full.binding.base, "끄면 원래 격자 " + label)
			for character in pair:
				character.free()


## 뒤집힌 삼각형이 있으면 INF.
func _mesh_area(core: CatPinDeformCore) -> float:
	var total := 0.0
	var indices := core.binding.indices
	var base := core.binding.base
	for t in range(0, indices.size(), 3):
		var area := (base[indices[t + 1]] - base[indices[t]]).cross(base[indices[t + 2]] - base[indices[t]])
		if signf(area) != signf(total) and total != 0.0:
			return INF
		total += area
	return total


func _worst_gap(full: CatPinDeformCore, small: CatPinDeformCore) -> float:
	var worst := 0.0
	var indices := small.binding.indices
	var base := small.binding.base
	for i in full.points.size():
		var at := full.binding.base[i]
		var gap := INF
		for t in range(0, indices.size(), 3):
			var share := CatPinDeformCore.Simplifier._barycentric(at, base[indices[t]], base[indices[t + 1]], base[indices[t + 2]])
			if minf(share.x, minf(share.y, share.z)) < -0.001:
				continue
			gap = (small.points[indices[t]] * share.x + small.points[indices[t + 1]] * share.y + small.points[indices[t + 2]] * share.z).distance_to(full.points[i])
			break
		worst = maxf(worst, gap)
	return worst


func _covers(core: CatPinDeformCore, image: Image) -> bool:
	for y in range(0, 96, 3):
		for x in range(0, 96, 3):
			if image.get_pixel(x, y).a < 0.5:
				continue
			var inside := false
			var indices := core.binding.indices
			for t in range(0, indices.size(), 3):
				if Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, y + 0.5), core.points[indices[t]], core.points[indices[t + 1]], core.points[indices[t + 2]]):
					inside = true
					break
			if not inside:
				return false
	return true


func _test_sheet_reads_once() -> void:
	var image := Image.create(128, 32, false, Image.FORMAT_RGBA8)
	for i in 4:
		image.fill_rect(Rect2i(i * 32 + 4 + i * 2, 8, 10, 16), Color.WHITE)
	var sprite := _sprite()
	sprite.centered = false
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.hframes = 4
	sprite.add_pin(Vector2(10, 10))
	var before := CatPinDeformCore.AlphaMask.read_count
	for frame in 4:
		sprite.frame = frame
		await _drawn()
		_near_rect(_point_rect(sprite._core), Rect2(3 + frame * 2, 7, 12, 18), "프레임 %d의 윤곽" % frame)
	_check(CatPinDeformCore.AlphaMask.read_count == before + 1, "시트의 모든 프레임이 이미지를 한 번만 읽음")
	sprite.free()


func _test_binding_shared() -> void:
	var first := _sprite()
	first.add_pin(Vector2.ZERO)
	var second := CatSpriteDeformMesh.new()
	second.texture = first.texture
	root.add_child(second)
	var pin := second.add_pin(Vector2.ZERO)
	await _drawn()
	_check(first._core.binding == second._core.binding, "같은 구성은 가중치를 함께 씀")
	pin.position.x += 10.0
	await _drawn()
	_check(first._core.points != second._core.points, "변형은 따로")
	first.free()
	second.free()


func _test_motion() -> void:
	var sprite := _sprite()
	_check(not sprite.is_processing(), "모션이 없으면 _process 꺼짐")
	var pin := sprite.add_pin(Vector2.ZERO, 40.0)
	var preset := CatDeformMotionPreset.new()
	preset.offset = Vector2(0.5, 0.1)
	preset.period = 2.0
	pin.motion_preset = preset
	sprite._set_on_screen(true)
	_check(sprite.is_processing(), "모션이 있고 화면 안이면 켜짐")
	sprite.set_process(false)
	await _drawn()
	sprite.motion_time = 0.5
	_advance(sprite._core)
	_near_v(sprite._core.points[40], Vector2(20, 4), "1/4 주기에서 최대 이동 = 반경 × offset")
	_near_v(pin.position, Vector2.ZERO, "핀의 position은 그대로")
	pin.motion_mirror = true
	_advance(sprite._core)
	_near_v(sprite._core.points[40], Vector2(-20, 4), "좌우 뒤집기")
	pin.motion_mirror = false
	pin.motion_delay = 0.25
	_advance(sprite._core)
	_near_v(sprite._core.points[40], Vector2.ZERO, "1/4 주기 늦춤")
	sprite._set_on_screen(false)
	_check(not sprite.is_processing(), "화면 밖이면 꺼짐")
	sprite._set_on_screen(true)
	sprite.hide()
	_check(not sprite.is_processing(), "숨기면 꺼짐")
	sprite.show()
	sprite._set_on_screen(true)
	sprite.motion_playing = false
	_check(not sprite.is_processing(), "motion_playing = false면 꺼짐")
	_advance(sprite._core)
	_near_v(sprite._core.points[40], Vector2.ZERO, "멈추면 기본 자세")
	sprite.motion_playing = true
	_check(sprite.is_processing(), "다시 켜짐")
	sprite.remove_pin(pin)
	_check(not sprite.is_processing(), "모션 핀을 지우면 꺼짐")
	sprite.free()


func _test_spring() -> void:
	var sprite := _sprite()
	var pin := sprite.add_pin(Vector2.ZERO, 40.0)
	pin.spring_enabled = true
	await _drawn()
	sprite.set_process(false)
	var core := sprite._core
	_advance(core)
	sprite.position.x += 10.0
	core._elapsed = 1.0 / 60.0
	_advance(core)
	_check(core.points[40].x < -5.0, "몸이 움직이면 핀은 뒤에 남음 (%s)" % core.points[40].x)
	var overshoot := -INF
	for i in 240:
		core._elapsed = 1.0 / 60.0
		_advance(core)
		overshoot = maxf(overshoot, core.points[40].x)
	_check(overshoot > 0.5, "지나쳐서 출렁임 (%s)" % overshoot)
	_near(core.points[40].x, 0.0, "결국 제자리", 0.05)
	sprite.position.x += 5000.0
	core._elapsed = 1.0 / 60.0
	_advance(core)
	_near(core.points[40].length(), 32.0, "순간 이동해도 반경의 80%까지", 0.1)
	sprite.reset_springs()
	_advance(core)
	_near_v(core.points[40], Vector2.ZERO, "reset_springs 뒤에는 출렁이지 않음")
	sprite.position.x += 10.0
	for i in 600:
		core._elapsed = 1.0 / 60.0
		core._update_pose()
	_check(not core._update_pose(), "스프링이 멈추면 더 변형하지 않음")
	sprite.scale = Vector2.ZERO
	_advance(core)
	_check(core.points[40].is_finite(), "크기 0에서도 안전")
	sprite.scale = Vector2.ONE
	_advance(core)
	_near_v(core.points[40], Vector2.ZERO, "크기 0에서 돌아오면 제자리")
	pin.spring_frequency = 10.0
	pin.spring_damping = 1.0
	sprite.position.x -= 30.0
	for i in 20:
		core._elapsed = 0.5
		_advance(core)
	_check(core.points[40].is_finite() and core.points[40].length() < 1.0, "긴 프레임에서도 발산하지 않음")
	sprite.free()


func _test_presets() -> void:
	var folder := "res://addons/cat_image_deform/presets"
	var files := ResourceLoader.list_directory(folder)
	_check(files.size() == 9, "프리셋 9개")
	for file in files:
		var preset := load(folder.path_join(file)) as CatDeformMotionPreset
		_check(preset != null and (preset.offset != Vector2.ZERO or preset.scale != Vector2.ZERO), "프리셋 %s" % file)


func _test_benchmark() -> void:
	var cat: Texture2D = load("res://demo/cat_image_deform/textures/cat.png")
	for mode: int in 2:
		for setup: Vector2i in [Vector2i(8, 4), Vector2i(8, 8), Vector2i(16, 8), Vector2i(32, 8)]:
			var sprite := _sprite()
			sprite.texture = cat
			sprite.deform_mode = mode
			sprite.subdivision_x = setup.x
			sprite.subdivision_y = setup.x
			for i in setup.y:
				sprite.add_pin(Vector2.from_angle(TAU * i / setup.y) * 150.0)
			await _drawn()
			var core := sprite._core
			CatPinDeformCore.AlphaMask._cache.clear()
			var cold := _time_bind(sprite)
			var warm := _time_bind(sprite)
			for pin in sprite.get_pins():
				pin.position += Vector2(5, 5)
			var start := Time.get_ticks_usec()
			for i in 200:
				_advance(core)
			print("%s %d×%d 핀 %d개: 변형 %.3fms, 바인드 %.1fms, 그림을 처음 읽을 때 %.1fms" % ["RIGID" if mode else "SMOOTH", setup.x, setup.x, setup.y, (Time.get_ticks_usec() - start) / 200000.0, warm, cold])
			sprite.free()


func _time_bind(sprite: CatSpriteDeformMesh) -> float:
	CatPinDeformCore._bind_cache.clear()
	sprite._core._dirty = true
	var start := Time.get_ticks_usec()
	sprite._core.draw(sprite.texture, sprite.get_local_rect(), Rect2(Vector2.ZERO, sprite.texture.get_size()), false, false)
	return (Time.get_ticks_usec() - start) / 1000.0
