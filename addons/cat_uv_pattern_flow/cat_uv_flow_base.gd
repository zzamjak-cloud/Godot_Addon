@tool
@abstract
class_name CatUVFlowBase
extends CatUVEffectBase
## UV 흐름 노드의 공통 베이스. 재생 상태를 관리한다.

@export_group("재생")
## 트리에 들어올 때마다 처음부터 자동 재생한다(에디터에서는 재생하지 않음).
@export var play_on_ready: bool = true

@export_group("Editor Preview")
@export_tool_button("미리보기 재생") var _preview_play: Callable = play
@export_tool_button("미리보기 정지") var _preview_stop: Callable = stop

var is_playing: bool:
	get:
		return _is_playing

var _is_playing: bool = false


@abstract func _reset_flow() -> void
## dt초만큼 흐름을 진행시킨다.
@abstract func advance(dt: float) -> void


func _needs_process() -> bool:
	return true


func play() -> void:
	_is_playing = true
	_update_process()


## 위치를 유지한 채 멈춘다.
func pause() -> void:
	_is_playing = false
	_update_process()


## 멈추고 흐름을 처음으로 되돌린다.
func stop() -> void:
	pause()
	_reset_flow()
	_apply_all()


func _enter_tree() -> void:
	super()
	_reset_flow()
	_apply_all()
	_is_playing = play_on_ready and not Engine.is_editor_hint()
	_update_process()


func _ready() -> void:
	# _process를 재정의한 노드는 엔진이 _ready 직전에 처리를 켜므로 다시 맞춘다.
	_update_process()


func _exit_tree() -> void:
	pause()
	super()


func _process(delta: float) -> void:
	advance(delta)


func _update_process() -> void:
	set_process(_is_playing and _needs_process())
