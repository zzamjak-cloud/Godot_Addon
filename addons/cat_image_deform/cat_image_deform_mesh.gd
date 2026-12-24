@tool
@icon("icons/cat_image_deform_mesh.svg")
class_name CatImageDeformMesh
extends TextureRect
## 퍼펫 핀으로 변형되는 TextureRect(UI용). 자식 CatDeformPin의 position을 움직이면 이미지가 부드럽게 따라온다.
## stretch_mode는 STRETCH_TILE을 뺀 모두를 지원한다.

@export_group("메시")
## 가로 분할 수. 모바일은 8 이하를 권장한다.
@export_range(2, 32) var subdivision_x: int = 8:
	set(value):
		subdivision_x = clampi(value, 2, 32)
		mark_bind_dirty()

## 세로 분할 수. 깃발처럼 한 방향으로만 휘면 8×2 같은 비대칭 분할이 가볍다.
@export_range(2, 32) var subdivision_y: int = 8:
	set(value):
		subdivision_y = clampi(value, 2, 32)
		mark_bind_dirty()

## 감쇠 지수. 클수록 핀 가까이만 움직인다.
@export_range(0.5, 4.0, 0.01) var falloff_power: float = 2.0:
	set(value):
		falloff_power = clampf(value, 0.5, 4.0)
		mark_bind_dirty()

## SMOOTH는 반경 안만 부드럽게 끌어당기고, RIGID는 모양을 유지하며 그림 전체가 핀을 따라간다.
@export var deform_mode: CatPinDeformCore.Mode = CatPinDeformCore.Mode.SMOOTH:
	set(value):
		deform_mode = value
		mark_bind_dirty()

## 격자를 불투명한 부분에 맞추고 빈 칸을 버린다. 핀의 거리도 그림을 따라 재므로 꼬리와 몸처럼 떨어진 부위가 덜 끌려간다.
@export var fit_to_alpha: bool = true:
	set(value):
		fit_to_alpha = value
		mark_bind_dirty()

## 움직임이 거의 같게 유지되는 만큼 정점을 줄인다. 분할이 16 이상이거나 RIGID일 때 켜면 가볍다. 처음 한 번 준비하는 시간이 늘어난다.
@export var simplify_mesh: bool = false:
	set(value):
		simplify_mesh = value
		mark_bind_dirty()

@export_group("모션")
## 핀의 모션과 스프링을 재생한다. 화면 밖에 있거나 숨겨진 동안에는 저절로 쉰다.
@export var motion_playing: bool = true:
	set(value):
		motion_playing = value
		update_motion_state()

## 모션 속도 배율.
@export_range(0.0, 4.0, 0.01, "or_greater") var motion_speed: float = 1.0

## 모션이 흐른 시간(초). 같은 캐릭터를 여럿 놓을 때 서로 다르게 넣으면 동작이 겹치지 않는다.
var motion_time: float = 0.0
## 에디터에서 모션을 미리 본다. 저장되지 않는다.
var motion_preview: bool = false:
	set(value):
		motion_preview = value
		update_motion_state()

var _core := CatPinDeformCore.new(self)
var _on_screen: bool = false


func _ready() -> void:
	update_motion_state()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
		update_motion_state()


func _process(delta: float) -> void:
	motion_time += delta * motion_speed
	_core.queue_deform(delta)


func _draw() -> void:
	_watch_screen(is_motion_running() and _core.needs_process())
	if texture == null or stretch_mode == STRETCH_TILE:
		return
	var source := Rect2(Vector2.ZERO, texture.get_size())
	if stretch_mode == STRETCH_KEEP_ASPECT_COVERED:
		var visible_size := size / _get_cover_scale()
		source = Rect2((source.size - visible_size) * 0.5, visible_size)
	if _core.draw(texture, get_local_rect(), source, flip_h, flip_v):
		# 기본 그리기를 지울 때 자르기 설정도 함께 지워진다.
		RenderingServer.canvas_item_set_clip(get_canvas_item(), clip_contents)


## 그림이 닿을 수 있는 영역을 렌더러에 알린다. 메시를 제자리에서 고치므로 렌더러가 스스로 알 수 없다(내부용).
func apply_bounds(bounds: Rect2) -> void:
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(Vector2.ZERO, size) if clip_contents else bounds)


func _set(property: StringName, _value: Variant) -> bool:
	if property == &"stretch_mode":
		update_configuration_warnings.call_deferred()
	return false


func _get_configuration_warnings() -> PackedStringArray:
	if stretch_mode == STRETCH_TILE:
		return ["Stretch Mode가 Tile이면 핀 변형이 적용되지 않습니다."]
	return []


## 이미지가 놓이는 영역(로컬 좌표). stretch_mode에 따라 노드 크기와 다를 수 있다.
func get_local_rect() -> Rect2:
	if texture == null:
		return Rect2(Vector2.ZERO, size)
	var image_size := texture.get_size()
	match stretch_mode:
		STRETCH_KEEP:
			return Rect2(Vector2.ZERO, image_size)
		STRETCH_KEEP_CENTERED:
			return Rect2((size - image_size) * 0.5, image_size)
		STRETCH_KEEP_ASPECT, STRETCH_KEEP_ASPECT_CENTERED:
			image_size *= minf(size.x / image_size.x, size.y / image_size.y)
			return Rect2((size - image_size) * 0.5 if stretch_mode == STRETCH_KEEP_ASPECT_CENTERED else Vector2.ZERO, image_size)
	return Rect2(Vector2.ZERO, size)


## 핀을 추가한다. at은 이 노드의 로컬 좌표이고 그 자리가 기본 자세가 된다. radius가 0 이하면 짧은 변의 1/3.
func add_pin(at: Vector2, radius: float = 0.0) -> CatDeformPin:
	var pin := create_pin(at, radius)
	add_child(pin)
	return pin


## 네 모서리에 핀을 놓는다. 순서: 왼쪽 위, 오른쪽 위, 왼쪽 아래, 오른쪽 아래.
func add_corner_pins() -> Array[CatDeformPin]:
	var added: Array[CatDeformPin] = []
	for corner in get_corners():
		added.append(add_pin(corner))
	return added


## 핀을 트리에서 떼고 해제한다.
func remove_pin(pin: CatDeformPin) -> void:
	remove_child(pin)
	pin.queue_free()


## 자식 핀 목록(트리 순서).
func get_pins() -> Array[CatDeformPin]:
	return _core.collect_pins()


## 현재 핀 위치를 새 기본 자세로 삼는다. 핀의 회전과 크기는 처음 값으로 되돌린다.
func rebind_pins() -> void:
	for pin in get_pins():
		pin.rest_position = pin.position
		pin.rotation = 0.0
		pin.scale = Vector2.ONE


## 가중치를 다음 그리기 때 다시 계산한다. 핀 속성과 분할 수를 바꾸면 자동으로 호출된다.
func mark_bind_dirty() -> void:
	_core.mark_dirty()


## 스프링을 가라앉힌다. 이미지를 순간 이동시킨 뒤에 부르면 출렁이지 않는다.
func reset_springs() -> void:
	_core.reset_springs()


## 핀이 움직였을 때 이번 프레임 끝에 한 번 변형한다. 핀이 자동으로 호출한다.
func queue_deform() -> void:
	_core.queue_deform()


## 모션이나 스프링이 지금 적용되는지.
func is_motion_running() -> bool:
	return motion_preview if Engine.is_editor_hint() else motion_playing


## 모션을 계산할 필요가 있을 때만 _process를 켠다. 관련 속성을 바꾸면 자동으로 호출된다.
func update_motion_state() -> void:
	if not is_inside_tree():
		return
	var wanted := is_motion_running() and _core.needs_process()
	_watch_screen(wanted)
	set_process(wanted and _on_screen and is_visible_in_tree())
	_core.queue_deform()


## 화면에 들어오고 나가는 것을 렌더러가 알려 준다.
func _watch_screen(enabled: bool) -> void:
	var area := get_local_rect()
	RenderingServer.canvas_item_set_visibility_notifier(get_canvas_item(), enabled, area.grow(area.size.length() * 0.25), _set_on_screen.bind(true), _set_on_screen.bind(false))


func _set_on_screen(on_screen: bool) -> void:
	_on_screen = on_screen
	if on_screen:
		_core.reset_springs()
	set_process(on_screen and is_motion_running() and is_visible_in_tree() and _core.needs_process())


## 핀을 만들기만 한다(에디터의 Undo용). 보통은 add_pin()을 쓴다.
func create_pin(at: Vector2, radius: float = 0.0) -> CatDeformPin:
	return _core.create_pin(get_local_rect(), at, radius)


## get_local_rect()의 네 모서리.
func get_corners() -> PackedVector2Array:
	var rect := get_local_rect()
	return [rect.position, Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), rect.end]


func _get_cover_scale() -> float:
	var image_size := texture.get_size()
	return maxf(size.x / image_size.x, size.y / image_size.y)
