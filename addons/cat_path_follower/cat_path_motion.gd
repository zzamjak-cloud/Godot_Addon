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

const NO_MARKERS: Array[StringName] = []

## 경과량. 0~1은 가는 중, 1~2는 되돌아오는 중(YOYO).
var elapsed: float = 0.0
var agents: Array[Agent] = []

## 진행 시간(0~1).
var time: float:
	get:
		return elapsed if elapsed <= 1.0 else 2.0 - elapsed
	set(v):
		elapsed = v if elapsed <= 1.0 else 2.0 - v


class Agent:
	var node: Node
	# 음수면 앞의 노드와 간격이 벌어질 때까지 출발점에서 기다리는 중이다.
	var elapsed: float = 0.0
	var progress: float = 0.0


func reset() -> void:
	elapsed = 0.0


func step(dt: float, duration: float, loop_type: LoopType) -> Event:
	var returning := get_travel_loop_type(loop_type) == LoopType.YOYO and elapsed >= 1.0
	elapsed += dt / maxf(duration, _MIN_DURATION)
	if returning:
		if elapsed < 2.0:
			return Event.NONE
		elapsed = minf(elapsed - 2.0, 1.0)
		return Event.LOOPED
	if elapsed < 1.0:
		return Event.NONE
	match loop_type:
		LoopType.RESTART:
			# 넘친 시간을 버리면 바퀴마다 조금씩 느려져 리본 흐름과 어긋난다.
			elapsed = fposmod(elapsed, 1.0)
			return Event.LOOPED
		LoopType.YOYO:
			elapsed = minf(elapsed, 2.0)
			return Event.LOOPED
	elapsed = 1.0
	return Event.COMPLETED


## 되돌아오는 도중에 loop_type이 바뀌어도 출발점까지는 되돌아온다.
func get_travel_loop_type(loop_type: LoopType) -> LoopType:
	return LoopType.YOYO if elapsed > 1.0 else loop_type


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


func add_agent(node: Node, elapsed: float) -> Agent:
	var agent := find_agent(node)
	if agent == null:
		agent = Agent.new()
		agent.node = node
		agents.append(agent)
	agent.elapsed = elapsed
	return agent


## 에이전트의 시간을 진행시키고 진행 시간(0~1)을 돌려준다.
static func step_agent(agent: Agent, dt: float, duration: float, loop_type: LoopType) -> float:
	agent.elapsed += dt / maxf(duration, _MIN_DURATION)
	return _fold(agent.elapsed, loop_type)


## 끝없이 늘어나는 경과량을 진행 시간(0~1)으로 접는다.
static func _fold(elapsed: float, loop_type: LoopType) -> float:
	if elapsed <= 0.0:
		return 0.0
	match loop_type:
		LoopType.RESTART: return fposmod(elapsed, 1.0)
		LoopType.YOYO: return pingpong(elapsed, 1.0)
	return minf(elapsed, 1.0)


## 경과량이 from에서 to로 늘어나는 동안 지나간 지점의 이름을 지나간 순서대로 돌려준다. from 자체는 이미 지나간 것으로 본다.
static func find_crossed(markers: Dictionary, from: float, to: float, loop_type: LoopType, curve: Curve, offset: float, is_loop: bool) -> Array[StringName]:
	# 매 프레임 불리므로 지나간 지점이 있을 때만 배열을 만든다.
	var hits: Variant = null
	if loop_type == LoopType.NONE:
		to = minf(to, 1.0)
	# 한 번에 여러 바퀴를 돌아도 지점마다 최근 한 바퀴 것만 알린다.
	from = maxf(maxf(from, 0.0), to - (2.0 if loop_type == LoopType.YOYO else 1.0))
	while from < to:
		var lap := floorf(from)
		var end := minf(to, lap + 1.0)
		var a := from - lap
		var b := end - lap
		if loop_type == LoopType.YOYO and int(lap) % 2 == 1:
			a = 1.0 - a
			b = 1.0 - b
		if curve != null:
			a = curve.sample(a)
			b = curve.sample(b)
		if not is_loop:
			a = clampf(a + offset, 0.0, 1.0)
			b = clampf(b + offset, 0.0, 1.0)
		for marker: StringName in markers:
			var m: float = markers[marker]
			if is_loop:
				# offset을 a·b에 더하면 바퀴 끝과 다음 바퀴 시작이 반올림으로 어긋난다.
				m = fposmod(m - offset, 1.0)
			if not _is_crossed(m, a, b, is_loop):
				continue
			if hits == null:
				hits = []
			var distance := (m - a) * signf(b - a)
			hits.append([lap * 4.0 + (fposmod(distance, 1.0) if is_loop else distance), marker])
		from = end
	if hits == null:
		return NO_MARKERS
	if hits.size() > 1:
		hits.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var crossed: Array[StringName] = []
	for hit: Array in hits:
		crossed.append(hit[1])
	return crossed


static func _is_crossed(m: float, a: float, b: float, is_loop: bool) -> bool:
	if is_loop:
		return floorf(b - m) > floorf(a - m) if b > a else ceilf(a - m) > ceilf(b - m)
	return a < m and m <= b if b > a else b <= m and m < a


## 해제된 노드를 목록에서 뺀다.
func prune_agents() -> void:
	for i in range(agents.size() - 1, -1, -1):
		if not is_instance_valid(agents[i].node):
			agents.remove_at(i)
