# godot-mobile-template

Project: godot-mobile-template  
Godot: 4.7.2  
Language: GDScript  
Targets: Android / iOS  
Template Version: 0.6.0

**Godot 4.7.2 모바일 게임용 시작 템플릿**이다.
저장, 설정, 오디오, 화면 전환 같은 공통 기능을 제공하며 게임 코드는 `game/`에 작성한다.

- **개발·테스트:** 데스크톱·모바일 디버그 환경에서 Mock 광고·결제·게임 서비스를 바로 테스트할 수 있다.
- **Android:** Google Play Games·Billing·AdMob·UMP 플러그인을 고정 버전으로 내장하고, Google Play(AAB)·ONE store(APK) 배포 프리셋을 제공한다. ONE store 결제 플러그인은 소스만 포함한다(실기기 미검증).
- **iOS:** 기본 내보내기 프리셋만 있으며 네이티브 결제·광고·Game Center 플러그인은 아직 없다.
- 실제 검증 범위와 남은 항목은 [검증 기록](docs/template/VALIDATION.md)에 정리했다.

## 1. 먼저 실행해 보기

1. [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) **Standard 버전**을 설치한다.
2. 프로젝트를 내려받는다(ZIP이면 압축 해제).
3. Godot에서 **Import**를 누른 뒤 폴더 안의 `project.godot`을 선택한다.
4. 오른쪽 위 **▶ 실행 버튼** 또는 **F5**를 누른다.

`MOBILE TEMPLATE` 화면이 뜨면 성공이다.

### AI로 편집기 연결하기 (선택)

기본 Godot MCP로 **Godot AI 4.6.2**(에디터 플러그인 + Codex·Claude Code 설정, 포트 8642)를 포함한다. `uvx` 환경에서 프로젝트를 Godot로 열고 같은 폴더에서 클라이언트를 실행하면 바로 연결된다. 다른 MCP를 쓰는 프로젝트는 기존 설정을 유지한다([연결·교체 안내](docs/DEVELOPMENT.md#godot-mcp)).

## 2. 버튼을 눌러 확인하기

화면 아래쪽 버튼은 스크롤하면 보인다. **Mock**은 실제 광고·결제 없이 동작을 시험하는 테스트 모드다.

| 확인 항목 | 누를 버튼 | 화면 표시 결과 |
| --- | --- | --- |
| 저장·불러오기 | `Save Test` → `Load Test` | 저장한 값 표시 |
| 소리 재생 | `Play BGM`, `Play SFX` | 배경음·효과음 재생 |
| 보상형 광고 (Mock) | `Grant Mock Consent` → `Show Mock Rewarded Ad` | `rewarded_completed` |
| 구매 성공 (Mock) | `Mock Purchase Success` | `purchase_completed` |
| 구매 취소·오류 (Mock) | `Mock Purchase Cancel`, `Mock Purchase Error` | `purchase_cancelled`, `purchase_failed` |
| 구매 복원 (Mock) | 구매 성공 후 `Restore Mock Purchases` | `1 item(s)` |
| 화면 전환 | `Scene Transition` | 다른 화면으로 이동 |
| 게임 서비스 로그인 (Mock) | `Game Services Sign In` | `authenticate`, `mock: true` |
| 업적·점수 제출 (Mock) | 로그인 후 `Unlock Demo Achievement`, `Submit Demo Score` | 각 요청의 Mock 완료 결과 |
| 업적·리더보드 화면 (Mock) | 로그인 후 `Show Achievements`, `Show Leaderboard` | `ui_status: requested` (실제 스토어 화면 미표시) |

Mock 구매 복원은 앱을 끄지 않은 상태에서 확인한다(실제 스토어 구매 내역이 아님).

## 3. 내 게임 만들기

1. 새 게임 폴더를 준비한다. 복사 방법과 출처 기록은 [템플릿 적용 절차](docs/template/APPLYING.md)를 따른다(AI 작업 시에도 동일).
   게임 스켈레톤으로 시작한다면 아래 한 명령이 2~4단계를 대신한다(Godot 4.7.2가 macOS 기본 경로나 PATH에 있어야 함). 패키지 ID는 영문 소문자·숫자와 점만 쓴다.
   시작 장면은 스켈레톤의 `game/title.tscn`이고 `config/game.cfg`도 함께 바뀌므로, 이 명령을 썼다면 2~4단계를 건너뛰고 5단계로 간다.

   ```bash
   tools/new_game.sh "내 첫 게임" com.mystudio.myfirstgame portrait
   ```

2. Godot에서 **Scene → New Scene → 2D Scene**을 선택해 `game/main.tscn`으로 저장한다.
   기본 화면 구조(타이틀·플레이·결과)가 필요하면 [게임 스켈레톤 예제](examples/game_skeleton/README.md)를 `game/`에 복사한다.
3. [config/game.cfg](config/game.cfg)의 `[app]` 섹션에서 아래 값을 바꾼다.

```ini
name="내 첫 게임"
android_package="com.mystudio.myfirstgame"
ios_bundle="com.mystudio.myfirstgame"
main_scene="res://game/main.tscn"
orientation="portrait"
```

`portrait`(기본값)는 세로 고정, `landscape`는 가로 고정, `sensor`는 기기 회전에 따라 화면 방향이 바뀐다. 가로 고정이면 다음 단계의 설정 반영이 화면 크기도 1280×720으로 바꾼다. 픽셀 아트 게임이면 `pixel_art=true`도 넣는다.
패키지·번들 ID는 게임마다 고유한 값으로 정한다. `main_scene`을 게임 장면으로 바꾼 뒤에는 `com.example`로 시작하는 ID가 남아 있으면 다음 단계의 설정 반영이 오류로 멈춘다. 결제를 쓰지 않으면 `[features]`의 `iap_enabled=false`로 끄고, 쓴다면 [config/products.json](config/products.json)의 예제 상품 ID도 게임 ID로 바꾼다.

4. 프로젝트 폴더에서 아래 명령으로 설정을 반영한다(`godot`이 PATH에 있으면 경로 대신 `godot` 사용).

```bash
# macOS 기본 설치 경로 기준
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/configure.gd
```

명령 실행이 번거롭다면 AI에게 **“config/game.cfg의 설정을 프로젝트에 반영해 줘”**라고 요청해도 된다.

5. 프로젝트를 다시 열고 **F5**를 누른다. 직접 만들었다면 `game/main.tscn`이 열린다(처음엔 빈 화면이 정상). `tools/new_game.sh`를 썼다면 스켈레톤의 타이틀 화면이 열린다.

게임 파일은 `game/`, 설정은 `config/`에 둔다. 저장 스키마·마이그레이션은 [game/README.md](game/README.md), 프레임워크 수정은 [코드 안내서](docs/CODEBASE_MAP.md)를 참고한다.

## 4. 휴대폰에서 실행하기

- **Android:** [Android 준비 안내](docs/DEVELOPMENT.md#android-준비)대로 도구를 설치한 뒤, 휴대폰의 **USB 디버깅**을 켜고 연결해 Godot의 Android 실행 버튼을 누른다.
- **iPhone:** Mac과 Xcode가 필요하다([iOS 준비 안내](docs/DEVELOPMENT.md#ios-준비)).

휴대폰 **Debug 빌드**에서는 광고·결제가 기본으로 Mock으로 동작한다. `config/game.cfg`의 `[services]` 기본값이 이미 아래와 같으므로 바꿀 것은 없고, Debug 빌드로 설치하면 된다(Release 빌드에서는 Mock이 꺼진다).

```ini
[services]
mode="mock"
allow_mobile_debug_mocks=true
```

### 네이티브 SDK 연동

기본 모드는 Mock이다. 네이티브를 쓰려면 기능별 `mode`, `*_native_verified`, 스토어 콘솔 ID를 따로 설정한다.

- **Android 결제·광고·동의:** Google Play Billing·AdMob·UMP 플러그인을 내장하며 Gradle 프리셋에서 SDK를 선택해 빌드한다([연동 안내](docs/ANDROID_SERVICES.md)).
- **게임 서비스 (GPGS / Game Center):** 공통 API·Mock과 플랫폼 어댑터를 제공한다. Android Play Games(v3.4.0) 플러그인을 내장하며, 실제 계정 기능은 Play Console 설정 후 검증해야 한다([게임 서비스 안내](docs/GAME_SERVICES.md)).

## 5. 스토어에 올리기

출시 전에는 [스토어 배포 안내](docs/STORE_RELEASE.md)의 점검표를 따른다.

- `config/game.cfg`의 `build_number`를 올리고 `tools/configure.gd`를 실행하면 `Android Google Play`(AAB), `Android ONE store`(APK), `iOS` 프리셋이 갱신된다. `Web` 프리셋은 휴대폰 브라우저 확인용 개발 전용이며 스토어에 올리지 않는다.
- `main_scene`을 게임 장면으로 바꾸면 배포 프리셋에서 데모 파일이 빠진다.
- 구매 지급과 중복 방지는 [구매 처리 예제](examples/purchase_ledger/README.md)를 `game/`에 복사해 구현한다.
- iOS는 네이티브 결제·광고 플러그인이 없어 수익화 게임을 아직 출시할 수 없다. ONE store 배포용 AAR은 [ONE store 연동 안내](docs/ONESTORE.md)를 보고 로컬에서 빌드한다.

## 잘 안 될 때

| 문제 | 먼저 확인할 내용 |
| --- | --- |
| 광고 실행 실패 | `Grant Mock Consent` 버튼을 먼저 누른다 |
| 휴대폰에서 `Unavailable` 표시 | `[services]`의 Mock 설정을 확인하고 Debug 빌드로 다시 설치한다 |
| 소리가 나지 않음 | 기기 음량과 데모 화면 아래쪽 Volume 설정을 확인한다 |
| 새 게임 대신 데모 화면이 열림 | `config/game.cfg`의 `main_scene` 경로와 파일 저장 여부를 확인한다 |
| 시작할 때 저장 복구 화면이 열림 | 복구는 저장·백업 확인 후 `Try again`(더 새 버전 백업은 해당 버전 앱에서 실행), 초기화는 `Start new game`을 두 번 누른다 |
| 앱 내보내기 실패 | [Android 준비](docs/DEVELOPMENT.md#android-준비) 또는 [iOS 준비](docs/DEVELOPMENT.md#ios-준비) 항목을 확인한다 |

## Dependency BOM

고정 버전 목록이다. 버전은 자동으로 올리지 않는다.

| 구성 | 버전 · 출처 | 라이선스 · 포함 SDK · 상태 |
| --- | --- | --- |
| Godot / 내장 GDScript | 4.7.2 | MIT, 기준 엔진 |
| 에디터 MCP | [Godot AI 4.6.2](https://github.com/hi-godot/godot-ai/releases/tag/v4.6.2) | MIT. 애드온·Python 서버 동일 버전, 모바일 SDK 없음 |
| 이 템플릿 | 0.6.0 ([변경 기록](docs/template/CHANGELOG.md)) | 저장소 내 자체 프레임워크 |
| Android 결제 플러그인 | [GodotGooglePlayBilling 3.3.0](https://github.com/godot-sdk-integrations/godot-google-play-billing/releases/tag/3.3.0) | MIT. Google Billing `9.1.0`; Gradle 옵션으로 포함, 실제 스토어 구매 미검증 |
| Android 광고 플러그인 | [Poing AdMob 5.1.0](https://github.com/poingstudios/godot-admob-plugin/releases/tag/v5.1.0) | MIT. Google Next-Gen Ads `1.4.0`, UMP `4.0.0`, ConstraintLayout `2.2.0` (Apache-2.0); Gradle 옵션으로 포함 |
| 게임 서비스 공통 계층 | 0.6.0 (템플릿 내 GDScript) | Service·Mock·어댑터 구현, 실제 계정 기능 미검증 |
| Android Play Games 플러그인 | [v3.4.0](https://github.com/godot-sdk-integrations/godot-play-game-services/releases/tag/v3.4.0) | MIT. Google `play-services-games-v2:22.1.0` ([약관](https://developers.google.com/terms)), `gson:2.14.0` (Apache-2.0); Gradle 옵션으로 포함, 4.7.2 Debug·Release 기기 로딩 통과, 계정 미검증 |
| ONE store 결제 | 템플릿 내 `GodotOneStoreIap` 소스 (로컬 빌드, AAR Git 제외) | ONE store IAP SDK `21.04.00`, `sdk-auth`·`sdk-base` `1.2.2` ([ONE store SDK 약관](https://m.onestore.co.kr/common/license/ONESTORE_SDK_TERMS.html)); 기기 미검증 |
| iOS Game Center | 바이너리 없음 | [고정 소스·호환성 기록](docs/DEPENDENCIES.md#게임-서비스-최초-도입-기록--2026-10-01) |
| CI | GitHub Actions `actions/checkout` v5.0.1 (커밋 고정) | MIT. Godot 4.7.2 Linux 공식 빌드 SHA-256 검증 |

주요 간접 의존성 버전과 전체 목록을 다시 뽑는 방법은 [Android 간접 의존성 요약](docs/DEPENDENCIES.md#android-간접-의존성-요약)을 참고한다.
Billing SDK용 Kotlin runtime은 `2.2.10`(Apache-2.0)이 적용되며, 기준 템플릿의 Kotlin Gradle plugin은 `2.1.21`을 유지한다.

## 더 자세히 보기

**개발·API 안내**
- [개발 상세 안내](docs/DEVELOPMENT.md): 설정, 코드 예제, Android·iOS 빌드 방법
- [게임 스켈레톤 예제](examples/game_skeleton/README.md): 타이틀·플레이·결과, 일시정지, 저장, 번역, 게임 검사
- [구매 처리 예제](examples/purchase_ledger/README.md): 서버 검증 없이 시작하는 구매 지급·중복 방지 레퍼런스

**플랫폼·스토어 연동**
- [Android 결제·광고·동의](docs/ANDROID_SERVICES.md): 고정 SDK, 로컬 설정, 구매 계약, 샘플 광고 진단
- [게임 서비스 안내](docs/GAME_SERVICES.md): 로그인·업적·리더보드 API, Mock·네이티브 연동 요건
- [Android Play Games 설정](docs/ANDROID_PLAY_GAMES.md): Gradle 진단 빌드, Console ID·OAuth·테스터, 실기기 검증
- [ONE store 연동](docs/ONESTORE.md): 플러그인 빌드, 설정, 기기 검증 항목
- [스토어 배포 안내](docs/STORE_RELEASE.md): Google Play·App Store·ONE store 요건, 배포 프리셋, 출시 점검표

**템플릿 관리·설계 참고**
- [템플릿 적용 절차](docs/template/APPLYING.md): 새 게임 적용, 출처 기록, 버전 업데이트
- [변경 기록](docs/template/CHANGELOG.md): 버전별 변경 내용
- [검증 기록](docs/template/VALIDATION.md): 실제 검증 범위와 남은 항목
- [도구·라이선스 기록](docs/DEPENDENCIES.md): 의존성 버전과 사용 조건
- [AI 작업 규칙](AGENTS.md) · [코드 안내서](docs/CODEBASE_MAP.md) · [설계 설명](docs/ARCHITECTURE.md)
