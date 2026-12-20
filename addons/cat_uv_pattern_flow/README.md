# CAT UV Pattern Flow

필요: Godot 4.7+ · GDScript (다른 애드온 의존 없음)

Unity용 [UVPatternFlow](https://github.com/zzamjak-cloud/UVPatternFlow) 패키지를 Godot으로 옮긴 애드온입니다.
`TextureRect`나 `Sprite2D`에 자식 노드를 하나 붙이면 텍스처 무늬가 흐르고 회전합니다. 배경 무늬, 무한 스크롤, 아이콘 벽지에 씁니다.

![scroll](../../docs/media/cat_uv_pattern_flow/01_scroll.gif)

기능별 시연 영상과 사용법: **[기능 소개 페이지](https://zzamjak-cloud.github.io/Godot_Addon/cat_uv_pattern_flow/)**

## 설치

`addons/cat_uv_pattern_flow` 폴더를 프로젝트의 `addons/`에 복사합니다. 설치 도구를 쓰는 방법은 [루트 README](../../README.md#설치)를 보세요.
노드는 `class_name`으로 등록되므로 플러그인을 켜지 않아도 동작합니다.

## 빠른 시작

에디터: `TextureRect`에 텍스처를 넣고 `Expand Mode = Ignore Size`, `Stretch Mode = Scale`로 둔 뒤, 자식으로 `CatUVPatternFlow`를 추가합니다.

```gdscript
var rect := TextureRect.new()
rect.texture = preload("res://pattern.png")
rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
rect.size = Vector2(1280, 720)
add_child(rect)

var flow := CatUVPatternFlow.new()
flow.uv_rect = Rect2(Vector2.ZERO, rect.size / rect.texture.get_size())   # 무늬를 원래 크기로 반복
flow.scroll_speed = Vector2(0.2, 0.0)
rect.add_child(flow)          # play_on_ready = true 이면 자동 재생
```

## 노드 구성

| 노드 | 붙이는 위치 | 역할 | Unity 원본 |
|---|---|---|---|
| `CatUVPatternFlow` | `TextureRect`·`Sprite2D` 자식 | 무늬 스크롤·타일링·회전 | `UVPatternFlow` |
| `CatUVSheetGridFlow` | `TextureRect`·`Sprite2D` 자식 | 시트 그리드 + 무작위 프레임 교체 + 스크롤 | `UVSheetGridFlow` |
| `CatUVPatternTransition` | `TextureRect`·`Sprite2D` 자식 | 무늬 모양으로 화면을 덮고 걷는 전환 | — |
| `CatUVEffectBase`, `CatUVFlowBase` | (추상) | 공통 머티리얼 처리, 공통 재생 | — |

부모 하나에는 셋 중 하나만 붙입니다.

## 공통 (흐름 노드 재생)

| 멤버 | 설명 |
|---|---|
| `play_on_ready` | 트리에 들어올 때마다 처음부터 자동 재생(기본 true) |
| `play()` / `pause()` / `stop()` | 재생 / 위치를 유지하고 멈춤 / 멈추고 처음으로 |
| `is_playing` | 재생 중인지(읽기 전용) |
| `advance(dt)` | 직접 시간을 진행시킨다 |

인스펙터의 **미리보기 재생 / 정지** 버튼으로 실행하지 않고 확인할 수 있습니다.

## CatUVPatternFlow

![tiling](../../docs/media/cat_uv_pattern_flow/02_tiling.gif) ![rotation](../../docs/media/cat_uv_pattern_flow/03_rotation.gif)

| 속성 | 기본 | 설명 |
|---|---|---|
| `scroll_speed` | (0.1, 0) | 초당 UV 이동량. 양수면 무늬가 왼쪽(x)·위쪽(y)으로 흐름 |
| `uv_rect` | (0, 0, 1, 1) | 크기 = 타일링 수, 위치 = 기본 오프셋 |
| `rotation` | 0 | 무늬 각도(도). 양수 = 시계 방향 |
| `rotation_speed` | 0 | 초당 회전 각도 |
| `aspect_compensation` | true | 정사각형이 아닌 영역에서 회전할 때 찌그러짐 보정 |

메서드: `set_offset(offset)`, `reset_offset()`(재생 상태 유지).
변환 순서는 왜곡 → 회전(중심 기준) → 타일링 → 오프셋입니다. 스크롤은 회전된 무늬의 축을 따라 흐릅니다.

### 간격과 카메라 연동

![tile gap](../../docs/media/cat_uv_pattern_flow/11_tile_gap.gif) ![camera follow](../../docs/media/cat_uv_pattern_flow/12_camera_follow.gif)

| 속성 | 기본 | 설명 |
|---|---|---|
| `tile_gap` | (0, 0) | 무늬 사이 간격(무늬 한 장 대비). 무늬 크기는 그대로이고 사이는 투명 |
| `camera_follow` | (0, 0) | 현재 `Camera2D`를 따라 흐르는 정도. 0 = 화면에 고정, 1 = 월드와 같은 속도 |

- `tile_gap`은 아이콘처럼 한 장 안에서 끝나는 그림에 씁니다. 가장자리에서 이어지는 무늬는 이음매에서 잘려 보입니다.
- `camera_follow`는 `CanvasLayer`에 둔 화면 고정 배경에 씁니다. 재생 중일 때만 따라가고 카메라 확대율은 반영하지 않습니다.

### 왜곡

![distort](../../docs/media/cat_uv_pattern_flow/10_distort.gif)

| 속성 | 기본 | 설명 |
|---|---|---|
| `wave_amplitude` | 0 | 물결로 출렁이는 폭(px). 0이면 끔 |
| `wave_length` | 240 | 물결 하나의 길이(px) |
| `wave_speed` | 0.5 | 초당 물결이 지나가는 횟수 |
| `twirl` | 0 | 가운데를 비트는 각도(도). 가장자리로 갈수록 약해짐. 150°를 넘으면 무늬가 길게 늘어남 |

### 색

![gradient](../../docs/media/cat_uv_pattern_flow/08_gradient.gif)

| 속성 | 기본 | 설명 |
|---|---|---|
| `color_mode` | `TEXTURE` | `GRADIENT`면 텍스처를 모양으로만 쓰고 그라데이션 배경까지 함께 그림 |
| `gradient_start` / `gradient_end` | 파랑 / 보라 | 시작 색, 끝 색 |
| `gradient_angle` | 90 | 색이 변하는 방향(도). 0 = 왼쪽→오른쪽, 90 = 위→아래 |
| `pattern_shade` | 0.25 | 무늬를 바탕보다 밝게(+)·어둡게(-) |

흰 무늬(투명 배경)나 흑백 무늬(불투명) 한 장이면 색 테마를 바꿔 가며 쓸 수 있습니다.

## CatUVPatternTransition

![transition](../../docs/media/cat_uv_pattern_flow/09_transition.gif)

부모 텍스처의 알파를 모양으로 씁니다. 화면 전체를 덮는 `TextureRect`에 별·하트 같은 그림을 넣고 자식으로 붙입니다.

```gdscript
# 씬이 바뀌어도 남는 오토로드 CanvasLayer에 둔다
func change_scene(path: String) -> void:
	transition.play_in()
	await transition.covered
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	transition.play_out()
```

| 멤버 | 기본 | 설명 |
|---|---|---|
| `play_in()` / `play_out()` | | 덮기 / 걷기 |
| `covered` / `uncovered` | | 다 덮였을 때 / 다 걷혔을 때 오는 신호 |
| `set_covered(bool)` | | 재생 없이 덮거나 걷은 상태로 둠 |
| `color` | 남색 | 덮는 색 |
| `cell_size` | 120 | 모양 한 칸의 크기(px) |
| `max_scale` | 3.0 | 다 커졌을 때 크기(칸 대비). 별처럼 파인 모양은 3.5 이상 |
| `duration` | 0.6 | 덮거나 걷는 시간(초) |
| `order` | `SWEEP` | `SWEEP` = 한 방향으로, `CENTER` = 가운데에서 바깥으로 |
| `sweep_angle` | 0 | 번지는 방향(도). 0 = 왼쪽→오른쪽 |
| `spread` | 0.5 | 칸마다 시작이 벌어지는 정도. 0이면 동시에 |

- 자동 재생은 하지 않습니다. 걷힌 동안에는 부모를 그리지 않으므로 비용이 없고, `visible` 속성은 바뀌지 않습니다.
- 안 보여도 마우스 입력은 받으므로 `TextureRect`의 `mouse_filter`를 `Ignore`로 둡니다.
- 게임을 일시정지한 채 전환하려면 노드의 `process_mode`를 `Always`로 둡니다.
- 정사각형 텍스처를 쓰고, 모양이 가운데에 꽉 차 있을수록 깔끔하게 덮입니다.
- 커지는 동안 픽셀마다 텍스처를 최대 9번 읽습니다(이미 덮인 곳은 1번).

## CatUVSheetGridFlow

![sheet grid](../../docs/media/cat_uv_pattern_flow/06_sheet_grid.gif) ![grid options](../../docs/media/cat_uv_pattern_flow/07_grid_options.gif)

| 속성 | 기본 | 설명 |
|---|---|---|
| `sheet_tiles` | (3, 3) | 시트 분할 수. 3×3 = 9프레임 |
| `frame_inset` | 0.005 | 프레임 가장자리를 줄이는 비율(옆 프레임 번짐 방지) |
| `grid_count` | (4, 4) | 영역 안에 반복할 셀 수. 소수도 가능 |
| `cell_gap` | (0.1, 0.1) | 셀 크기 대비 간격 0~0.9(투명) |
| `scroll_speed` | (0.5, 0) | 초당 이동하는 셀 수. 양수면 왼쪽(x)·위쪽(y) |
| `switch_duration` | 0.5 | 프레임 교체 주기(초). 셀마다 시점이 다름 |

셀을 정사각형으로 보이게 하려면 `grid_count`의 가로:세로를 영역의 가로:세로와 맞춥니다.

## 대상과 마스크

![atlas](../../docs/media/cat_uv_pattern_flow/04_atlas.gif) ![mask](../../docs/media/cat_uv_pattern_flow/05_mask.gif)

- `AtlasTexture`, `Sprite2D`의 `region_rect`·`hframes`/`vframes`를 쓰면 그 영역 안에서만 반복합니다. `texture_repeat` 설정은 필요 없습니다.
- `clip_contents`, `clip_children`으로 잘라 쓸 수 있습니다. `modulate`·`self_modulate`·`flip_h`/`flip_v`도 적용됩니다.
- `TextureRect`의 `Stretch Mode`가 `Scale`이 아니면 경고가 나옵니다.
- 작게 줄여 그리는 텍스처는 임포트에서 밉맵을 켜고 `texture_filter`를 `Linear Mipmap`으로 두면 덜 깜빡입니다.
- 무늬를 크게 확대하면 반복 경계의 1텍셀이 보간되지 않습니다. 독립 텍스처라면 `texture_repeat = Enabled`로 두면 사라집니다.

## 동작 방식

- 머티리얼 3개(노드 종류별 1개)를 모든 노드가 공유하고, 값은 노드별 인스턴스 uniform으로 넣습니다.
- 값은 `RenderingServer`로 직접 넣으므로 부모의 `material` 속성과 씬 파일이 바뀌지 않습니다. 노드를 떼면 부모의 원래 머티리얼로 돌아갑니다.
- 붙어 있는 동안 부모의 원래 `material`은 그려지지 않습니다. 이때 부모의 `material`을 바꾸면 효과가 풀리므로, 바꾼 뒤에는 노드를 다시 붙입니다.
- 멈췄거나 속도가 0이면 `_process`를 끕니다.
- 투명 블렌드로 그리므로 전체 화면 배경을 여러 장 겹치면 모바일에서 채우기 비용이 커집니다.

## 원본(Unity)과의 차이

| Unity | Godot |
|---|---|
| RawImage / Image 모드 | `TextureRect` |
| SpriteRenderer 모드 | `Sprite2D` (원본과 달리 아틀라스 영역도 지원) |
| `IMeshModifier`, `MaterialPropertyBlock` | 공유 머티리얼 + 인스턴스 uniform |
| `Play On Enable` | `play_on_ready` |
| `UVRect`(Rect) | `uv_rect`(Rect2) |
| 인스펙터 경고 상자 | 씬 트리의 노드 구성 경고 |
| Mask / RectMask2D | `clip_children` / `clip_contents` |

- **부호**: Unity 값을 옮길 때 `scroll_speed.y`, `rotation`, `rotation_speed`의 부호를 바꿉니다. `uv_rect`의 y는 `1 - 높이 - y`입니다.
- Wrap Mode, 전용 하위 Canvas, Mesh Type, Use Sprite Mesh 같은 Unity 전용 설정은 필요 없어 없앴습니다.
- SoftMask 계열에 대응하는 기능은 없습니다. 부드러운 마스크는 `clip_children`에 반투명 텍스처를 쓰는 방식으로 대신합니다.
- 원본의 사용자 지정 호환 머티리얼(`_UVFlowST` 등을 가진 머티리얼) 사용은 지원하지 않습니다.
- `EditorAdvance(dt)`는 `advance(dt)`로 바꿔 실행 중에도 쓸 수 있습니다.

## 샘플 영상

`docs/media/cat_uv_pattern_flow/`에 기능별 MP4와 GIF가 있습니다. 다시 만들려면 `tools/record_cat_uv_pattern_flow.sh [씬이름]`을 실행합니다. 씬은 `demo/cat_uv_pattern_flow/showcase/`에 있습니다.
`intro.mp4`는 소개 페이지용 영상입니다. 음악: "Cold Funk" Kevin MacLeod (incompetech.com), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), 일부 발췌·음량 조정.

## 라이선스

MIT — [LICENSE](LICENSE)
