# 게임 서비스 — 로그인·업적·리더보드

게임 코드는 `App.initialize()` 이후 `App.game_services`만 쓰며 네이티브 플러그인에 직접 접근하지 않는다.
공통 Service, 데스크톱·모바일 디버그 Mock, Android·iOS 어댑터를 제공한다.
**Android v3.4.0 AAR는 Godot 4.7.2 Debug·Release 기기 로딩을 통과했다. 실제 Google·Apple 계정 연동은 미검증이며 iOS 바이너리는 아직 없다.**

## 사용

결과 신호를 먼저 연결한다. 반환값 `OK`는 요청이 어댑터에 전달되었다는 뜻일 뿐이므로 성공 여부는 신호로 판단한다.

```gdscript
func _ready() -> void:
	App.game_services.request_completed.connect(_on_game_services_completed)
	App.game_services.request_failed.connect(_on_game_services_failed)

func sign_in() -> void:
	App.game_services.authenticate()

func _on_game_services_completed(operation: String, details: Dictionary) -> void:
	print(operation, details)
	if operation == "authenticate":
		App.game_services.submit_score("MY_SCORE", 100)

func _on_game_services_failed(operation: String, reason: String) -> void:
	print(operation, reason)
```

| 메서드 | 의미 |
| --- | --- |
| `authenticate() -> Error` | 로그인 요청 |
| `is_authenticated() -> bool` | 현재 어댑터의 인증 상태 반환 |
| `submit_score(leaderboard_id: String, score: int) -> Error` | 논리 리더보드 ID로 점수 제출 |
| `unlock_achievement(achievement_id: String) -> Error` | 일반 업적 완료(iOS는 진행률 100% 제출) |
| `show_leaderboard(leaderboard_id: String) -> Error` | 지정 리더보드 화면 표시 요청 |
| `show_achievements() -> Error` | 업적 화면 표시 요청 |
| `set_mock_result(result: String)` | 디버그 Mock 결과(`success`, `cancel`, `error`) 선택 |

- `request_completed(operation, details)`에는 `logical_id`가 담긴다(Mock은 `mock=true` 포함).
- `request_failed(operation, reason)` 사유: `disabled`, `unavailable`, `busy`, `not_authenticated`, `invalid_id`, `unconfigured_id`, `cancelled`, `authentication_failed`, `mock_error`, `native_error` / `native_error:<코드>`, `score_out_of_range`, `timeout` 등.
- 요청 거절은 반환 `Error`와 실패 신호로 알리며, 완료·실패 핸들러 안에서 바로 다음 요청을 시작할 수 있다.

## 설정과 논리 ID

`config/game.cfg`의 `features/game_services_enabled`와 `services/mode`를 쓴다. 디버그에서 `GameConfig.use_mocks()`가 허용되면 Mock을 선택하며, 릴리스에서는 Mock을 쓰지 않는다(Mock 어댑터 자체 차단). 업적 규칙·보상·저장 스키마는 `game/`에서 관리한다.

```ini
[game_services]
android_game_id=""
android_mode="inherit"
android_native_verified=false
ios_native_verified=false
timeout_seconds=120.0
leaderboard_ids={"MY_SCORE": {"android": "", "ios": ""}}
achievement_ids={"MY_WIN": {"android": "", "ios": ""}}
```

키는 논리 ID, `android`·`ios` 값은 플랫폼 콘솔 ID다. 없는 키는 `invalid_id`, 빈 네이티브 ID는 `unconfigured_id` 오류를 반환한다. Mock은 논리 ID만 등록하면 플랫폼 ID 없이도 테스트할 수 있다(`DEMO_SCORE`, `DEMO_FIRST_WIN`은 데모용).

## 네이티브 전환과 플랫폼별 요건

네이티브 모드는 `mode="native"`와 해당 플랫폼의 `*_native_verified=true`가 모두 필요하다. Android는 `android_mode="native"`로 게임 서비스만 따로 네이티브로 켤 수 있다(`inherit`는 공통 `mode` 따름).
`*_native_verified`는 실수로 네이티브를 켜지 않기 위한 활성화 플래그(기본 `false`)이므로 검증이 끝나기 전에는 배포 설정에서 열지 않는다. SDK가 없거나 API가 다르면 `unavailable` 상태가 되며, 기능이 꺼져 있으면 플러그인을 초기화하지 않는다.

### Android

- 대상: [Godot Play Game Services v3.4.0](https://github.com/godot-sdk-integrations/godot-play-game-services/releases/tag/v3.4.0) (`addons/play_game_services/`에 AAR·MIT 고지 내장, 원본 GDScript Autoload 미사용).
- `AndroidGameServicesAdapter`가 `GodotPlayGameServices` 네이티브 싱글턴을 직접 감싼다(메서드 `initialize`, `signIn`, `isAuthenticated`, `submitScore`, `unlockAchievement`, `showLeaderboard`, `showAchievements`와 신호 `userAuthenticated`, `scoreSubmitted`, `achievementUnlocked`).
- 네이티브 요청 전 `isAuthenticated`를 비동기로 재확인하며, 미인증이면 게임이 다시 로그인을 요청한다.
- Godot 4.7.2의 JNI 메서드는 `Object.has_method()` 대신 `has_java_method()`로 확인한다([엔진 구현](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/api/jni_singleton.cpp)).
- Gradle 빌드에서 `game_services/include_sdk=true`(기본 `false`)를 켠다. `config/game_services.local.cfg`의 `android_game_id` 등 허용된 키만 `game_services.build.cfg`와 `APP_ID` 리소스로 주입되며 로컬 원본은 Git·APK에서 빠진다. Game ID가 양의 정수가 아니면 SDK를 초기화하지 않는다.
- OAuth 패키지명·서명 SHA-1·테스터 설정은 [ANDROID_PLAY_GAMES.md](ANDROID_PLAY_GAMES.md)를 따른다.
- 네이티브 UI 메서드는 표시·닫힘 콜백이 없어 `ui_status="requested"`는 호출 전달만 뜻한다.

### iOS

- 대상: [Godot iOS Plugins GameCenter 소스](https://github.com/godot-sdk-integrations/godot-ios-plugins/tree/caafb2c7fbfb5c72a64f163c76449274fa49abaa/plugins/gamecenter) (`GodotApplePlugins` API용이 아님).
- `IOSGameServicesAdapter`는 `GameCenter` 싱글턴(`authenticate`, `post_score`, `award_achievement`, `show_game_center`)과 pending 이벤트 큐를 쓴다.
- Godot **4.7.2-stable** 헤더로 xcframework를 빌드해 `res://ios/plugins/`에 `.gdip`와 함께 배치하고 iOS 내보내기 플러그인을 켠다(3.x 바이너리 불가, App Store Connect 설정·entitlement 필요).
- SDK 화면이 닫히면 업적 보상 여부와 무관하게 `ui_status="closed"`를 반환한다.
- 고정 소스의 `post_score`가 점수를 `float32`로 변환하므로 정밀도 손실을 막기 위해 **-16,777,216 ~ 16,777,216** 밖의 정수는 `score_out_of_range`로 거절한다(더 큰 점수는 원본 `int64` 수정·재빌드 필요).

## 동시 요청과 타임아웃

한 번에 한 요청만 처리하며 기본 제한 시간은 120초다. 진행 중 중복 요청하면 `busy`로 거절되고, 요청 ID가 다른 콜백과 중복 완료는 무시한다.
타임아웃이 나면 게임에 `timeout`을 알리되, 취소할 수 없는 네이티브 작업은 기존 콜백이 올 때까지 어댑터 잠금을 유지한다(뒤늦은 콜백은 잠금만 해제). 응답이 끝내 안 오면 같은 세션에서는 계속 `busy`가 되므로 앱을 재시작해야 한다.

- 클라우드 저장, Android 증분 업적, 서버 인증 토큰, 플레이어 프로필, 매치메이킹은 지원하지 않는다.
- 업적 완료 시 보상을 준다면 중복 지급 방지와 저장은 게임이 구현한다.

## 검증

`tests/integration.tscn`에서 Mock·가짜 SDK로 API 매핑, 오류, 로그인 확인, 중복 요청, 타임아웃, 데모 버튼을 검사한다(`--disabled`, `--native` 포함).
Android 기기 로딩 진단은 `pgs_probe` feature를 쓰며, 실제 결과와 한계는 [VALIDATION.md](template/VALIDATION.md)에 기록한다. 다음 단계는 Play Console 설정 후 테스트 계정으로 실기기 동작을 확인하는 것이다.
