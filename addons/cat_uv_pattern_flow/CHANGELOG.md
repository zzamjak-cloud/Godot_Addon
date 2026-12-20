# Changelog

형식: [Keep a Changelog](https://keepachangelog.com/ko/1.1.0/), 버전: [SemVer](https://semver.org/lang/ko/).

## [1.1.0] - 2026-12-20

### 추가
- `CatUVPatternTransition`: 무늬 모양을 칸마다 키워 화면을 덮고 걷는 전환 노드. `play_in()`·`play_out()`·`set_covered()`, 신호 `covered`·`uncovered`.
- `CatUVPatternFlow` 색: `color_mode = GRADIENT`, `gradient_start`, `gradient_end`, `gradient_angle`, `pattern_shade`.
- `CatUVPatternFlow` 왜곡: `wave_amplitude`, `wave_length`, `wave_speed`, `twirl`.
- `CatUVPatternFlow` 배치: `tile_gap`(무늬 간격), `camera_follow`(카메라 연동).

### 변경
- 머티리얼 처리를 `CatUVEffectBase`로 분리(`CatUVFlowBase`의 상위 클래스). 기존 속성과 기본 동작은 그대로.

## [1.0.0] - 2026-12-20

### 추가
- Unity UVPatternFlow 1.1.2를 Godot 4.7로 이식.
- `CatUVPatternFlow`: 부모 텍스처의 UV 스크롤·타일링·회전(비율 보정).
- `CatUVSheetGridFlow`: 스프라이트 시트를 그리드로 깔고 셀마다 프레임을 무작위 교체하며 무한 스크롤.
- `TextureRect`·`Sprite2D`, `AtlasTexture`, `region_rect`, `hframes`/`vframes`를 셰이더 하나로 지원.

### 변경(원본 대비)
- y 방향과 회전 부호를 Godot 기준으로 바꿈(y 아래 +, 회전 + = 시계 방향).
- 아틀라스 영역 경계에서 이웃 스프라이트가 번지지 않게 반 텍셀 안쪽으로 제한.
- 그리드 되감기 주기를 해시 주기의 배수로 바꿔, 오래 재생해도 전체 프레임이 한꺼번에 바뀌지 않음.
- 재생 중 `switch_duration`을 바꿔도 프레임 슬롯이 건너뛰지 않음.
