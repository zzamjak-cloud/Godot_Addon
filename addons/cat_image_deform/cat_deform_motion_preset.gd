@tool
class_name CatDeformMotionPreset
extends Resource
## 핀 하나의 반복 움직임. 이동량을 핀 반경에 대한 비율로 적으므로 크기가 다른 그림에도 그대로 쓸 수 있다.

## 가장 멀리 갔을 때의 이동(핀 반경 = 1). 기본 자세를 중심으로 양쪽으로 오간다.
@export var offset: Vector2 = Vector2.ZERO:
	set(value):
		offset = value
		emit_changed()

## 가장 많이 돌았을 때의 각도(도).
@export_range(-90.0, 90.0, 0.1, "suffix:°") var rotation: float = 0.0:
	set(value):
		rotation = value
		emit_changed()

## 가장 커졌을 때 늘어나는 비율. (0.1, -0.1)이면 가로로 퍼지며 납작해진다.
@export var scale: Vector2 = Vector2.ZERO:
	set(value):
		scale = value
		emit_changed()

## 한 번 오가는 시간(초).
@export_range(0.1, 10.0, 0.01, "or_greater", "suffix:s") var period: float = 2.0:
	set(value):
		period = maxf(value, 0.01)
		emit_changed()
