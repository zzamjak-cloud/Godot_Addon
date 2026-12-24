# CAT Godot Addons

Unity용으로 만든 CAT 패키지들을 Godot 4.7+ 애드온으로 옮겨 모아 둔 레포입니다. 레포 자체가 개발·데모용 Godot 프로젝트이며, 실제 배포 단위는 `addons/` 아래 폴더 하나하나입니다.

## 애드온 목록

| 애드온 | 버전 | 설명 | 원본 (Unity) |
|---|---|---|---|
| [cat_core](addons/cat_core/README.md) | 1.0.0 | 공용 코드(이징 31종) | — |
| [cat_text_fx](addons/cat_text_fx/README.md) · [기능 소개 페이지](https://zzamjak-cloud.github.io/Godot_Addon/cat_text_fx/) | 1.0.0 | 텍스트 외곽선·글로우·곡선·글자 애니메이션·마스크 흐름 | [TMPEffect](https://github.com/zzamjak-cloud/TMPEffect) |
| [cat_ocean_flow](addons/cat_ocean_flow/README.md) · [기능 소개 페이지](https://zzamjak-cloud.github.io/Godot_Addon/cat_ocean_flow/) | 1.0.0 | 카툰 바다·강 물 표현(포말·깊이 색·셀 거품·파도). 필요: cat_core >= 1.0.0 | OceanFlow (Unity URP) |
| [cat_uv_pattern_flow](addons/cat_uv_pattern_flow/README.md) · [기능 소개 페이지](https://zzamjak-cloud.github.io/Godot_Addon/cat_uv_pattern_flow/) | 1.1.0 | 패턴 텍스처 UV 스크롤·회전·왜곡·그라데이션 색, 스프라이트 시트 그리드 흐름, 무늬 화면 전환. 의존 없음 | [UVPatternFlow](https://github.com/zzamjak-cloud/UVPatternFlow) |
| [cat_path_follower](addons/cat_path_follower/README.md) · [기능 소개 페이지](https://zzamjak-cloud.github.io/Godot_Addon/cat_path_follower/) | 1.1.0 | 2D·3D 베지어 경로 이동(에이전트·이벤트 지점·실행 중 편집·스냅샷 모핑)과 경로를 따라 흐르는 타일 리본. 의존 없음 | [PathFollower](https://github.com/zzamjak-cloud/PathFollower) |
| [cat_image_deform](addons/cat_image_deform/README.md) · [기능 소개 페이지](https://zzamjak-cloud.github.io/Godot_Addon/cat_image_deform/) | 1.0.0 | 그림 한 장에 퍼펫 핀을 꽂아 메시로 변형하는 애니메이션(Sprite2D·TextureRect). 모션 프리셋·스프링·모양 유지 변형. 의존 없음 | [ImageDeform](https://github.com/zzamjak-cloud/ImageDeform) |

## 설치

필요한 애드온 폴더(+ `cat_core`)만 프로젝트의 `addons/`에 넣으면 됩니다.

**방법 1 — 복사**: 이 레포의 `addons/cat_core`와 `addons/cat_<name>`을 대상 프로젝트의 `addons/`에 복사합니다.

**방법 2 — [GodotEnv](https://github.com/chickensoft-games/GodotEnv)** (버전 고정·업데이트가 쉬움): 대상 프로젝트에 `addons.json`을 만들고 `godotenv addons install`을 실행합니다.

```json
{
  "path": "addons",
  "addons": {
    "cat_core":    { "url": "https://github.com/zzamjak-cloud/Godot_Addon.git", "checkout": "cat_core/v1.0.0", "subfolder": "addons/cat_core" },
    "cat_text_fx": { "url": "https://github.com/zzamjak-cloud/Godot_Addon.git", "checkout": "cat_text_fx/v1.0.0", "subfolder": "addons/cat_text_fx" },
    "cat_ocean_flow": { "url": "https://github.com/zzamjak-cloud/Godot_Addon.git", "checkout": "cat_ocean_flow/v1.0.0", "subfolder": "addons/cat_ocean_flow" },
    "cat_uv_pattern_flow": { "url": "https://github.com/zzamjak-cloud/Godot_Addon.git", "checkout": "cat_uv_pattern_flow/v1.1.0", "subfolder": "addons/cat_uv_pattern_flow" },
    "cat_path_follower": { "url": "https://github.com/zzamjak-cloud/Godot_Addon.git", "checkout": "cat_path_follower/v1.1.0", "subfolder": "addons/cat_path_follower" },
    "cat_image_deform": { "url": "https://github.com/zzamjak-cloud/Godot_Addon.git", "checkout": "cat_image_deform/v1.0.0", "subfolder": "addons/cat_image_deform" }
  }
}
```

태그는 `<애드온>/vX.Y.Z` 형식이고 애드온마다 따로 붙습니다.

## 개발

- 애드온 추가·변환 규칙: [CLAUDE.md](CLAUDE.md)
- 데모: `demo/<addon>/`, 테스트: `tests/<addon>/`, 샘플 영상: `docs/media/<addon>/` (`tools/record_showcase.sh`로 생성)

## 라이선스

MIT — [LICENSE](LICENSE)
