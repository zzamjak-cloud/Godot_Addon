extends "res://demo/cat_path_follower/showcase/showcase_base_3d.gd"

const DURATION := 7.0

var _path: CatPathFollower3D
var _nodes: Array[Node3D] = []


func _build() -> void:
	caption_text = "한 줄로 배치 — add_agents"
	_path = CatPathFollower3D.new()
	add_child(_path)
	_path.set_polygon(4, 5.6, 45.0, 0.75)
	_path.follow_rotation = true
	_path.duration = 8.0
	make_ribbon(_path, BELT, 1.3)
	for i in 8:
		var box := Node3D.new()
		add_child(box)
		var cube := BoxMesh.new()
		cube.size = Vector3(0.8, 0.8, 1.1)
		cube.material = make_material(AMBER if i == 0 else Color.from_hsv(0.52 + i * 0.03, 0.5, 0.95))
		make_mesh(cube, box).position.y = 0.4
		_nodes.append(box)


func _step(_time: float) -> void:
	match enter_stage([3.5]):
		0:
			_path.add_agents(_nodes)
			set_info("add_agents(nodes) — 경로 전체에 고르게")
		1:
			_path.add_agents(_nodes, 1.4)
			set_info("add_agents(nodes, 1.4) — 1.4m 간격, 첫 노드가 맨 앞")
