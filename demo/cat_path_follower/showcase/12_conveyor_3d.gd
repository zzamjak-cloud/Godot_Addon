extends "res://demo/cat_path_follower/showcase/showcase_base_3d.gd"

const DURATION := 7.0


func _build() -> void:
	caption_text = "3D 컨베이어 — CatPathRibbon3D"
	var path := CatPathFollower3D.new()
	add_child(path)
	for p: Vector3 in [Vector3(-5.5, 0, -2.6), Vector3(-1.8, 0, -2.6), Vector3(1.8, 1.8, -2.6), Vector3(5.0, 1.8, -2.4), Vector3(5.6, 1.8, 1.6), Vector3(1.8, 1.0, 2.8), Vector3(-1.8, 0, 2.6), Vector3(-5.5, 0, 2.6)]:
		path.add_point(p)
	path.is_loop = true
	path.relax_path()
	path.duration = 8.0
	path.follow_rotation = true
	make_ribbon(path, BELT, 1.4)
	for i in 8:
		var box := Node3D.new()
		add_child(box)
		var cube := BoxMesh.new()
		cube.size = Vector3(0.8, 0.8, 0.8)
		cube.material = make_material(Color.from_hsv(i / 8.0, 0.5, 0.95))
		make_mesh(cube, box).position.y = 0.4
		path.add_agent(box)
		path.advance(1.0)
	set_info("벨트와 상자가 같은 속도, 경사도 함께 따라감")
