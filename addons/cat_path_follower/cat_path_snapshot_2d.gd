@tool
class_name CatPathSnapshot2D
extends Resource
## CatPathFollower2D 경로 형태 하나를 저장한 것.

@export var snapshot_name: String = ""
@export var curve: Curve2D
@export var is_loop: bool = false
