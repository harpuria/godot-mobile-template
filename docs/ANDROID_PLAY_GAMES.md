# Android Play Games 네이티브 연결

기준: Godot **4.7.2**, Play Games 플러그인 **v3.4.0**, Google SDK **22.1.0**, Gson **2.14.0**.
Debug·Release 기기 AAR 로딩은 확인했고, 실제 Google 계정·업적·리더보드는 Play Console 설정 후 검증해야 한다.
세 SDK 동시 빌드는 [Android 결제·광고 안내](ANDROID_SERVICES.md), 버전·체크섬은 [DEPENDENCIES.md](DEPENDENCIES.md), 실제 결과는 [VALIDATION.md](template/VALIDATION.md)를 참고한다.

## Gradle 내보내기와 진단 앱

1. **4.7.2.stable** export templates와 **Project → Install Android Build Template**을 설치한다.
2. **Editor Settings → Export → Android**에 **JDK 17**과 Android SDK 경로를 지정한다(기준 템플릿: compile/target SDK **36**, Build-Tools **36.1.0**, min SDK **24**).
3. 기본 Android 프리셋을 복제해 `Android PGS Probe`로 이름 짓고 아래 값을 설정한다(`pgs_probe`는 진단 장면만 실행하므로 배포 프리셋에는 넣지 않음).
   - `gradle_build/use_gradle_build=true`, `game_services/include_sdk=true`, Custom Features=`pgs_probe`
   - Package Unique Name: 기존 앱과 다른 값(예: `com.example.mobiletemplate.pgsprobe`)
4. Debug 내보내기 후 USB 디버깅이 켜진 기기에 설치한다(`godot`, `adb`는 설치 경로에 맞춰 실행).

```bash
godot --headless --path . --export-debug 'Android PGS Probe' build/android/pgs-probe-debug.apk
adb install -r build/android/pgs-probe-debug.apk
adb shell am start -W -n com.example.mobiletemplate.pgsprobe/com.godot.game.GodotAppLauncher
adb shell pidof com.example.mobiletemplate.pgsprobe
```

확인한 PID로 `adb logcat -d --pid=<PID>`를 읽어 결과를 확인한다.
- Game ID 미설정 기준 정상 결과: Debug `21 checks, 0 failures`, Release `23 checks, 0 failures`
- 확인 범위: 네이티브 싱글턴·7개 Java 메서드·3개 신호 등록, Android 어댑터 선택, `unavailable` 실패, 가짜 인증 차단, 비활성 어댑터 초기화 생략(실제 로그인·점수·업적 저장은 Play Console 설정 후 별도 검증).
- Release 진단은 서명이 필요하며 서명 파일은 Git에 넣지 않는다(테스트 인증서 서명은 엔진 로딩 확인용이며 스토어 배포 서명과 별개).

## Play Console에서 준비할 것

설정은 [Google 공식 안내](https://developer.android.com/games/pgs/console/setup)와 [테스터 안내](https://developer.android.com/games/pgs/console/publish)를 따른다.

1. [Play Console](https://play.google.com/console/)에서 Play Games Services를 만들고 숫자 **Game ID**를 복사한다.
2. Android credential을 만들어 APK의 **패키지명과 서명 SHA-1**을 연결한다(테스트·업로드·Play App Signing 인증서는 서로 다를 수 있음; 진단 패키지 `com.example.mobiletemplate.pgsprobe` / `.release`의 SHA-1은 [검증 기록](template/VALIDATION.md) 참고).
3. 일반 업적 1개와 리더보드 1개를 만들고 ID를 복사한다(증분 업적은 미지원).
4. Testers에 테스트용 Google 계정을 등록한다(개발자 본인 계정도 등록 필요).

Git 제외 파일인 `config/game_services.local.cfg`에 아래처럼 입력한다(주석은 `;`).

```ini
[game_services]
android_game_id="콘솔의 숫자 Game ID"
android_mode="native"
; 로컬 검증용 활성화 플래그. true로 두는 것만으로 검증이 끝난 것은 아니다.
android_native_verified=true
leaderboard_ids={"DEMO_SCORE": {"android": "콘솔의 리더보드 ID", "ios": ""}}
achievement_ids={"DEMO_FIRST_WIN": {"android": "콘솔의 일반 업적 ID", "ios": ""}}
```

내보내기 시 허용된 다섯 키만 APK의 `config/game_services.build.cfg`에 주입하고 `pgs_game_id.xml`과 `APP_ID` 메타데이터를 생성한다. 로컬 원본은 `config/*.local.*` 필터로 빠지지만 주입된 ID는 APK에 공개되므로 서명 키나 비밀번호는 넣지 않는다. 설정을 바꿀 때마다 다시 빌드·설치하며, SDK 포함 옵션이 `false`면 주입하지 않는다.

## 계정 설정 후 실기기 검증

1. 진단 앱에서 `Sign In` → `Submit Demo Score` → `Unlock Demo Achievement` 순으로 눌러 완료 신호를 확인한다.
2. `Show Leaderboard`·`Show Achievements`로 Google 화면에 점수와 업적이 반영됐는지 확인한다(`ui_status=requested`는 호출 전달만 뜻함).
3. 취소·오프라인·앱 재개·인증 변경·재설치·서명이 다른 Release 결과까지 검증 기록에 남긴다.
4. 실제 게임에 적용할 때는 `pgs_probe` feature를 제거한다.
