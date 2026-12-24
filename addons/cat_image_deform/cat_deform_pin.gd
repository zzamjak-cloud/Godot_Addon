@tool
@icon("icons/cat_deform_pin.svg")
class_name CatDeformPin
extends Node2D
## 퍼펫 핀. CatSpriteDeformMesh·CatImageDeformMesh의 직접 자식으로 두고 position·rotation·scale을 움직이면 이미지가 따라 변형된다.
## 모션과 스프링은 이 노드의 position을 바꾸지 않고 그 위에 더해진다. 그래서 키 애니메이션과 함께 쓸 수 있다.

## 변형이 없는 기본 자세의 위치(부모 로컬 좌표). 현재 position과의 차이만큼 이미지가 끌려간다.
@export var rest_position: Vector2 = Vector2.ZERO:
	set(value):
		rest_position = value
		_mark_bind_dirty()

## 영향 반경(부모 로컬 px). 회전과 크기는 이 안에서만 작용한다.
@export_range(0.1, 1000.0, 0.1, "or_greater", "suffix:px") var radius: float = 100.0:
	set(value):
		radius = maxf(value, 0.0001)
		_mark_bind_dirty()

@export_group("모션", "motion_")
## 반복 움직임. presets/ 폴더의 것을 쓰거나 새로 만든다. 비우면 움직이지 않는다.
@export var motion_preset: CatDeformMotionPreset:
	set(value):
		motion_preset = value
		_update_running()

## 움직임의 세기.
@export_range(-3.0, 3.0, 0.01, "or_greater", "or_less") var motion_strength: float = 1.0

## 늦게 시작하는 정도(한 주기 = 1). 핀마다 조금씩 다르게 두면 따라오는 느낌이 난다.
@export_range(0.0, 1.0, 0.01) var motion_delay: float = 0.0

## 좌우를 뒤집는다. 양쪽 날개처럼 짝을 이루는 핀 중 하나에 켠다.
@export var motion_mirror: bool = false

@export_group("스프링", "spring_")
## 켜면 이미지가 움직일 때 핀이 늦게 따라오며 출렁인다.
@export var spring_enabled: bool = false:
	set(value):
		spring_enabled = value
		_update_running()

## 초당 출렁이는 횟수. 작을수록 늘어지고 클수록 단단하다.
@export_range(0.3, 10.0, 0.01, "suffix:Hz") var spring_frequency: float = 2.5

## 출렁임이 가라앉는 정도. 0이면 거의 멈추지 않고, 1이면 출렁이지 않고 따라온다.
@export_range(0.0, 1.0, 0.01) var spring_damping: float = 0.3

# 스프링 상태(월드 좌표). CatPinDeformCore가 읽고 쓴다.
var _spring_ready: bool = false
var _spring_position: Vector2
var _spring_velocity: Vector2

var _host: CanvasItem


func _init() -> void:
	set_notify_local_transform(true)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
			if _host != null:
				_host.queue_deform()
		NOTIFICATION_PARENTED:
			var parent := get_parent()
			_host = parent if parent is CatSpriteDeformMesh or parent is CatImageDeformMesh else null
			_spring_ready = false
		NOTIFICATION_UNPARENTED:
			_host = null


func _mark_bind_dirty() -> void:
	if _host != null:
		_host.mark_bind_dirty()


func _update_running() -> void:
	_spring_ready = false
	if _host != null:
		_host.update_motion_state()
