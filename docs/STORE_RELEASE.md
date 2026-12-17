# 스토어 배포 안내 — Google Play · App Store · ONE store

기준: Godot **4.7.2**, 템플릿 **0.6.0**, 스토어 요건 확인일 **2026-11-04**.
스토어 정책은 자주 바뀌므로 제출 전에 공식 문서를 다시 확인하고 날짜·결과를 게임 문서에 남긴다. 실제 검증 범위는 [검증 기록](template/VALIDATION.md) 참고.

## 배포용 내보내기 프리셋

`tools/configure.gd`가 `config/game.cfg` 값으로 아래 프리셋을 만들고 갱신한다.
이름과 플랫폼으로 기존 프리셋을 찾아 갱신하므로 이름은 바꾸지 않는다(순서는 자유). 누락된 스토어 프리셋은 개발용 `Android` 프리셋을 복사해 만들며, 이름 충돌이 있으면 저장 전에 중단한다.

| 프리셋 | 용도 | 형식 | SDK 포함 |
| --- | --- | --- | --- |
| `Android` | 개발 실행(Godot 실행 버튼) | APK, Gradle 끔 | 없음 |
| `iOS` | Xcode 프로젝트·App Store 빌드 | Xcode 내보내기 | iOS 네이티브 없음 |
| `Android Google Play` | Play Console 업로드 | **AAB**, Gradle | 기능 플래그에 따라 Billing·Ads·Play Games |
| `Android ONE store` | ONE store 업로드 | APK, Gradle, custom feature `onestore` | 기능 플래그에 따라 ONE store IAP·Ads (Google Billing·Play Games 제외) |

- `[app] build_number`가 Android version code와 iOS build number에 반영된다. 제출마다 1씩 올리고 `tools/configure.gd`를 다시 실행한다.
- `main_scene`이 데모가 아니면 iOS·스토어·Web 프리셋에서 `demo/`(데모·진단 장면과 테스트 음원)가 빠진다(진단 프리셋을 복제하는 개발용 `Android` 프리셋은 유지).
- 진단(`probe`) 프리셋은 `tools/configure.gd`가 건드리지 않는다.
- Gradle 프리셋은 **Project → Install Android Build Template**이 먼저 필요하다(`android/build/`는 Git 제외).

```bash
godot --headless --path . --script res://tools/configure.gd
godot --headless --path . --export-release 'Android Google Play' build/android/game-google-play.aab
godot --headless --path . --export-release 'Android ONE store' build/android/game-onestore.apk
```

Release 내보내기에서 SDK를 넣었는데 `*_native_verified`가 `false`이거나 샘플 광고(`use_test_ads=true`)를 쓰면 경고가 뜬다. 경고가 난 산출물은 스토어에 올리지 않는다. 운영 값은 Git 제외 파일인 `config/android.local.cfg`, `config/game_services.local.cfg`에 둔다.

## 공통 출시 점검

- [ ] `app/name`, `version`, `build_number`, `android_package`, `ios_bundle`이 게임 값이고 `com.example.*`가 없다. `main_scene`이 게임 장면이면 `tools/configure.gd`가 남은 `com.example` 패키지·번들·상품 ID를 오류로 막는다.
- [ ] `services/mode="native"`이며 사용할 기능의 `android_mode`·`android_native_verified`를 로컬 설정에서 켰다.
- [ ] `transaction_received` → 검증·지급 기록 저장 → `finish_purchase()` 흐름을 구현했다([purchase_ledger 예제](../examples/purchase_ledger/README.md)).
- [ ] 게임 시작 시 `App.billing.get_unfinished_transactions()`도 같은 경로로 처리한다(신호 연결 전 도착 거래 대응).
- [ ] 실제 광고 ID와 UMP 동의 화면·거부·개인정보 설정 변경을 실기기에서 확인했다.
- [ ] 아이콘·스플래시·스크린샷을 게임 리소스로 교체했다(`icon.svg`는 템플릿 기본 아이콘).
- [ ] 한국 출시: 게임물 등급분류(자체등급분류)와 확률형 아이템 확률 표시 의무를 확인했다.

## Google Play

**템플릿 상태:** GPGS·Billing·AdMob·UMP AAR 내장, Debug·Release 로딩과 샘플 광고 확인. 실제 구매·계정은 게임별 검증 필요.

| 요건 (2026-11-04 확인) | 템플릿 상태 |
| --- | --- |
| 신규 앱·업데이트 target API **36** 이상 (2026-08-31부터) | 4.7.2 Gradle 템플릿: compile/target 36, min 24 |
| Play Billing Library **8.0.0 이상** (2026-08-31부터) | Billing 9.1.0 |
| AAB 업로드, 64-bit | `Android Google Play` 프리셋: AAB, `arm64-v8a` |
| 16 KB 메모리 페이지 지원 | AAR에 네이티브 `.so` 없음(엔진은 4.7.2 템플릿). 최종 AAB를 Play Console의 App bundle explorer로 확인 |

게임에서 할 일:
- Play App Signing과 upload key를 설정하고 keystore는 환경변수로 주입한다([DEVELOPMENT.md](DEVELOPMENT.md#android-준비)).
- Play Games 사용 시 Play App Signing 인증서 SHA-1로 OAuth credential을 추가한다([ANDROID_PLAY_GAMES.md](ANDROID_PLAY_GAMES.md)).
- Ads SDK가 `AD_ID` 권한을 병합한다. Play Console의 광고 ID 선언·Data safety·대상 연령을 작성한다(아동 대상이면 Families 정책과 `tag_for_under_age_of_consent` 검토).
- 내부 테스트 트랙에서 라이선스 테스터로 구매·취소·복원·구독을 확인한다(미완료 구매는 3일 뒤 자동 환불).
- Android 16(target 36)의 edge-to-edge·predictive back 환경에서 `SafeArea`와 `App.back_requested`를 실기기 검증한다.

## Apple App Store

**템플릿 상태:** **수익화 게임 출시 불가.** iOS 결제(StoreKit)·광고(AdMob/UMP/ATT)·Game Center 바이너리가 없어 결제·광고는 `unavailable`이며 iOS 빌드·기기 실행도 미검증이다.

| 요건 (2026-11-04 확인) | 템플릿 상태 |
| --- | --- |
| App Store Connect 업로드는 **Xcode 26 / iOS 26 SDK** 이상 (2026-04-28부터) | 미검증(Godot 4.7.2와 Xcode 26 조합 확인 필요) |
| 최소 iOS | 프리셋 `min_ios_version="15.0"` |
| Privacy manifest | Godot 프리셋에서 생성(광고 SDK 추가 시 manifest·ATT 문구 재확인) |

결제·광고 없는 iOS 게임 제출 절차:
1. Mac에 Xcode 26 이상과 Godot 4.7.2 export templates를 설치한다.
2. iOS 프리셋에 Team ID·서명·프로비저닝을 설정하고 `build/ios/`로 내보낸다.
3. Xcode에서 실기기 실행·Archive·App Store Connect 업로드를 확인하고 macOS·Xcode·iOS 버전을 게임 문서에 남긴다.
4. `application/targeted_device_family` 기본값은 iPhone+iPad(2)다. iPad를 지원하지 않으면 iPhone(0)으로 바꾼다.
5. 표준 HTTPS 외 암호화가 없다면 `application/additional_plist_content`에 `<key>ITSAppUsesNonExemptEncryption</key><false/>`를 넣어 수출 규정 질문을 생략할 수 있다(해당 여부는 게임이 판단).

결제·광고·Game Center를 쓰려면 iOS 네이티브 도입이 먼저 필요하다(후보·보류 사유: [DEPENDENCIES.md](DEPENDENCIES.md#ios-billing-storekit-2--inappstore)). 도입 시 비소모성 상품에는 구매 복원 버튼(App Review 3.1.1), 개인 맞춤 광고에는 ATT 동의가 필요하다.

## ONE store

**템플릿 상태:** ONE store IAP SDK **21.04.00** 플러그인 소스·어댑터·가짜 SDK 검사 포함(실기기 미검증). AAR은 `native/android/onestore_iap/build.sh`로 로컬 빌드한다([ONESTORE.md](ONESTORE.md)).

- ONE store 빌드에는 Google Play Billing을 넣지 않는다(`billing/include_sdk=false`, `billing/onestore_include_sdk=true`).
- Play Games는 Google Play 전용이므로 ONE store 프리셋에서 끈다(게임은 `App.game_services`의 `unavailable` 상태 처리 필요).
- AdMob과 UMP 설정은 Google Play 빌드와 같다.
- 상품 ID는 `products.json`의 `onestore` 키 또는 로컬 `onestore_product_ids`를 쓰며 Google Play ID로 대체하지 않는다.
