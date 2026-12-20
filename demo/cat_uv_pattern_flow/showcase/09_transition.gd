extends "res://demo/cat_uv_pattern_flow/showcase/showcase_base.gd"

const DURATION := 8.0
const STEP := 2.0
const AREA := Rect2(90, 120, 1100, 500)
const ROOMS := [["5b8cff", "9b5cff"], ["ff8a5c", "ff4f8b"], ["2fd6a3", "1f8fd0"], ["ffd75e", "ff9a3d"]]
## 시트 칸, 덮는 색, 순서, 각도, 최대 배율, 설명
const CUTS := [
	[Vector2(0, 0), "ffc93c", 0, 0.0, 3.6, "별 · order = SWEEP, sweep_angle = 0°"],
	[Vector2(1, 0), "fff1dc", 1, 0.0, 3.0, "하트 · order = CENTER"],
	[Vector2(2, 0), "1b2033", 0, 45.0, 4.0, "발바닥 · order = SWEEP, sweep_angle = 45°"],
	[Vector2(1, 2), "ff8fd0", 0, 90.0, 2.4, "꽃 · order = SWEEP, sweep_angle = 90°"],
]

var _flow: CatUVPatternFlow
var _cover: TextureRect
var _cut: CatUVPatternTransition
var _room_label: Label
var _room := -1


func _build() -> void:
	caption_text = "무늬 전환 — CatUVPatternTransition"
	var room := make_texture_rect(DOTS, AREA)
	_flow = CatUVPatternFlow.new()
	_flow.uv_rect = Rect2(Vector2.ZERO, AREA.size / DOT_TILE)
	_flow.color_mode = CatUVPatternFlow.ColorMode.GRADIENT
	room.add_child(_flow)
	_room_label = make_label("", Rect2(AREA.position + Vector2(0, 170), Vector2(AREA.size.x, 160)), 110, Color.WHITE)
	_cover = make_texture_rect(AtlasTexture.new(), AREA)
	_cut = CatUVPatternTransition.new()
	_cut.cell_size = 110.0
	_cut.duration = 0.65
	_cut.covered.connect(_on_covered)
	_cover.add_child(_cut)
	_show_room(0)


func _step(time: float) -> void:
	var i := int((time + STEP - 0.5) / STEP) - 1
	if i <= _room or i >= CUTS.size():
		return
	_room = i
	var cut: Array = CUTS[i]
	var frame := SHEET.get_size() / 3.0
	var shape := AtlasTexture.new()
	shape.atlas = SHEET
	shape.region = Rect2(cut[0] * frame, frame)
	_cover.texture = shape
	_cut.color = Color(cut[1])
	_cut.order = cut[2]
	_cut.sweep_angle = cut[3]
	_cut.max_scale = cut[4]
	set_info(cut[5])
	_cut.play_in()


func _on_covered() -> void:
	_show_room((_room + 1) % ROOMS.size())
	_cut.play_out()


func _show_room(i: int) -> void:
	_flow.gradient_start = Color(ROOMS[i][0])
	_flow.gradient_end = Color(ROOMS[i][1])
	_room_label.text = "화면 %d" % (i + 1)
