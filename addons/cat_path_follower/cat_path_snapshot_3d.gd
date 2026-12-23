@tool
class_name CatPathSnapshot3D
extends Resource
## CatPathFollower3D 경로 형태 하나를 저장한 것. 닫힌 경로인지는 curve.closed에 들어 있다.

@export var snapshot_name: String = ""
@export var curve: Curve3D
