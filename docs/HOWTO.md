# 자주 하는 작업

게임 제작 중 자주 다루는 작업을 단계별로 정리했다. 모든 경로는 저장소 루트 기준이며, 설정 키와 빌드 준비는 [개발 안내](DEVELOPMENT.md)에서 확인할 수 있다.

- [첫 장면 바꾸기](#첫-장면-바꾸기)
- [입력과 뒤로가기 처리하기](#입력과-뒤로가기-처리하기)
- [일시정지 처리하기](#일시정지-처리하기)
- [진행 저장과 세이브 구조 변경](#진행-저장과-세이브-구조-변경)
- [사용자 설정 항목 추가하기](#사용자-설정-항목-추가하기)
- [사운드 재생하기](#사운드-재생하기)
- [장면 전환하기](#장면-전환하기)
- [다국어 번역 추가하기](#다국어-번역-추가하기)
- [앱 아이콘 바꾸기](#앱-아이콘-바꾸기)
- [광고 보여주기](#광고-보여주기)
- [인앱 결제 연동하기](#인앱-결제-연동하기)
- [업적·리더보드 연동하기](#업적리더보드-연동하기)
- [Mock으로 시험하기](#mock으로-시험하기)

## 첫 장면 바꾸기

1. 게임 장면을 `game/` 아래에 만든다. 타이틀·플레이·결과 구조가 필요하면 [게임 스켈레톤](../examples/game_skeleton/README.md)을 복사한다.
2. `config/game.cfg`에서 `main_scene="res://game/main.tscn"`처럼 경로를 지정한다.
3. `tools/configure.gd`를 실행한 뒤 **F5**로 확인한다.

F6으로 장면만 실행하면 초기화 훅이 호출되지 않으므로 저장·번역 확인은 F5로 한다. `demo/`는 통합 검사가 쓰므로 지우지 않는다(배포 프리셋에서는 자동 제외).

## 입력과 뒤로가기 처리하기

터치는 Godot의 `Button`이나 `_gui_input()`·`_unhandled_input()`으로 받는다. 화면 가장자리의 UI는 `SafeArea`(`ui/common/safe_area.gd`) 아래에 두어 노치에 가리지 않게 한다.

Android 뒤로가기는 `App.back_requested` 신호로 전달되며 동작은 게임이 정한다.

```gdscript
func _ready() -> void:
	App.back_requested.connect(toggle_pause)   # 타이틀 화면이라면 App.request_quit()
```

`App.request_quit()`은 저장한 뒤 종료하며, 저장에 실패하면 오류를 반환하고 종료를 보류한다.

## 일시정지 처리하기

앱이 백그라운드로 가면 `App.paused`, 돌아오면 `App.resumed` 신호가 온다. 오디오 정지와 저장은 프레임워크가 처리하고, 게임 진행을 멈추는 방법은 게임이 정한다.

```gdscript
var paused := false

func _ready() -> void:
	App.paused.connect(func() -> void: paused = true)   # 돌아왔을 때 일시정지 메뉴가 보이게 한다

func _process(delta: float) -> void:
	if paused:
		return
```

위처럼 장면의 값으로 진행만 멈추는 방식을 권장한다. `SceneTree.paused`를 써도 `SceneManager`의 장면 전환은 끝나지만, 배경음과 30초 자동 저장이 멈추고 새 장면도 멈춘 채 시작하므로 전환 후 `get_tree().paused = false`로 풀어야 한다(전체 예제는 [게임 스켈레톤](../examples/game_skeleton/README.md)의 `play.gd`).

## 진행 저장과 세이브 구조 변경

```gdscript
SaveManager.set_value("progress", {"level": 2})
var error := SaveManager.save_slot()
SaveManager.load_slot()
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

변환 함수는 받은 `old`를 고쳐서 그대로 반환한다. 새 빈 Dictionary(`{}`)를 반환하면 스크립트 오류로 보고 불러오기를 실패 처리해 원본을 보존한다. 일부러 모두 지우려면 `old.clear()` 후 `old`를 반환한다.

## 사용자 설정 항목 추가하기

```gdscript
var error := Settings.set_setting("subtitles_enabled", true)
var subtitles: bool = Settings.get_setting("subtitles_enabled", false)
Settings.changed.connect(func(key: String, value: Variant): ...)
```

- **`Settings`:** `user://settings.cfg`에 변경 즉시 저장한다(BGM·SFX·UI 볼륨, `haptics_enabled`, `language`, 게임 옵션). `language` 기본값은 빈 값(기기 언어)이며 번역이 없는 언어는 `en`으로 표시된다(`.po` 등록 예시는 [game_skeleton](../examples/game_skeleton/README.md) 참고, 목록 변경은 `SettingsPanel.languages`).
- 스테이지·재화 같은 플레이 진행 데이터는 `Settings`가 아니라 `SaveManager`에 저장한다.

## 사운드 재생하기

```gdscript
AudioManager.play_bgm(preload("res://game/audio/theme.ogg"))
AudioManager.play_sfx(preload("res://game/audio/hit.wav"))
AudioManager.play_ui(preload("res://game/audio/click.wav"))
AudioManager.stop_bgm()
```

BGM 1개, SFX·UI 최대 16개를 동시에 재생한다. 반복 여부는 `AudioStream` 리소스에서 정한다. 같은 곡으로 `play_bgm()`을 다시 부르면 처음부터 재생한다.

## 장면 전환하기

```gdscript
var error := SceneManager.change_scene("res://game/result.tscn")
SceneManager.transition_completed.connect(on_scene_ready)
SceneManager.transition_failed.connect(on_transition_failed)
```

`OK` 반환은 전환 요청 접수만 뜻하며 실제 완료는 `transition_completed` 신호로 확인한다. 전환 중 중복 요청은 `ERR_BUSY`를 반환한다. 두 번째 인자로 `false`를 넘기면 로딩 화면 없이 전환한다.

## 다국어 번역 추가하기

1. `game/locale/`에 언어별 `.po` 파일을 만든다([게임 스켈레톤](../examples/game_skeleton/README.md)의 `en.po`·`ko.po` 참고).
2. `game/game_init.gd`의 `before_app_initialize()`에서 등록한다.

```gdscript
for code in ["en", "ko"]:
	var translation := load("res://game/locale/%s.po" % code) as Translation
	if translation != null:
		TranslationServer.add_translation(translation)
```

3. 스크립트에서는 `tr("MENU_START")`를 쓰고, 장면의 `Label`·`Button`에는 키를 그대로 입력한다.
4. 언어를 추가하면 설정 화면 목록인 `SettingsPanel.languages`도 함께 고친다.

언어 변경은 `Settings.set_setting("language", "ko")`로 한다. 빈 값이면 기기 언어를 따른다.

## 앱 아이콘 바꾸기

- **기본 아이콘:** 루트의 `icon.svg`를 교체한다(`application/config/icon`).
- **Android:** **Project → Export**의 `Android`·`Android Google Play` 프리셋에서 **Launcher Icons**(기본 192×192, 적응형 전경·배경 432×432)를 지정한다.
- **iOS:** `iOS` 프리셋의 **Icons**에 1024×1024 등 필요한 크기를 지정한다.

## 광고 보여주기

```gdscript
if App.ads.is_rewarded_ready():
	App.ads.show_rewarded("revive")
App.ads.show_interstitial("between_rounds")
```

- `rewarded_completed(placement_id)`: 보상은 반드시 이 신호에서만 지급한다.
- `rewarded_failed(placement_id, reason)`: 비활성, 동의 부족, `busy`/`not_ready`, 보상 없이 닫힘(`reward_not_earned`, Android는 닫힌 뒤 약 1초), Mock 오류 시 발생한다.
- `interstitial_closed(placement_id)`, `ad_failed(placement_id, reason)`: 전면 광고 닫힘과 일반 오류 신호다.
- Mock은 0.3초 뒤 결과를 반환하며 화면과 개발 로그에서 확인할 수 있다.
- 배너는 API만 있고 `banner_not_implemented`로 실패한다. App Open·Native 광고는 지원하지 않는다.

## 인앱 결제 연동하기

```gdscript
App.billing.purchase("REMOVE_ADS")
App.billing.restore_purchases()
```

상품 타입은 `consumable`, `non_consumable`, `subscription`이다. 게임은 논리 ID만 넘기고, 서비스가 현재 스토어(`GameConfig.store()`: `google_play` / `app_store`)의 상품 ID로 매핑한다. 구매·복원은 한 번에 하나씩만 진행하며 없는 상품은 `invalid_product`로 실패한다.

- 신호: `purchase_completed(product_id, transaction)`, `purchase_cancelled(product_id)`, `purchase_failed(product_id, reason)`, `restore_completed(transactions)`, `restore_failed(reason)`.
- **Mock:** 거래 Dictionary에 `transaction_id`, `product_id`, `store_id`, `type`, `mock=true`가 담긴다. Mock 복원은 **현재 실행 세션**의 비소모성·구독 상품만 반환한다.
- **Android 네이티브:** 가격·offer 조회, 대기(`pending`), 취소, 복원, acknowledge/consume을 지원한다. `transaction_received`는 미검증 수신이므로 게임(또는 서버)이 검증·중복 지급 방지·저장을 끝낸 뒤 `finish_purchase(token)`을 호출한다.
- **미완료 거래 동기화:** 앱 시작·재개 시 보유 구매를 조용히 조회해 미완료 거래를 `transaction_received`로 다시 보낸다(`restore_completed`는 발생하지 않음). 신호 연결 전에 도착한 거래는 `App.billing.get_unfinished_transactions()`로 확인한다([purchase_ledger 예제](../examples/purchase_ledger/README.md), [구매 API 계약](ANDROID_SERVICES.md#google-play-billing-계약)).
- 영수증 검증 서버와 게임별 보상·구독 만료 정책은 포함하지 않는다. 중복 지급 방지와 영구 권한은 게임이 직접 관리한다.

## 업적·리더보드 연동하기

게임 코드에서는 플러그인을 직접 호출하지 않고 `App.game_services`를 쓴다. 로그인·업적·리더보드 예제와 결과 신호는 [게임 서비스 안내](GAME_SERVICES.md)에 있다.

## Mock으로 시험하기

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
