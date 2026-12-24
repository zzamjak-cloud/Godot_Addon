extends SceneTree
## 캐릭터 100개를 띄워 프레임 비용을 잰다(창 모드 전용).
## 실행: godot --path . --disable-vsync -s tests/cat_image_deform/bench_many.gd

const COUNT := 100
const FRAMES := 240


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	Engine.max_fps = 0
	var cat: Texture2D = load("res://demo/cat_image_deform/textures/cat.png")
	var tail: CatDeformMotionPreset = load("res://addons/cat_image_deform/presets/tail.tres")
	var holder := Node2D.new()
	root.add_child(holder)
	var view := root.get_visible_rect().size
	var characters: Array[CatSpriteDeformMesh] = []
	var start := Time.get_ticks_usec()
	for i in COUNT:
		var character := CatSpriteDeformMesh.new()
		character.texture = cat
		character.scale = Vector2.ONE * 0.12
		character.position = Vector2((i % 12 + 0.5) / 12.0 * view.x, (i / 12 + 0.5) / 9.0 * view.y)
		for p in 6:
			var pin := character.add_pin(Vector2.from_angle(TAU * p / 6.0) * 150.0)
			pin.motion_delay = p / 6.0
		characters.append(character)
		holder.add_child(character)
	await process_frame
	await process_frame
	print("%d개 생성과 첫 그리기 %.1fms" % [COUNT, (Time.get_ticks_usec() - start) / 1000.0])
	await _measure("정지")
	for character in characters:
		character.add_child(_make_player(character))
	await _measure("AnimationPlayer")
	for character in characters:
		character.get_node(^"Player").free()
		for pin in character.get_pins():
			pin.motion_preset = tail
	await _measure("모션")
	print("  움직이는 중: %d개" % characters.filter(func(c: Node) -> bool: return c.is_processing()).size())
	for character in characters:
		for pin in character.get_pins():
			pin.spring_enabled = true
	await _measure("모션+스프링")
	for character in characters:
		character.deform_mode = CatPinDeformCore.Mode.RIGID
	await _measure("모션+스프링+RIGID")
	holder.position.x = 100000.0
	await _measure("화면 밖")
	print("  움직이는 중: %d개" % characters.filter(func(c: Node) -> bool: return c.is_processing()).size())
	holder.position.x = 0.0
	for character in characters:
		for pin in character.get_pins():
			pin.motion_preset = null
	await create_timer(3.0).timeout
	await _measure("스프링이 멈춘 뒤")
	for character in characters:
		for pin in character.get_pins():
			pin.motion_preset = tail
	await process_frame
	await process_frame
	print("돌아온 뒤 움직이는 중: %d개" % characters.filter(func(c: Node) -> bool: return c.is_processing()).size())
	quit()


func _measure(label: String) -> void:
	for i in 20:
		await process_frame
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var cpu := 0.0
	var start := Time.get_ticks_usec()
	for i in FRAMES:
		await process_frame
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
	print("%s: 프레임 %.2fms, 렌더 CPU %.2fms, 드로우콜 %d" % [label, (Time.get_ticks_usec() - start) / 1000.0 / FRAMES, cpu / FRAMES, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _make_player(character: CatSpriteDeformMesh) -> AnimationPlayer:
	var animation := Animation.new()
	animation.loop_mode = Animation.LOOP_LINEAR
	for pin in character.get_pins():
		var track := animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(track, "%s:position" % pin.name)
		for k in 5:
			animation.track_insert_key(track, k * 0.25, pin.position + Vector2(sin(k * PI / 2) * 30.0, 0))
	var library := AnimationLibrary.new()
	library.add_animation(&"idle", animation)
	var player := AnimationPlayer.new()
	player.name = "Player"
	player.add_animation_library(&"", library)
	player.autoplay = "idle"
	return player
