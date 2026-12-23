extends Node2D
## 쇼케이스 씬 공통 베이스. 배경·캡션·값 표시줄·경로 선·움직일 도형을 만들고, 시간(t)에 따라 _step을 호출한다.
## DURATION은 각 씬 스크립트의 const이며 tools/record_cat_path_follower.sh가 녹화 길이로 읽는다.

const SIZE := Vector2(1280, 720)
const BODY: Texture2D = preload("res://demo/cat_path_follower/textures/part_chainsaw_body.png")
const TOOTH: Texture2D = preload("res://demo/cat_path_follower/textures/part_chainsaw_tooth.png")
const BELT: Texture2D = preload("res://demo/cat_path_follower/textures/belt.png")
const AMBER := Color("ffb13b")
const SKY := Color("8fd3ff")
const GREEN := Color("8eef97")
const PINK := Color("ff7fa8")

var caption_text := ""
var t := 0.0
var font: SystemFont
var _info: Label
var _stage := -1


func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Apple SD Gothic Neo", "Noto Sans CJK KR", "Malgun Gothic"])
	font.font_weight = 700
	var bg := ColorRect.new()
	bg.color = Color(0.15, 0.17, 0.23)
	bg.size = SIZE
	add_child(bg)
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


## points는 화면 좌표. smooth면 relax_path로 곡선을 만든다. draw_line이면 경로를 선으로 보여 준다.
func make_path(at: Vector2, points: Array[Vector2] = [], smooth: bool = true, draw_line: bool = true) -> CatPathFollower2D:
	var path := CatPathFollower2D.new()
	path.position = at
	add_child(path)
	for p in points:
		path.add_point(p)
	if smooth:
		path.relax_path()
	if draw_line:
		var line := Line2D.new()
		line.width = 5.0
		line.default_color = Color(1, 1, 1, 0.28)
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		path.add_child(line)
		var refresh := func() -> void: line.points = path.sample_polyline(8.0)
		path.path_changed.connect(refresh)
		refresh.call()
	return path


## 정점을 따라다니는 점을 그린다.
func show_points(path: CatPathFollower2D, color: Color = Color.WHITE) -> void:
	var dots := Node2D.new()
	path.add_child(dots)
	dots.draw.connect(func() -> void:
		for i in path.point_count:
			dots.draw_circle(path.get_point_position_local(i), 10.0, color if i > 0 else GREEN, true, -1.0, true))
	path.path_changed.connect(dots.queue_redraw)


## 진행 방향(+x)을 가리키는 화살 모양.
func make_arrow(color: Color, factor: float = 1.0) -> Node2D:
	var shape := PackedVector2Array([Vector2(30, 0), Vector2(-20, -21), Vector2(-9, 0), Vector2(-20, 21)])
	var arrow := Node2D.new()
	arrow.scale = Vector2(factor, factor)
	arrow.draw.connect(func() -> void:
		arrow.draw_colored_polygon(shape, color)
		var outline := shape.duplicate()
		outline.append(shape[0])
		arrow.draw_polyline(outline, color.lightened(0.4), 3.0, true))
	add_child(arrow)
	return arrow


func make_ribbon(path: CatPathFollower2D, texture: Texture2D, band: float) -> CatPathRibbon2D:
	var ribbon := CatPathRibbon2D.new()
	ribbon.texture = texture
	ribbon.width = band
	path.add_child(ribbon)
	return ribbon


func make_label(txt: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = rect.position
	l.size = rect.size
	add_child(l)
	return l
