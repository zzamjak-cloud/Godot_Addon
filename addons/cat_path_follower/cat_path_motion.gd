@tool
extends RefCounted
## 2D·3D 경로 노드가 함께 쓰는 시간 진행(루프·이징·에이전트). 좌표는 다루지 않는다.

enum LoopType {
	NONE,     ## 끝에서 멈춘다
	RESTART,  ## 처음부터 다시 간다
	YOYO,     ## 되돌아온다
}
enum Event { NONE, LOOPED, COMPLETED }

const _MIN_DURATION := 0.0001

var time: float = 0.0
var agents: Array[Agent] = []

var _forward: bool = true


class Agent:
	var node: Node
	var elapsed: float = 0.0
	var progress: float = 0.0


func reset() -> void:
	time = 0.0
	_forward = true


func step(dt: float, duration: float, loop_type: LoopType) -> Event:
	time += dt / maxf(duration, _MIN_DURATION) * (1.0 if _forward else -1.0)
	if time >= 1.0:
		match loop_type:
			LoopType.RESTART:
				# 넘친 시간을 버리면 바퀴마다 조금씩 느려져 리본 흐름과 어긋난다.
				time = fposmod(time, 1.0)
				return Event.LOOPED
			LoopType.YOYO:
				time = maxf(2.0 - time, 0.0)
				_forward = false
				return Event.LOOPED
		time = 1.0
		return Event.COMPLETED
	if time <= 0.0 and not _forward:
		time = minf(-time, 1.0)
		_forward = true
		return Event.LOOPED
	return Event.NONE


static func to_progress(t: float, curve: Curve, offset: float, is_loop: bool) -> float:
	var p := (curve.sample(t) if curve != null else t) + offset
	if is_loop and (p >= 1.0 or p < 0.0):
		return fposmod(p, 1.0)
	return clampf(p, 0.0, 1.0)


func find_agent(node: Node) -> Agent:
	for agent in agents:
		if is_instance_valid(agent.node) and agent.node == node:
			return agent
	return null


func add_agent(node: Node) -> Agent:
	var agent := find_agent(node)
	if agent == null:
		agent = Agent.new()
		agent.node = node
		agents.append(agent)
	agent.elapsed = 0.0
	return agent


## 에이전트의 시간을 진행시키고 진행 시간(0~1)을 돌려준다.
static func step_agent(agent: Agent, dt: float, duration: float, loop_type: LoopType) -> float:
	agent.elapsed += dt / maxf(duration, _MIN_DURATION)
	match loop_type:
		LoopType.RESTART: return fposmod(agent.elapsed, 1.0)
		LoopType.YOYO: return pingpong(agent.elapsed, 1.0)
	return minf(agent.elapsed, 1.0)


## 해제된 노드를 목록에서 뺀다.
func prune_agents() -> void:
	for i in range(agents.size() - 1, -1, -1):
		if not is_instance_valid(agents[i].node):
			agents.remove_at(i)
