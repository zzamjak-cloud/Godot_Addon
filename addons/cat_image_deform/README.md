# CAT Image Deform

필요: Godot 4.7+ · GDScript (다른 애드온 의존 없음)

Unity용 ImageDeform 패키지를 Godot으로 옮긴 애드온입니다.
그림 한 장에 핀을 꽂고 핀을 움직이면 그림이 메시로 나뉘어 부드럽게 따라 변형됩니다. 파츠를 나누거나 스프라이트 시트를 그리지 않고도 숨쉬기, 꼬리 흔들기, 날갯짓 같은 움직임을 만들 수 있습니다.

![characters](../../docs/media/cat_image_deform/01_characters.gif)

기능별 시연 영상과 사용법: **[기능 소개 페이지](https://zzamjak-cloud.github.io/Godot_Addon/cat_image_deform/)**

## 설치

`addons/cat_image_deform` 폴더를 프로젝트의 `addons/`에 복사합니다. 설치 도구를 쓰는 방법은 [루트 README](../../README.md#설치)를 보세요.
노드는 `class_name`으로 등록되므로 플러그인을 켜지 않아도 동작합니다. **핀 편집 모드와 인스펙터 도구를 쓰려면 프로젝트 설정 > 플러그인에서 CAT Image Deform을 켭니다.**

## 빠른 시작

1. `CatSpriteDeformMesh`(2D) 또는 `CatImageDeformMesh`(UI)를 추가하고 `Texture`에 투명 배경 그림을 넣습니다.
2. 인스펙터의 **핀 편집 모드**를 누르고 그림을 클릭해 핀을 꽂습니다. 움직일 곳(머리·꼬리 끝)과 고정할 곳(발)에 하나씩 꽂습니다.
3. 핀 편집 모드를 끄고 핀을 끌어 봅니다. 그림이 따라 변형됩니다.
4. 핀마다 모션 프리셋을 고르면 바로 움직입니다(인스펙터의 **모션 미리보기**로 확인). 직접 만들려면 `AnimationPlayer`에서 핀의 `position`에 키를 찍습니다.

```gdscript
var cat := CatSpriteDeformMesh.new()
cat.texture = preload("res://cat.png")
add_child(cat)

cat.add_pin(Vector2(0, 180), 170.0)              # 발: 움직이지 않으므로 그 자리를 붙잡는다
var head := cat.add_pin(Vector2(0, -90), 190.0)  # 위치(노드 로컬), 반경
var tween := create_tween().set_loops()
tween.tween_property(head, "position", head.rest_position + Vector2(14, 6), 1.0)
tween.tween_property(head, "position", head.rest_position, 1.0)
```

## 노드 구성

| 노드 | 바탕 | 역할 | Unity 원본 |
|---|---|---|---|
| `CatSpriteDeformMesh` | `Sprite2D` | 2D 이미지 변형 | `SpriteDeformMesh` |
| `CatImageDeformMesh` | `TextureRect` | UI 이미지 변형 | `ImageDeformMesh` |
| `CatDeformPin` | `Node2D` | 핀. 위 두 노드의 **직접 자식**으로 둔다 | `DeformPin` + 자식 Transform |
| `CatDeformMotionPreset` | `Resource` | 핀 하나의 반복 움직임 | (없음) |
| `CatPinDeformCore` | (내부) | 격자·가중치 계산 | `PinDeformCore` |

기존 `Sprite2D`나 `TextureRect`에는 씬 트리의 **타입 변경**으로 바꿔 끼울 수 있습니다.

## 핀

![pins](../../docs/media/cat_image_deform/02_pins.gif)

| `CatDeformPin` 속성 | 기본 | 설명 |
|---|---|---|
| `position` | | 핀의 현재 위치. 이 값을 애니메이션한다 |
| `rest_position` | (0, 0) | 변형이 없는 기본 자세 위치. `position`과의 차이만큼 그림이 끌려간다 |
| `radius` | 100 | 영향 반경(부모 로컬 px). `add_pin()`과 편집 모드에서는 짧은 변의 1/3 |

| `rotation` / `scale` | 0 / (1, 1) | 반경 안의 그림을 돌리거나 키운다 |

![rotate scale](../../docs/media/cat_image_deform/09_rotate_scale.gif)

![radius falloff](../../docs/media/cat_image_deform/03_radius_falloff.gif)

가중치는 `(1 - 거리 / radius) ^ falloff_power`이고, 한 정점의 가중치 합이 1을 넘을 때만 정규화합니다. 그래서 반경 가장자리에서 변형이 자연스럽게 0이 됩니다.

## 모션 프리셋

![motion presets](../../docs/media/cat_image_deform/07_motion_presets.gif)

핀마다 프리셋을 고르면 키를 찍지 않아도 움직입니다. `addons/cat_image_deform/presets/`에 9개가 있습니다: `breathe` `nod` `sway` `tail` `hair` `wing` `float` `jelly` `flag`

| `CatDeformPin` 속성 | 기본 | 설명 |
|---|---|---|
| `motion_preset` | 없음 | `CatDeformMotionPreset`. 비우면 움직이지 않는다 |
| `motion_strength` | 1 | 세기 |
| `motion_delay` | 0 | 늦게 시작하는 정도(한 주기 = 1). 핀마다 조금씩 다르게 두면 따라오는 느낌이 난다 |
| `motion_mirror` | false | 좌우 뒤집기. 양쪽 날개 중 하나에 켠다 |

프리셋을 직접 만들 때는 `CatDeformMotionPreset` 리소스에 `offset`(핀 반경 = 1), `rotation`(도), `scale`(늘어나는 비율), `period`(초)를 넣습니다.

| 변형 노드 멤버 | 기본 | 설명 |
|---|---|---|
| `motion_playing` | true | 모션과 스프링 재생 |
| `motion_speed` | 1 | 모션 속도 배율 |
| `motion_time` | 0 | 모션이 흐른 시간. 같은 캐릭터를 여럿 놓을 때 서로 다르게 넣으면 동작이 겹치지 않는다 |

모션과 스프링은 핀의 `position`을 바꾸지 않고 그 위에 더해집니다. 그래서 `AnimationPlayer`, `Tween`과 함께 쓸 수 있습니다.

## 스프링

![spring](../../docs/media/cat_image_deform/08_spring.gif)

`spring_enabled`를 켜면 노드가 움직일 때 핀이 늦게 따라오며 출렁입니다. 꼬리, 머리카락, 망토에 켭니다.

| `CatDeformPin` 속성 | 기본 | 설명 |
|---|---|---|
| `spring_enabled` | false | 스프링 켜기 |
| `spring_frequency` | 2.5 | 초당 출렁이는 횟수. 작을수록 늘어진다 |
| `spring_damping` | 0.3 | 가라앉는 정도(0~1) |

핀은 반경의 80%까지만 벌어집니다. 노드를 순간 이동시킨 뒤에는 `reset_springs()`를 부릅니다.

## 변형 노드 (공통)

![subdivision](../../docs/media/cat_image_deform/04_subdivision.gif)

| 멤버 | 기본 | 설명 |
|---|---|---|
| `subdivision_x` / `subdivision_y` | 8 / 8 | 메시 분할 수(2~32) |
| `falloff_power` | 2.0 | 감쇠 지수(0.5~4). 클수록 핀 가까이만 움직인다 |
| `deform_mode` | `SMOOTH` | `SMOOTH`: 핀 둘레만 부드럽게 / `RIGID`: 모양을 지키며 전체가 따라감 |
| `fit_to_alpha` | true | 격자를 불투명한 부분에 맞추고, 핀의 거리를 그림을 따라 잰다 |
| `simplify_mesh` | false | 움직임이 거의 같게 유지되는 만큼 정점을 줄인다. 분할 16 이상이나 `RIGID`에서 켠다 |
| `add_pin(at, radius = 0)` | | 핀 추가. `radius`가 0이면 짧은 변의 1/3 |
| `add_corner_pins()` | | 네 모서리에 핀 추가(왼쪽 위, 오른쪽 위, 왼쪽 아래, 오른쪽 아래) |
| `remove_pin(pin)` | | 핀 삭제 |
| `get_pins()` | | 핀 목록 |
| `rebind_pins()` | | 현재 핀 위치를 새 기본 자세로 삼는다 |
| `get_local_rect()` | | 이미지가 놓이는 영역 |

`create_pin()`, `get_corners()`, `mark_bind_dirty()`는 에디터 도구용입니다.

![rigid](../../docs/media/cat_image_deform/10_rigid.gif)

`RIGID`는 강체 MLS(Schaefer 2006) 방식입니다. 핀이 2개 이상일 때 의미가 있고, 이동에는 `radius`를 쓰지 않습니다. 정점마다 가까운 핀을 더 많이 따릅니다. 회전과 크기는 두 방식 모두 `radius` 안에서만 작용합니다.

![alpha fit](../../docs/media/cat_image_deform/11_alpha_fit.gif)

`fit_to_alpha`는 부위 사이에 빈 칸이 하나 이상 있을 때 둘을 나눕니다. 간격이 좁으면 분할을 늘리거나 핀 반경을 줄입니다. 실행 중에 내용이 바뀌는 텍스처(`ViewportTexture` 등)는 전체 격자로 그립니다.

![simplify](../../docs/media/cat_image_deform/12_simplify.gif)

`simplify_mesh`는 촘촘한 격자로 가중치를 구한 뒤, 없어도 움직임이 거의 같은 정점을 지웁니다. 핀 둘레처럼 급하게 휘는 곳만 촘촘하게 남습니다. 핀 하나를 반경의 40%까지 옮기거나 20도 돌릴 때의 차이를 그림 긴 변의 0.5% 이내로 묶습니다. 여러 핀을 더 크게 움직이면 차이가 조금 커집니다(예제 캐릭터에서 최대 7px).

| 고양이, M1 Pro | 정점 | 변형 계산 |
|---|---|---|
| 8×8 `SMOOTH` | 76 → 61 | 6 → 5µs |
| 16×16 `SMOOTH` | 246 → 99 | 14 → 7µs |
| 32×32 `SMOOTH` | 838 → 150 | 44 → 9µs |
| 16×16 `RIGID` | 246 → 92 | 122 → 46µs |

기본 8×8에서는 이득이 거의 없어 기본값은 꺼짐입니다. 핀 구성이 바뀔 때마다 줄이는 시간(8×8 10~20ms, 16×16 40~70ms, 32×32 100~140ms)이 더 들므로, 실행 중에 핀을 꽂는 노드에는 켜지 않는 편이 좋습니다. 같은 그림과 핀 구성은 한 번만 계산합니다.

## 핀 편집 모드

| 조작 | 편집 모드 | 일반 모드 |
|---|---|---|
| 이미지 클릭 | 핀 추가 | — |
| 핀 드래그 | 핀을 다시 배치(기본 자세도 함께 이동) | 이미지 변형. 놓으면 그 핀이 선택되어 바로 키를 찍을 수 있다 |
| Ctrl(Cmd)+핀 클릭 | 핀 삭제 | — |

인스펙터에는 중앙 핀, 4코너 핀, 재바인드, 모션 미리보기와 핀별 반경·모션 프리셋·스프링·선택·삭제가 있습니다. 미리보기는 저장되지 않으며 다른 노드를 고르면 꺼집니다. 분할이 8×8을 넘거나 핀이 8개를 넘으면 경고가 나옵니다.

## UI 이미지

![ui](../../docs/media/cat_image_deform/05_ui.gif)

- `stretch_mode`는 `Tile`을 뺀 모두를 지원합니다. `Tile`이면 경고를 띄우고 변형 없이 그립니다.
- `clip_contents`를 켜면 노드 영역 밖으로 나간 부분이 잘립니다.
- 핀 위치는 왼쪽 위 기준 px입니다. 노드 크기가 바뀌어도 핀은 따라 움직이지 않으므로, 크기를 바꾸고 싶으면 `scale`을 씁니다.

## 실행 중에 쓰기

![runtime](../../docs/media/cat_image_deform/06_runtime.gif)

```gdscript
var pin := cat.add_pin(cat.to_local(get_global_mouse_position()), 120.0)
var home := pin.position
var tween := create_tween()
tween.tween_property(pin, "position", home + Vector2(80, -30), 0.3)
tween.tween_property(pin, "position", home, 1.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
tween.tween_callback(cat.remove_pin.bind(pin))
```

`to_local()`은 `CatSpriteDeformMesh`에서 씁니다. UI에서는 `get_local_mouse_position()`을 씁니다.

## 잘 만드는 요령

- 움직이지 않을 곳에도 핀을 꽂습니다. 움직이는 핀의 반경이 겹치는 곳에서 고정 핀이 버텨 줍니다.
- 꼬리, 날개, 머리카락이 몸과 떨어져 있는 그림이 잘 맞습니다. 옆의 얼굴이나 몸이 함께 찌그러지면 핀 반경부터 줄입니다.
- 핀마다 시간을 조금씩 늦추면 따라오는 느낌이 납니다.
- `SMOOTH`에서 핀을 반경의 절반 넘게 움직이면 그림이 접히거나 심하게 늘어납니다. 크게 움직일 때는 반경을 키우거나 `RIGID`를 씁니다.
- 눈 깜빡임: 눈 감은 그림을 같은 크기로 준비해 `texture`(또는 시트의 `frame`)를 0.1초쯤 바꿉니다. 핀은 그대로라 움직임이 이어집니다. 그림이 한 장뿐이면 눈에 작은 핀을 꽂고 `scale.y`를 줄입니다. 이때는 반쯤 감은 눈까지만 됩니다.
- 좌우를 뒤집을 때는 `flip_h` 대신 `scale.x = -1`을 씁니다. `flip_h`는 그림만 뒤집고 핀은 그대로 둡니다.
- 작게 줄여 그리는 그림은 임포트에서 밉맵을 켜고 `texture_filter`를 `Linear Mipmap`으로 둡니다.

## 동작 방식과 비용

- 핀이 하나라도 있으면 노드의 기본 그리기를 지우고 변형된 메시를 그립니다. 핀이 없으면 원래 노드와 똑같이 그립니다.
- 핀이 움직인 프레임에만 계산하고, 다시 그리지 않고 메시의 정점 버퍼만 제자리에서 고칩니다. 그릴 때마다 삼각형을 새로 등록하는 방식과 비교한 시험(100개, M1 Pro)에서 스크립트와 등록 시간이 약 1.9ms에서 0.7ms로 줄었습니다.
- `_process`는 모션이나 스프링이 있을 때만 켜지고, 화면 밖이거나 숨긴 동안에는 꺼집니다. `AnimationPlayer`나 `Tween`으로 움직이는 핀은 화면 밖에서도 계산합니다.
- 가중치는 핀 구성, 반경, 분할, 그림 영역이 바뀔 때만 계산하고, 그림과 핀이 같은 노드끼리 함께 씁니다. 텍스처는 한 번만 읽습니다.
- 변형 계산(M1 Pro, 핀 8개): 8×8 약 0.02ms, 16×16 약 0.04ms, 32×32 약 0.15ms. `RIGID`는 각각 약 0.09ms, 0.22ms, 0.8ms.
- 가중치 계산(핀 8개): 8×8 약 3ms, 16×16 약 8~10ms, 32×32 약 35~40ms. 그림을 처음 읽을 때 2~3ms가 더 듭니다. 큰 분할은 로딩 중에 만들어 둡니다.
- 캐릭터 100개(8×8, 핀 6개가 모두 움직임, Compatibility 렌더러, M1 Pro): 멈춤 1.6ms, `AnimationPlayer` 3.9ms, 모션 5.0ms, 모션+스프링 5.7ms, 모션+스프링+`RIGID` 10.2ms, 화면 밖 0.8ms(프레임 시간). 다시 재려면 `tests/cat_image_deform/bench_many.gd`를 실행합니다.
- 모바일에서는 측정하지 않았습니다. 8×8 이하, 핀 3~8개를 권장합니다.
- 한 방향으로만 휘는 그림(깃발, 배너)은 8×2처럼 나누면 가볍습니다.

## 원본(Unity)과의 차이

| Unity | Godot |
|---|---|
| `Image` / `RawImage` + `ImageDeformMesh` | `CatImageDeformMesh` 노드 하나 |
| `SpriteRenderer` + `SpriteDeformMesh`(숨김 MeshRenderer) | `CatSpriteDeformMesh` 노드 하나 |
| `Pin_N` 자식 Transform + `DeformPin` 목록 | `CatDeformPin` 노드 |
| `Anchored Position` / `Position` 키 | `position` 키 |
| `RebindPins()` / `MarkBindDirty()` | `rebind_pins()` / `mark_bind_dirty()` |
| `Pins`, `ResolvePin(i)` | `get_pins()`, `get_pins()[i]` |
| `PinDeformUpdateManager` | 없음(핀이 움직이면 알림을 받아 메시를 고침) |

- **좌표**: Godot은 y가 아래로 증가합니다. Unity 값을 옮길 때 y 부호를 바꾸고, 스프라이트는 단위(Unit)를 px로 바꿉니다. `TextureRect`는 왼쪽 위가 원점입니다.
- `NotifyPinMoved()`, `InvalidatePinCaches()`는 필요 없어 없앴습니다.
- 핀 이름은 자유롭게 바꿔도 됩니다. 원본은 이름으로 핀을 찾았습니다.
- 원본의 핀 스탬프 연출은 없습니다. 찍힐 위치와 반경을 미리 보여 주는 고스트 핀은 있습니다.
- 원본에 없던 기능: 핀 회전·크기, 모션 프리셋, 스프링, `RIGID` 변형, 그림에 맞춘 메시(`fit_to_alpha`), 정점 줄이기(`simplify_mesh`). 원본과 똑같은 격자로 쓰려면 `fit_to_alpha`를 끕니다.

## 샘플 영상

`docs/media/cat_image_deform/`에 기능별 MP4와 GIF가 있습니다. 다시 만들려면 `tools/record_cat_image_deform.sh [씬이름]`을 실행합니다. 씬은 `demo/cat_image_deform/showcase/`에 있습니다.
`demo/cat_image_deform/characters/`에는 "그림 한 장 + 핀 + idle 애니메이션" 예제 씬 8개가 있습니다. 데모 캐릭터 그림은 AI로 생성했습니다.

## 라이선스

MIT — [LICENSE](LICENSE). Unity 원본 ImageDeform은 GPL-3.0-only이며, 같은 저작자가 이 이식본을 MIT로 배포합니다.
