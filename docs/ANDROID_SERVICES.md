# Android 결제·광고·동의

기준: Godot **4.7.2**, 템플릿 **0.7.0**. iOS 결제·광고 바이너리는 없다. 스토어 제출은 [스토어 배포 안내](STORE_RELEASE.md), 실제 검증 범위는 [검증 기록](template/VALIDATION.md)을 참고한다.
게임 코드는 `App.billing`, `App.ads`, `App.privacy`만 사용한다.

## 고정 의존성과 기본 설정

- GPGS 플러그인 v3.4.0 AAR + Google games-v2 **22.1.0**, Gson **2.14.0**
- GodotGooglePlayBilling **3.3.0** + Google Play Billing **9.1.0**
- Poing AdMob Android **5.1.0** ads/core AAR + Google Mobile Ads Next-Gen **1.4.0**, UMP **4.0.0**, ConstraintLayout **2.2.0** (공식 배포 조합 유지)
- 디버그 기본값은 `services/mode="mock"`, `android_native_verified=false`다. SDK가 없거나 기능이 꺼져 있으면 네이티브 API를 초기화하지 않으며, 릴리스 빌드에서 Mock 구매는 절대 성공하지 않는다.
- 원본 플러그인의 별도 GDScript 싱글턴이나 자동 내려받기 에디터 플러그인은 등록하지 않는다.

## Android Gradle 내보내기

1. Godot **4.7.2.stable**과 같은 버전의 export templates·Android Build Template을 설치한다.
2. Editor Settings에 JDK **17**과 Android SDK 경로를 지정한다(기준 템플릿: compile/target SDK **36**, 최소 SDK **24**).
3. 스토어 배포는 `tools/configure.gd`가 만든 `Android Google Play` 프리셋(Gradle·AAB)을 쓴다. 진단·실험용은 기본 Android 프리셋을 복제해 Gradle 빌드를 켠다.
4. 필요한 기능의 `billing/include_sdk`, `ads/include_sdk`, `game_services/include_sdk`를 `true`로 켠다(개발용 `Android` 프리셋은 모두 `false`, 스토어 프리셋은 기능 플래그에 맞춰 자동 설정).
5. Google Play 상품·테스터와 아래 로컬 설정을 준비한다. 광고는 먼저 Google 샘플 ID로 확인한다.

게임 서비스 설정은 [Android Play Games 설정](ANDROID_PLAY_GAMES.md)을 따른다.
결제·광고 로컬 설정은 Git 제외 파일인 `config/android.local.cfg`에 작성한다.

```ini
[billing]
android_mode="native"
; 검증할 로컬 빌드에서만 켠다. true로 두는 것만으로 검증이 완료된 것은 아니다.
android_native_verified=true
android_product_ids={"REMOVE_ADS": "스토어의 실제 상품 ID"}
timeout_seconds=120.0

[ads]
android_mode="native"
android_native_verified=true
use_test_ads=true
; use_test_ads=false인 실제 광고 빌드는 아래 ID를 입력한다.
android_app_id=""
rewarded_unit_id=""
interstitial_unit_id=""
test_device_ids=[]
retry_seconds=30.0

[privacy]
tag_for_under_age_of_consent=false
```

내보내기 시 허용된 키만 `config/android_services.build.cfg`에 주입한다. 로컬 원본은 패키지에 포함되지 않으며, 뺀 SDK의 `*_native_verified`는 빌드 설정에서 `false`로 고정된다. `GameConfig`도 같은 허용 목록만 읽으므로 앱 이름이나 다른 설정을 덮어쓰지 않는다. 실제 운영 ID는 Git에 넣지 않는다.

## Google Play Billing 계약

`config/products.json`이 논리 ID와 상품 타입을 관리하며, Android 상품 ID는 로컬 `android_product_ids`로 덮어쓸 수 있다.
실제 가격과 offer는 `App.billing.query_products()`의 `products_updated(products)`에서 읽는다(`product_id`, `one_time_purchase_offer_details_list`, `subscription_offer_details`는 SDK 3.3.0 실제 필드).

| API / 신호 | 의미 |
| --- | --- |
| `query_products()` | 일회성·구독 상품 상세 순차 조회(실패 시 `products_failed(reason)`) |
| `purchase(logical_id, options={})` | 상품 상세 재조회 후 결제 화면 요청 |
| `purchase_pending(logical_id, transaction)` | 대기(`pending`)·이용 정지(`suspended`). 지급·consume 금지 |
| `transaction_received(logical_id, transaction)` | `PURCHASED` 수신(`verified=false`, `mock=false`). 검증·저장 단계 |
| `finish_purchase(purchase_token) -> Error` | 검증·중복 지급 방지·지급 기록 저장 후 호출 |
| `purchase_completed(logical_id, transaction)` | 비소모성·구독 acknowledge 또는 소모성 consume 완료(`finished=true`) |
| `restore_purchases()` | inapp·subs 순차 조회. 미완료 소모성도 검증 이벤트로 복구하며, 복원 목록에는 `PURCHASED` 상태(정지 제외)의 비소모성·구독만 포함 |
| `get_unfinished_transactions() -> Array` | 수신 후 `finish_purchase()`하지 않은 거래 사본 반환(신호 연결 전 도착 거래 처리용) |

- **검증·지급 책임:** 게임은 `transaction_received`에서 구매 토큰·패키지명·상품·수량·상태를 서버에서 검증하고 지급 기록을 `SaveManager`나 서버에 안전하게 저장한 뒤 `finish_purchase()`를 호출한다. 템플릿은 `finish_purchase()`를 자동 호출하지 않으며 검증 서버나 보상 로직도 제공하지 않는다.
- **중복 지급·완료 표시:** 재시작이나 복원으로 같은 토큰이 다시 올 수 있으므로 중복 지급 방지는 게임(또는 서버)이 책임진다. `verified=true`는 게임이 이 계약대로 완료를 요청했다는 표시일 뿐 어댑터가 서버 검증을 했다는 뜻이 아니다(서버가 직접 acknowledge/consume하면 그 흐름에 맞춘다).
- **이미 완료된 보유 상품:** 같은 실행 중 완료한 비소모성·구독도 스토어가 보유 중으로 반환하면 `restore_completed` 목록에 포함되지만 지급·완료 신호는 다시 보내지 않는다.
- **옵션 선택:** `options`에 `purchase_option_id`(일회성), `base_plan_id`(구독), `offer_id`, `is_offer_personalized`를 지정한다. 후보가 1개면 자동 선택하고, 여러 개이거나 지정 옵션이 없으면 `purchase_options_required`로 거절한다(구독 변경·업그레이드는 미지원).
- **자동 동기화(sync):** 연결 직후와 앱 재개(resume)마다 보유 구매를 조용히 조회해, 앱 종료 중 완료된 구매도 3일 자동 환불 전에 `transaction_received`로 다시 보낸다. sync는 `restore_completed`를 보내지 않으며 실패 시 로그만 남긴다(sync 중 들어온 요청은 `busy`로 실패하므로 재시도).
- **오류·타임아웃:** 취소·연결 오류·미조회 상품·네이티브 오류·완료 실패는 모두 실패 신호로 전달한다. 기본 타임아웃은 120초이며, SDK 응답에 요청 ID가 없어 타임아웃·연결 끊김 후에는 뒤늦은 응답이 올 때까지 다음 요청을 잠근다(응답이 끝내 안 오면 앱 재시작 필요).

## AdMob·UMP 계약

`App.privacy.request_consent()`는 매번 UMP 정보를 갱신하고 필요할 때만 동의 화면을 띄운다. `show_privacy_options()`는 개인정보 선택 화면을 다시 연다.
이 플러그인 버전은 `canRequestAds`를 노출하지 않으므로 갱신된 `NOT_REQUIRED`·`OBTAINED`만 광고 자격(`ads_allowed`)으로 인정한다. `ads_allowed`는 분석·개인화 동의가 아니므로 `can_request_ads()`와 `can_use_services()`를 구분해 쓴다.

- 동의 확인 전에는 AdMob 초기화·로드를 호출하지 않는다(UMP 오류·미확정 시 광고 차단).
- 초기화 후 보상형·전면 광고를 로드하며 SDK 로드 완료 콜백을 받아야 준비 상태(`is_*_ready()`)가 `true`가 된다.
- 로드 실패 시 기본 30초 뒤 재시도하고, 60초 이상 응답이 없으면 폐기 후 다시 요청한다.
- 전체 화면 광고는 한 번에 하나만 표시한다. 보상형은 요청 ID가 일치하는 보상 콜백에서 한 번만 완료 처리하고, 보상 없이 닫히거나 표시 실패 시 실패 신호를 보낸다. Next-Gen Ads 1.6.0 미만은 닫힘 뒤에 보상 콜백을 보낼 수 있어, 보상 없이 닫히면 1초(`LATE_REWARD_SECONDS`) 기다린 뒤 `reward_not_earned`를 보낸다. 그동안 다른 광고는 표시할 수 없다. 전면 광고는 일치하는 닫힘 콜백에서만 `interstitial_closed`를 보낸다.
- 광고 객체는 1회 사용 후 폐기·재로드한다. 55분 지난 객체와 동의 변경으로 무효화된 객체는 재사용하지 않는다.
- 배너·미디에이션·iOS 광고는 지원하지 않는다.

## 기기 진단

별도 프리셋에 `custom_features="android_services_probe"`와 세 SDK 포함 옵션을 켜고, 일반 게임과 다른 패키지명(`com.example.mobiletemplate.androidservicesprobe.debug` 등)을 지정한다. 이 feature가 있으면 `bootstrap`이 `android_services_probe.tscn`으로 분기한다.

```bash
godot --headless --path . --export-debug 'Android Services Debug' build/android/services-debug.apk
godot --headless --path . --export-release 'Android Services Release' build/android/services-release.apk
adb install -r build/android/services-debug.apk
adb shell am start -W -n com.example.mobiletemplate.androidservicesprobe.debug/com.godot.game.GodotAppLauncher
```

- 진단 앱은 결제 화면을 열지 않고 상품 조회만 수행한다(미등록 패키지의 조회 실패는 실제 결제 검증이 아님).
- UMP 결과는 별도로 표시하며, Google 샘플 App ID로는 UMP 설정 조회가 실패할 수 있다. UMP 허용 시 광고가 자동 로드되지만, `NOT_REQUIRED` 성공만으로 동의 화면·거부·설정 변경이 검증된 것은 아니다.
- Release 진단 APK도 별도 테스트 인증서로 서명해 스토어 서명과 구분한다.

## Release 내보내기 경고

Release 내보내기 시 아래 조건이면 경고를 출력한다. 경고가 난 산출물은 스토어에 올리지 않는다.

- 결제·광고 SDK를 넣었지만 해당 `android_native_verified`가 `false`임(릴리스에서 `unavailable`).
- `ads/use_test_ads=true`로 Google 샘플 광고 App ID가 들어감.
- Play Games SDK를 넣었지만 Game ID가 비어 있음.
