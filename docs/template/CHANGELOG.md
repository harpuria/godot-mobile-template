# 변경 기록

템플릿 버전별 변경 기록이다. 버전은 SemVer이며 `GameConfig.TEMPLATE_VERSION`, README와 함께 갱신한다.
`config/game.cfg`의 `app/version`은 게임 앱 버전이며 이 기록과 무관하다.
파생 게임을 업데이트할 때는 [적용 절차](APPLYING.md#템플릿-버전-업데이트)를 따른다.

## 0.7.1 — 2026-12-24

저장 유실, 광고 보상 누락, 일시정지 중 장면 전환을 고친 버전이다. 저장 migration이나 Android 보상형 광고를 쓰는 게임은 업데이트를 권장한다.
엔진과 네이티브 SDK 버전은 0.7.0과 같다.

### 수정

- `autoload/save_manager.gd`: 저장 migration에서 스크립트 오류가 나면 빈 데이터를 정상으로 받아들여 기존 저장을 덮어쓰던 문제를 고쳤다. 이제 불러오기 실패로 처리해 원본을 보존하고 쓰기를 막는다.
- `autoload/scene_manager.gd`: `SceneTree.paused=true`일 때 장면 전환이 끝나지 않던 문제를 고쳤다. 멈춤 상태는 유지되므로 새 장면에서 풀어야 한다.
- `services/ads/android_admob_adapter.gd`: 보상형 광고의 보상 콜백이 닫힘 콜백보다 늦게 오면 보상이 누락되던 문제를 고쳤다(Next-Gen Ads 1.6.0 미만에서 생길 수 있음).
  보상 없이 닫히면 1초 기다린 뒤 `reward_not_earned`를 보내므로, 건너뛴 광고의 실패 신호가 그만큼 늦어진다.

### 변경

- README를 세 템플릿(PC·모바일·웹) 공통 구성(실행 → 둘러보기 → 내 게임 → 빌드·배포 → 검증 → 문제 해결 → BOM → 문서 안내)으로 맞추고 문서 제목·문체·링크 이름을 통일했다.
- `docs/game/README.md`: 양식을 추가했다. 게임 기획·템플릿 출처·결정·검증 기록을 한곳에 둔다.
- `AGENTS.md`: 세 템플릿의 절 순서를 맞췄다(게임 작업 순서, 완료 기준, 프로젝트 정보 추가).
- `docs/HOWTO.md`: `DEVELOPMENT.md`의 저장·광고·결제·Mock 절을 옮기고 자주 하는 작업별 안내를 추가했다.
- 출시 점검표를 공통 점검, 플랫폼별 점검, 기록할 것으로 나눠 체크리스트로 정리했다.
- `tools/new_game.sh`의 마지막 안내가 출처 기록 위치로 `docs/game/README.md`를 가리킨다.

### 파생 게임 업데이트 시 주의

- 저장 migration이 데이터를 일부러 모두 지운다면 `return {}` 대신 인수를 `clear()`한 뒤 그대로 반환한다. 새 빈 Dictionary는 불러오기 실패로 처리한다.
- `SceneTree.paused`를 켠 채 장면을 바꾸는 게임은 새 장면에서 멈춤을 푼다. 이전에는 풀 때까지 전환이 끝나지 않았다.
- 건너뛴 보상형 광고의 `rewarded_failed`가 Android에서 약 1초 늦게 온다. 그동안 다른 광고는 표시할 수 없다.
- `AGENTS.md`에 적어 둔 템플릿 출처를 `docs/game/README.md`의 출처 표로 옮긴다.

## 0.7.0 — 2026-12-17

`v0.7.0` 태그는 이 항목 전체를 담는다. 템플릿 군더더기 정리(Web 데모 제외, 끝난 계획 문서·Gradle 의존성 출력 삭제)와 ONE store 제거를 포함한다.

### 변경

- `tools/configure.gd`: `main_scene`이 게임 장면이면 `Web` preset에서도 `demo/*`를 뺀다. 이전에는 iOS·스토어 preset만 뺐다.
  개발용 `Android` preset은 진단(`probe`) preset을 복제하는 원본이라 계속 `demo/`를 포함한다. `tests/test_configure.py`에 Web 검사를 추가했다.

### 제거

- 끝난 계획 문서 `docs/template/history/IMPLEMENTATION_PLAN.md`, `docs/template/history/ANDROID_INTEGRATION_PLAN.md`를 지웠다. 내용은 git 기록(v0.6.0)에 남아 있다.
- Gradle 의존성 출력 `docs/ANDROID_SERVICES_DEPENDENCIES.txt`, `docs/PGS_ANDROID_DEPENDENCIES.txt`를 지웠다(PGS 쪽은 2026-10-21 갱신 전 버전이었다).
  주요 버전과 다시 뽑는 명령은 `docs/DEPENDENCIES.md`의 "Android 간접 의존성 요약"에 남겼다.
- ONE store 지원을 뺐다. Android 배포는 Google Play만 지원한다. 소스와 문서는 `v0.6.0` 태그에 남아 있다.
  - 삭제: `native/android/onestore_iap/`, `services/billing/onestore_billing_adapter.gd`, `docs/ONESTORE.md`, `Android ONE store` export preset.
  - `GameConfig.store()`는 `google_play`·`app_store`만 돌려준다. `[billing] onestore_product_ids`·`onestore_public_key`와 `products.json`의 `onestore` 키, export 옵션 `billing/onestore_include_sdk`를 없앴다.
  - `addons/android_services/plugin.gd`의 ONE store AAR·SDK 연결과 `addons/play_game_services/plugin.gd`의 ONE store 경고를 지웠다.
  - 가짜 SDK 검사에서 ONE store 항목을 빼고, Google Play preset이 기능 플래그대로 SDK를 넣는지 `tests/test_configure.py`에 검사를 추가했다.

### 업데이트 방법

- 파생 게임은 위 계획 문서 2개와 Gradle 의존성 출력 2개를 지우고 `tools/configure.gd`를 다시 실행한다. 게임 장면을 쓰면 `export_presets.cfg`의 `Web` exclude filter에 `demo/*`가 추가된다.
- `export_presets.cfg`에서 `Android ONE store` preset을 지우고 뒤 preset 번호를 하나씩 당긴다(Godot 편집기 Export 창에서 지워도 된다). 다른 preset의 `billing/onestore_include_sdk` 줄도 지운다.
- `config/game.cfg`·`config/android.local.cfg`의 `onestore_product_ids`·`onestore_public_key`, `config/products.json`의 `onestore` 키를 지운다.
- 게임 코드가 `GameConfig.store() == "onestore"`를 확인했다면 그 분기를 지운다. 그 뒤 `tools/configure.gd`를 다시 실행한다.

## 0.6.0 — 2026-12-16

`v0.6.0` 태그는 이 항목 전체를 담는다. 0.5.0 태그 이후 main에만 있던 변경(새 게임 스크립트, `demo/` 이동, Web preset, Godot AI 4.6.2)과 2026-12-16 재검토 수정을 포함한다.

### 추가

- `tools/new_game.sh "이름" 패키지ID [방향]`: 새 템플릿 복사본에서 스켈레톤 복사·경로 치환·`[app]` 설정·configure·게임 검사를 한 번에 실행한다.
  예제 상품(`com.example.*`)이 남아 있으면 `iap_enabled=false`로 끈다. CI가 템플릿 복사본에서 이 스크립트를 실행하고 통합 검사를 다시 돌린다.
- CI: `game/tests/game_tests.tscn`이 있으면 실행한다(파생 게임의 게임 검사). 없으면 건너뛴다.
- AGENTS: 편집기가 없거나 MCP가 한 번에 연결되지 않으면 기다리지 말고 headless 명령으로 진행한다. Godot AI는 애드온과 두 클라이언트 설정을 함께 갱신한다.
- `[app] pixel_art`(기본 `false`): `true`면 configure가 캔버스 텍스처 필터 Nearest와 2D 변환·정점 픽셀 스냅을 켠다. `false`로 되돌리면 Godot 기본값으로 돌아간다.
- 개발 전용 `Web` export preset(스레드 없음, 모바일 ETC2/ASTC 포함): 같은 Wi-Fi의 휴대폰 브라우저로 편집기 로컬 서버에 접속해 확인한다. configure가 없으면 만든다.
- `tools/check_docs.py`: `GameConfig.ENGINE_VERSION`·`TEMPLATE_VERSION`과 CI `GODOT_VERSION`, README 머리말, `project.godot` features 표기가 다르면 실패한다.
- `tools/configure.gd`: 가로 고정(`landscape`·`sensor_landscape`)이면 기본 화면과 데스크톱 창 크기의 가로·세로를 바꿔 긴 변을 가로로, 세로 고정이면 세로로 맞춘다(720×1280 ↔ 1280×720, 450×800 ↔ 800×450). 값 자체는 유지하고 `sensor`는 건드리지 않는다. `tests/test_configure.py`에 검사를 추가했다.

### 변경

- 데모·진단 장면과 테스트 음원을 `demo/`로 옮겼다. `scenes/`에는 bootstrap만 남는다.
  `scenes/main.tscn` → `demo/main.tscn`, `scenes/demo.gd`·`transition_demo.*` → `demo/`, `scenes/android_*_probe.*` → `demo/probes/`,
  `assets/demo/*.wav` → `demo/assets/`. 기본 `main_scene`은 `res://demo/main.tscn`이며, 게임 장면을 쓰면 iOS·스토어 preset이 `demo/*`를 뺀다.
  `tests/`는 모든 preset에서 빠지므로 개발용 Android preset과 진단 preset이 쓰는 데모를 `tests/` 대신 별도 폴더에 두었다.
- Godot AI 4.4.2 → 4.6.2. 4.5.0의 보안 수정(서버가 꺼진 사이 같은 기기의 다른 프로그램이 포트를 잡으면 접근 토큰을 받을 수 있던 문제)을 포함한다.
  클라이언트 설정(`.mcp.json`, `.codex/config.toml`)은 `godot-ai==4.6.2`, 의존성 기준일 `2026-12-15T14:25:37Z`, HTTP 포트 8642(4.6.0 새 기본값)로 바꿨다.

- 템플릿 통합 검사(`tests/integration.tscn`)가 게임의 `config/` 대신 `tests/fixtures/game.cfg`·`tests/fixtures/products.json`을 읽는다.
  게임이 기능 플래그·상품·업적 ID·서비스 mode를 바꿔도 템플릿 검사를 고치지 않고 통과해야 한다.
- `GameConfig.load_config(config_path, products_path, apply_build_overrides)`: 설정·상품 카탈로그를 다시 읽는 공개 함수. 시작 시 읽기도 이 함수를 쓴다.
  `config/products.json`이 있는데 JSON 객체가 아니면 이제 오류를 출력한다(이전에는 조용히 빈 카탈로그).
- `tools/configure.gd`: `main_scene`이 데모가 아닐 때 `android_package`·`ios_bundle`, 그리고 결제를 켠 경우 실제로 쓰일 상품 ID
  (`[billing] *_product_ids` override와 `config/android.local.cfg` 반영)가 `com.example`로 시작하면 파일을 바꾸지 않고 종료 코드 1로 끝난다.

- 기본 화면 방향을 `sensor`에서 `portrait`(세로 고정)로 바꿨다. 기본 화면 크기(720×1280)와 맞춘 것이며 configure와 `App`의 기본값도 `portrait`다.
- `.gitignore`의 `*secret*`, `*credentials*`를 `*.secret`, `*.secrets`, `client_secret*.json`, `*credentials*.json`, `*service-account*.json`으로 좁혔다.
  `secret_room.tscn` 같은 게임 파일이 조용히 커밋에서 빠지던 문제를 막는다. `/export_credentials.cfg`는 계속 제외된다.
- 지난 계획 문서(`IMPLEMENTATION_PLAN.md`, `ANDROID_INTEGRATION_PLAN.md`)를 `docs/template/history/`로 옮기고, 빈 예약 폴더 `core/events/`, `core/utils/`를 지웠다.

### 수정

- 문서: 휴대폰 브라우저 확인 절차에 Editor Settings의 **Use TLS**를 켜고 `https://`로 여는 단계를 넣었다. Godot 4.7 Web 빌드는 Secure Context(HTTPS, 예외는 `localhost`)에서만 시작해 이전 절차의 `http://<Mac IP>:8060`으로는 "use HTTPS" 안내만 떴다.
- 문서: 적용 절차가 `v0.5.0` 태그를 받게 했지만 `tools/new_game.sh`·`demo/`·Web preset은 태그 이후에만 있어 4단계에서 멈췄다. 이 버전에서 템플릿 버전을 0.6.0으로 올리고 적용 절차의 태그·출처 예시를 `v0.6.0`으로 바꿨다.
- `tools/new_game.sh`: Godot 4.7.2가 아니면 아무것도 바꾸지 않고 멈춘다. import 출력을 버리지 않고 임시 로그 폴더에 남겨 `SCRIPT ERROR`·`Parse Error`가 있으면 실패로 보고한다. 패키지 ID에 `_`를 받지 않는다(같은 값을 iOS 번들 ID로도 쓰는데 iOS는 밑줄을 허용하지 않는다).
- `export_presets.cfg`: `Web` preset을 편집기가 저장하는 전체 키로 커밋했다(이전에는 일부 키만 있어 편집기에서 처음 열면 키가 대량으로 추가될 수 있었다). `[runnable_presets]`에 `Web`을 추가했다.
- README: 3장에서 `tools/new_game.sh`를 쓰면 2~4단계를 건너뛰고 타이틀 화면(`game/title.tscn`)이 열린다고 적었다. 5장 preset 목록과 적용 절차의 preset 목록에 개발 전용 `Web`을 넣었다.
- 문서: 검사 통과 기준을 실제 출력(`INTEGRATION: … checks, 0 failures`)에 맞췄다. 최신 버전 재확인일을 2026-12-16으로 갱신했다.
- 문서: Android 준비 표를 4.7.2 Gradle 템플릿 값(Platform 36, Build-Tools 36.1.0, NDK 29.0.14206865)으로 통일했다. 이전 표는 35·35.0.1·NDK 28을 기준으로 적어 Gradle 빌드 때 추가 설치가 필요했다.
- 문서: Google Play target API 36 요건 날짜를 2026-08-31로 바로잡았다(2025-08-31로 잘못 적혀 있었다).
- README: 휴대폰 Debug 빌드의 Mock은 기본값으로 이미 켜져 있다고 고쳤다(설정을 바꾸라고 안내하고 있었다).
- 테스트: 게임 설정이 바뀌면 통합 검사가 FAIL을 낸 뒤 끝나지 않았다(재현: `ads_enabled=false`, 상품 `NO_ADS` 하나).
  검사 전용 설정 분리와 함께 전체 실행 120초, 장면 전환 대기 5초 상한을 두어 넘으면 FAIL로 끝나게 했다.
  CI에 게임 설정을 바꾼 상태로 통합 검사를 다시 실행하는 단계를 추가했다.

### 파생 게임 업데이트 시 주의

- `main_scene`이 게임 장면인데 패키지·번들·상품 ID가 `com.example.*`이면 configure와 CI의 설정 동기화 단계가 실패한다.
  게임 ID로 바꾸거나, 결제를 쓰지 않으면 `iap_enabled=false`로 끈다. Android 상품 ID를 `config/android.local.cfg`에만 두었다면
  CI에는 그 파일이 없으므로 `config/products.json`이나 `config/game.cfg`의 `[billing] android_product_ids`에도 실제 ID를 둔다.
- 게임이 통합 검사를 맞추려고 `tests/integration.gd`나 `tests/android_services_checks.gd`를 고쳤다면 그 수정을 되돌리고 새 파일을 받는다.
- 데모 이동: `scenes/main.tscn`, `scenes/demo.gd`, `scenes/transition_demo.*`, `scenes/android_*_probe.*`, `assets/demo/`를 지우고 새 `demo/`를 받는다.
  `config/game.cfg`의 `main_scene`이 아직 `res://scenes/main.tscn`이면 `res://demo/main.tscn`으로 바꾼다. 게임 코드가 데모 경로를 참조했다면 함께 고친다.
- Godot AI: `addons/godot_ai/`를 통째로 바꾸고 두 클라이언트 설정을 함께 받는다(다른 MCP를 쓰는 게임은 건너뛴다).
  예전 버전을 쓰던 기기는 Editor Settings에 포트 8000이 남아 있으므로 Godot AI 독에서 HTTP 8642·WS 9500으로 바꾸고 서버를 다시 시작한다.
  독의 "Keep this project's clients up to date"는 꺼 둔다([연결 안내](../DEVELOPMENT.md#godot-mcp)).
- 화면 방향: 게임의 `config/game.cfg`에 `orientation`이 있으면 그대로 유지된다. 키를 지웠던 게임은 기본값이 `portrait`로 바뀌므로 필요하면 `orientation`을 적는다.
- `.gitignore`: 이름에 secret·credentials가 들어간 비밀 파일을 위 패턴 밖의 이름으로 두었다면 `git status`로 새로 잡히는 파일이 없는지 확인하고, 필요하면 게임 `.gitignore`에 추가한다.
- `export_presets.cfg`에 `Web` preset이 추가된다. 게임 preset 파일을 직접 관리한다면 configure를 다시 실행해 diff를 확인한다. configure가 새로 만든 `Web` preset은 일부 키만 있어 편집기에서 처음 열고 저장하면 키가 더해진다. 그 diff는 그대로 커밋하면 된다.
- 가로 고정 게임: configure를 다시 실행하면 `project.godot`의 기본 화면·창 크기가 가로 방향으로 바뀐다. UI를 세로 화면 기준으로 직접 맞춰 두었다면 F5로 배치를 확인한다.
- `tools/new_game.sh`는 새 게임을 시작할 때만 쓴다. 기존 게임은 영향이 없다.

## 0.5.0 태그에 함께 들어간 변경 (2026-11-30)

0.5.0 항목은 2026-11-10에 적었지만 `v0.5.0` 태그는 2026-11-30 커밋(`f4ba186`)에 달려 있어 아래 변경도 포함한다.
이 항목은 기록 누락을 채운 것이며 새 태그는 없다. 다음 태그 `v0.6.0`은 위 0.6.0 항목 전체를 담는다.

### 추가

- Godot AI 4.4.2 편집기 MCP: `addons/godot_ai/`, 클라이언트 설정 `.mcp.json`(Claude Code)·`.codex/config.toml`(Codex),
  HTTP 8000·WS 9500. 편집기 전용이며 내보내기에서 빠진다(연결 안내는 [개발 문서](../DEVELOPMENT.md#godot-mcp)).
- `LICENSE`(MIT).

### 파생 게임 업데이트 시 주의

- 0.5.0 항목만 보고 업데이트한 게임에는 `addons/godot_ai/`와 두 클라이언트 설정이 빠졌을 수 있다. 이번 업데이트에서 4.6.2로 함께 받는다.

## 0.5.0 — 2026-11-10

### 추가

- `examples/game_skeleton/`: 타이틀 → 플레이 → 결과 흐름, 일시정지·Android back·백그라운드 처리, 저장 연결, `.po` 번역(en·ko),
  게임 전용 headless 검사 실행기(`tests/game_tests.tscn`). CI가 이 검사를 실행한다.
- 저장 백업: `SaveManager`가 저장마다 직전 파일을 `save.json.bak`으로 남기고, 원본이 없거나 JSON으로 읽히지 않으면 백업으로 복구한다.
  `recovered_from_backup(error)` 신호, `JsonStore.write(path, document, keep_backup)`.
- `ui/popup/save_recovery_popup.gd`(`SaveRecoveryPopup`): 저장 load 실패 시 bootstrap이 첫 장면 전에 표시한다. `[save] recovery_popup`으로 끌 수 있다.
- `SettingsPanel.languages`와 언어 목록의 `System` 항목.

### 변경

- `Settings`의 `language` 기본값을 `"en"`에서 빈 값(기기 언어)으로 바꿨다. 이전에는 기기 언어와 무관하게 영어 locale을 강제했다.
- load 실패 상태에서 `reset_slot()`을 호출하면 읽지 못한 원본을 `save.json.unreadable`로 보관한다.
- 모든 export preset의 exclude filter에 `game/tests/*` 추가.
- 네이티브 SDK·의존성 버전과 export 기본값은 바꾸지 않았다. 2026-11-04 최신 대조 결과는 [DEPENDENCIES.md](../DEPENDENCIES.md#최신-버전-재확인--2026-11-04)를 따른다.

### 파생 게임 업데이트 시 주의

- `config/game.cfg`의 `[save]`에 `recovery_popup=true`를 추가한다. 자체 복구 UI가 있으면 `false`로 둔다.
- 이미 실행한 기기의 `settings.cfg`에는 `language="en"`이 저장돼 있어 그대로 영어를 쓴다. 기기 언어를 따르게 하려면 게임이 한 번 빈 값으로 되돌린다.
- 원본 저장이 손상되면 이전에는 `load_failed`였던 경우가 백업 복구(`OK`)로 바뀐다. 손상 알림이 필요하면 `recovered_from_backup`을 구독한다.
- configure를 다시 실행해 `export_presets.cfg`의 exclude filter를 갱신한다.

### 수정

- 테스트: `Finished effects cleaned up`이 0.25초 효과음을 0.4초 고정 대기 뒤 확인해, 오디오 처리가 조금만 늦어도 실패했다(macOS 환경 점검에서 3회 중 2회). 효과음 정리를 최대 3초까지 기다리도록 바꿨다. 정리가 끝나면 바로 다음 검사로 넘어간다.

## 0.4.0 — 2026-11-04

### 추가

- 스토어 배포 preset: `Android Google Play`(Gradle·AAB), `Android ONE store`(Gradle·APK, custom feature `onestore`).
  `tools/configure.gd`가 없으면 만들고 SDK 포함 옵션을 기능 플래그·스토어 규칙에 맞춘다.
- `[app] build_number`: 모든 Android version code·iOS build number에 반영.
- 배포 preset(iOS 포함)은 `main_scene`이 데모가 아니면 데모·진단 장면과 `assets/demo/`를 자동 제외.
- ONE store 결제: `GameConfig.store()`·`store_product_id()`, `OneStoreBillingAdapter`, `products.json`의 `onestore` 키,
  `billing/onestore_include_sdk` export 옵션, 템플릿 소유 플러그인 소스 `native/android/onestore_iap/`(IAP SDK 21.04.00)와 `build.sh`. 기기 미검증.
- `BillingService.get_unfinished_transactions()`: 신호 연결 전에 수신된 미완료 거래 조회.
- `examples/purchase_ledger/`: 서버 없는 게임용 구매 지급·중복 방지·저장 후 finish 레퍼런스와 검사.
- Release export 경고: 닫힌 native gate, Google 샘플 광고, Game ID 없는 Play Games, ONE store preset의 Play Games.
- `.github/workflows/ci.yml`(headless 통합·configure 동기화·문서 링크), `tools/check_docs.py`.
- [스토어 배포 안내](../STORE_RELEASE.md), ONE store 연동 안내(0.6.0까지 `docs/ONESTORE.md`).

### 변경

- Android 결제 어댑터가 연결 직후와 resume마다 미완료 구매를 조용히 sync한다. resume에서 더 이상 `restore_completed`를 보내지 않는다.
- configure가 preset 번호 0/1만이 아니라 모든 Android·iOS preset을 갱신하고, 진단(`probe`) preset은 유지한다. `runnable` 값을 커밋해 재실행 diff를 없앴다.
- export exclude filter에 `examples/*`, `native/*` 추가.
- 문서: APPLYING의 태그 안내·파일 분류표, DEVELOPMENT의 오래된 Billing/AdMob 안내·설정 표·구조도, 깨진 앵커 수정.
- 의존성 버전은 바꾸지 않았다. 2026-11-04 최신 대조 결과는 [DEPENDENCIES.md](../DEPENDENCIES.md#최신-버전-재확인--2026-11-04).

### 파생 게임 업데이트 시 주의

- `config/game.cfg`에 `[app] build_number`, `[billing] onestore_product_ids`, `onestore_public_key` 키를 추가한다. 기존 version code를 쓰고 있었다면 그 값을 `build_number`로 옮긴다.
- configure를 실행하면 `export_presets.cfg`에 스토어 preset 두 개가 추가된다. 직접 만든 Gradle preset이 있으면 이름을 확인해 중복을 정리한다.
- resume 시 `restore_completed`에 의존했다면 `transaction_received`/`get_unfinished_transactions()`로 옮긴다.
- 게임 첫 장면에서 `transaction_received`를 연결하고 `get_unfinished_transactions()`도 같은 지급 경로로 처리한다.

## 0.3.0 — 2026-10-21

### 추가

- Android Google Play Billing 3.3.0 / Billing SDK 9.1.0 AAR, 어댑터, 상품 상세 조회·pending·취소·복원·acknowledge/consume 연결.
- `BillingService.transaction_received`와 `finish_purchase()`: 게임의 거래 검증·지급 기록 저장 후 스토어 완료 처리.
- Android Poing AdMob 5.1.0 ads/core AAR / Next-Gen Ads 1.4.0 / UMP 4.0.0 연결.
  동의 후 광고 초기화·로드, 보상 콜백 중복 방지, 전면 광고 닫힘, 재시도와 객체 폐기.
- `PrivacyService.can_request_ads()`와 `show_privacy_options()`. UMP 광고 자격과 분석 동의를 분리.
- `billing/include_sdk`, `ads/include_sdk` export opt-in, `android_mode`·`android_native_verified` gate와 whitelist 로컬 설정 주입.
- SDK 세 개를 함께 넣는 `android_services_probe` 진단 장면과 가짜 SDK 계약 검사.
- [Android 연동 안내](../ANDROID_SERVICES.md), 출처·라이선스·AAR 해시 manifest.

### 변경

- GPGS 플러그인 v3.4.0을 유지하고 Google games-v2 21.0.0 → 22.1.0, Gson 2.11.0 → 2.14.0으로 갱신.
- Godot 엔진은 4.7.2 유지. 기본 Mock·SDK 미포함·네이티브 gate false 유지.
- Release에서 MockBillingAdapter를 직접 생성해도 구매·복원을 성공시킬 수 없도록 클래스 자체 guard를 추가.

### 파생 게임 업데이트 시 주의

- 실제 구매 수신을 구매 검증 완료로 해석하지 않는다. 게임/서버가 검증과 중복 지급 방지·저장을 끝낸 뒤 finish를 호출한다.
- 기존 `can_use_services()`는 분석 동의에 유지하고 광고 gate에는 `can_request_ads()`를 사용한다.
- native 스토어 계정 기능과 UMP required/동의 변경은 해당 게임의 실제 ID로 검증한 뒤 활성화한다.
- 실제 export·기기 증거와 남은 범위는 [VALIDATION.md](VALIDATION.md)를 따른다.

## 0.2.0 — 2026-10-02

### 추가

- `App.game_services`: 로그인·업적·리더보드 공통 Service, Debug Mock, Android/iOS Adapter 연결 코드.
- Android Godot Play Game Services v3.4.0 AAR와 export 연결(Gradle export opt-in), 기기 진단 장면.
- 게임 초기화 hook: `config/game.cfg`의 `app/init_script`에 지정한 `RefCounted` script의
  `before_app_initialize()`를 bootstrap이 `App.initialize()` 전에 호출한다. 기본값은 빈 값이다.
- [적용 절차](APPLYING.md): 가져오기 방법, 파일 분류, 출처 기록, 버전 업데이트.
- 루트 `CLAUDE.md`: Claude Code가 `AGENTS.md`를 불러오도록 `@AGENTS.md` import 줄만 둔다.

### 변경

- 템플릿 자체 문서를 `docs/template/`으로 이동했다.
  `docs/IMPLEMENTATION_PLAN.md` → `docs/template/IMPLEMENTATION_PLAN.md`,
  `docs/VALIDATION.md` → `docs/template/VALIDATION.md`.
  `docs/IMPLEMENTATION_PLAN.md`, `docs/VALIDATION.md` 경로는 파생 게임 문서용으로 비워 둔다.
- 저장 schema·migration 등록 위치를 bootstrap 수정에서 `app/init_script` hook으로 바꿨다.
- 데모 제목이 `GameConfig.TEMPLATE_VERSION`을 표시한다.

### 파생 게임 업데이트 시 주의

- 0.1.0에서 `scenes/bootstrap.gd`를 직접 고쳐 migration을 등록했다면 그 코드를 `game/`의 init script로 옮긴다.
- 템플릿 문서 경로를 참조하던 게임 문서·지침의 링크를 갱신한다.

## 0.1.0 — 2026-09-18

태그 없이 배포되었다. 해당 commit: `a5a42d3` (2026-09-16 최초), `9fde3f6` (2026-09-18 문서·Android 사용자 확인).

- Godot 4.7.2 / GDScript, Android·iOS 대상 scaffold.
- Autoload: GameConfig, Settings, SaveManager, AudioManager, SceneManager, App.
- 광고·결제·분석·동의·리뷰 Service와 Mock, release Mock 차단.
- bootstrap, 데모·전환 장면, headless 통합 검사, `tools/configure.gd`.
