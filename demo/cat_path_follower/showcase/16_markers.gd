extends "res://demo/cat_path_follower/showcase/showcase_base_3d.gd"

const DURATION := 7.0
const COLORS: Array[Color] = [Color("ff7fa8"), Color("5fe0a0"), Color("ffb13b")]

var _gates: Dictionary[StringName, StandardMaterial3D] = {}


func _build() -> void:
	caption_text = "이벤트 지점 — markers · marker_reached"
	var path := CatPathFollower3D.new()
	add_child(path)
	path.set_circle(4.4, 8)
	path.scale = Vector3(1.35, 1, 0.85)
	path.speed = 6.5
	path.follow_rotation = true
	make_ribbon(path, BELT, 1.2)
	path.markers = {&"문 A": 0.12, &"문 B": 0.45, &"문 C": 0.78}
	for i in 3:
		_make_gate(path, path.markers.keys()[i], COLORS[i])
	path.marker_reached.connect(_on_marker_reached)
	path.add_agents([make_arrow(AMBER), make_arrow(SKY)])
	set_info("지점을 지날 때 marker_reached(marker_name, node)")


func _make_gate(path: CatPathFollower3D, marker: StringName, color: Color) -> void:
	var gate := Node3D.new()
	add_child(gate)
	var at := path.markers[marker]
	gate.look_at_from_position(path.get_point_at(at), path.get_point_at(at) + path.get_direction_at(at))
	var material := make_material(Color(0.4, 0.45, 0.58))
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.0
	_gates[marker] = material
	for part: Array in [[Vector3(0.18, 1.9, 0.18), Vector3(-0.95, 0.95, 0)], [Vector3(0.18, 1.9, 0.18), Vector3(0.95, 0.95, 0)], [Vector3(2.08, 0.18, 0.18), Vector3(0, 1.9, 0)]]:
		var bar := BoxMesh.new()
		bar.size = part[0]
		bar.material = material
		make_mesh(bar, gate).position = part[1]


func _on_marker_reached(marker: StringName, _node: Node3D) -> void:
	_gates[marker].emission_energy_multiplier = 2.2
	set_info("marker_reached(「%s」, node)" % marker)


func _step(_time: float) -> void:
	for marker in _gates:
		_gates[marker].emission_energy_multiplier *= 0.95
