extends Node3D
## 3D 쇼케이스 씬 공통 베이스. 카메라·조명·바닥·캡션을 만들고, 시간(t)에 따라 _step을 호출한다.
## DURATION은 각 씬 스크립트의 const이며 tools/record_cat_path_follower.sh가 녹화 길이로 읽는다.

const SIZE := Vector2(1280, 720)
const BELT: Texture2D = preload("res://demo/cat_path_follower/textures/belt.png")
const AMBER := Color("ffb13b")
const SKY := Color("8fd3ff")

var caption_text := ""
var t := 0.0
var camera: Camera3D
var _ui: CanvasLayer
var _info: Label
var _stage := -1


func _ready() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.15, 0.17, 0.23)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.82, 1.0)
	environment.ambient_light_energy = 0.6
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	plane.material = make_material(Color(0.2, 0.23, 0.32))
	make_mesh(plane, self).position.y = -0.6
	camera = Camera3D.new()
	camera.fov = 40.0
	add_child(camera)
	camera.look_at_from_position(Vector3(0, 10.5, 13.5), Vector3(0, 0.3, 0.4))
	_ui = CanvasLayer.new()
	add_child(_ui)
	_info = make_label("", Rect2(0, SIZE.y - 70.0, SIZE.x, 50), 26, Color(0.62, 0.8, 0.95))
	_build()
	make_label(caption_text, Rect2(0, 28, SIZE.x, 60), 44, Color.WHITE)


## 서브클래스가 오버라이드한다.
func _build() -> void:
	pass


func _step(_time: float) -> void:
	pass


func _process(delta: float) -> void:
	t += delta
	_step(t)


func set_info(s: String) -> void:
	_info.text = s


## 시간 t가 경계 목록 중 몇 번째 구간인지(0부터). 구간이 그대로면 -1.
func enter_stage(bounds: Array[float]) -> int:
	var idx := 0
	for b in bounds:
		if t >= b:
			idx += 1
	if idx == _stage:
		return -1
	_stage = idx
	return idx


func make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func make_mesh(mesh: Mesh, parent: Node) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	parent.add_child(instance)
	return instance


## 앞(-Z)이 뾰족한 화살. 원점이 밑면이다.
func make_arrow(color: Color) -> Node3D:
	var arrow := Node3D.new()
	add_child(arrow)
	var prism := PrismMesh.new()
	prism.size = Vector3(0.8, 1.3, 0.3)
	prism.material = make_material(color)
	var body := make_mesh(prism, arrow)
	body.rotation.x = -PI * 0.5
	body.position.y = 0.2
	var fin := BoxMesh.new()
	fin.size = Vector3(0.1, 0.5, 0.4)
	fin.material = make_material(color.lightened(0.4))
	make_mesh(fin, arrow).position = Vector3(0, 0.55, 0.4)
	return arrow


func make_ribbon(path: CatPathFollower3D, texture: Texture2D, band: float) -> CatPathRibbon3D:
	var ribbon := CatPathRibbon3D.new()
	ribbon.texture = texture
	ribbon.width = band
	path.add_child(ribbon)
	return ribbon


func make_label(txt: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Apple SD Gothic Neo", "Noto Sans CJK KR", "Malgun Gothic"])
	font.font_weight = 700
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = rect.position
	l.size = rect.size
	_ui.add_child(l)
	return l
