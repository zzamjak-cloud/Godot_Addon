# Changelog

형식: [Keep a Changelog](https://keepachangelog.com/ko/1.1.0/), 버전: [SemVer](https://semver.org/lang/ko/).

## [1.0.0] - 2026-12-23

### 추가
- Unity PathFollower 1.0.3을 Godot 4.7로 이식.
- 2D·UI 전용 노드와 3D 전용 노드를 따로 제공. 메서드 이름은 같다.
- `CatPathFollower2D`: `Path2D`를 확장한 베지어 경로 이동. 루프 방식, 이징, 에이전트, 모양 생성, 경로 도구, 스냅샷 모핑.
- `CatPathRibbon2D`: 경로를 따라 텍스처를 이어 붙이는 띠와 컨베이어 스크롤.
- `CatPathFollower3D`: `Path3D`를 확장한 같은 기능. 경사와 정점 기울기를 따르는 회전, `keep_upright`, `use_model_front`, `set_point_tilt()`, `get_up_at()`.
- `CatPathRibbon3D`: 조명과 그림자를 받는 메시 띠.
- 인스펙터 경로 도구(Undo 지원)와 에디터 미리보기.

### 변경(원본 대비)
- 정점 간격과 상관없이 등속으로 이동한다.
- 리본은 기본으로 진행 방향으로 흐르고, `flip_x`가 흐르는 방향을 바꾸지 않는다.
- 뾰족한 모서리에서도 리본 두께를 유지하고, 2D 리본은 `AtlasTexture`를 지원한다.
- 에이전트도 `follow_rotation`을 따른다.
- 모핑 중에 정점을 편집하면 모핑을 취소한다.
