# CAT Path Follower

필요: Godot 4.7+ · GDScript (다른 애드온 의존 없음)

Unity용 [PathFollower](https://github.com/zzamjak-cloud/PathFollower) 패키지를 Godot으로 옮긴 애드온입니다.
베지어 경로를 따라 노드를 움직이고, 경로를 실행 중에 바꾸거나 다른 모양으로 변하게 하며, 경로를 따라 흐르는 타일 띠(컨베이어 벨트, 체인)를 그립니다. 2D·UI 전용 노드와 3D 전용 노드가 따로 있고, 사용법은 같습니다.

![conveyor](../../docs/media/cat_path_follower/09_conveyor.gif) ![conveyor 3d](../../docs/media/cat_path_follower/12_conveyor_3d.gif)

기능별 시연 영상과 사용법: **[기능 소개 페이지](https://zzamjak-cloud.github.io/Godot_Addon/cat_path_follower/)**

## 설치

`addons/cat_path_follower` 폴더를 프로젝트의 `addons/`에 복사합니다. 설치 도구를 쓰는 방법은 [루트 README](../../README.md#설치)를 보세요.
노드는 플러그인을 켜지 않아도 동작합니다. 인스펙터의 경로 도구 버튼을 쓰려면 프로젝트 설정에서 플러그인을 켭니다.

## 빠른 시작

에디터: `CatPathFollower2D`를 추가하고 뷰포트 위쪽의 Path2D 도구로 정점을 편집한 뒤, `target`에 움직일 노드를 지정합니다. `target`은 경로의 자식이 아니어도 됩니다.

```gdscript
var path := CatPathFollower2D.new()
add_child(path)
path.set_circle(200.0)
path.target = $Player          # Node2D 또는 Control
path.duration = 3.0
path.follow_rotation = true    # play_on_ready = true 이면 자동으로 움직인다

var ribbon := CatPathRibbon2D.new()
ribbon.texture = preload("res://belt.png")
path.add_child(ribbon)
```

3D에서는 이름 끝만 `3D`로 바꿉니다. 거리 단위는 m입니다.

```gdscript
var path := CatPathFollower3D.new()
add_child(path)
path.set_circle(4.0)           # 바닥(XZ 평면)에 원
path.target = $Player3D
path.follow_rotation = true
path.keep_upright = true       # 걷는 캐릭터: 경사에서도 세운 채
path.use_model_front = true    # 모델의 앞이 +Z일 때
```

## 노드 구성

| 2D·UI | 3D | 역할 | Unity 원본 |
|---|---|---|---|
| `CatPathFollower2D` (`Path2D`) | `CatPathFollower3D` (`Path3D`) | 경로 데이터, `target`·에이전트 이동, 스냅샷 | `PathFollower`, `PathPoint` |
| `CatPathRibbon2D` (`Node2D`) | `CatPathRibbon3D` (`MeshInstance3D`) | 경로 노드의 자식. 경로를 따라 타일 띠를 그림 | `PathRibbon` |
| `CatPathSnapshot2D` (`Resource`) | `CatPathSnapshot3D` (`Resource`) | 저장한 경로 모양 하나 | `PathSnapshot` |

아래 이동·에이전트·편집·스냅샷 설명은 2D와 3D에 똑같이 적용됩니다. 3D에서 다른 점은 [3D 노드](#3d-노드)에 모았습니다.

## 이동

![follow](../../docs/media/cat_path_follower/01_follow.gif) ![loop type](../../docs/media/cat_path_follower/02_loop_type.gif)

| 속성 | 기본 | 설명 |
|---|---|---|
| `is_loop` | false | 마지막 정점과 첫 정점을 잇는 닫힌 경로 |
| `target` | 없음 | 움직일 노드. `Control`은 중심이 경로 위에 놓임 |
| `duration` | 5.0 | 경로 전체를 이동하는 시간(초) |
| `speed` | 0 | 이동 속도(2D px/s, 3D m/s, 노드 로컬 기준). 0보다 크면 `duration` 대신 쓰며 경로 길이가 바뀌어도 속도가 같음 |
| `movement_curve` | 없음 | 시간에 따른 위치 비율(`Curve`). 비우면 등속 |
| `start_offset` | 0 | 시작 위치(0~1) |
| `follow_rotation` | false | 진행 방향으로 회전(에이전트 포함) |
| `loop_type` | `RESTART` | `NONE` / `RESTART` / `YOYO` |
| `play_on_ready` | true | 자동 시작 |

| 멤버 | 설명 |
|---|---|
| `play()` / `pause()` / `stop()` | 재생 / 위치를 유지하고 멈춤 / 멈추고 처음으로 |
| `set_progress(t)` | 진행 시간 지정(0~1). 이징과 오프셋 적용 전 값 |
| `advance(dt)` | 직접 시간을 진행시킴 |
| `get_lap_time()` | 경로를 한 번 지나는 시간(초) |
| `progress`, `is_playing` | 경로 위 현재 위치(0~1), 재생 중인지(읽기 전용) |
| `completed` | `NONE`에서 끝에 도달했을 때 신호 |
| `looped` | 한 바퀴마다(`YOYO`는 방향이 바뀔 때마다) 신호 |

![speed](../../docs/media/cat_path_follower/15_speed.gif)

`speed`와 `movement_curve`를 함께 쓰면 `speed`는 평균 속도가 됩니다.

`NONE`으로 끝난 뒤 다시 재생하려면 `stop()` 다음에 `play()`를 부릅니다.

## 에이전트

![agents](../../docs/media/cat_path_follower/06_agents.gif) ![agent spacing](../../docs/media/cat_path_follower/14_agent_spacing.gif)

여러 노드를 각자 등록한 시점부터 같은 경로로 보냅니다. `play()`·`pause()`와 상관없이 움직입니다.

| 멤버 | 설명 |
|---|---|
| `add_agent(node, start = 0)` | 등록. `start`는 출발할 진행 시간(0~1). 이미 있으면 다시 시작 |
| `add_agents(nodes, spacing = 0)` | 여러 노드를 한 줄로 등록. 첫 노드가 맨 앞. `spacing`은 노드 사이 거리(px, m), 0이면 경로 전체에 고르게 |
| `remove_agent(node)` / `clear_agents()` | 등록 해제. 해제된 노드는 자동으로 빠짐 |
| `get_agent_progress(node)`, `agent_count` | 현재 위치(없으면 -1), 등록된 수 |

- 열린 경로나 `YOYO`에서 `spacing`을 주면 뒤쪽 노드는 출발점에서 기다렸다가 차례로 나갑니다.
- 간격은 등록할 때의 경로 길이로 계산하므로, 그 뒤 경로가 길어지면 간격도 함께 벌어집니다. `movement_curve`가 있으면 위치에 따라 간격이 달라집니다.

## 이벤트 지점

![markers](../../docs/media/cat_path_follower/16_markers.gif)

경로 위 지점에 이름을 붙여 두면 `target`이나 에이전트가 지날 때 신호를 받습니다. 소리, 문 열기, 공격 판정 등에 씁니다.

```gdscript
path.markers = {&"문": 0.3, &"출구": 0.9}     # 이름: 경로 길이의 비율(0~1)
path.marker_reached.connect(func(marker_name: StringName, node: Node) -> void:
    if marker_name == &"문":
        door.open())
```

- 인스펙터의 `markers`에서도 편집하며 뷰포트에 위치가 표시됩니다. 코드에서는 `set_marker(name, position)`, `remove_marker(name)`도 씁니다.
- `YOYO`에서는 되돌아올 때도 알립니다. `set_progress()`로 옮길 때는 알리지 않습니다.
- 열린 경로의 0 지점은 출발점이라 `RESTART`에서 알리지 않습니다. 한 바퀴를 알려면 `looped`를 씁니다.

## 경로 만들기와 편집

![shapes](../../docs/media/cat_path_follower/03_shapes.gif) ![edit tools](../../docs/media/cat_path_follower/04_edit_tools.gif) ![runtime edit](../../docs/media/cat_path_follower/05_runtime_edit.gif)

| 메서드 | 설명 |
|---|---|
| `set_circle(radius, segments = 4)` | 원. 오른쪽에서 시작 |
| `set_polygon(sides, radius, angle_degrees = 0, corner_roundness = 0)` | 정다각형. 위쪽에서 시작 |
| `set_star(points, outer_radius, inner_radius, angle_degrees = 0)` | 별. 위쪽에서 시작 |
| `expand_path(amount)` | 무게중심에서 밀어냄(음수 = 줄임) |
| `rotate_path(angle_degrees, indices = [])` | 무게중심 기준 회전(양수 = 시계 방향) |
| `scale_path(factor, indices = [])` | 무게중심 기준 배율 |
| `relax_path()` / `relax_point(i)` | 핸들을 이웃 정점에 맞춰 부드럽게 |
| `add_point(p)` / `insert_point(i, p)` / `set_point_position(i, p)` | 정점 추가·삽입·이동(**전역 좌표**) |
| `set_point_handles(i, in, out)` | 핸들 지정(정점 기준 상대 좌표) |
| `remove_point(i)` / `clear_points()` / `set_points(curve)` | 삭제 / 비우기 / 다른 `Curve2D`를 복사해 교체 |

모양의 중심은 노드 원점이며, 만들면 `is_loop`가 켜집니다. `add_point()`의 핸들은 0(직선)이므로 곡선이 필요하면 `relax_path()`를 부릅니다.

조회: `get_point_at(t)`·`get_direction_at(t)`(전역, t는 길이 비율), `get_path_length()`, `point_count`, `get_point_global_position(i)`, `get_point_position_local(i)`, `sample_polyline(interval)`. 경로가 바뀌면 `path_changed` 신호가 옵니다.

## 스냅샷과 모핑

![morphing](../../docs/media/cat_path_follower/07_morphing.gif)

```gdscript
path.set_star(5, 250.0, 110.0)      # 정점 10개
path.save_as_snapshot("별")
path.set_circle(200.0, 10)          # 정점 수를 맞춘다
path.rotate_path(-90.0)             # 시작점도 위쪽으로 맞춘다
path.save_as_snapshot("원")
path.switch_to_snapshot(0)          # morphing_duration(기본 0.5초) 동안 변한다
path.switch_to_snapshot(1, 0.0)     # 즉시
```

- 정점 수가 다르면 즉시 바뀝니다. 시작점이 다르면 모양이 돌면서 변합니다.
- `overwrite_snapshot(i)`, `remove_snapshot(i)`, `get_snapshot(i)`, `snapshots`, `current_snapshot_index`, `is_morphing`.
- 모핑 중에 정점을 편집하면 모핑이 취소됩니다.

## 타일 띠 (CatPathRibbon2D)

![ribbon](../../docs/media/cat_path_follower/08_ribbon.gif)

| 속성 | 기본 | 설명 |
|---|---|---|
| `texture` | 없음 | 이어 붙일 그림. 가로가 진행 방향, 위쪽이 진행 방향의 왼쪽(모양 생성 경로에서는 바깥쪽) |
| `width` | 0 | 두께(px). 0 = 텍스처 높이 |
| `tile_length` | 0 | 타일 길이(px). 0 = 두께에 맞춰 비율 유지 |
| `flip_x` / `flip_y` | false | 그림 뒤집기 |
| `sample_interval` | 10 | 곡선을 나누는 간격(px) |
| `enable_scroll` | true | 닫힌 경로에서 물체와 같은 속도(`duration` 또는 `speed`)로 흐름 |
| `invert_scroll` | false | 반대로 흐름 |

- 닫힌 경로에서는 이음매가 맞게 타일 길이를 조금 조정합니다. 실제 값은 `effective_tile_length`입니다.
- 스크롤은 부모의 `play()`·`pause()`와 상관없이 흐릅니다. 멈추려면 `enable_scroll`을 끕니다.
- 색은 `modulate`로 바꿉니다. `AtlasTexture`도 됩니다.
- 뾰족한 모서리에서는 그림이 비스듬히 늘어납니다. 벨트에는 둥근 경로가 어울립니다.
- `material`을 바꾸면 스크롤과 아틀라스 반복이 동작하지 않습니다. 직접 쓰는 셰이더에서는 `shaders/cat_path_ribbon_2d.gdshader`의 `ribbon_scroll`·`ribbon_region`을 그대로 선언해 씁니다.

## 3D 노드

![follow 3d](../../docs/media/cat_path_follower/10_follow_3d.gif) ![tilt](../../docs/media/cat_path_follower/11_tilt_3d.gif) ![morphing 3d](../../docs/media/cat_path_follower/13_morphing_3d.gif)

`CatPathFollower3D`에만 있거나 2D와 다른 것:

| 멤버 | 설명 |
|---|---|
| `target` | `Node3D` |
| `follow_rotation` | 진행 방향을 바라봄. 경사와 정점 기울기(tilt)도 따름. 노드 크기는 유지 |
| `keep_upright` (false) | 몸을 세운 채 좌우로만 돎 |
| `use_model_front` (false) | 모델의 앞이 +Z일 때 켬. 끄면 -Z가 앞 |
| `is_loop` | `curve.closed`와 같은 값. Path3D 도구의 "곡선 닫기"와 연동 |
| `set_point_tilt(i, angle_degrees)` | 정점에서 경로를 옆으로 기울임 |
| `get_up_at(t)` | 경로 위 지점의 위쪽 방향(전역) |
| `set_circle` / `set_polygon` / `set_star` | 바닥(XZ 평면)에 생성. 원은 +X, 다각형과 별은 앞쪽(-Z)에서 시작. 위에서 볼 때 시계 방향으로 진행 |
| `rotate_path(angle_degrees, indices = [], axis = UP)` | 양수 = 위에서 볼 때 **반시계 방향**(`Node3D.rotate`와 같음). 세우려면 `axis`에 `Vector3.RIGHT` |

`CatPathRibbon3D`는 조명과 그림자를 받는 메시 띠입니다.

| 속성 | 기본 | 설명 |
|---|---|---|
| `texture` | 없음 | 이어 붙일 그림. 방향은 2D와 같음. `AtlasTexture`는 안 됨 |
| `base_material` | 없음 | 거칠기·발광·색을 정하는 바탕 머티리얼. 복제해서 씀. 비우면 양면, 투명 그림은 알파 시저 |
| `width` | 1.0 | 폭(m) |
| `tile_length` | 0 | 타일 길이(m). 0 = 비율 유지 |
| `sample_interval` | 0.25 | 곡선을 나누는 간격(m) |
| `flip_x`, `flip_y`, `enable_scroll`, `invert_scroll` | | 2D와 같음 |

- 띠는 두께가 없는 면입니다. `mesh`는 자동으로 만들어지고 씬에 저장되지 않습니다.
- `base_material`을 지정하면 양면 표시와 투명 처리도 그 머티리얼의 설정을 따릅니다.

## 에디터

- 정점 추가·이동·삭제, 핸들 편집, 곡선 위 삽입은 Godot의 Path2D·Path3D 도구를 씁니다. 2D의 닫힌 경로는 그 도구의 "곡선 닫기" 대신 `is_loop`를 켭니다.
- 플러그인을 켜면 인스펙터 위쪽에 모양 생성, 확대·축소, 회전, 배율, 부드럽게, 스냅샷 버튼이 나옵니다. 모두 Undo됩니다.
- **▶ 미리보기**는 실행하지 않고 움직임을 보여 줍니다. 미리보기 중 스냅샷 「적용」을 누르면 모핑을 볼 수 있습니다. 정지하거나 씬을 저장하면 경로와 `target`이 원래대로 돌아갑니다.

## 동작 방식

- 경로는 노드의 로컬 좌표입니다. `target`이 움직여도 경로는 그대로이고, 노드를 옮기면 경로도 함께 움직입니다.
- 실행하면 노드마다 곡선을 복제해 가지므로, 한 인스턴스의 경로를 바꿔도 다른 인스턴스는 그대로입니다. 다른 노드의 경로를 가져올 때는 `b.curve = a.curve` 대신 `b.set_points(a.curve)`를 씁니다.
- 이동·모핑·에이전트가 없으면 `_process`를 끕니다. 스크롤은 셰이더(3D는 머티리얼) 값 하나만 바꾸고, 띠 모양은 경로가 바뀔 때만 다시 만듭니다.
- 모핑 중에는 띠를 매 프레임 다시 만듭니다. 긴 띠 여러 개를 동시에 모핑한다면 `sample_interval`을 키웁니다.
- 멈춘 상태에서 코드로 `curve`를 통째로 바꿨다면 `mark_dirty()`를 부릅니다.

## 원본(Unity)과의 차이

| Unity | Godot |
|---|---|
| 움직이는 오브젝트에 붙이는 컴포넌트 | 고정된 경로 노드 + `target` |
| `List<PathPoint>` | `Path2D.curve`(`Curve2D`) |
| `handleIn` / `handleOut`(절대 좌표) | `get_point_in/out`(정점 기준 상대 좌표) |
| `GetPoint` / `SetPoint` | `curve.get_point_*` / `set_point_position`, `set_point_handles` |
| `PathToWorld` / `WorldToPath` | `to_global()` / `to_local()` |
| `AnimationCurve` | `Curve` |
| `OnComplete` / `OnLoop` | `completed` / `looped` |
| `PathVersion` | `path_changed` 신호 |
| 자식 SpriteRenderer·Image의 Sprite, Size, Color | `texture`, `width`, `modulate` |
| `samplesPerUnit`, `manualSamples` | `sample_interval` |

- **등속 이동**: 원본의 t는 정점 순번 기준이라 정점 간격에 따라 속도가 달라집니다. 이 애드온의 t는 길이 비율입니다. 그래서 간격을 고르게 맞추던 `ResamplePathUniform`(정점 균일화)은 없앴습니다.
- **단위와 방향**: 2D에서는 1유닛을 100px로 옮깁니다. y는 아래가 +, 회전은 시계 방향이 +입니다.
- **스크롤 방향**: 원본은 기본값에서 진행 방향의 반대로 흐르고 `flipX`가 방향도 바꿉니다. 여기서는 진행 방향으로 흐르며 `flip_x`와 무관합니다.
- **모양의 중심**: 원본은 오브젝트의 현재 위치, 여기서는 노드 원점입니다.
- `AddPoint`의 기본 핸들(좌우 1유닛)은 0으로 바꿨습니다. `ClearPoints`는 기본 경로로 되돌리지 않고 비웁니다.
- `isBroken`은 Path2D 편집기의 핸들 미러 옵션이 대신합니다.
- UI/Sprite 모드 구분, 서브 Canvas, 폴백 셰이더, Wrap Mode 설정은 필요 없어 없앴습니다.
- **3D**: 원본의 회전과 리본은 2D 기준입니다. 3D 노드는 이 애드온에서 새로 만들었습니다.
- 에디터의 "선택 정점만 회전·배율"은 버튼이 없습니다. 코드에서 `indices`로 지정합니다.
- 원본의 SceneView 단축키(P·R·Alt 클릭 등)는 Path2D 도구로 대신합니다.

## 샘플 영상

`docs/media/cat_path_follower/`에 기능별 MP4와 GIF가 있습니다. 다시 만들려면 `tools/record_cat_path_follower.sh [씬이름]`을 실행합니다. 씬은 `demo/cat_path_follower/showcase/`에 있습니다.

`intro.mp4`는 소개 페이지용 영상입니다. 음악: ["Pool" by KV](https://www.free-stock-music.com/kv-pool.html), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), 발췌·재편집·음량 조정.

## 라이선스

MIT — [LICENSE](LICENSE)
