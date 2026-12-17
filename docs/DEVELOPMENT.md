# 개발 상세 안내

처음 실행하는 방법은 [README](../README.md)를 먼저 본다.
이 문서는 설정, API, 모바일 빌드와 배포를 다룬다. 파일 경로와 명령은 모두 저장소 루트 기준이다.

## 목적

`game/`에 게임 로직만 얹어 여러 모바일 게임을 빠르게 시작하는 공통 템플릿이다.
광고·결제 SDK는 게임에서 직접 호출하지 않고 Service → 어댑터 계층으로 분리한다. 장르별 시스템, DI 프레임워크, 범용 EventBus는 넣지 않는다.

**현재 상태 (0.6.0):**
- **제공 기능:** 게임 스켈레톤 예제, 저장 백업·복구 팝업, 기기 언어 자동 적용, Android GPGS·Google Play Billing·AdMob·UMP 고정 연동, Google Play(AAB)·ONE store(APK) 배포 프리셋, 시작 시 미완료 구매 동기화, ONE store 결제 플러그인 소스.
- **미검증·미지원:** Play Console 실제 상품·계정 기능, ONE store 실기기 결제, iOS 네이티브 기능([STORE_RELEASE.md](STORE_RELEASE.md), [ANDROID_SERVICES.md](ANDROID_SERVICES.md), [검증 기록](template/VALIDATION.md) 참고).

## 요구 사항

- **Godot 4.7.2 Standard** (GDScript, 설치 검증값: `4.7.2.stable.official.ed1daf0bf`)
- **4.7.2 export templates** (다른 버전과 혼용 금지)
- Android·iOS별 도구는 아래 준비 절을 따른다.
- 명령은 저장소 루트에서 실행하며 `godot`이 PATH에 있는 환경을 기준으로 한다(macOS 앱은 `/Applications/Godot.app/Contents/MacOS/Godot` 사용). 별도 테스트 프레임워크나 Python 패키지는 필요 없다.

## 기술 스택

| 분류 | 이름 | 버전 | 플랫폼 | 호환성 | 상태 |
| --- | --- | ---: | --- | --- | --- |
| 엔진 | Godot Engine | 4.7.2 | 전체 | 기준 버전 | 고정 |
| 언어 | GDScript | 4.7.2 내장 | 전체 | 엔진 내장 | 고정 |
| 프레임워크 | 자체 Service / Mock / 공통 관리자 | 0.6.0 | 전체 | VALIDATION 참고 | 저장소 내 포함 |
| 게임 서비스 | Godot Play Game Services | v3.4.0 | Android | Debug·Release 로딩 통과, 계정 미검증 | 내장, Gradle 옵션 포함 |
| 결제 | GodotGooglePlayBilling | 3.3.0 | Android | JNI·조회 확인, 실제 구매 미검증 | 내장, Gradle 옵션 포함 |
| 결제 | GodotOneStoreIap (소스) + ONE store IAP SDK | 21.04.00 | Android (ONE store) | 컴파일·가짜 SDK 계약만 확인 | 소스 포함, 로컬 빌드 |
| 광고 / 동의 | Poing AdMob | 5.1.0 | Android | UMP 갱신·샘플 광고 기기 확인 | 내장, Gradle 옵션 포함 |
| 분석 / 리뷰 | 자체 Mock | 0.6.0 | 전체 | 4.7.2 데스크톱 검증 | Mock |
| iOS 네이티브 | 바이너리 없음 | N/A | iOS | 미검증 | 없음 |

Godot Engine은 **MIT** 라이선스다([저장소](https://github.com/godotengine/godot), [4.7.2 내려받기](https://godotengine.org/download/archive/4.7.2-stable/), [라이선스 고지](https://godotengine.org/license/)). 4.7.2 Standard와 같은 버전의 export templates를 함께 설치하며, 배포 시 엔진의 제3자 라이선스 고지를 보존해야 한다. 데모 WAV는 자체 생성한 단순 사인파다.

정확한 의존성·라이선스·하위 SDK 목록은 [README의 Dependency BOM](../README.md#dependency-bom)과 [DEPENDENCIES.md](DEPENDENCIES.md#채택-bom--mobile-template-bom-v060)에서 확인한다. 기본 Android 프리셋의 SDK 포함 옵션과 `*_native_verified`는 모두 `false`이며, iOS 네이티브와 외부 분석·리뷰 SDK는 아직 없다.

## 아키텍처

```text
Game (game/)
    ↓
Service (App.ads / App.billing / App.analytics / App.privacy / App.review / App.game_services)
    ↓
Adapter (Mock / unavailable / Android native / ONE store)
    ↓
Godot Plugin / Native SDK (Android Gradle 옵션 포함)
```

`AdsService`는 클래스, `App.ads`는 인스턴스다. 서비스마다 Autoload를 따로 등록하지 않으며 `App`이 소유한 서비스는 장면 전환 후에도 유지된다.

> 게임 코드는 모바일 플랫폼 플러그인에 직접 의존하면 안 된다.

상세 설계는 [ARCHITECTURE.md](ARCHITECTURE.md), AI 에이전트 진입 경로는 [AGENTS.md](../AGENTS.md)와 [CODEBASE_MAP.md](CODEBASE_MAP.md)를 참고한다.

## 디렉터리 구조

```text
addons/                 고정 Android GPGS·Billing·AdMob AAR와 내보내기 연결, ONE store AAR 로컬 출력 위치
autoload/               App, GameConfig, SaveManager, Settings, AudioManager, SceneManager
core/
  logging/              개발 로그
  platform/             플랫폼 구분, 기본 진동
  storage/              JSON 파일 입출력
services/
  ads/ billing/         Service, Android·ONE store 어댑터, Mock
  game_services/        로그인·업적·리더보드 Service, Android·iOS 어댑터, Mock
  analytics/ privacy/ review/
ui/
  common/               SafeArea
  loading/              화면 전환 오버레이
  settings/             재사용 SettingsPanel
  popup/                저장 복구 팝업(SaveRecoveryPopup)
scenes/                 bootstrap(초기화 훅)
demo/                   데모(main) 화면, 전환 확인 화면, probes/ Android 진단, assets/ 테스트 음원
game/                   게임별 코드·저장 구조 (초기에는 README만 존재)
examples/               game/에 복사해 쓰는 레퍼런스(게임 스켈레톤, 구매 처리). 내보내기 제외
native/                 템플릿 소유 네이티브 플러그인 소스(ONE store). 내보내기 제외
config/                 game.cfg, products.json
tests/                  실제 SceneTree 통합 검사, fixtures/ 검사용 스크립트
tools/                  새 게임 시작(new_game.sh), 설정 동기화(configure.gd), 문서 링크·버전 표기 검사(check_docs.py)
.github/workflows/      headless 통합 검사 CI
docs/                   설계, 의존성 기록, 개발 안내
  template/             템플릿 적용 절차, 변경 기록, 구현 계획·검증 기록
```

## 시작하기

1. Godot 4.7.2에서 `project.godot`을 Import한다.
2. F6 대신 **F5**로 `bootstrap`부터 실행한다(`main` 장면의 F6 실행도 초기화를 보완한다).
3. 저장·불러오기, 오디오, Mock 서비스를 차례로 눌러 확인한다. 광고 전에는 `Request Mock Consent` 또는 `Grant Mock Consent`를 먼저 누른다.
4. 화면을 아래로 스크롤해 구매 복원, 분석, 리뷰, 화면 전환, 설정을 확인한다.

```bash
godot --headless --path . --editor --import --quit
godot --headless --path . --scene res://tests/integration.tscn
godot --headless --path . --scene res://tests/integration.tscn -- --disabled
godot --headless --path . --scene res://tests/integration.tscn -- --native
godot --headless --path . --scene res://examples/game_skeleton/tests/game_tests.tscn
python3 tools/check_docs.py
```

통합 검사는 임시 폴더에 따로 저장하므로 `user://save.json`을 건드리지 않는다.
모든 결과가 `PASS`, 최종 요약(`INTEGRATION: …`, `GAME TESTS: …`)이 `0 failures`로 끝나며 `SCRIPT ERROR`·`Parse Error`가 없는지 확인한다. `.github/workflows/ci.yml`이 push·PR마다 공식 Godot 4.7.2 Linux 빌드(SHA-256 검증)로 위 명령과 `configure.gd` 동기화 결과를 검사한다.

## Godot MCP

기본 MCP로 Godot AI 4.6.2 에디터 플러그인을 켜 두고, Codex(`.codex/config.toml`)와 Claude Code(`.mcp.json`)에 같은 버전의 stdio 서버를 등록했다. 클라이언트와 Godot는 같은 기기·사용자 계정에서 실행한다.

두 클라이언트 설정은 HTTP 포트 **8642**, WebSocket 포트 **9500**을 쓴다(4.6.0부터의 새 설치 기본값). 포트는 프로젝트가 아니라 기기별 Editor Settings에 저장되므로 처음 한 번 아래를 확인한다.

- **포트:** Godot AI 독의 포트가 HTTP 8642·WS 9500인지 본다. 예전 버전을 쓰던 Mac은 8000으로 남아 있을 수 있으니 독에서 8642·9500으로 바꾸고 **Apply and Restart Server**를 누른다. 다른 프로그램이 8642를 쓰고 있어 바꿔야 한다면 `.mcp.json`과 `.codex/config.toml`의 `--port`도 같은 값으로 바꾼다.
- **자동 수정 끄기:** 독의 **Keep this project's clients up to date**를 끈다. 켜 두면 포트나 설정을 바꿀 때 편집기가 `.mcp.json`·`.codex/config.toml`을 직접 고쳐 저장소에 의도하지 않은 변경이 생긴다.
- **업데이트:** 독의 Update 버튼은 쓰지 않는다. 애드온만 바뀌어 두 클라이언트 설정의 버전과 어긋난다. 갱신 절차는 [DEPENDENCIES.md](DEPENDENCIES.md)를 따른다.
- **macOS 무인 실행:** 4.6.0 릴리스 노트에 따르면 화면이 잠긴 동안 일부 명령이 시간 초과될 수 있다(App Nap을 끄면 정상이었다는 보고). AI가 Mac에서 무인으로 편집기를 쓸 때 연결이 안 되면 headless 명령으로 진행한다.

1. `uvx --version`으로 uv **0.9.25 이상**(Python 3.11–3.14)을 확인한다. 첫 연결 시 PyPI에서 서버와 의존성을 내려받는다([uv 설치](https://docs.astral.sh/uv/getting-started/installation/)).
2. Godot 4.7.2로 프로젝트를 열어 둔 채 저장소 루트에서 클라이언트를 실행한다.
   - **Codex:** 프로젝트 신뢰 승인
   - **Claude Code:** 프로젝트 MCP 사용 승인
   - **기타 클라이언트:** Godot AI 독의 **Run this manually** 명령을 프로젝트 설정에 등록
3. `session_manage(op="list")` 결과에 프로젝트 경로와 `readiness="ready"`가 보이면 연결 완료다. 에디터가 여러 개면 대상 `session_id`로 `session_activate`를 호출한다.

Linux 클라우드에서 에디터 창 없이 연결하려면 아래 명령을 실행한 채 클라이언트를 연다(같은 `XDG_CONFIG_HOME` 사용). 일반 CI와 테스트는 기존 headless 명령을 쓴다.

```bash
GODOT_AI_ALLOW_HEADLESS=1 GODOT_AI_DISABLE_TELEMETRY=true godot --headless --editor --path .
```

**다른 MCP로 교체하기:**
1. **Project → Project Settings → Plugins**에서 **Godot AI**를 끈다.
2. 클라이언트의 프로젝트 설정에서 `godot-ai` 항목을 빼고 새 서버를 등록한다(에디터 플러그인이 필요하면 함께 활성화).
3. 클라이언트를 재시작해 연결을 확인한다. 이후 템플릿을 업데이트해도 게임의 선택을 유지한다.

## 새 게임 만들기

새 템플릿 복사본에서는 아래 한 명령이 1·2·4단계와 게임 검사를 한 번에 실행한다(스켈레톤을 `game/`에 복사, `[app]`의 이름·패키지·번들·방향·`main_scene`·`init_script` 설정, 예제 상품이 남아 있으면 결제 끄기, configure, `game/tests` 검사). 방향을 생략하면 `portrait`다.

```bash
tools/new_game.sh "내 첫 게임" com.mystudio.myfirstgame portrait
```

Godot은 `GODOT` 환경변수, PATH의 `godot`, macOS 기본 경로(`/Applications/Godot.app/Contents/MacOS/Godot`) 순서로 찾으며 4.7.2가 아니면 아무것도 바꾸지 않고 멈춘다. 패키지 ID는 Android 패키지와 iOS 번들 ID에 함께 쓰므로 영문 소문자·숫자와 점만 쓴다(`_`, `-` 불가). `game/`에 이미 게임 파일이 있으면 아무것도 바꾸지 않고 멈춘다. import와 게임 검사 출력은 임시 로그 폴더에 남고, 실패하면 그 내용과 경로를 보여 준다. 시작 장면은 `game/title.tscn`(타이틀 화면)이다. 직접 구성할 때의 단계는 아래와 같다.

1. 프로젝트를 복사하고 `config/game.cfg`의 이름, 버전, `build_number`, 패키지/번들 ID, 화면 방향을 바꾼다.
2. [examples/game_skeleton](../examples/game_skeleton/README.md)을 `game/`에 복사하거나 `game/main.tscn`을 직접 만들어 `app/main_scene`에 지정한다.
3. `config/products.json`에 논리 ID, 상품 타입, 스토어별 ID를 적고 쓰지 않는 기능 플래그는 `false`로 끈다.
4. `tools/configure.gd`를 실행해 설정을 반영한다. `main_scene`이 게임 장면인데 패키지·번들 ID나 결제를 켠 경우의 상품 ID가 `com.example`로 시작하면 파일을 바꾸지 않고 종료 코드 1로 끝난다.
5. 저장 스키마·마이그레이션이 필요하면 `game/`에 초기화 스크립트를 만들고 `app/init_script`에 지정한다([저장과 설정](#저장과-설정)).
6. 게임 장면에서는 공개 API만 사용한다. `demo/`는 통합 검사와 진단 preset이 쓰므로 지우지 않는다(iOS·스토어·Web 프리셋에서 자동 제외).
7. 결제를 쓰면 [examples/purchase_ledger](../examples/purchase_ledger/README.md)를 `game/`에 복사해 지급 규칙을 정한다.

기존 프로젝트 적용과 출처 기록은 [템플릿 적용 절차](template/APPLYING.md)를 따른다.

```gdscript
func _ready() -> void:
    App.ads.rewarded_completed.connect(_on_rewarded)
    App.billing.purchase_completed.connect(_on_purchase)

func _on_rewarded(placement_id: String) -> void:
    # game/ 안에서 게임별 보상을 정의한다.
    print(placement_id)

func _on_purchase(product_id: String, transaction: Dictionary) -> void:
    # transaction_id 기준 중복 지급 방지 정책은 게임이 정의한다.
    print(product_id, transaction.get("mock", false))
```

## 설정

`config/game.cfg`는 앱에 포함되는 **공개 설정**이다. 비밀 API 키나 서명 비밀번호는 넣지 않는다. 로컬 파일은 자동 병합되지 않는다.

| 위치 | 설정 항목 |
| --- | --- |
| `app` | `name`, `version`(앱 버전), `build_number`(제출 번호), `android_package`, `ios_bundle`, `orientation`, `pixel_art`, `main_scene`, `init_script` |
| `features` | `ads_enabled`, `iap_enabled`, `analytics_enabled`, `review_enabled`, `privacy_enabled`, `game_services_enabled` |
| `services` | `mode`(`mock` 또는 `native`), `allow_mobile_debug_mocks` |
| `save` | `autosave_seconds`(기본 30초), `recovery_popup`(기본 `true`) |
| `ads` | `android_mode`, `android_native_verified`, `use_test_ads`, `test_device_ids`, `retry_seconds`, Android/iOS App ID, 보상형·전면·배너 단위 ID |
| `billing` | `android_mode`, `android_native_verified`, `timeout_seconds`, `android_product_ids`, `onestore_product_ids`, `onestore_public_key` |
| `privacy` | `tag_for_under_age_of_consent` |
| `game_services` | `android_game_id`, `android_mode`, `android_native_verified`, `ios_native_verified`, `timeout_seconds`, `leaderboard_ids`, `achievement_ids` |
| `products.json` | 논리 ID → `type`, `android`, `onestore`, `ios` |

운영 ID와 공개 키는 Git에서 제외되는 `config/android.local.cfg`, `config/game_services.local.cfg`에 둔다. 내보내기 시 허용된 키만 빌드에 주입한다.
`orientation`은 `portrait`(기본값, 세로 고정), `landscape`, `sensor`, `sensor_portrait`, `sensor_landscape` 중 하나를 쓴다. 가로 고정(`landscape`·`sensor_landscape`)이면 configure가 기본 화면(720×1280)과 데스크톱 창(450×800)의 가로·세로 값을 바꿔 1280×720·800×450으로 맞추고, 세로 고정으로 돌아가면 다시 바꾼다. 값 자체는 유지하므로 게임이 정한 해상도는 그대로다. `sensor`는 크기를 바꾸지 않는다.
`pixel_art=true`면 configure가 캔버스 텍스처 필터를 Nearest로, 2D 변환·정점 스냅을 켜서 픽셀 아트가 흐려지지 않게 한다. `false`(기본값)로 되돌리고 다시 실행하면 Godot 기본값으로 돌아간다.

```bash
godot --headless --path . --script res://tools/configure.gd
```

- 이름·버전·화면 방향(가로·세로 고정이면 화면 크기 포함)·픽셀 아트 설정을 `project.godot`에, 패키지/번들 ID·버전·`build_number`를 모든 Android·iOS 프리셋에 반영한다.
- `Android Google Play`(AAB)·`Android ONE store`(APK) 프리셋이 없으면 새로 만들고 Gradle·SDK 포함 옵션을 기능 플래그에 맞춘다.
- 개발 전용 `Web` 프리셋(스레드 없음, 모바일용 ETC2/ASTC 텍스처 포함)을 맞춘다([휴대폰 브라우저로 확인하기](#휴대폰-브라우저로-확인하기-web-개발-전용)).
- 서명 설정과 진단(`probe`) 프리셋은 건드리지 않는다. 기존 `export_presets.cfg` 파싱에 실패하면 파일을 덮어쓰지 않고 종료한다.
- 스토어 제출마다 `build_number`를 올리고 다시 실행한다([STORE_RELEASE.md](STORE_RELEASE.md)). 기능 플래그는 앱 재시작 후 적용된다.

## Android 준비

아래 표는 Godot 4.7.2 Android Gradle 템플릿(`platform/android/java/app/config.gradle`)이 쓰는 버전이다. 템플릿의 네이티브 SDK·Gradle 빌드는 이 버전으로 검증했다.
[Godot 4.7 공식 Android 내보내기 안내](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html)는 최소 요구로 Platform 35·Build-Tools 35.0.1·NDK r28b를 적지만, Gradle 빌드는 아래 버전을 찾으므로 처음부터 이 버전으로 설치한다.

| 도구 | 기준 버전 |
| --- | --- |
| JDK | OpenJDK 17 권장 |
| Android SDK Platform | 36 (compile/target SDK 36, min SDK 24) |
| Build-Tools | 36.1.0 |
| Platform-Tools | 35.0.0 이상 |
| CMake | 3.10.2.4988404 |
| NDK | 29.0.14206865 |
| Command-line tools | 설치 버전 BOM에 기록 |

```bash
sdkmanager --sdk_root=<android_sdk_path> "platform-tools" "build-tools;36.1.0" "platforms;android-36" "cmdline-tools;latest" "cmake;3.10.2.4988404" "ndk;29.0.14206865"
```

네이티브 SDK가 필요 없는 기본 디버그 APK(`Use Gradle Build=false`)는 Custom Build Template 없이 빌드할 수 있다.
**Google Play AAB나 Android 플러그인 통합 시에는 Gradle 빌드와 4.7.2 Android Build Template이 필요하다**([공식 Gradle 안내](https://docs.godotengine.org/en/4.7/tutorials/export/android_gradle_build.html)).

1. **Editor → Manage Export Templates…**에서 4.7.2 export templates를 설치한다(Gradle 빌드 시 **Project → Install Android Build Template** 추가 실행).
2. OpenJDK 17과 Android SDK(위 표 패키지)를 설치한다.
3. **Editor Settings → Export → Android**에 Java SDK Path와 Android SDK Path를 지정한다.
4. **Project → Export… → Android**에서 ETC2/ASTC 경고가 보이면 `Import ETC2 ASTC`를 켠다.
5. 휴대폰의 USB 디버깅을 켜고 연결한 뒤 Godot의 Android 실행 버튼으로 디버그 앱을 설치한다(기기가 안 보이면 `adb devices` 확인).

- **권한:** 기본 프리셋은 `VIBRATE`만 쓴다. 네이티브 SDK를 넣으면 AAR 매니페스트 권한이 병합되므로 최종 merged manifest를 확인한다([ANDROID_SERVICES.md](ANDROID_SERVICES.md)).
- **네이티브 테스트:** Billing·AdMob·Play Games AAR는 `addons/`에 내장되어 있다. Play Console 내부 테스트 트랙으로 구매·복원을 확인하고, AdMob은 Google 샘플 ID(`use_test_ads=true`)로 먼저 테스트한다.
- **서명 키:** 저장소 밖에서 관리하며 릴리스에 디버그 키를 쓰지 않는다. `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` 환경변수로 주입할 수 있다(`export_credentials.cfg`·keystore는 `.gitignore` 대상).

## iOS 준비

[Godot 4.7 공식 iOS 내보내기 안내](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_ios.html)에 따라 macOS, 전체 Xcode, 4.7.2 export templates가 필요하다(정확한 macOS·Xcode·iOS SDK 버전은 첫 실기기 검증 시 BOM에 기록). 현재 iOS 빌드와 실기기 동작은 미검증 상태다.

1. `config/game.cfg`의 `ios_bundle`을 지정하고 `tools/configure.gd`를 실행한다.
2. iOS 프리셋에 Apple Team ID와 서명·프로비저닝을 로컬에서 설정한다.
3. 비어 있는 `build/ios/`로 내보낸 뒤 Xcode 프로젝트를 연다.
4. Xcode의 **Signing & Capabilities**에서 Team과 프로비저닝을 확인한다.
5. 실기기 디버그 실행 후 Archive로 릴리스 빌드를 검증한다.

- **결제·광고:** StoreKit/IAP는 App Store Connect 상품·sandbox 계정·entitlement 검증이 필요하며, StoreKit 2 0.2는 Experimental 단계라 제외했다. AdMob·UMP·ATT는 추후 광고 어댑터 선정 시 연동하며, Mock 동의는 실제 ATT 권한을 요청하지 않는다.
- **보안:** 인증서, `.p12`, `.p8`, 프로비저닝 프로필, 비밀번호는 커밋하지 않는다.

## 광고

```gdscript
if App.ads.is_rewarded_ready():
    App.ads.show_rewarded("revive")
App.ads.show_interstitial("between_rounds")
```

- `rewarded_completed(placement_id)`: 보상은 반드시 이 신호에서만 지급한다.
- `rewarded_failed(placement_id, reason)`: 비활성, 동의 부족, `busy`/`not_ready`, Mock 오류 시 발생한다.
- `interstitial_closed(placement_id)`, `ad_failed(placement_id, reason)`: 전면 광고 닫힘과 일반 오류 신호다.
- Mock은 0.3초 뒤 결과를 반환하며 화면과 개발 로그에서 확인할 수 있다.
- 배너는 API만 있고 `banner_not_implemented`로 실패한다. App Open·Native 광고는 지원하지 않는다.

## 인앱 결제

```gdscript
App.billing.purchase("REMOVE_ADS")
App.billing.restore_purchases()
```

상품 타입은 `consumable`, `non_consumable`, `subscription`이다. 게임은 논리 ID만 넘기고, 서비스가 현재 스토어(`GameConfig.store()`: `google_play` / `onestore` / `app_store`)의 상품 ID로 매핑한다. 구매·복원은 한 번에 하나씩만 진행하며 없는 상품은 `invalid_product`로 실패한다.

- 신호: `purchase_completed(product_id, transaction)`, `purchase_cancelled(product_id)`, `purchase_failed(product_id, reason)`, `restore_completed(transactions)`, `restore_failed(reason)`.
- **Mock:** 거래 Dictionary에 `transaction_id`, `product_id`, `store_id`, `type`, `mock=true`가 담긴다. Mock 복원은 **현재 실행 세션**의 비소모성·구독 상품만 반환한다.
- **Android 네이티브:** 가격·offer 조회, 대기(`pending`), 취소, 복원, acknowledge/consume을 지원한다. `transaction_received`는 미검증 수신이므로 게임(또는 서버)이 검증·중복 지급 방지·저장을 끝낸 뒤 `finish_purchase(token)`을 호출한다.
- **미완료 거래 동기화:** 앱 시작·재개 시 보유 구매를 조용히 조회해 미완료 거래를 `transaction_received`로 다시 보낸다(`restore_completed`는 발생하지 않음). 신호 연결 전에 도착한 거래는 `App.billing.get_unfinished_transactions()`로 확인한다([purchase_ledger 예제](../examples/purchase_ledger/README.md), [구매 API 계약](ANDROID_SERVICES.md#google-play-billing-계약)).
- 영수증 검증 서버와 게임별 보상·구독 만료 정책은 포함하지 않는다. 중복 지급 방지와 영구 권한은 게임이 직접 관리한다.

## Mock 서비스

데스크톱 디버그는 기본이 `mode="mock"`이다(`Engine.is_editor_hint()`가 `false`여도 동작). 모바일 디버그에서 Mock을 쓰려면 `allow_mobile_debug_mocks=true`를 추가한다.
**릴리스 빌드에서는 어떤 설정을 해도 Mock이 선택되지 않으며**, `MockBillingAdapter` 직접 호출도 차단된다.
Android 네이티브는 SDK 포함 옵션·`mode`·`*_native_verified`가 모두 맞을 때만 활성화되고, 아니면 `unavailable`이 된다.

```gdscript
App.billing.set_mock_result("cancel") # success / cancel / error, 다음 요청에만 적용
App.billing.purchase("REMOVE_ADS")
App.ads.set_mock_result("error")
App.privacy.set_mock_status("denied")
App.privacy.request_consent()
App.analytics.track_event("level_started", {"level": 1})
App.analytics.set_user_property("language", "ko")
App.review.request_review()
```

- `Privacy` 초기 상태는 `unknown`이다. 광고 자격은 `can_request_ads()`, 분석 허용은 `can_use_services()`로 구분한다.
- 네이티브 UMP의 `ads_allowed`는 광고 요청 자격만 뜻하며 분석 동의가 아니다. `privacy_enabled=false`여도 광고·분석은 차단된다.
- 분석 Mock은 이벤트·속성 이름만 로그에 남기고 값은 출력하지 않는다. 리뷰의 `mock_requested`는 실제 창 표시나 작성 완료를 뜻하지 않는다.

## 저장과 설정

```gdscript
SaveManager.set_value("progress", {"level": 2})
var error := SaveManager.save_slot()
SaveManager.load_slot()
Settings.set_setting("bgm_volume", 0.7)
Settings.set_setting("haptics_enabled", true)
```

- **저장 형식:** `user://save.json` 단일 슬롯, `{ "version": 1, "data": {...} }`. JSON 호환 타입만 쓰며 불러온 숫자는 `float`일 수 있어 정수는 `int(...)`로 읽는다.
- **자동 저장:** `set_value()`가 변경 표시를 남기며 30초마다, 앱 일시정지 시, 종료 시 자동 저장한다(`data`를 직접 수정했으면 `mark_dirty()` 호출).
- **백업·복구:** `.tmp` 파일에 쓴 뒤 이름을 바꾸고 직전 파일을 `save.json.bak`으로 남긴다. 원본이 없거나 손상되면 `.bak`으로 복구하고 `recovered_from_backup(error)`를 보낸다(버전·마이그레이션 오류는 백업으로 되돌리지 않음).
- **복구 실패:** 기존 파일을 보존하고 쓰기를 차단한 채 `bootstrap`이 `SaveRecoveryPopup`(다시 시도 / 두 번 눌러 새로 시작)을 띄운다. 새로 시작하면 손상 원본을 `save.json.unreadable`로 보관한다. 팝업 문구는 `SAVE_RECOVERY_*` 번역 키로 바꿀 수 있고, `[save] recovery_popup=false`면 게임이 직접 `reset_slot()` 흐름을 구현한다.
- **한계:** 암호화, 클라우드 저장, 갑작스러운 전원 차단 보호, 다중 프로세스 동시 쓰기는 제공하지 않는다. 저장 실패 시 `save_failed`/`load_failed` 신호를 보내며 종료 저장에 실패하면 자동 종료를 보류한다.

게임별 스키마와 마이그레이션은 `config/game.cfg`의 `app/init_script`에 지정한 `RefCounted` 스크립트의 `before_app_initialize()`에서 등록한다. `bootstrap`이 `App.initialize()` 직전에 호출하며, F6으로 게임 장면만 실행하면 호출되지 않으므로 저장 확인은 F5로 한다. 스크립트 오류가 나면 로그만 남기고 계속 진행하므로 더 높은 버전의 저장 파일은 불러오기 실패(쓰기 차단)가 된다.

```gdscript
# game/game_init.gd — config: init_script="res://game/game_init.gd"
extends RefCounted

func before_app_initialize() -> void:
    SaveManager.schema_version = 2
    SaveManager.register_migration(1, func(old: Dictionary) -> Dictionary:
        old["new_field"] = 0
        return old)
```

- **`Settings`:** `user://settings.cfg`에 변경 즉시 저장한다(BGM·SFX·UI 볼륨, `haptics_enabled`, `language`, 게임 옵션). `language` 기본값은 빈 값(기기 언어)이며 번역이 없는 언어는 `en`으로 표시된다(`.po` 등록 예시는 [game_skeleton](../examples/game_skeleton/README.md) 참고, 목록 변경은 `SettingsPanel.languages`).
- **`AudioManager`:** BGM 1개, SFX·UI 최대 16개를 동시에 재생한다. 반복 여부는 `AudioStream` 리소스에서 정한다.

## 내보내기

```bash
mkdir -p build/android build/ios
godot --headless --path . --script res://tools/configure.gd
godot --headless --path . --export-debug Android build/android/game.apk
godot --headless --path . --export-release 'Android Google Play' build/android/game-google-play.aab
godot --headless --path . --export-release 'Android ONE store' build/android/game-onestore.apk
godot --headless --path . --export-debug iOS build/ios/game.zip
```

- `Android`는 개발용 APK(Gradle 미사용), 스토어 업로드는 `Android Google Play`(AAB)·`Android ONE store`(APK, Android Build Template 필요)를 쓴다. iOS 릴리스는 Xcode 서명·Archive까지 마쳐야 한다.
- 패키지에 `config/game.cfg`·`products.json`은 포함되고, `tests/`, `tools/`, `docs/`, `examples/`, `native/`, 로컬 설정은 제외된다. `main_scene`이 데모가 아니면 배포 프리셋에서 데모·진단 파일도 자동 제외된다(통합 검사 때문에 저장소에서 지우지는 않는다).
- 실제 빌드·기기 검증 범위는 [검증 기록](template/VALIDATION.md) 참고(실제 스토어 구매·계정 기능과 iOS는 미검증).

### 휴대폰 브라우저로 확인하기 (Web, 개발 전용)

Android SDK나 USB 연결 없이 같은 Wi-Fi의 휴대폰 브라우저로 화면과 조작감을 빠르게 볼 때 쓴다. 스토어 배포용이 아니며, 광고·결제·게임 서비스는 Mock으로만 동작하고 저장 데이터는 브라우저에 남는다.

1. **Editor → Manage Export Templates…**에 4.7.2 export templates(Web 포함)가 설치돼 있는지 확인한다.
2. **Editor → Editor Settings → Export → Web**에서 **HTTP Host**를 `0.0.0.0`으로 바꾸고(기본값은 이 Mac에서만 열린다) **Use TLS**를 켠다. 포트는 기본 8060이다. Web 빌드는 HTTPS(Secure Context)에서만 시작하고 예외는 `localhost`뿐이라, 휴대폰에서 `http://`로 열면 "use HTTPS" 안내만 뜬다. **TLS Key**·**TLS Certificate**를 비워 두면 편집기가 자체 서명 인증서를 만들어 쓴다.
3. 편집기 오른쪽 위 실행 버튼 옆의 **Remote Deploy(Run in Browser)**에서 `Web`을 누른다. Mac 브라우저가 `https://0.0.0.0:8060/tmp_js_export.html` 같은 주소로 열린다.
4. Mac의 IP를 확인한다(`ipconfig getifaddr en0`). 휴대폰 브라우저에서 그 주소의 호스트(`0.0.0.0` 또는 `localhost`)를 Mac IP로 바꿔 `https://`로 연다(예: `https://192.168.0.10:8060/tmp_js_export.html`). 자체 서명 인증서라 "연결이 비공개로 설정되어 있지 않음" 같은 경고가 한 번 뜨는데, 이 Mac의 개발용 주소일 때만 **고급 → 계속 진행**으로 넘긴다.
5. macOS 방화벽이 Godot의 연결을 물으면 허용한다. 끝나면 HTTP Host를 기본값으로, Use TLS를 끈 상태로 되돌려도 된다.

명령으로 파일만 만들 때는 `godot --headless --path . --export-debug Web build/web/index.html`을 쓴다. 이 경우 `.wasm`을 올바른 형식으로 보내는 정적 서버가 필요하고, 휴대폰에서 열려면 그 서버도 HTTPS여야 한다(Mac 자신의 `localhost`는 HTTP로도 열린다).

## 의존성 업그레이드 정책

엔진과 플러그인은 자동 업그레이드하지 않으며 `latest`를 쓰지 않는다. Godot 기본 기능으로 해결되지 않을 때만 새 의존성을 도입하고 출처·라이선스·버전·네이티브 SDK를 BOM에 기록한다.

```text
태그 및 호환성 검사 → Android 테스트 → iOS 테스트 → BOM 갱신 → 템플릿 버전 갱신
```

- 업스트림의 호환 표기와 실제 기기 검증은 구분한다.
- 템플릿 버전은 SemVer로 `GameConfig.TEMPLATE_VERSION`, README, [변경 기록](template/CHANGELOG.md)에 함께 갱신한다(`config/game.cfg`의 `app/version`은 게임 앱 버전으로 별개).
- 릴리스 순서: 버전·변경 기록 갱신 → 통합 검사 → 기본 브랜치 병합 → `vX.Y.Z` annotated tag 푸시(태그 없는 커밋은 해시로 출처 기록).

## 알려진 제약 사항

- 실제 스토어 구매·계정 기능, iOS 네이티브, 전체 Safe Area·뒤로가기·회전·진동·생명주기 조합은 미검증이다([VALIDATION.md](template/VALIDATION.md)).
- `SafeArea`는 전체화면 모바일 캔버스 기준이다(다중 창·특수 뷰포트는 게임에서 보완).
- `SceneManager`는 두 프레임 뒤 메인 스레드에서 로드한다. 큰 장면은 잠시 멈출 수 있으며 비동기 스트리밍은 지원하지 않는다.
- UMP의 필수(REQUIRED) 동의 화면·거부·설정 변경은 추가 기기 검증이 필요하다. iOS ATT는 없다.
- 배너·미디에이션, 서버 결제 검증, 구독 갱신·만료 정책은 후속 과제다(로컬 지급 기록은 예제로만 제공).
- ONE store 결제는 컴파일·가짜 SDK 검사까지만 완료했다. iOS 결제·광고·Game Center 네이티브 플러그인은 없다.
- 데모 화면 번역은 없으며 번역 예시는 `game_skeleton`의 `en`·`ko`뿐이다.
- 저장 백업은 직전 1세대만 유지한다. 복구 팝업의 실기기 화면(Safe Area·회전)은 미검증이다.
- 프레임워크는 게임별 데이터·보상·구매 권한(entitlement)을 정의하지 않는다.

## 문제 해결

| 증상 | 확인할 내용 |
| --- | --- |
| `class not found` 오류 | Godot 4.7.2 에디터로 한 번 import한 뒤 재실행 |
| 광고가 `not_ready` 상태 | 기능 플래그, 어댑터 선택, `can_request_ads()`, 네이티브 로드 상태 |
| 모바일에서 `unavailable` | Mock은 Debug·`mode`·`allow_mobile_debug_mocks`, 네이티브는 SDK 포함 옵션·기능별 `mode`·`*_native_verified`·로컬 설정 |
| 구매 `disabled` / `invalid_product` | `iap_enabled` 플래그, 논리 ID·타입·스토어 상품 ID |
| 소리가 나지 않음 | BGM·SFX·UI 볼륨, 기기 음량, 오디오 스트림(headless는 무음) |
| 저장이 계속 실패함 | `write_blocked`, 쓰기 권한, 저장 공간, 스키마·마이그레이션, 오류 신호 |
| 앱 이름·방향이 안 바뀜 | `tools/configure.gd` 실행 후 프로젝트 재시작 |
| Android build-tools 오류 | Android SDK Path, `adb`/`apksigner`, 4.7.2 export templates 설치 |
| iOS 내보내기 실패 | `ios.zip`, 전체 Xcode, Team ID, 프로비저닝 |

의존성 기록은 [DEPENDENCIES.md](DEPENDENCIES.md), 검증 범위는 [VALIDATION.md](template/VALIDATION.md)에서 확인한다.
