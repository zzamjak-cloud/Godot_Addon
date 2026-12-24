# Changelog

형식: [Keep a Changelog](https://keepachangelog.com/ko/1.1.0/), 버전: [SemVer](https://semver.org/lang/ko/).

## [1.0.0] - 2026-12-24

### 추가
- Unity ImageDeform 2.0.1을 Godot 4.7로 이식.
- `CatSpriteDeformMesh`(Sprite2D), `CatImageDeformMesh`(TextureRect): 자식 핀을 움직이면 이미지가 메시로 변형된다.
- `CatDeformPin`: 핀 노드. `position`을 AnimationPlayer나 Tween으로 움직인다.
- 2D 뷰포트 핀 편집 모드(추가·이동·삭제)와 인스펙터 핀 도구(중앙 핀·4코너 핀·재바인드·반경). 모두 Undo된다.
- 모션 프리셋(`CatDeformMotionPreset`, 9개): 핀마다 고르면 키 없이 움직인다. 에디터에서 미리 볼 수 있다.
- 스프링 핀: 노드가 움직이면 핀이 늦게 따라오며 출렁인다.
- 핀의 `rotation`과 `scale`로 반경 안의 그림을 돌리고 키운다.
- `deform_mode = RIGID`: 모양을 유지하는 강체 MLS 변형.
- `fit_to_alpha`: 격자를 그림의 불투명한 부분에 맞추고, 떨어진 부위가 덜 끌려가게 한다.
- `simplify_mesh`: 움직임이 거의 같게 유지되는 만큼 정점을 줄인다(기본 꺼짐).

### 변경(원본 대비)
- 실행 중에도 `add_pin()`, `remove_pin()`, `add_corner_pins()`로 핀을 바꿀 수 있다.
- `Sprite2D`의 프레임·영역·반전과 `TextureRect`의 `stretch_mode`(Tile 제외)를 지원한다.
- 정점 버퍼를 제자리에서 고치고, 가중치를 같은 구성끼리 함께 쓰며, 화면 밖에서는 모션 계산을 쉰다.
- 핀 데이터를 이름 목록 대신 핀 노드가 직접 가진다.
